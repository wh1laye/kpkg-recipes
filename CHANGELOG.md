# 📝 Changelog

All notable changes to the Kryonux recipe tree are recorded here.

## Unreleased

- Fixed the binary builds of kitty, poppler, libappindicator, qemu, webkitgtk and webkit2gtk, and moved the Qt 5 headers to /usr/include/qt5 so that Qt 6 no longer overwrites them
- Fixed the binary builds of poppler, gst-plugins-good, imagemagick, libappindicator, qt5ct, prismlauncher, qemu, gamescope, easyeffects and gpu-screen-recorder-ui, added ladspa-sdk, added Python metadata to meson and moved kitty to 0.46.2 because 0.51 needs the slang compiler
- Fixed the binary builds of webrtc-audio-processing-2, kitty, gtkmm-4.0, qt5-base (sqlite column metadata), libdbusmenu, prismlauncher, qemu and gamescope, added simde
- Fixed the binary builds of gsl, webrtc-audio-processing-2, zita-convolver (fftw now installs shared double and float libraries), kitty, pangomm-2.48, qt5-base, libdbusmenu, spice, tg-owt, timeshift, prismlauncher, gamescope and gvfs, added cmark

- Removed `tg-owt` from `vendor.list`, vendoring overwrote its two checksums with one and broke the release

- Fixed the binary builds of libdbusmenu, volume_key, java-openjdk, gstreamer for spice, timeshift, gnome-text-editor, kitty, powertop, pangomm-2.48, easyeffects, gamescope and ayugram-desktop, added mm-common, gsl, zita-convolver and webrtc-audio-processing-2, updated pixman to 0.46.4 and pinned tg-owt to the commit AyuGram expects
- `bin-build.sh` prints make and linker failures of a failed build

- Fixed the binary builds of powertop, scx-scheds, vapoursynth, usbmuxd, kitty, man-db, java-openjdk, volume_key, vte, libdbusmenu, spice, libspelling, gnome-keyring, ayugram-desktop, gamescope and easyeffects, added onetbb, python-pyparsing and tlottie, updated libdrm to 2.4.134
- `bin-publish.sh` never removes assets and continues in the releases `binpkgs-2`, `binpkgs-3` and so on, `bin-build.sh` prints the first errors of a failed build

- Fixed the workflow description, the `ROOT_INSTALL` field and typos in the documents
- Fixed the second round of failed builds: `setuptools` no longer breaks on the system Python, wheel recipes depend on `unzip`, `llvm` builds the BPF target and `gdbm` was added
- Replaced empty Ubuntu meta packages for `linux-firmware` and `edk2-ovmf` with the real sources
- Fixed build or install failures in xdg-utils, which, tree, go, lua51-lpeg, powertop, git, jack2, tpm2-tss, ryzenadj, libgit2, editorconfig-core, lua-luv, the Python packages, lxc, exiv2, volume_key, libcacard, glibmm-2.68, enchant, shaderc, libimobiledevice, libtheora, ghostscript, audit, vulkan-tools, auto-cpufreq, libglu, gtk3, xorg-server, java-openjdk, libjxl, ayugram-desktop, zenity, loupe, gnome-keyring, qt6-graphs and scx-scheds
- `go` is installed from the official Go binary release
- Added autoconf-archive, gcr3, libtatsu and the Python libraries needed by auto-cpufreq
- Vendoring now covers the libdovi workspace and keeps the own `vendor` directory of ski

- Removed `libinput` 1.25.0, its GitLab archive changed and failed the release checksum

- Removed `sddm` and added OpenRC services for the daemons
- Fixed many of the failed binary builds, enabled X11 in `gtk3` and `mesa` and updated `go` to 1.27.5
- Added `ayugram-desktop`, `ski`, `deno`, `opencode`, `clash-verge-rev`, `ananicy-cpp`, `gpu-screen-recorder`, `shellcheck`, `unrar`, `ttf-rubik`, `scx`, `rav1e`, `libdovi`, `virtiofsd`, `bpf` and their dependencies

- Added about 340 recipes for desktop programs, fonts, multimedia and base libraries, `claude-desktop` from the official Anthropic `.deb`, and `tools/vendor.list` for Rust and Go sources
- `fill-checksums` keeps going when one source cannot be downloaded

