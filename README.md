<div align="center">

<img src="https://raw.githubusercontent.com/wh1laye/Kryonux/main/docs/logo.svg" alt="Kryonux logo" width="96" height="96">

# 🍳 kpkg recipes

**Package recipes for the Kryonux package manager `kpkg`.**

![kpkg](https://img.shields.io/badge/kpkg-0.0.1-5fb4ff?style=flat-square)
![license](https://img.shields.io/badge/license-GPLv3-blue?style=flat-square)

[🏠 Kryonux](https://github.com/wh1laye/Kryonux) · [📖 Recipe guide](RECIPES.md) · [🌐 Website](https://wh1laye.github.io/Kryonux/)

</div>

---

## ✨ Overview

A recipe is a plain text `.kpkg` file that tells `kpkg` where to download the sources of a program, how to verify them and how to build and install them. This repository is the official recipe tree of Kryonux. It is intentionally clean: every recipe follows the same layout and is checked by `tools/test-recipes.sh` and `kpkg lint`.

## 🗂️ Layout

```text
category/name/name-version/name-version.kpkg
```

Categories: `system`, `fs`, `network`, `toolchain`, `build`, `tools`, `libs`, `boot`, `init`, `admin`.

The tree holds **897 recipes**. The release is signed with `minisign`; the public key is `kpkg-recipes.pub`, and `kpkg` trusts it as `/etc/kpkg/recipes.pub`.

## ✅ Checksums and checks

Recipes written without a `SHA256` field are waiting for a checksum. Run the **fill-checksums** workflow from the Actions tab, or run `kpkg checksum path/to/recipe.kpkg` locally. `kpkg` downloads the sources and writes the hashes into the recipe. Every package of the Kryonux stage 3 and live ISO has a recipe here. Run the checks with:

```sh
KRYONUX_DIR=/path/to/Kryonux KPKG=/path/to/kpkg bash tools/test-recipes.sh
```

The test checks the layout, names, categories, style, `kpkg lint`, that every dependency has a recipe, and that every package in the stage 3 list has a recipe.

## 🚀 Using the tree

```sh
doas kpkg sync
doas kpkg install -a tools/fastfetch
```

Install a single recipe file without the tree:

```sh
kpkg lint name-1.0.kpkg
doas kpkg install ./name-1.0.kpkg
```

## 📦 Binary packages

`kpkg install rust` compiles from source, `kpkg install rust-bin` downloads the signed binary. The **binpkgs** workflow builds only new and changed recipes, uploads them to the `binpkgs` release, and commits only the signed `name-version.kpkbin.meta` next to each recipe. Files are never removed: when a release gets close to the limit of 1000 files, the next one, `binpkgs-2` and so on, is created.

Setup, once: run `minisign -G -W -E -p binhost.pub -s binhost.key`, put the whole `binhost.key` into the repository secret `BINPKG_KEY`, and commit `binhost.pub` to Kryonux as `kpkg/etc/kpkg/binhost.pub`.

A push that changes recipes starts **fill-checksums** and every push starts **recipes**, which also runs on pull requests. Start **binpkgs** and **release** from the Actions tab: after a push, run **release** so that `kpkg sync` receives the new tree, and **binpkgs** to build the changed packages.

## ✍️ Writing a recipe

Read [RECIPES.md](RECIPES.md). It describes every field and build function and walks through the two reference recipes, `libs/json-c` (library) and `tools/fastfetch` (application). Recipes for AI assistants are covered in [AGENTS.md](AGENTS.md).

## 🤝 Contributing

Please read [CONTRIBUTING.md](CONTRIBUTING.md). Report vulnerabilities privately as described in [SECURITY.md](SECURITY.md).

## 📜 License

Copyright © 2026 The Kryonux Project. Released under the [GNU General Public License v3.0](LICENSE). Each packaged program keeps its own license, named in the recipe. See [NOTICE](NOTICE) for brand rules.

---

<div align="center">

📝 See the [CHANGELOG](CHANGELOG.md) for history.

</div>

