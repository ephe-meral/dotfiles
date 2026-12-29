# dotfiles

Personal configuration files.
Relies on the standard german keyboard layout.

| Where | What |
|---|---|
| `Brewfile` | Tools to install with Homebrew |
| `setup.sh` | Links everything below into the home folder, asks before each one |
| `bin/` | Own scripts, see [Scripts](#scripts) |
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

#### 3. This repo

```
$ mkdir -p ~/projects
$ git clone git@github.com:ephe-meral/dotfiles.git ~/projects/dotfiles
$ brew bundle --file ~/projects/dotfiles/Brewfile
$ ~/projects/dotfiles/setup.sh
```

`setup.sh` asks before linking each config and every script in `bin/`. An existing file is kept as `[name].before-dotfiles`. It can run again at any time, for example after adding a script. Then open a new terminal and set up [git](#5-git).

Machine-specific SSH hosts go into `~/.ssh/config.local`, also keys other than `id_ed25519` and `id_rsa`. If `ssh` stops with "Bad SSH2 KexAlgorithms", the system is too old for the post-quantum setting, see `ssh/config`.

The shell is plain zsh with two plugins from the `Brewfile`. Tokens and other secrets go into `pass`, not into these files.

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

#### 5. Git

Use the GitHub noreply address, so that commits don't expose a real email address:

```
$ git config --global user.name "ephe-meral"
$ git config --global user.email "1501017+ephe-meral@users.noreply.github.com"
```

The nvim config installs its plugins on the first start, and lists its keys at the top of `init.lua`.

## Scripts

Each one explains its options at the top of the file, `phrase` and `passcheck` also with `-h`. `setup.sh` finds new ones in `bin/` by itself, and shows the line `name - what it does` from their top.

#### ask

Asks Claude for a command, in plain words. It only suggests, nothing runs by itself. Needs [Claude Code](https://code.claude.com/docs): `brew install --cask claude-code`, then `claude` once to log in.

```
$ show large files                    # goes to Claude, as it isn't a command
$ some-command 2>&1 | ask why does this fail
$ ask -s debian restart nginx         # for another machine
```

The first line works because of `zsh/zshrc`, which also remembers the conversation. `Ctrl-G` asks even if the line starts with a command, and on an empty line it starts over. Claude knows the scripts in `bin/` from the explanation at their top, and can look up one man page if it isn't sure. It gets the conversation, the folder, its file names and the commands that ran since, but not their output.

#### pfc

Finds an entry in `pass` and copies its password. Needs `fzf`.

```
$ pfc                                 # pick from all entries
$ pfc mail work                       # only those that match both
```

#### phrase

Makes a password that is a small sentence, like `3#red#harbors#FOLLOW#1#shy#tiger!`, and tells how to say it to somebody. The words are in `bin/phrase.words`.

```
$ phrase                              # show one
$ phrase -m 24                        # at most 24 characters, leaves out words if needed
$ phrase -s .                         # always dots between the words
$ phrase -e                           # only English, otherwise 3 in 10 have a foreign word
$ phrase -l                           # long, for keys and disks
```

#### passnew

Makes a new entry in `pass` with a password from `phrase`, and opens it in the editor to add the rest. It never touches an entry that exists. At the end it copies the password.

```
$ passnew web/example
$ passnew web/example -m 24           # options after the name go to phrase
```

A new entry looks like this:

```
[password]
---
site: 
user: 
mail: 
pass: 
```

#### passcheck

Goes through `pass` and lists leaked, reused, short and old passwords, and unusual notes. It never changes an entry or shows a password. For leaks, it sends the first 5 characters of each password's SHA-1 hash to [Have I Been Pwned](https://haveibeenpwned.com/Passwords).

```
$ passcheck | less                    # everything
$ passcheck web                       # only one folder
$ passcheck -o                        # offline, without the leak check
$ passcheck -y 8                      # old means 8 years instead of 5
```

The list contains entry names, so it shouldn't be shared.
