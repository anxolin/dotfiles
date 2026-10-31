#!/bin/bash
set -e

###############################################################################
# dotfiles_backup.sh — copy the current contents of every dotfiles.list
# destination into ~/dotfiles/backup/ and prune old backups so the dir doesn't
# grow unbounded.
###############################################################################

DOT_FILES=~/dotfiles
cd "$DOT_FILES"

source "$DOT_FILES/install/lib/dotfiles-list.sh"

TIME_STAMP=$(date +%F_%R)
BACKUP_BASE=~/dotfiles/backup
BACKUP_DIR="$BACKUP_BASE/backup_$TIME_STAMP"
KEEP=10  # how many backups to retain per prefix (backup_, nvim_, tmux_)

# --- 1. Snapshot whatever currently sits at each destination
printf "[dotfiles-backup] Creating backup dir '%s'\n" "$BACKUP_DIR"
mkdir -p "$BACKUP_DIR"

printf "[dotfiles-backup] Backing up current dotfiles to %s\n" "$BACKUP_DIR"

# Parsed up front so a malformed dotfiles.list aborts the install (set -e).
ENTRIES=$(dotfiles_entries)

while IFS=$'\t' read -r FILE TARGET; do
  [ -n "$TARGET" ] || continue
  # TARGET is relative to $HOME and may be nested (e.g. .config/opencode/opencode.json).
  # Mirror that structure inside the backup so basenames can't collide.
  SRC="$HOME/$TARGET"
  [ -e "$SRC" ] || [ -L "$SRC" ] || continue

  mkdir -p "$BACKUP_DIR/$(dirname "$TARGET")"
  cp -rf "$SRC" "$BACKUP_DIR/$TARGET" 2>/dev/null || :
done <<< "$ENTRIES"

# --- 2. Retention: keep only the most recent $KEEP backups per prefix.
# Backups are created by different install scripts with these prefixes.
for prefix in backup nvim tmux; do
  # -1t: one-per-line sorted by mtime, newest first.
  # tail -n +$((KEEP + 1)): everything beyond the KEEP most recent.
  ls -1t "$BACKUP_BASE" 2>/dev/null | grep "^${prefix}_" | tail -n +$((KEEP + 1)) | while read old; do
    rm -rf "$BACKUP_BASE/$old"
  done
done

printf "[dotfiles-backup] Retention policy applied (keep last %d per prefix)\n" "$KEEP"
