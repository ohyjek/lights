# lights

Match your Linux desktop to the sun. A tiny, dependency-free theme switcher
that flips GNOME (Pop!_OS) and Alacritty between light and dark at the real
local sunrise and sunset — no geolocation service, no background daemon, just
a systemd user timer and ~200 lines of standard-library Python.

```
$ theme-switch status
theme-switch: 2026-06-24 08:26 PDT · auto · sunrise 06:27 · sunset 19:56 · auto would pick light

$ lights-auto          # resume sun-driven switching
$ theme-switch pause   # hold the current look
$ theme-switch dark    # force dark until the next tick (or while paused)
```

## How it works

A systemd user timer (`theme-switch.timer`) runs `theme-switch` shortly after
login and every 15 minutes thereafter. On each tick the script computes today's
sunrise and sunset for your configured coordinates using the standard
[NOAA sunrise equation](https://en.wikipedia.org/wiki/Sunrise_equation) — pure
arithmetic, accurate to well under a minute — and selects **light** during the
day, **dark** at night. `Persistent=true` means a tick missed during
suspend is caught up on resume, so the appearance is corrected on wake.

It switches two surfaces:

- **GNOME** — sets `color-scheme` (`prefer-light` / `prefer-dark`) and the GTK
  theme (`Pop` / `Pop-dark`) via `gsettings`.
- **Alacritty** — atomically rewrites `~/.config/alacritty/themes/active.toml`
  with the day or night palette. Alacritty's `live_config_reload` repaints every
  open window instantly.

A pause file (`$XDG_STATE_HOME/theme-switch/paused`) lets you freeze the current
look; scheduled ticks leave the desktop alone until you `resume`.

## Commands

`theme-switch` is the engine; `lights-auto` is a one-word alias for
`theme-switch auto`.

| Command                | Effect                                                        |
| ---------------------- | ------------------------------------------------------------- |
| `theme-switch`         | Scheduled tick: apply the sun-driven mode (honoring a pause)  |
| `theme-switch status`  | Report pause state, today's sun times, and what auto picks    |
| `theme-switch light`   | Force light now (next tick reverts unless paused)             |
| `theme-switch dark`    | Force dark now (next tick reverts unless paused)              |
| `theme-switch pause`   | Hold the current appearance — stop automatic switching        |
| `theme-switch resume`  | Clear the hold and return to sun-based switching immediately  |
| `theme-switch auto`    | Synonym for `resume`                                          |
| `lights-auto`          | Same as `theme-switch auto`                                   |

## Install

Clone somewhere stable (the symlinks point back here, so don't move it
afterwards without re-running install) and run the installer:

```sh
git clone https://github.com/ohyjek/lights.git ~/Developer/lights
cd ~/Developer/lights
./install.sh
```

`install.sh` symlinks everything under `home/` into `$HOME`, enables the
systemd user timer, and applies the current mode. It's idempotent; re-run it
any time. Remove everything with `./install.sh --uninstall`.

Prefer [GNU Stow](https://www.gnu.org/software/stow/)? The `home/` tree follows
its convention:

```sh
stow --dir . --target "$HOME" home
systemctl --user enable --now theme-switch.timer
```

### One manual step: Alacritty import

`theme-switch` writes the palette to `themes/active.toml`; your Alacritty config
has to import it. Add this to `~/.config/alacritty/alacritty.toml`:

```toml
general.import = ["~/.config/alacritty/themes/active.toml"]
```

(Older Alacritty uses a top-level `import = [...]` instead of `general.import`.)

## Configuration

Edit the constants at the top of `home/.local/bin/theme-switch`:

| Constant                  | Meaning                                                       |
| ------------------------- | ------------------------------------------------------------ |
| `LATITUDE` / `LONGITUDE`  | Your coordinates (longitude is east-positive)                |
| `TIMEZONE`               | IANA zone name, e.g. `America/Los_Angeles`                    |
| `HORIZON_ANGLE`          | Sun altitude treated as the boundary (`6.0` = golden hour, `-0.833` = true sunset, `-6.0` = civil dusk) |
| `THEMES`                 | GTK theme name per mode                                       |
| `ALACRITTY_PALETTE`      | Palette file per mode                                         |

After editing, the next timer tick picks it up — or run `theme-switch auto` now.

## Requirements

- Linux with a systemd user session
- Python 3.9+ (standard library only — no pip installs)
- GNOME / Pop!_OS for the desktop switch (`gsettings`); Alacritty with
  `live_config_reload` for the terminal switch
- `lights-auto` uses a zsh shebang; the rest is shell-agnostic

## License

MIT — see [LICENSE](LICENSE).