- Added `libgtop`, `nettle`, `libtasn1`, `gnutls`, `krb5`, `colord-gtk` and `librest`, updated `networkmanager` to 1.54.3 and built `gnome-control-center` without UDisks
- Fixed the `mutter`, `gnome-shell`, `plasma-workspace` and `plasma-desktop` builds without `rst2man` and X11 and vendored `libshew`, enabled introspection in `polkit` and `networkmanager`
- `gnome-session` is now an OpenRC launcher because upstream requires `systemd`, `gnome-shell` builds without the calendar server, and `mutter`, `gnome-control-center` and `plasma-workspace` got missing dependencies
- Disabled bash completion in `mutter` and IBus in `gnome-control-center`
- Added `gettext` to `nautilus` and `mutter` and `cups` to `gnome-control-center`
- Added `libs/cracklib` and `libs/libpwquality`, enabled introspection in `graphene`, `gtk4` and `libadwaita` for Blueprint and disabled the `mutter` profiler
- Added `tools/desktop-file-utils` and fixed the `pipewire`, `gnome-online-accounts` and `nautilus` dependencies
- Added `libs/gnome-online-accounts` and fixed the `pipewire` and `glycin` builds
- Updated `system/pipewire` to 1.6.0, added `libs/glycin` and `libs/libportal`, and fixed the `nautilus` and `gnome-control-center` dependencies
- Enabled the QR library in `gnome-desktop` for `gnome-control-center` and added `libwacom` to `mutter`
- Disabled the remaining X11 parts of `mutter`, `gnome-settings-daemon` and `plasma-workspace`; `gnome-control-center` now builds with `gettext`
- Built `mutter`, `plasma-nm` and `plasma-workspace` without X11 and vendored the `gnome-settings-daemon` and `gnome-control-center` subprojects
- Fixed the `mutter`, `plasma-nm`, `plasma-workspace` and `gnome-settings-daemon` builds
- Added `union`, `modemmanager`, `modemmanager-qt`, `geoclue` and `blueprint-compiler`; fixed dependencies of `plasma-workspace`, `plasma-nm` and `gnome-settings-daemon` and vendored the `mutter` and `nautilus` subprojects
- Updated `libs/libdrm` to 2.4.127 and fixed the `gjs` and `kwin` builds
- Fixed the `gjs`, `network-manager-applet`, `gnome-bluetooth`, `kwin`, `plasma-workspace` and `plasma-desktop` builds
- Added `mozjs`, `qtlocation`, `gsound` and `libwacom`, enabled GObject introspection in the GTK 3 stack and fixed the `gnome-desktop`, `kwin` and NetworkManager builds
- Fixed the `libadwaita`, `libnma`, `gnome-desktop` and `kscreenlocker` builds
- Fixed the `granite`, `gcr`, `gnome-desktop`, `libadwaita`, `kscreenlocker` and `zen-browser` builds
- Added `libseccomp`, `granite` and `ministream` and fixed the `gcr`, `libplasma` and `quickshell` builds
- Enabled the AMD and Nouveau parts of `libdrm` for Mesa

- Fixed the `mesa` configure quoting and the `libgee` build with GCC 14
- Fixed the `mesa`, `p11-kit`, `iso-codes`, `vala` and `brightnessctl` builds and added `llvm18` for Mesa
- Added Vulkan, SPIR-V, SDL3, p11-kit, LMDB, iso-codes, elfutils, ALSA UCM and Vala support libraries
- Added rofi, mako, swaync, slurp, grim, brightnessctl, playerctl, pamixer, quickshell, gamemode and wine
- Built Mesa with Intel, AMD and Nouveau drivers and Vulkan
- Fixed Python semaphores so Firefox and Zen can configure, and added missing dependencies to KDE and GNOME recipes

## Unreleased

