#!/bin/bash
#
# Shared parser for ~/dotfiles/dotfiles.list.
#
# Line format (whitespace separated):
#
#     <source> [destination]
#
#   source        path inside ~/dotfiles            e.g. opencode/opencode.json
#   destination   path relative to ~ (optional)     e.g. .config/opencode/opencode.json
#                 Omitted -> ".<basename of source>" (git/gitconfig -> ~/.gitconfig),
#                 which is the legacy single-column behaviour.
#
# Blank lines and lines starting with '#' are ignored.
#
# dotfiles_entries prints one "<source>\t<destination>" pair per line, so
# callers can read it with:  while IFS=$'\t' read -r SRC DEST; do ...
#
# Usage:  source "$DOT_FILES/install/lib/dotfiles-list.sh"

DOT_FILES="${DOT_FILES:-$HOME/dotfiles}"

dotfiles_entries() {
  local list="${1:-$DOT_FILES/dotfiles.list}"
  local src dest rest lineno=0

  if [ ! -f "$list" ]; then
    printf "[dotfiles-list] Error: '%s' not found\n" "$list" >&2
    return 1
  fi

  # '|| [ -n "$src" ]' so a final line without a trailing newline is still read.
  while read -r src dest rest || [ -n "$src" ]; do
    lineno=$((lineno + 1))

    # Skip blanks and comments.
    case "$src" in
      ''|'#'*) continue ;;
    esac

    if [ -n "$rest" ]; then
      printf "[dotfiles-list] Error: %s:%d has more than 2 columns: %s\n" \
        "$list" "$lineno" "$src $dest $rest" >&2
      return 1
    fi

    # Default destination: ~/.<basename>  (git/gitconfig -> .gitconfig)
    [ -n "$dest" ] || dest=".$(basename "$src")"

    # Destinations are always relative to $HOME and must stay inside it.
    case "$dest" in
      /*|'~'*)  printf "[dotfiles-list] Error: %s:%d destination must be relative to \$HOME: %s\n" "$list" "$lineno" "$dest" >&2; return 1 ;;
      *..*)     printf "[dotfiles-list] Error: %s:%d destination must not contain '..': %s\n"      "$list" "$lineno" "$dest" >&2; return 1 ;;
      .|./)     printf "[dotfiles-list] Error: %s:%d destination must not be \$HOME itself\n"      "$list" "$lineno" >&2; return 1 ;;
    esac

    printf '%s\t%s\n' "$src" "$dest"
  done < "$list"
}
