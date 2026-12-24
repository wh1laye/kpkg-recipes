#!/usr/bin/env python3
import argparse
import hashlib
import re
import shutil
import sys
from pathlib import Path

import factory

ECLASSES = {"meson", "cmake", "verify-sig", "toolchain-funcs", "flag-o-matic", "libtool", "multilib"}
CUSTOM = re.compile(r"^\s*(?:(?:multilib_)?src_(?:unpack|prepare|configure|compile|install)(?:_all)?|multilib_src_\w+|pkg_(?:setup|preinst|postinst|prerm|postrm))\s*\(\)", re.M)
UNSAFE = re.compile(r"^\s*(?:PATCHES\+?=|S=|eapply\b)", re.M)
MIRRORS = {
    "gnu": "https://ftp.gnu.org/gnu/",
    "sourceforge": "https://downloads.sourceforge.net/",
    "nongnu": "https://download.savannah.nongnu.org/releases/",
    "kernel": "https://cdn.kernel.org/pub/",
}
LICENSES = {
    "GPL-2": "GPL-2.0-only", "GPL-2+": "GPL-2.0-or-later", "GPL-3": "GPL-3.0-only", "GPL-3+": "GPL-3.0-or-later",
    "LGPL-2": "LGPL-2.0-only", "LGPL-2+": "LGPL-2.0-or-later", "LGPL-2.1": "LGPL-2.1-only",
    "LGPL-2.1+": "LGPL-2.1-or-later", "LGPL-3": "LGPL-3.0-only", "LGPL-3+": "LGPL-3.0-or-later",
    "MIT": "MIT", "BSD": "BSD-3-Clause", "BSD-2": "BSD-2-Clause", "Apache-2.0": "Apache-2.0",
    "ISC": "ISC", "ZLIB": "Zlib",
}
CATEGORIES = {
    "dev-libs": "libs", "media-libs": "libs", "sys-libs": "libs", "x11-libs": "libs", "sys-apps": "system",
    "sys-process": "system", "sys-fs": "fs", "sys-devel": "toolchain", "dev-build": "build",
    "sys-boot": "boot", "app-admin": "admin",
}
FIRST = ["app-misc", "app-arch", "app-text", "sys-apps", "dev-libs", "sys-process", "net-misc"]


class Skip(Exception):
    pass


def cache(path):
    return dict(line.split("=", 1) for line in path.read_text().splitlines() if "=" in line)


def version_key(v):
    m = re.fullmatch(r"(\d+(?:\.\d+)*)([a-z]?)((?:_p\d*)*)(?:-r(\d+))?", v)
    if not m:
        return None
    return (tuple(map(int, m[1].split("."))), m[2], tuple(map(int, re.findall(r"\d+", m[3]))), int(m[4] or 0))


def newest(tree, cat, name):
    best = None
    for p in (tree / "metadata/md5-cache" / cat).glob(name + "-*"):
        v = p.name[len(name) + 1:]
        key = version_key(v)
        if key is None or re.fullmatch(r"9999+(-r\d+)?", v):
            continue
        meta = cache(p)
        if "amd64" in meta.get("KEYWORDS", "").split() and (best is None or key > best[0]):
            best = (key, v, meta)
    if not best:
        raise Skip("no stable amd64 version")
    return best[1], best[2]


def reduce(text, use):
    tokens = iter(text.split())

    def group():
        out = []
        for t in tokens:
            if t == ")":
                return out
            if t == "(":
                out.extend(group())
            elif t == "||":
                next(tokens)
                out.append(("any", group()))
            elif t.endswith("?"):
                next(tokens)
                inner = group()
                flag = t[:-1].lstrip("!")
                if (flag in use) != t.startswith("!"):
                    out.extend(inner)
            else:
                out.append(t)
        return out

    return group()


def atom_name(atom):
    a = atom.split("[")[0].split(":")[0].lstrip("<>=~")
    return re.sub(r"-\d+(?:\.\d+)*[a-z]?(?:_[a-z]+\d*)*(?:-r\d+)?\*?$", "", a)


def map_dep(atom, table, keys):
    name = atom_name(atom)
    if name in table and table[name] in keys:
        return table[name]
    base = name.split("/")[-1]
    hits = sorted(k for k in keys if k.split("/")[1] == base)
    return hits[0] if len(hits) == 1 and not name.startswith("virtual/") else None