- Fixed the `mutter`, `gnome-shell`, `plasma-workspace` and `plasma-desktop` builds without `rst2man` and X11 and vendored `libshew`
- `tools/bin-build.sh` refreshes the base `python` and `meson` first: the stale `_ctypes` of the stage3 crashed `firefox` and `zen-browser`
- Added `libXfixes`, `libXrender`, `libXcursor`, `libei`, `python-attrs` and `sassc`; fixed `sqlite` (FTS5), `graphene`, `gtk4`, `hyprtoolkit`, `hyprland`, `hyprpaper`, `xdg-desktop-portal-hyprland`, `kwallet` and the `ki18n` dependents
- Fixed `pango` with fontconfig 2.15, `gnome-autoar` with the base meson, `tinysparql` and `gdm`; added `libs/libstemmer` and `libs/dconf`
- Updated `libs/pango` to 1.58.0 and `libs/cairo` to 1.18.4 for `gtk4`; added `libtiff`, `libarchive`, `perl-xml-parser`, `intltool` and `glaze`
- Fixed `icu`, `gtk4`, `gnome-autoar`, `accountsservice`, `kwallet`, `pavucontrol`, `hyprtoolkit` and `hyprland`; `toolchain/python` now depends on `libs/libffi`
- Updated `toolchain/meson` to 1.8.5 and `libs/libgweather` to 4.4.2; added `libs/icu` 74.2 and `libs/lm-sensors` 3.6.0
- Fixed `tinysparql`, `accountsservice`, `network-manager-applet`, `hyprgraphics`, `libcanberra` (Wayland without X11) and `libksysguard`; `firefox` and `zen-browser` now print the Python crash trace
- Added `libs/libxslt` 1.1.39 and `libs/attr` 2.5.2 for `kdoctools` and `kfilemetadata`
- Fixed `libs/glib-gir`: disabled `libmount`; `libs/shared-mime-info`: the MIME database is now generated
- Added `libs/giflib` 5.2.2 and `libs/perl-uri` 5.31; updated `libs/pcre2` to 10.45
- Fixed `glibmm`, `sway`, `prison`, `kstatusnotifieritem`, `hyprgraphics`, `kdoctools`, `xdg-desktop-portal-wlr` and the missing Qt Quick dependencies
- Added `libs/duktape` 2.7.0 and `libs/pygobject` 3.50.0
- Fixed `docbook-xml`, `cargo-c`, `libgcrypt`, `glibmm`, `gdk-pixbuf`, `python-setuptools`, `qttools`, `wlroots`, `polkit`, `libgweather` and `xdg-desktop-portal` build errors
- Added `qttools`, `docbook-xml`, `docbook-xsl`, `libgpg-error`, `libgcrypt`, `libusb`, `libgusb`, `nghttp2`, `libpsl`, `libsoup`, `qrencode` and `cargo-c`
- Fixed the KDE recipes: added missing dependencies, disabled X11 and Python bindings, disabled unavailable optional backends
- Fixed `gdk-pixbuf`, `gobject-introspection`, `geocode-glib`, `libsecret`, `glibmm`, `hyprwire`, `wlroots`, `elogind`, `colord` and `upower` build errors
- Fixed the Python modules: install into the directory of the running interpreter
- Changed `librsvg` to a vendored source archive built by `tools/vendor-sources.sh`
- Fixed `libs/glib` and `libs/glib-gir` 2.90.3: added the missing `gvdb` sources
- Fixed `libs/libxkbcommon` 1.13.3: restored the dependencies and disabled X11
- Fixed `toolchain/ruby`: removed `--enable-wide-getaddrinfo`
- Fixed `libs/hyprwire` with GCC 14 headers: replaced `append_range`
- Fixed `libs/hyprtoolkit`: added the missing dependencies
- Added `libs/iniparser` 4.2.6

## [Unreleased]

### Checksums and automation
- `shared-mime-info` 2.4 is downloaded from the `vendor` release, because GitLab serves two different archives for one URL; `fill-checksums` publishes it
- `recipes` runs on every push, `fill-checksums` runs on pushes that change recipes

### 🔧 Build log fixes
- `binpkgs` points the seed glibc of stage 3 to `/usr/lib`, so `clang`, `rustc` and `cargo` no longer abort with `stack smashing detected`
- New `libs/python-setuptools` and `libs/glib-gir`; `glib` builds without introspection to break the cycle with `gobject-introspection`
- Added missing dependencies and options to `wayland`, `wayland-protocols`, `libdisplay-info`, `gsettings-desktop-schemas`, `libxkbcommon`, `accountsservice`, `sdbus-cpp`, `polkit-qt`, `qtkeychain`, `qcoro`, `linux-pam` and `ruby`

### 🖥️ Desktops
- Recipes for Hyprland, GNOME 51, KDE Plasma 6.8 with Qt 6.12, Zen Browser and their libraries; not yet built on a real system

### 🔧 Build fixes
- `cups` no longer ships `/var/run`, `ruby` drops `--enable-wide-getaddrinfo`, `networkmanager` and `pango` drop unknown meson options
- `mpv` builds with FFmpeg 8, `xwayland` builds without GLX, `adwaita-icon-theme` depends on `gtk3`
- New `toolchain/gettext` provides `msgfmt` for `shared-mime-info`, `gdk-pixbuf` and `gtk3`

