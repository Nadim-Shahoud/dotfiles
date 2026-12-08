#!/usr/bin/env bash
# Link the files in this folder into place. Safe to run again.
#
#   ./install.sh            set up everything that's installed (zsh, tmux)
#   ./install.sh zsh        only the zsh theme
#   ./install.sh tmux       only the tmux config + theme
#
# Each part is independent: if zsh or tmux isn't installed (or a step fails),
# that part is skipped and the rest still runs. A real file at a target is
# moved aside to <target>.bak.<timestamp> first; a symlink is just replaced.
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
stamp=$(date +%Y%m%d-%H%M%S)

done_parts=() skipped_parts=() failed_parts=() notes=()
tmux_backups=0

say()  { printf '%s\n' "$*"; }
note() { notes+=("$*"); }

# move a real file (not a symlink) out of the way; returns 2 if one was moved
backup() {
  local f=$1
  [[ -e $f && ! -L $f ]] || return 0
  mv "$f" "$f.bak.$stamp" || { say "  ! could not move $f aside"; return 1; }
  say "  backed up  $f -> $f.bak.$stamp"
  return 2
}

# link <file in this folder> <target>; returns 2 if something was backed up
link() {
  local src=$here/$1 dst=$2 rc=0
  [[ -f $src ]] || { say "  ! missing $src"; return 1; }
  mkdir -p "$(dirname "$dst")" || { say "  ! could not create $(dirname "$dst")"; return 1; }
  backup "$dst"; rc=$?
  (( rc == 1 )) && return 1
  ln -sfn "$src" "$dst" || { say "  ! could not link $dst"; return 1; }
  say "  linked     $dst -> $src"
  return $rc
}

# version_at_least "<text containing X.Y>" X Y
version_at_least() {
  [[ $1 =~ ([0-9]+)\.([0-9]+) ]] || return 0   # unknown format: don't block
  local maj=${BASH_REMATCH[1]} min=${BASH_REMATCH[2]}
  (( maj > $2 || (maj == $2 && min >= $3) ))
}

# ---------------------------------------------------------------------------

setup_zsh() {
  say "zsh:"
  if ! command -v zsh >/dev/null; then
    say "  zsh is not installed, skipping"
    skipped_parts+=("zsh (not installed)")
    return
  fi

  local ver
  ver=$(zsh -c 'print -r -- $ZSH_VERSION' 2>/dev/null)
  version_at_least "$ver" 5 7 ||
    note "zsh $ver is older than 5.7: the theme's colors and some features won't work."

  local omz=${ZSH:-$HOME/.oh-my-zsh}
  if [[ -n ${ZSH_CUSTOM:-} || -d $omz ]]; then
    # oh-my-zsh: a custom theme, picked with ZSH_THEME
    local custom=${ZSH_CUSTOM:-$omz/custom}
    link zsh/custom.zsh-theme "$custom/themes/custom.zsh-theme"
    (( $? == 1 )) && { failed_parts+=("zsh"); return; }
    done_parts+=("zsh (oh-my-zsh theme)")
    note "zsh: set ZSH_THEME=\"custom\" in ~/.zshrc, then run: exec zsh"
  else
    # plain zsh: the theme is standalone, it just needs to be sourced
    local dir=${XDG_CONFIG_HOME:-$HOME/.config}/zsh
    link zsh/custom.zsh-theme "$dir/custom.zsh-theme"
    (( $? == 1 )) && { failed_parts+=("zsh"); return; }
    done_parts+=("zsh (standalone, no oh-my-zsh)")
    note "zsh: no oh-my-zsh found. Add this line to ~/.zshrc, then run: exec zsh"
    note "        source $dir/custom.zsh-theme"
  fi
}

setup_tmux() {
  say "tmux:"
  if ! command -v tmux >/dev/null; then
    say "  tmux is not installed, skipping"
    skipped_parts+=("tmux (not installed)")
    return
  fi

  local ver
  ver=$(tmux -V 2>/dev/null)
  version_at_least "$ver" 3 2 ||
    note "${ver:-tmux} is older than 3.2: the config uses newer features and may show errors."

  local dir=${XDG_CONFIG_HOME:-$HOME/.config}/tmux rc failed=0
  for pair in "tmux/tmux.conf:$dir/tmux.conf" "tmux/custom.tmux:$dir/custom.tmux"; do
    link "${pair%%:*}" "${pair#*:}"; rc=$?
    (( rc == 1 )) && failed=1
    (( rc == 2 )) && tmux_backups=1
  done

  # tmux reads ~/.tmux.conf *instead of* ~/.config/tmux/tmux.conf when it exists
  if [[ -L $HOME/.tmux.conf ]]; then
    if rm "$HOME/.tmux.conf"; then
      say "  removed    ~/.tmux.conf (old symlink; it would hide the new config)"
    else
      say "  ! could not remove ~/.tmux.conf"; failed=1
    fi
  else
    backup "$HOME/.tmux.conf"; rc=$?
    (( rc == 1 )) && failed=1
    (( rc == 2 )) && tmux_backups=1
  fi

  if (( failed )); then
    failed_parts+=("tmux")
    return
  fi
  done_parts+=("tmux")
  note "tmux: restart it to load the new config (tmux kill-server), or prefix + R"
  (( tmux_backups )) &&
    note "tmux: old configs were moved aside, not deleted. Settings you want to keep on this machine only go in $dir/local.conf (loaded last, never touched by this script)."
}

# ---------------------------------------------------------------------------

parts=("$@")
(( ${#parts[@]} )) || parts=(zsh tmux)

for part in "${parts[@]}"; do
  case $part in
    zsh)  setup_zsh ;;
    tmux) setup_tmux ;;
    *)    say "unknown part: $part (use: zsh, tmux)"; failed_parts+=("$part") ;;
  esac
  say
done

say "Summary"
for p in "${done_parts[@]+"${done_parts[@]}"}";       do say "  ok       $p"; done
for p in "${skipped_parts[@]+"${skipped_parts[@]}"}"; do say "  skipped  $p"; done
for p in "${failed_parts[@]+"${failed_parts[@]}"}";   do say "  FAILED   $p"; done

if (( ${#notes[@]} )); then
  say
  say "Next steps"
  for n in "${notes[@]}"; do say "  $n"; done
fi

(( ${#failed_parts[@]} == 0 ))