def map_deps(items, table, keys):
    out = []
    for item in items:
        if isinstance(item, tuple):
            found = [d for d in (map_dep(x, table, keys) for x in item[1] if isinstance(x, str)) if d]
            if not found:
                raise Skip("no alternative of a || dependency is in the tree")
            out.append(found[0])
        elif not item.startswith("!"):
            dep = map_dep(item, table, keys)
            if not dep:
                raise Skip("unknown dependency " + atom_name(item))
            out.append(dep)
    return out


def source(meta, use):
    toks = reduce(meta.get("SRC_URI", ""), use)
    if any(isinstance(t, tuple) for t in toks):
        raise Skip("unsupported SRC_URI")
    found = []
    i = 0
    while i < len(toks):
        url, name = toks[i], toks[i].rsplit("/", 1)[-1]
        if i + 2 < len(toks) and toks[i + 1] == "->":
            name = toks[i + 2]
            i += 2
        found.append((url, name))
        i += 1
    if len(found) != 1:
        raise Skip("needs exactly one source, has %d" % len(found))
    url, name = found[0]
    m = re.match(r"mirror://([^/]+)/(.*)", url)
    if m:
        if m[1] not in MIRRORS:
            raise Skip("unsupported mirror " + m[1])
        url = MIRRORS[m[1]] + m[2]
    if not url.startswith("https://"):
        raise Skip("source is not https")
    if not re.fullmatch(r"[A-Za-z0-9][\w.+\-]*\.(?:tar\.(?:gz|xz|bz2|zst)|tgz)", name):
        raise Skip("unsupported archive " + name)
    return url, name


def verified_sha256(manifest, url, name, distdir):
    entry = None
    for line in manifest.read_text().splitlines():
        f = line.split()
        if len(f) > 3 and f[0] == "DIST" and f[1] == name:
            entry = (int(f[2]), dict(zip(f[3::2], f[4::2])))
    if not entry:
        raise Skip("no Manifest entry for " + name)
    size, sums = entry
    hashes = {k: h for k, h in (("BLAKE2B", hashlib.blake2b()), ("SHA512", hashlib.sha512())) if k in sums}
    if not hashes:
        raise Skip("Manifest has no usable hash")
    sha = hashlib.sha256()
    total = 0
    try:
        stream = open(Path(distdir) / name, "rb") if distdir else factory.http(url, timeout=60)
        with stream as r:
            while True:
                chunk = r.read(1 << 20)
                if not chunk:
                    break
                total += len(chunk)
                if total > size:
                    break
                sha.update(chunk)
                for h in hashes.values():
                    h.update(chunk)
    except Exception as e:
        raise Skip("download failed: " + type(e).__name__)
    if total != size or any(h.hexdigest() != sums[k] for k, h in hashes.items()):
        raise Skip("archive does not match the Manifest")
    return sha.hexdigest()


def clean(text):
    return " ".join(re.sub(r'["$`\\]', "", text).split())


