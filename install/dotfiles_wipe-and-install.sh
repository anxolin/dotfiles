#!/bin/bash
set -e

############################
# dotfiles_wipe-and-install.sh
# Creates symlinks from ~/dotfiles into the destinations listed in dotfiles.list
# (the home directory by default, ~/.config/<app>/... when a second column says so).
############################

# dotfiles directory
DOT_FILES=~/dotfiles
cd "$DOT_FILES"

source "$DOT_FILES/install/lib/dotfiles-list.sh"

echo "[dotfiles-wipe-and-install] Create local ZSH config directory"
mkdir -p ~/.zsh
touch ~/.zsh/alias.zsh ~/.zsh/config.zsh ~/.zsh/dev.zsh ~/.zsh/path.zsh

# Dot files install:
#   1. Backup: dotfiles_backup.sh already snapshotted the destinations
#   2. Symlink: destination -> the file in ~/dotfiles
printf "[dotfiles-wipe-and-install] Wipe previous dotfiles and install new ones\n"

# Parsed up front: a malformed dotfiles.list aborts here (set -e), before
# anything on disk has been touched.
ENTRIES=$(dotfiles_entries)

while IFS=$'\t' read -r FILE TARGET; do
  [ -n "$FILE" ] || continue
  SRC="$DOT_FILES/$FILE"
  DST="$HOME/$TARGET"

  if [ ! -e "$SRC" ]; then
    printf "[dotfiles-wipe-and-install] Error, '%s' listed in dotfiles.list does not exist\n" "$FILE"
    exit 1
  fi

  # Nested destinations (e.g. .config/opencode/) may not exist yet.
  mkdir -p "$(dirname "$DST")"
  rm -rf "$DST"

  # All entries are simple symlinks. Machine-local overrides for git live in
  # ~/.gitconfig.local (loaded via the [include] in git/gitconfig).
  printf "[dotfiles-wipe-and-install] Creating symlink ~/%s -> %s\n" "$TARGET" "$SRC"
  ln -s "$SRC" "$DST"
done <<< "$ENTRIES"

# Machine-local git config: bootstrap from the example, never overwrite.
if [ ! -e ~/.gitconfig.local ]; then
  echo "[dotfiles-wipe-and-install] Creating ~/.gitconfig.local from example"
  cp "$DOT_FILES/git/gitconfig.local.example" ~/.gitconfig.local
fi