### ⚙️ Workflows
- `binpkgs`, `release` and `recipes` no longer run on push; start them from the Actions tab

### 📦 Binary packages
- The `binpkgs` workflow builds new and changed recipes, signs them with `BINPKG_KEY`, keeps the packages in the `binpkgs` release and the signed metadata next to the recipes; `kpkg` installs them as `name-bin`

### 🧹 Removed
- The recipe factory, the Gentoo porter and the `recipes-build` workflow

### 🔧 Fixed
- `rust` builds its bundled LLVM, because the system `llvm-config` crashes during the build
- Build fixes for `glibc`, `binutils`, `gcc`, `cups`, `eglexternalplatform`, `fuse3`, `libplacebo`, `lsof`, `ruby`, `dbus`, `mesa`, `adwaita-icon-theme` and `glib` (new `libs/python-packaging`)
- `binpkgs` builds held packages such as `fastfetch` and keeps the `limine` package when only the bootloader update is refused
- `binpkgs` rejects a `binhost.pub` or `BINPKG_KEY` that is not a minisign key with a clear message, before the build for the public key
- The `binpkgs` key setup uses `-E`, because minisign 2.0 creates SLH-DSA keys by default, which older minisign cannot use
- `check-sources` compares every source with its own checksum, so recipes with several sources no longer fail the release

### 📦 Added
- `tools/mpv` and `tools/waybar` with `ffmpeg`, `libplacebo`, `libass`, codecs and C++ libraries

### 🤖 CI
- `fill-checksums` publishes vendored sources and starts the release workflow after its commit

### 🖥️ Desktop profile
- Added `tools/firefox` and `tools/pavucontrol` with their missing dependencies, so every package of the installer desktop list has a recipe; the new recipes get `SHA256` from `fill-checksums`

### 🎨 Logo
- Added `tools/neofetch`: it always starts with the blue Kryonux logo, user options still override it
- `tools/fastfetch` ships the new Kryonux logo, so an upgrade keeps it
- `tools/fastfetch` now depends on `toolchain/cmake`, which its build needs
- Removed the committed Python cache of `tools/factory`

### 🍳 Languages
- Added `toolchain/ruby`, `php`, `nodejs`, `erlang`, `elixir`, `libs/libyaml` and `sqlite`
- `libs/shared-mime-info` uses the `.tar.bz2` archive and its `SHA256`
- The `gentoo-port` workflow no longer commits Python cache files

### ✨ Added
- `tools/factory/gentoo.py` ports simple Gentoo packages (EAPI 8, no custom phases) into recipes and checks the archive against the `Manifest`; the `gentoo-port` workflow runs it and opens a Pull Request

### 🐛 Fixed
- `libs/libinput` 1.25.0: use the `SHA256` of the `.tar.gz` archive
- `system/kmod` 33 and `fs/e2fsprogs` 1.47.0 download from `cdn.kernel.org`, because `mirrors.edge.kernel.org` timed out
- `libs/libinput` 1.25.0: corrected `SHA256` to match the upstream archive

### 🤖 CI
#### Fixed
- `tools/test-recipes.sh` no longer fails a Pull Request for a missing `SHA256`, which `fill-checksums` writes later; `REQUIRE_SHA256=1` keeps it an error and `release.yml` sets it

#### Added
- `recipe-factory.yml` runs weekly and on demand: it reports outdated packages and unreachable archives, updates recipes, generates new recipes from templates, runs `kpkg lint`, the tree check and `tools/test-recipes.sh`, then opens a Pull Request
- `tools/factory/factory.py` provides `check`, `update`, `new` and `validate`; `update` and `new` support `--dry-run`, and templates for autotools, cmake, meson, cargo, go and python live in `tools/factory/templates`
- `tools/factory/test-factory.sh` tests the factory offline and runs in `recipes.yml`
- `recipes.yml` runs `tools/factory/test-factory.sh`
- `recipes.yml` runs on every push and Pull Request, runs `kpkg lint` on every recipe and `kpkg check .` for the dependency tree before `tools/test-recipes.sh`
- `recipes-build.yml` test-builds the recipes changed in a Pull Request with `kpkg install` inside an isolated container without access to the host
- `tools/changed-recipes.sh` lists the recipes changed against a base revision

