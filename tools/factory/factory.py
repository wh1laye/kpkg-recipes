#!/usr/bin/env python3
import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
CATS = "system fs network toolchain build tools libs boot init admin".split()
REQUIRED = "PACKAGE VERSION DESCRIPTION LICENSE SRC_URI SHA256".split()
KNOWN = set(REQUIRED) | {"HOMEPAGE", "DEPEND", "RDEPEND", "SLOT", "BUILD_FLAGS", "ROOT_INSTALL"}
UA = {"User-Agent": "kpkg-recipe-factory/1.0"}


def recipes(root):
    return sorted(Path(root).glob("*/*/*/*.kpkg"))


def header(text):
    fields = {}
    for m in re.finditer(r'^([A-Z0-9_]+)=(?:"([^"]*)"|(\S*))', text, re.M):
        fields[m.group(1)] = m.group(2) if m.group(2) is not None else m.group(3)
    return fields


def key_of(path):
    p = Path(path).parts
    return p[-4] + "/" + p[-3]


def tree_keys(root):
    return {key_of(p) for p in recipes(root)}


def vkey(v):
    return tuple(int(x) for x in re.findall(r"\d+", v))


def sources(h):
    toks = h.get("SRC_URI", "").split()
    urls = []
    i = 0
    while i < len(toks):
        if re.match(r"(https?|ftp)://", toks[i]):
            name = toks[i + 2] if i + 2 < len(toks) and toks[i + 1] == "->" else toks[i].rsplit("/", 1)[-1]
            urls.append((toks[i], name))
        i += 1
    return urls


def http(url, method="GET", tries=3, timeout=20):
    last = None
    for n in range(tries):
        try:
            req = urllib.request.Request(url, method=method, headers=UA)
            return urllib.request.urlopen(req, timeout=timeout)
        except urllib.error.HTTPError as e:
            if e.code in (404, 410):
                raise
            last = e
        except Exception as e:
            last = e
        time.sleep(1 + n)
    raise last


def url_ok(url):
    if os.environ.get("FACTORY_FAKE_SHA"):
        return True
    try:
        http(url, "HEAD").close()
        return True
    except Exception:
        try:
            http(url).close()
            return True
        except Exception:
            return False


def sha256_of(url):
    if os.environ.get("FACTORY_FAKE_SHA"):
        return hashlib.sha256(url.encode()).hexdigest()
    h = hashlib.sha256()
    with http(url) as r:
        while True:
            chunk = r.read(1 << 20)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def latest_github(owner, repo):
    try:
        with http("https://api.github.com/repos/%s/%s/releases/latest" % (owner, repo)) as r:
            tag = json.load(r).get("tag_name", "")
    except Exception:
        with http("https://api.github.com/repos/%s/%s/tags" % (owner, repo)) as r:
            tags = json.load(r)
        tag = tags[0]["name"] if tags else ""
    m = re.search(r"\d[\w.\-]*", tag)
    return m.group(0) if m else None


def latest_listing(url, version):
    base = url.rsplit("/", 1)[-1]
    if version not in base:
        return None
    pat = re.escape(base).replace(re.escape(version), r"(?P<v>\d+(?:\.\d+)*)")
    with http(url.rsplit("/", 1)[0] + "/") as r:
        page = r.read().decode("utf-8", "replace")
    found = {m.group("v") for m in re.finditer(pat, page)}
    return max(found, key=vkey) if found else None


def latest_version(key, h, fixture):
    if fixture is not None:
        return fixture.get(key)
    srcs = sources(h)
    if not srcs:
        return None
    url = srcs[0][0]
    m = re.match(r"https://github\.com/([^/]+)/([^/]+)/", url)
    if m:
        return latest_github(m.group(1), m.group(2))
    return latest_listing(url, h.get("VERSION", ""))


def load_fixture(path):
    if not path:
        return None
    with open(path) as f:
        return json.load(f)


def select(root, only):
    out = []
    for p in recipes(root):
        if only and key_of(p) not in only and p.stem not in only:
            continue
        out.append(p)
    return out


