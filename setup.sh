#!/bin/sh
# Links the configs and scripts of this repo into the home folder, and asks before each one.
# Safe to run again: what is already linked is skipped, existing files are kept as a backup

repo=$(cd "$(dirname "$0")" && pwd)

# ask QUESTION DEFAULT: Enter takes the default, y or n
ask() {
    printf '%s ' "$1"
    read -r answer || { echo; exit 1; }
    case "${answer:-$2}" in [Yy]*) return 0 ;; *) return 1 ;; esac
}

# link SOURCE TARGET DESCRIPTION
link() {
    source=$repo/$1
    target=$HOME/$2
    backup=$target.before-dotfiles
    if [ "$(readlink "$target")" = "$source" ]; then
        echo "ok    ~/$2"
        return
    fi
    echo
    echo "$3"
    if [ -L "$target" ]; then
        ask "  ~/$2 links to $(readlink "$target"). Replace the link? [y/N]" n || return
    elif [ -e "$backup" ] && [ -e "$target" ]; then
        echo "  skipped, both ~/$2 and an older backup exist: $backup"
        return
    elif [ -e "$target" ]; then
        ask "  ~/$2 exists. Keep it as $(basename "$backup") and link the new one? [y/N]" n || return
        mv "$target" "$backup" || return
    else
        ask "  Link ~/$2? [Y/n]" y || return
    fi
    (umask 077 && mkdir -p "$(dirname "$target")") && ln -sfn "$source" "$target" && echo "  linked"
}

link zsh/zprofile .zprofile "zsh: login settings"
link zsh/zshrc .zshrc "zsh: prompt, history, aliases, Claude"
link ssh/config .ssh/config "SSH: keys and encryption. Own hosts go into ~/.ssh/config.local"
link nvim/nvim .config/nvim "nvim: editor config, installs its plugins on the first start"
link tmux/.tmux.conf .tmux.conf "tmux"

# Every script in bin/, described by the line "name - what it does" at its top
for file in "$repo"/bin/*; do
    [ -f "$file" ] && [ -x "$file" ] || continue
    name=$(basename "$file")
    about=$(sed -n "1,5s/^[^a-z]*\($name - .*\)/\1/p" "$file" | head -1)
    link "bin/$name" ".bin/$name" "${about:-$name}"
done

echo
echo "Done. Open a new terminal to use it"