### 🍳 Recipes
#### Added
- `tools/e16-themes` 1.0.3
- `tools/xtermcontrol` 3.10
- `network/bwping` 2.6
- `tools/eglexternalplatform` 1.2.1
- `tools/cpuid2cpuflags` 18
- `tools/bvi` 1.5.0
- `tools/e16-docs` 0.16.8.0.2
- `tools/pgpdump` 0.38
- `tools/crackpkcs12` 0.2.11
- `network/redir` 3.3
- `tools/t1utils` 1.42
- `tools/rl` 0.2.7
- `tools/mmv` 2.10
#### Fixed
- `boot/limine` builds `limine-bios-cd.bin` (`--enable-bios-cd`), which the live ISO needs
- `libs/gtk3` and `libs/xorgproto` use the correct source URLs

#### Added
- X11 and Xwayland: `libs/xorgproto`, `xtrans`, `libXau`, `libXdmcp`, `xcb-proto`, `libxcb`, `libX11`, `libxkbfile`, `libfontenc`, `libXfont2`, `libxshmfence`, `libxcvt`, `libepoxy`, `xcb-util-wm`, `tools/xkbcomp` and `xwayland`; `wlroots` now builds with Xwayland support
- GTK 3 stack and portals: `libs/libxml2`, `shared-mime-info`, `hicolor-icon-theme`, `adwaita-icon-theme`, `gdk-pixbuf`, `at-spi2-core`, `gtk3`, `json-glib`, `fuse3`, `inih`, `tools/bubblewrap`, `xdg-desktop-portal`, `xdg-desktop-portal-wlr`, `network-manager-applet` and `system/elogind` with its OpenRC script
- the Wayland desktop stack: `libs/libdrm`, `wayland`, `wayland-protocols`, `xkeyboard-config`, `libxkbcommon`, `libevdev`, `mtdev`, `libinput`, `pixman`, `libpng`, `freetype`, `harfbuzz`, `fontconfig`, `fribidi`, `cairo`, `pango`, `hwdata`, `python-markupsafe`, `python-mako`, `mesa` (software rendering), `wlroots`, `tllist`, `fcft`, `lua`, `alsa-lib`, `libndp`, `libnl`, `tools/sway`, `swaybg`, `swayidle`, `swaylock`, `wl-clipboard`, `foot`, `alsa-utils`, `system/font-dejavu`, `font-noto`, `pipewire`, `wireplumber`, `network/networkmanager`, `wpa_supplicant`, `bluez` and `admin/cups`, with OpenRC scripts for NetworkManager, BlueZ and CUPS; the `SHA256` fields are written by `tools/fill-sha256.sh`
- `libs/expat` 2.6.2, `system/dbus` 1.14.10 and `system/seatd` 0.9.1 with OpenRC init scripts, the session layer of the desktop profile; `tools/fill-sha256.sh` writes the missing `SHA256` fields
- `admin/syslog-ng` 4.8.0
- `libs/glib` 2.80.0, `libs/pcre2` 10.42 and `libs/libffi` 3.4.6, the dependencies for syslog-ng; the checksums come from the Buildroot, FreeBSD ports and Flathub records
#### Fixed
- `network/iputils` drops the `doc` subdirectory from `meson.build` in `prepare`, so Meson never looks for `xsltproc`
- `network/iputils` skips the HTML manual pages (`-DBUILD_HTML_MANS=false`) so Meson no longer needs `xsltproc`
- `system/lvm2` installs with `-j1` (parallel install raced on `dmsetup.o`)
- `system/shadow` installs as root and merges `/bin`, `/sbin`, `/lib` into `/usr` so the merged-usr root is not overwritten
- `admin/doas` installs as root so its owner change succeeds
- `init/openrc` drops the `termcap` option that Meson 0.54 no longer knows
- `tools/nano` downloads from `ftpmirror.gnu.org` (the upstream host timed out)
- `libs/json-c` installs into `/usr/lib` so `pkg-config` finds it, and `fs/cryptsetup` searches the standard pkg-config directories
- `network/iputils` depends on `libs/libcap` and the Meson toolchain
- `system/readline` links its shared libraries against `ncursesw`, and `network/nftables` depends on `system/ncurses`, so the readline link check passes
- `tools/check-sources.sh` bounds every download (2 retries, 15 s connect and 10 min total per mirror), runs 8 jobs and only fails on an HTTP error or a SHA256 mismatch; a host that stays unreachable is reported as `WARN` and skipped, so a network outage on the runner no longer stalls or fails the release
- `tools/check-sources.sh` retries on any connection error and falls back to official mirrors (`cdn.kernel.org`, `ftp.gnu.org`) when the primary host times out; the SHA256 of the downloaded file must still match the recipe
- `system/util-linux` installs as root so the `wall` and `mount` ownership hooks no longer fail as the build user
- `system/ncurses` installs `libncurses.so` linker scripts for the wide-character build so `system/bash` links with `-lncurses`

