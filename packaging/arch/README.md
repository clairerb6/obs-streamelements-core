# OBS Studio with SE.Live on Arch Linux

`obs-studio-selive` is an unofficial x86_64 replacement for the Arch
`obs-studio` package. It keeps Arch's OBS executable, desktop entry and
system modules. It builds the companion browser and helper in place of
the bundled versions and installs SE.Live as a system plugin.

For a separate OBS profile and no system changes, use the
[private build](../../README-linux-build.md#arch-linux-with-native-obs-33).

## Build

Start in the repository root. Read the [PKGBUILD](PKGBUILD), then run as
your regular user on an up-to-date Arch system.

```bash
sudo pacman -S --needed base-devel git
cd packaging/arch
makepkg -s
```

The recipe pins the Arch OBS binary package and both Git revisions.
It uses the headers from that same OBS package. You can build without a
system OBS installation or a sibling browser checkout. Local source edits
are excluded. The build uses three jobs by default. For less memory use,
run `JOBS=2 makepkg -s`.

If the pinned Arch package is already in your pacman cache, you can
copy it next to the PKGBUILD before building to skip the archive download.

```bash
cp /var/cache/pacman/pkg/obs-studio-33.0.3-1-x86_64.pkg.tar.zst .
```

## Install and switch back

Close OBS and back up your normal OBS configuration. Check your user
plugins for existing copies of `obs-browser` and `obs-streamelements-core`.
Move those copies outside the plugin directory before starting the packaged
version to avoid loading duplicate modules.

```bash
sudo pacman -U ./obs-studio-selive-33.0.3-1-x86_64.pkg.tar.zst
```

Pacman will ask to remove the conflicting `obs-studio` package if installed.
Review the transaction before confirming. Launch `obs` or use the existing
desktop entry. OBS reads your normal configuration, usually
`~/.config/obs-studio`. The package does not import scenes, accounts or
cookies from `build-linux-arch/profile`.

To restore Arch's standard OBS and browser, close OBS and run
`sudo pacman -S obs-studio`. Review the prompt to remove `obs-studio-selive`.

## Maintenance

This package tracks pinned versions. Regular system updates do not upgrade
the bundled OBS binary. Rebuild after CEF changes. When updating OBS,
check the matching Arch package's dependencies, installation paths and
browser compatibility. Update the source pins and checksums, bump
`pkgrel` for changes to the same OBS version, and regenerate metadata with
`makepkg --printsrcinfo > .SRCINFO`.