def cmd_check(a):
    root = Path(a.root)
    fixture = load_fixture(a.fixture)
    rows = []
    bad = 0
    outdated = 0
    for p in select(root, a.only):
        key = key_of(p)
        h = header(p.read_text())
        cur = h.get("VERSION", "")
        status = "ok"
        latest = cur
        note = ""
        try:
            lv = latest_version(key, h, fixture)
        except Exception as e:
            lv = None
            status = "warn"
            note = "upstream unreachable: %s" % type(e).__name__
        if lv is None and status != "warn":
            status = "manual"
            note = "no automatic version source"
        elif lv is not None:
            latest = lv
            if vkey(lv) > vkey(cur):
                status = "outdated"
                outdated += 1
        if a.urls and fixture is None:
            for url, _ in sources(h):
                if not url_ok(url):
                    status = "broken"
                    note = "archive not reachable: " + url
                    bad += 1
                    break
        rows.append((key, cur, latest, status, note))
    lines = ["| Package | Current | Latest | Status | Note |", "| :--- | :--- | :--- | :--- | :--- |"]
    for r in rows:
        lines.append("| `%s` | %s | %s | %s | %s |" % r)
    lines.append("")
    lines.append("%d checked, %d outdated, %d broken" % (len(rows), outdated, bad))
    report = "\n".join(lines) + "\n"
    if a.report:
        Path(a.report).write_text(report)
    for r in rows:
        if r[3] != "ok":
            print("%-9s %s %s -> %s %s" % (r[3].upper(), r[0], r[1], r[2], r[4]))
    print("%d checked, %d outdated, %d broken" % (len(rows), outdated, bad))
    if bad or (a.fail_on_outdated and outdated):
        return 1
    return 0


def changelog(root, kind, entries):
    path = Path(root) / "CHANGELOG.md"
    if not path.exists() or not entries:
        return
    text = path.read_text()
    marker = "### 🍳 Recipes\n"
    i = text.find(marker)
    if i < 0:
        return
    i += len(marker)
    heading = "#### %s\n" % kind
    block = "".join("- %s\n" % e for e in entries)
    if text[i:].startswith(heading):
        i += len(heading)
        text = text[:i] + block + text[i:]
    else:
        text = text[:i] + heading + block + text[i:]
    path.write_text(text)


def readme_count(root):
    path = Path(root) / "README.md"
    if not path.exists():
        return
    text = path.read_text()
    new = re.sub(r"holds \*\*\d+ recipes", "holds **%d recipes" % len(recipes(root)), text, count=1)
    if new != text:
        path.write_text(new)


def run_lint(kpkg, path):
    if not kpkg:
        return True, ""
    r = subprocess.run([kpkg, "lint", str(path)], capture_output=True, text=True)
    return r.returncode == 0, (r.stdout + r.stderr).strip()


def find_kpkg(a):
    cand = a.kpkg or os.environ.get("KPKG") or shutil.which("kpkg")
    if cand and (shutil.which(cand) or os.access(cand, os.X_OK)):
        return cand
    return None


def rewrite(text, old, new, hashes):
    m = re.search(r'^SRC_URI="[^"]*"', text, re.M)
    uri = m.group(0).replace(old, new)
    text = text[: m.start()] + uri + text[m.end():]
    text = re.sub(r"^VERSION=(\"?)[^\"\n]*\"?$", lambda x: "VERSION=%s%s%s" % (x.group(1), new, x.group(1)), text, count=1, flags=re.M)
    f = re.search(r"^[a-z_]+\(\) \{", text, re.M)
    if f:
        text = text[: f.start()] + text[f.start():].replace(old, new)
    sha = 'SHA256="%s"' % " ".join(hashes)
    if re.search(r"^SHA256=", text, re.M):
        text = re.sub(r"^SHA256=.*$", sha, text, count=1, flags=re.M)
    else:
        m = re.search(r'^SRC_URI="[^"]*"\n', text, re.M)
        text = text[: m.end()] + sha + "\n" + text[m.end():]
    return text


