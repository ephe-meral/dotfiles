# Setting up Linux or BSD

Not in use at the moment, these are notes from December 2026 on where to pick up again.

The old Voidlinux/FreeBSD desktop (i3, X, st, alacritty, fonts, scripts) is saved in the tag `pre-mac`. Browse it on GitHub, or get a folder back with:

```
$ git checkout pre-mac -- i3
```

## First steps

Follow [New Mac](README.md#new-mac), with these differences:

- Install the tools from the `Brewfile` with the system's package manager
- **Check `gpg --version` first.** The password store needs GnuPG 2.5 or newer, and many distributions still had 2.4 in 2026
- `ssh-add` has no `--apple-use-keychain`, use the desktop's keyring or enter the passphrase once per login
- `ssh/config` needs OpenSSH 9.9 or newer. On older ones `ssh` stops with "Bad SSH2 KexAlgorithms", then remove the first name in that line
- The nvim config needs version 0.12 or newer
- `zsh/zshrc` looks for its two plugins in the Homebrew folder, so adjust that path

## Desktop

i3 only runs on X11. [sway](https://swaywm.org) is the equivalent for Wayland, also on FreeBSD, and reads most of the i3 config. See its [migration guide](https://github.com/swaywm/sway/wiki/i3-Migration-Guide).

What I want: tiling like i3, a minimal bar at the top, and a launcher that does as much as Spotlight on the Mac.

| For | Look at |
|---|---|
| Window manager | sway, with `xkb_layout de` for the keyboard |
| Top bar | sway's own bar with i3status (old config in the tag), or waybar |
| Launcher | vicinae (like Raycast: apps, files, calculator, clipboard), or fuzzel (minimal, like dmenu) |
| Terminal | ghostty, or foot (minimal) |
| Lock screen, screenshots, clipboard | swaylock, grim and slurp, wl-clipboard |
| Font | Source Code Pro, from the package manager |