## [v0.0.1] - 2026-11-25

### 🍳 Recipes
#### Fixed
- `system/util-linux` pins `--bindir=/usr/bin`, `--sbindir=/usr/sbin` and `--libdir=/usr/lib`: its configure defaults to `/bin`, `/sbin` and `/lib`, so the staged image held real `bin`, `sbin` and `lib` directories that cannot be copied over the usr-merged symlinks of the root filesystem and the install stopped after `make install`
- `system/util-linux` configures with `--disable-liblastlog2`, `--disable-lastlog2` and `--disable-pam-lastlog2`, because stage 3 has no `sqlite3` and `configure` stopped with `liblastlog2 selected, but required sqlite3 library not available`; it also pins `--without-udev` (no cycle with `eudev`), `--without-selinux`, `--without-audit`, `--without-libmagic`, `--without-cap-ng`, `--without-smack`, `--without-readline`, `--disable-asciidoc`, `--disable-poman`, `--disable-nls` and `--disable-makeinstall-chown` / `--disable-makeinstall-setuid`, so the staged image has no root owners or setuid bits
- `system/shadow` builds with `--without-libpam`, `--without-selinux`, `--without-audit`, `--without-acl`, `--without-attr`, `--without-tcb`, `--without-nscd`, `--without-sssd`, `--disable-man` and `--disable-nls`
- `system/coreutils` passes `BUILD_FLAGS` to `configure` and pins `--without-openssl`, `--without-libgmp`, `--disable-libcap` and `--disable-nls`, so it never links libraries that are missing from `RDEPEND`
- `system/eudev` depends on `toolchain/pkgconf` for `libkmod` and builds with `--disable-selinux`, `--disable-introspection` and `--disable-gtk-doc`
- `system/file` builds with only `zlib` (`--disable-bzlib`, `--disable-xzlib`, `--disable-zstdlib`, `--disable-lzlib`, `--disable-libseccomp`)
- `system/kmod` builds with `--without-zstd`, `--disable-manpages` and `--disable-gtk-doc`
- `system/lvm2` builds `device-mapper` without `readline`, `nls`, `dbus`, `systemd` journal and udev background jobs
- `system/psmisc` builds with `--disable-selinux`, `--disable-apparmor` and `--disable-nls`
- `system/bash` builds with `--disable-nls`
- `fs/btrfs-progs` builds with `--disable-convert`, `--disable-libudev`, `--disable-zstd` and `--disable-lzo`
- `libs/json-c` depends on `toolchain/cmake` and builds with `-DDISABLE_WERROR=ON`
- `toolchain/meson` installs without `setuptools`, which `toolchain/python` does not ship (`--without-ensurepip`): it copies `mesonbuild` into `site-packages` and writes `/usr/bin/meson`

### 🍳 Recipes
#### Changed
- `libs/popt/popt-1.19` downloads from `ftp.osuosl.org`, because the SSL certificate of `ftp.rpm.org` is broken
- `release` runs `tools/check-sources.sh` before signing and publishing: every source URL must be reachable and match the SHA256 of its recipe, otherwise the release fails
- `release`, `recipes` and `fill-checksums` clone Kryonux into `$RUNNER_TEMP/kryonux` and pass it as `KRYONUX_DIR`, so `kpkg check` no longer reports `unknown category kryonux`; `tools/test-recipes.sh` checks a copy of the tree without `KRYONUX_DIR` when that directory is inside the tree
- `toolchain/python/python-3.12.7` builds without `ensurepip` and installs with a single job (`make -j1`), and links `python` to `python3`
- `tools/test-recipes.sh` fails on a missing or empty SHA256 and on tree check errors instead of counting recipes as waiting; `fill-checksums` fails when a source cannot be downloaded and commits nothing then; `release` signs and publishes the tree only after the `check` job has run `tools/test-recipes.sh` successfully
- The README shows only the number of recipes instead of listing them, and `test-recipes.sh` checks that the number is correct
- `release.yml` uses a pinned `actions/checkout`, checks the signing key, signs with or without a password and verifies the signature against `kpkg-recipes.pub` before publishing

