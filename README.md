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

Let `sudo` accept the fingerprint, so that installing things doesn't ask for the password every time:

```
$ sed 's/^#auth/auth/' /etc/pam.d/sudo_local.template | sudo tee /etc/pam.d/sudo_local
$ sudo -k; sudo echo works
```

This only affects `sudo` on this Mac, the password still works. The fingerprint window doesn't show which command asks, so cancel it if it comes up unexpectedly. To undo it: `sudo rm /etc/pam.d/sudo_local`.

Install [Homebrew](https://brew.sh), then:

```
$ brew install gnupg pass pass-otp fzf gh
$ gpg --version
```

GnuPG needs to be 2.5 or newer, older versions can't read the password store. If there is also a `gpg2`, `pass` prefers that one, so check it too.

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

Machine-specific SSH hosts go into `~/.ssh/config.local`, `sshnew` adds them. So do keys other than `id_ed25519` and `id_rsa`. If `ssh` stops with "Bad SSH2 KexAlgorithms", the system is too old for the post-quantum setting, see `ssh/config`.

The shell is plain zsh with two plugins from the `Brewfile`. Tokens and other secrets go into `pass`, not into these files.

#### 4. Password store

Get the exported `pass` key from its secure location, import it and mark it as trusted. Without the trust, `pass` can read entries but not save them. The store lives in `~/projects` like everything else, and is only linked from where `pass` looks for it.

```
$ export GPG_TTY=$(tty)
$ gpg --import [key file]
$ gpg -K
$ gpg --quick-set-ownertrust [fingerprint] ultimate
$ rm [key file]
$ git clone [password store repo] ~/projects/[name]
$ ln -s ~/projects/[name] ~/.password-store
$ pass
```

The key is a post-quantum one (Kyber together with a classical method), so that encrypted files that somebody collects today stay safe. To make a new one, and move a store to it:

```
$ gpg --quick-generate-key "[name]" pqc default never
$ pass init [fingerprint]
```

`pass init` leaves folders with their own `.gpg-id` on their old key, and the git history keeps the files for the old key. More about this, backups and what to do if a device is lost is in the README of the password store.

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

The first line works because of `zsh/zshrc`, which also remembers the conversation. It also makes `ask` put its command into the prompt, ready to check and run. With `-s` or in a pipe it only prints. `Ctrl-G` asks even if the line starts with a command, and on an empty line it starts over. Claude knows the scripts in `bin/` from the explanation at their top, and can look up one man page if it isn't sure. It gets the conversation, the folder, its file names and the commands that ran since, but not their output.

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

#### sshnew

Adds a server: puts this machine's key on it, tests it, and saves the server in `~/.ssh/config.local`, so that `ssh NAME` is enough. Then it shows which keys the server accepts. The first time it asks for the server's password, or uses an older key that still works.

```
$ sshnew backup joe@203.0.113.7       # then: ssh backup
$ sshnew phone joe@192.0.2.8:8022 "Termux, needs the VPN"
```

If there is a `~/.ssh/recovery.pub`, it also asks whether to add that one. This is the recovery key: a spare for own servers, in case this machine is lost or broken. It's made once. The private half (`~/.ssh/recovery`) belongs into the password store and not on the disk, only the `.pub` file stays:

```
$ ssh-keygen -t ed25519 -a 200 -C recovery -f ~/.ssh/recovery
$ ssh-copy-id -f -i ~/.ssh/recovery.pub NAME     # for servers added before
```

#### sshcheck

Shows which keys the servers in `~/.ssh/config.local` accept for the user that logs in. It only reads.

```
$ sshcheck                            # all servers
$ sshcheck backup                     # only one
```

| Shown | Meaning |
|---|---|
| `this machine` | The key in `~/.ssh/id_ed25519` |
| Another name | A key of which the `.pub` file is in `~/.ssh`. Put those of all own devices there, for example as `phone.pub` |
| `UNKNOWN` | Somebody else's key, or an own one without a `.pub` file here |
| `UNREADABLE` | A line it does not understand, look at it on the server |
| `NOT CHECKED` | Not reachable, no access, or no keys found. Says nothing about the server |

Both don't remove anything. To remove a key, edit `~/.ssh/authorized_keys` on the server, and stay logged in until a second login has worked.

**A new machine** can't add itself, as the servers don't know it yet. Copy its `.pub` file to a machine that has access, and run `ssh-copy-id -f -i new.pub NAME` for each server there. The `.pub` file isn't secret. Then run `sshnew` on the new machine, as each one has its own list.
