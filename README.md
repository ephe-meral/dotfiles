# dotfiles

Personal configuration files.
Relies on the standard german keyboard layout.

| Where | What |
|---|---|
| `Brewfile` | Tools to install with Homebrew |
| `bin/` | Own scripts |
| `nvim/`, `ssh/`, `tmux/`, `zsh/` | Configs that work on any system |
| `LINUX.md` | Notes for setting up Linux or BSD again |

## New Mac

This repo is public. Hostnames, key locations and the like belong in private notes, not in here.

#### 1. Tools

Install [Homebrew](https://brew.sh), then:

```
$ brew install gnupg pass pass-otp fzf gh
$ gpg --version
```

GnuPG needs to be 2.5 or newer, older versions can't read the password store.

#### 2. SSH key

Every machine gets its own key, protected by a passphrase that the Mac keychain remembers. Keys are never copied between machines.

```
$ ssh-keygen -t ed25519 -C "[machine name]"
$ ssh-add --apple-use-keychain ~/.ssh/id_ed25519
$ gh auth login
```

Choose SSH when `gh` asks, and let it upload the new public key.

#### 3. This repo and the SSH config

```
$ mkdir -p ~/projects
$ git clone git@github.com:ephe-meral/dotfiles.git ~/projects/dotfiles
$ ln -s ~/projects/dotfiles/ssh/config ~/.ssh/config
$ brew bundle --file ~/projects/dotfiles/Brewfile
```

Machine-specific hosts go into `~/.ssh/config.local`. Then set up [git](#5-git-and-editor).

Link the shell config and scripts, then open a new terminal:

```
$ mkdir -p ~/.bin
$ ln -s ~/projects/dotfiles/zsh/zprofile ~/.zprofile
$ ln -s ~/projects/dotfiles/zsh/zshrc ~/.zshrc
$ ln -s ~/projects/dotfiles/bin/pfc ~/.bin/pfc
```

This is plain zsh with two plugins from the `Brewfile`. Tokens and other secrets go into `pass`, not into these files.

#### 4. Password store

Get the exported `pass` key from its secure location, import it and mark it as trusted. Without the trust, `pass` can read entries but not save them.

```
$ gpg --import [key file]
$ gpg -K
$ gpg --quick-set-ownertrust [fingerprint] ultimate
$ rm [key file]
$ git clone [password store repo] ~/.password-store
$ pass
```

#### 5. Git and editor

Use the GitHub noreply address, so that commits don't expose a real email address:

```
$ git config --global user.name "ephe-meral"
$ git config --global user.email "1501017+ephe-meral@users.noreply.github.com"
```

Link the nvim config. It installs its plugins on the first start, and lists its keys at the top of `init.lua`:

```
$ mkdir -p ~/.config
$ ln -s ~/projects/dotfiles/nvim/nvim ~/.config/nvim
```

For tmux, if needed: `ln -s ~/projects/dotfiles/tmux/.tmux.conf ~/.tmux.conf`
