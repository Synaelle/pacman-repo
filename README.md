# Synaelle's pacman repository

The Linux apps I make, for Arch Linux and the systems built on it, like CachyOS and EndeavourOS.

| Package | App |
| --- | --- |
| `ficelle` | [Ficelle](https://ficelle.synaelle.com), lightweight notes in Markdown |
| `kde-taskbar-sync` | [The same pinned apps](https://github.com/Synaelle/kde-taskbar-sync) on every KDE Plasma taskbar |
| `faugus-launcher-se` | [A game launcher](https://github.com/Synaelle/faugus-launcher-se), forked from Faugus |
| `synaelle-launcher` | [A game launcher](https://github.com/Synaelle/synaelle-launcher) with launch options for every game |

## Setup

Trust the key that signs the packages.

```bash
curl -fsSLo /tmp/synaelle.asc https://raw.githubusercontent.com/Synaelle/pacman-repo/main/synaelle.asc
sudo pacman-key --add /tmp/synaelle.asc
sudo pacman-key --lsign-key 528FB18074FDB8CBD9BE85D7C48DD99C63F939D7
```

Add these lines at the end of `/etc/pacman.conf`.

```ini
[synaelle]
Server = https://github.com/Synaelle/pacman-repo/releases/latest/download
```

Then install what you want, for example Ficelle.

```bash
sudo pacman -Syu ficelle
```

A new release of an app shows up within a day.

## Ficelle nightlies

Ficelle's nightly builds update from the app itself. To keep pacman from replacing one with a stable release, add this under `[options]` in `/etc/pacman.conf`.

```ini
IgnorePkg = ficelle
```