def cmd_update(a):
    root = Path(a.root)
    fixture = load_fixture(a.fixture)
    kpkg = find_kpkg(a)
    done = []
    failed = 0
    for p in select(root, a.only):
        key = key_of(p)
        text = p.read_text()
        h = header(text)
        cur = h.get("VERSION", "")
        try:
            lv = latest_version(key, h, fixture)
        except Exception as e:
            print("WARN  %s: upstream unreachable (%s)" % (key, type(e).__name__))
            continue
        if not lv or vkey(lv) <= vkey(cur):
            continue
        if cur not in h.get("SRC_URI", ""):
            print("MANUAL  %s: %s -> %s, the version is not part of SRC_URI" % (key, cur, lv))
            continue
        name = h["PACKAGE"]
        newdir = p.parent.parent / ("%s-%s" % (name, lv))
        if newdir.exists():
            continue
        urls = [(u.replace(cur, lv), n.replace(cur, lv)) for u, n in sources(h)]
        if a.dry_run:
            print("DRY   %s: %s -> %s (%s)" % (key, cur, lv, ", ".join(u for u, _ in urls)))
            continue
        if not all(url_ok(u) for u, _ in urls):
            print("FAIL  %s: new archive is not reachable" % key)
            failed += 1
            continue
        try:
            hashes = [sha256_of(u) for u, _ in urls]
        except Exception as e:
            print("FAIL  %s: download failed (%s)" % (key, type(e).__name__))
            failed += 1
            continue
        shutil.copytree(p.parent, newdir)
        (newdir / p.name).unlink()
        target = newdir / ("%s-%s.kpkg" % (name, lv))
        target.write_text(rewrite(text, cur, lv, hashes))
        ok, msg = run_lint(kpkg, target)
        errs = validate_file(target, root, tree_keys(root))
        if not ok or errs:
            print("FAIL  %s: lint failed %s" % (key, msg or "; ".join(errs)))
            shutil.rmtree(newdir)
            failed += 1
            continue
        shutil.rmtree(p.parent)
        print("OK    %s: %s -> %s" % (key, cur, lv))
        done.append("`%s` updated from %s to %s" % (key, cur, lv))
    if done:
        changelog(root, "Changed", done)
    print("%d updated, %d failed" % (len(done), failed))
    return 1 if failed else 0


def read_deps(kind):
    for line in (HERE / "templates" / "deps.list").read_text().splitlines():
        t, d, r = line.split("|")
        if t == kind:
            return d.split(), r.split()
    return [], []


def cmd_new(a):
    root = Path(a.root)
    keys = tree_keys(root)
    if a.category not in CATS:
        print("FAIL  unknown category %s" % a.category)
        return 1
    if not re.fullmatch(r"[a-z0-9][a-z0-9+.\-]*", a.name):
        print("FAIL  invalid package name %s" % a.name)
        return 1
    dd, rd = read_deps(a.type)
    deps = a.depend.split() if a.depend is not None else dd
    rdeps = a.rdepend.split() if a.rdepend is not None else rd
    for x in list(deps) + list(rdeps):
        if x not in keys:
            print("WARN  %s has no recipe in this tree, dropped from the dependencies" % x)
    deps = [x for x in deps if x in keys]
    rdeps = [x for x in rdeps if x in keys]
    uri = a.uri.replace("@VERSION@", a.version)
    if not uri.startswith("https://"):
        print("FAIL  SRC_URI must use https")
        return 1
    fname = uri.rsplit("/", 1)[-1]
    sha = a.sha256
    if not sha and not a.dry_run:
        try:
            sha = sha256_of(uri)
        except Exception as e:
            print("WARN  source not downloadable (%s), SHA256 left out for fill-checksums" % type(e).__name__)
    lines = [
        "PACKAGE=%s" % a.name,
        "VERSION=%s" % a.version,
        'DESCRIPTION="%s"' % a.description,
        'LICENSE="%s"' % a.license,
        'SRC_URI="%s"' % uri,
    ]
    if sha:
        lines.append('SHA256="%s"' % sha)
    if a.homepage:
        lines.append('HOMEPAGE="%s"' % a.homepage)
    if deps:
        lines.append('DEPEND="%s"' % " ".join(deps))
    if rdeps:
        lines.append('RDEPEND="%s"' % " ".join(rdeps))
    body = (HERE / "templates" / (a.type + ".tpl")).read_text().replace("{{NAME}}", a.name)
    text = "\n".join(lines) + "\n" + body
    path = root / a.category / a.name / ("%s-%s" % (a.name, a.version)) / ("%s-%s.kpkg" % (a.name, a.version))
    if a.dry_run:
        print("DRY   would write %s" % path.relative_to(root))
        print(text, end="")
        return 0
    if a.category + "/" + a.name in keys:
        print("FAIL  %s/%s already exists, use the update command" % (a.category, a.name))
        return 1
    path.parent.mkdir(parents=True)
    path.write_text(text)
    errs = validate_file(path, root, keys | {a.category + "/" + a.name}, need_sha=bool(sha))
    ok, msg = run_lint(find_kpkg(a), path)
    if errs or not ok:
        print("FAIL  %s: %s" % (path.relative_to(root), "; ".join(errs) or msg))
        shutil.rmtree(path.parent.parent)
        return 1
    changelog(root, "Added", ["`%s/%s` %s" % (a.category, a.name, a.version)])
    readme_count(root)
    print("OK    %s" % path.relative_to(root))
    return 0