#### Added
- `kpkg-recipes.pub`: the public key of the recipe tree, separate from the Kryonux release key
- `tools/fastfetch` installs the Kryonux K logo configuration from `files/config.jsonc`
- Recipes for `libs/libcap`, `system/kbd`, `tools/htop`, `tools/rsync`, `tools/pciutils` and `tools/lsof`; their `SHA256` is filled by the fill-checksums workflow
- `release.yml` publishes the signed `kpkg-recipes.tar.gz` that `kpkg sync` downloads
- `test-recipes.sh` runs `kpkg check` on the whole tree

#### Fixed
- `system/zlib-1.3.1` is fetched from the official GitHub release instead of `zlib.net/fossils`, which ended in a SHA256 mismatch
- `libs/popt` downloaded over plain `http://`

### 🍳 Recipes
#### Fixed
- `test-recipes.sh` scanned the `kryonux/` checkout used by the workflow for old CloudPkg and CloudOS names and failed on its `AGENTS.md` and `test-iso.sh`; it now skips that directory
- The `recipes` workflow failed with `kpkg is not available`: `test-kpkg.sh` runs `make clean` and removed the built `kpkg`, so the workflow now builds `kpkg` after the kpkg tests
- The fill-checksums run timed out on `ftp.gnu.org`. GNU sources now use `ftpmirror.gnu.org`, and `kpkg` retries GNU downloads from other mirrors. The workflow now commits the checksums it did write even when some downloads fail
- The recipes workflow ran the kpkg tests without root, so one test failed; it now uses `sudo`

#### Changed
- The repository was reset. All 393 old recipes in the legacy `.cpr` format were removed together with their `Manifest` files and Gentoo style categories
- Recipes now live in `category/name/name-version/name-version.kpkg`
- Checksums are a `SHA256` field inside the recipe instead of separate `Manifest` files

#### Added
- Recipes for what the live ISO needs: `zstd`, `squashfs-tools`, `libburn`, `libisofs`, `libisoburn` (xorriso), `popt`, `lvm2` (device mapper), `cryptsetup`, `cpio` and `psmisc`
- `test-recipes.sh` now fails on leftovers of the old repository: `.gitmodules`, any `cloudpkg` or `cloudos` name, and workflows other than `recipes.yml` and `fill-checksums.yml`
- 42 recipes for the base system, the build toolchain and common tools: `make`, `patch`, `m4`, `autoconf`, `automake`, `libtool`, `bison`, `flex`, `pkgconf`, `gmp`, `mpfr`, `mpc`, `zlib`, `bzip2`, `xz-utils`, `gzip`, `tar`, `grep`, `sed`, `gawk`, `diffutils`, `findutils`, `coreutils`, `ncurses`, `readline`, `bash`, `less`, `file`, `kmod`, `libxcrypt`, `openssl`, `procps`, `util-linux`, `shadow`, `e2fsprogs`, `dosfstools`, `curl`, `openssh`, `dhcpcd`, `iproute2`, `iputils` and `nano`. They have no `SHA256` yet: the **fill-checksums** workflow or `kpkg checksum` writes it from the real archives
- Recipes for the toolchain and boot chain: `binutils`, `gcc`, `glibc`, `linux-headers`, `perl`, `python`, `ninja`, `meson`, `cmake`, `gperf`, `nasm`, `mtools`, `openrc`, `limine`, `eudev`, `libmnl`, `libnftnl`, `nftables`, `btrfs-progs`, `libsodium`, `minisign` and `doas`. Every package of the Kryonux stage 3 list now has a recipe. Versions and URLs are written from known releases and are confirmed when the **fill-checksums** workflow downloads them. `limine` builds the UEFI loader and may need a clang based toolchain
- `tools/test-recipes.sh` checks layout, names, categories, style, dependencies (each must have a recipe) and the stage 3 list, and runs `kpkg lint`; the `recipes` workflow runs it together with the kpkg tests
- Reference recipes `libs/json-c` and `tools/fastfetch`
- `RECIPES.md` with the full recipe format and `AGENTS.md` and `CLAUDE.md` so AI assistants can write correct recipes
- `NOTICE`, `CONTRIBUTING.md`, `SECURITY.md`, issue templates and a pull request template