def port(a, atom, table):
    tree, root = Path(a.tree), Path(a.root)
    cat, name = atom.split("/", 1)
    keys = factory.tree_keys(root)
    if any(k.split("/")[1] == name for k in keys):
        raise Skip("already in the tree")
    version, meta = newest(tree, cat, name)
    if meta.get("EAPI") != "8":
        raise Skip("EAPI %s" % meta.get("EAPI"))
    ebuild = (tree / cat / name / ("%s-%s.ebuild" % (name, version))).read_text()
    inherited = set()
    for line in re.findall(r"^\s*inherit\s+(.+)$", ebuild, re.M):
        inherited.update(line.split())
    if inherited - ECLASSES:
        raise Skip("unsupported eclass " + " ".join(sorted(inherited - ECLASSES)))
    if CUSTOM.search(ebuild):
        raise Skip("has custom build or install phases")
    if UNSAFE.search(ebuild):
        raise Skip("has patches or a custom source directory")
    use = {f[1:] for f in meta.get("IUSE", "").split() if f.startswith("+")}
    lic = meta.get("LICENSE", "").split()
    if not lic or any(x not in LICENSES for x in lic):
        raise Skip("license needs manual review: " + " ".join(lic))
    kind = "meson" if "meson" in inherited else "cmake" if "cmake" in inherited else "autotools"
    dd, rd = factory.read_deps(kind)
    depend = map_deps(reduce(meta.get("DEPEND", "") + " " + meta.get("BDEPEND", ""), use), table, keys)
    rdepend = map_deps(reduce(meta.get("RDEPEND", ""), use), table, keys)
    url, fname = source(meta, use)
    sha = verified_sha256(tree / cat / name / "Manifest", url, fname, a.distdir)
    pv = re.sub(r"-r\d+$", "", version)
    category = CATEGORIES.get(cat, "network" if cat.startswith("net-") else "tools")
    uri = url if url.rsplit("/", 1)[-1] == fname else url + " -> " + fname
    fields = [
        "PACKAGE=" + name,
        "VERSION=" + pv,
        'DESCRIPTION="%s"' % clean(meta.get("DESCRIPTION", name)),
        'LICENSE="%s"' % " AND ".join(LICENSES[x] for x in lic),
        'SRC_URI="%s"' % uri,
        'SHA256="%s"' % sha,
    ]
    home = meta.get("HOMEPAGE", "").split()
    if home and home[0].startswith("https://"):
        fields.append('HOMEPAGE="%s"' % clean(home[0]))
    for field, deps, base in (("DEPEND", depend, dd), ("RDEPEND", rdepend, rd)):
        all_deps = sorted(set(deps) | {d for d in base if d in keys})
        if all_deps:
            fields.append('%s="%s"' % (field, " ".join(all_deps)))
    body = (factory.HERE / "templates" / (kind + ".tpl")).read_text().replace("{{NAME}}", name)
    stem = "%s-%s" % (name, pv)
    path = root / category / name / stem / (stem + ".kpkg")
    if a.dry_run:
        print("DRY   %s -> %s/%s %s" % (atom, category, name, pv))
        return "%s/%s" % (category, name)
    path.parent.mkdir(parents=True)
    path.write_text("\n".join(fields) + "\n" + body)
    errs = factory.validate_file(path, root, keys | {category + "/" + name})
    ok, msg = factory.run_lint(factory.find_kpkg(a), path)
    if errs or not ok:
        shutil.rmtree(path.parent.parent)
        raise Skip("lint failed: " + (msg or "; ".join(errs)))
    factory.changelog(root, "Added", ["`%s/%s` %s" % (category, name, pv)])
    factory.readme_count(root)
    print("OK    %s -> %s/%s %s" % (atom, category, name, pv))
    return "%s/%s" % (category, name)


def candidates(tree):
    base = tree / "metadata/md5-cache"
    cats = sorted((p.name for p in base.iterdir() if p.is_dir()), key=lambda c: (FIRST.index(c) if c in FIRST else len(FIRST), c))
    for cat in cats:
        if cat.startswith(("acct-", "virtual", "dev-python", "dev-perl", "dev-ruby", "dev-haskell", "dev-java", "dev-ml", "kde-", "dev-qt")):
            continue
        if (tree / cat).is_dir():
            for d in sorted((tree / cat).iterdir()):
                if d.is_dir():
                    yield cat + "/" + d.name


def main():
    ap = argparse.ArgumentParser(prog="gentoo")
    ap.add_argument("packages", nargs="*")
    ap.add_argument("--tree", required=True)
    ap.add_argument("--root", default=str(factory.REPO))
    ap.add_argument("--kpkg")
    ap.add_argument("--count", type=int, default=5)
    ap.add_argument("--report")
    ap.add_argument("--distdir")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    table = dict(line.split() for line in (factory.HERE / "gentoo-map.list").read_text().splitlines() if line)
    done, skipped, reasons = [], [], {}
    explicit = bool(a.packages)
    for atom in a.packages or candidates(Path(a.tree)):
        if not explicit and len(done) >= a.count:
            break
        try:
            if not re.fullmatch(r"[a-z0-9][a-z0-9\-]*/[A-Za-z0-9][\w+\-]*", atom):
                raise Skip("expected category/name")
            done.append(port(a, atom, table))
        except (Skip, OSError, UnicodeError, ValueError, StopIteration) as e:
            why = str(e) or type(e).__name__
            reasons[why.split(" ")[0]] = reasons.get(why.split(" ")[0], 0) + 1
            skipped.append((atom, why))
            if explicit:
                print("SKIP  %s: %s" % (atom, why))
    print("%d ported, %d skipped" % (len(done), len(skipped)))
    if a.report:
        lines = ["## Ported recipes", ""] + ["- `%s`" % d for d in done]
        lines += ["", "%d packages skipped" % len(skipped), ""]
        lines += ["- `%s`: %s" % s for s in (skipped if explicit else skipped[-30:])]
        lines += ["", "The recipes pass lint but were not built yet. Build each one on Kryonux before merging."]
        Path(a.report).write_text("\n".join(lines) + "\n")
    return 0 if done else 1


if __name__ == "__main__":
    sys.exit(main())