def validate_file(path, root, keys, need_sha=True):
    path = Path(path)
    text = path.read_text()
    h = header(text)
    errs = []
    parts = path.resolve().relative_to(Path(root).resolve()).parts
    if len(parts) != 4:
        return ["expected category/name/name-version/name-version.kpkg"]
    cat, name, d, fn = parts
    if cat not in CATS:
        errs.append("unknown category %s" % cat)
    for r in REQUIRED:
        if r == "SHA256" and not need_sha:
            continue
        if not h.get(r):
            errs.append("missing " + r)
    for k in h:
        if k not in KNOWN:
            errs.append("unknown field " + k)
    if h.get("PACKAGE") != name or d != "%s-%s" % (name, h.get("VERSION")) or fn != d + ".kpkg":
        errs.append("naming does not match PACKAGE and VERSION")
    urls = sources(h)
    if any(not u.startswith("https://") for u, _ in urls):
        errs.append("SRC_URI must use https")
    if need_sha:
        sh = h.get("SHA256", "").split()
        if len(sh) != len(urls) or any(not re.fullmatch(r"[0-9a-f]{64}", s) for s in sh):
            errs.append("SHA256 format or count does not match SRC_URI")
    for fld in ("DEPEND", "RDEPEND"):
        for x in h.get(fld, "").split():
            if x not in keys:
                errs.append("%s %s has no recipe" % (fld, x))
    if re.search(r"^\s*#", text, re.M) or "\t" in text:
        errs.append("comments or tabs")
    if re.search(r"^(src_|pkg_|KEYWORDS|CATEGORY|EAPI|inherit)", text, re.M):
        errs.append("gentoo style")
    for m in re.finditer(r"^install\(\) \{(.*?)^\}", text, re.M | re.S):
        if "DESTDIR" not in m.group(1):
            errs.append("install does not use DESTDIR")
    return errs


def cmd_validate(a):
    root = Path(a.root)
    keys = tree_keys(root)
    files = [Path(f) for f in a.files] or recipes(root)
    bad = 0
    for f in files:
        for e in validate_file(f, root, keys):
            print("FAIL  %s: %s" % (f, e))
            bad += 1
    print("%d checked, %d errors" % (len(files), bad))
    return 1 if bad else 0


def main():
    ap = argparse.ArgumentParser(prog="factory")
    ap.add_argument("--root", default=str(REPO))
    ap.add_argument("--kpkg")
    sub = ap.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("check")
    c.add_argument("only", nargs="*")
    c.add_argument("--urls", action="store_true")
    c.add_argument("--report")
    c.add_argument("--fixture")
    c.add_argument("--fail-on-outdated", action="store_true")
    c.set_defaults(fn=cmd_check)
    u = sub.add_parser("update")
    u.add_argument("only", nargs="*")
    u.add_argument("--dry-run", action="store_true")
    u.add_argument("--fixture")
    u.set_defaults(fn=cmd_update)
    n = sub.add_parser("new")
    n.add_argument("--type", required=True, choices="autotools cmake meson cargo go python".split())
    n.add_argument("--category", required=True)
    n.add_argument("--name", required=True)
    n.add_argument("--version", required=True)
    n.add_argument("--uri", required=True)
    n.add_argument("--description", default="TODO")
    n.add_argument("--license", default="TODO")
    n.add_argument("--homepage")
    n.add_argument("--depend")
    n.add_argument("--rdepend")
    n.add_argument("--sha256")
    n.add_argument("--dry-run", action="store_true")
    n.set_defaults(fn=cmd_new)
    v = sub.add_parser("validate")
    v.add_argument("files", nargs="*")
    v.set_defaults(fn=cmd_validate)
    a = ap.parse_args()
    sys.exit(a.fn(a))


if __name__ == "__main__":
    main()
