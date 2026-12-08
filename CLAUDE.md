# Dotfiles: custom zsh prompt + tmux config

Personal shell setup: a custom oh-my-zsh prompt theme, a tmux theme, the tmux
config (keys/behavior), and an installer that symlinks them into place.
Not a git repo yet (the owner will rename the folder and `git init` later).

```
zsh/custom.zsh-theme   -> ~/.oh-my-zsh/custom/themes/custom.zsh-theme   (ZSH_THEME="custom")
                          or ~/.config/zsh/custom.zsh-theme when there is no oh-my-zsh
tmux/tmux.conf         -> ~/.config/tmux/tmux.conf    behavior: prefix, keys, mouse, options
tmux/custom.tmux       -> ~/.config/tmux/custom.tmux  appearance only, sourced by tmux.conf
install.sh             creates the links (./install.sh [zsh] [tmux])
```

After moving/renaming this folder, run `./install.sh` again: the links point at absolute paths.

Machines: Fedora desktop (Wayland, zsh 5.9, tmux 3.8, truecolor), a **slow laptop**, and WSL.
The theme was originally named "tize" (based on oh-my-zsh's gallois); it was renamed to
"custom" everywhere. Old `tize` links may still exist on other machines.

## Owner's preferences (follow these)

- **Minimal but practical and technical.** Segments appear only when relevant.
- **Speed matters** (slow laptop): nothing in the prompt may fork synchronously; tmux status
  must not run shell commands. Flag any feature that costs time before adding it.
- **Look:** boxy, square corners `┌─` `└─` (no rounded), brackets kept for anchors only,
  prompt char stays `$`, Kanagawa (wave) palette as hex. **No Nerd Font glyphs.**
- Explain trade-offs, give a recommendation, let the owner pick from a list.
- **Config files stay clean:** only short `# --- block ---` markers, no explanatory comments.
  Explanations, rationale and color names belong in this file; update it with every change.

Tried and rejected (don't re-add without asking): command duration timer, exit-code segment
(the `$` turning red is enough), rounded corners, Nerd Font icons, dimmed background on
unfocused tmux panes (looked wrong in WSL / non-Kanagawa backgrounds), middle-click paste,
`Ctrl-b` / `Ctrl-a` prefix, clock/CPU/RAM widgets in tmux.

Suggested but not chosen yet (fair to offer again): OSC 133 prompt marks for jumping between
prompts in tmux copy mode, tmux pane header lines (`┌─[path]─[cmd]`), Alt-1..9 window keys,
battery segment (needs a fork every 60s), showing the ssh host in tmux window names,
`[main +2]` other-sessions count.

## zsh theme (`zsh/custom.zsh-theme`)

```
┌─[user@host:~/path]─[WIP main ↑1↓2 +3 ~4 ?5 !6]─[REBASE 2/5]─ py:env bg:1 ──────[15:48:09]
└─$ command
```
After Enter it collapses to `[HH:MM:SS]$ command` (transient prompt; brighter colors so it
stands out in scrollback).

Segments (all but path and clock appear only when they apply):

| Segment | Meaning |
|---|---|
| `user@host:` | only over SSH (orange) or as root (red bold); computed once at load |
| path | parent dirs dim, current dir bold |
| git `[...]` | branch green clean / red dirty; `↑ahead ↓behind +staged ~modified ?untracked !conflicts` when non-zero; detached HEAD = `@<sha7>`; `WIP` when last commit subject has `--wip--` |
| git state `[...]` | `REBASE n/m`, `AM n/m`, `AM/REBASE`, `MERGING`, `CHERRY-PICK`, `REVERT`, `BISECT` (same checks as git's git-prompt.sh) |
| `py:name` / `conda:name` | active venv (`.venv`/`venv` dir shows the parent dir name) / conda env except `base` |
| `bg:N` | background or suspended jobs |
| clock | prompt time, re-stamped on Enter = command start time |
| `$` | green after success, red after failure |

User settings (in `~/.zshrc`, before oh-my-zsh loads):
- `typeset -A custom_colors=( path '#7FB4CA' )`: override any color key; defaults are only
  filled in for keys not already set.
- `DISABLE_UNTRACKED_FILES_DIRTY=true` (oh-my-zsh's own switch) or `CUSTOM_GIT_UNTRACKED=false`:
  skip the untracked-file scan (the slowest part of `git status` in big repos).

Colors (`custom_colors`, Kanagawa wave):

| Key | Hex | Kanagawa | Used for |
|---|---|---|---|
| line | `#54546D` | sumiInk4 | box lines, brackets, `─` fill |
| dim | `#727169` | fujiGray | clock, parent dirs, collapsed-prompt brackets |
| stamp | `#7FB4CA` | springBlue | clock in the collapsed prompt |
| path | `#7E9CD8` | crystalBlue | current dir, `$` in the collapsed prompt |
| clean | `#98BB6C` | springGreen | clean branch, `$` after success |
| dirty | `#E46876` | waveRed | dirty branch |
| sync | `#7FB4CA` | springBlue | `↑↓` |
| staged | `#98BB6C` | springGreen | `+N` |
| modified | `#E6C384` | carpYellow | `~N` |
| untracked | `#957FB8` | oniViolet | `?N` |
| error | `#FF5D62` | peachRed | `!N` conflicts, `$` after failure, root |
| alert | `#FFA066` | surimiOrange | WIP, git state, ssh `user@host` |
| env | `#7AA89F` | waveAqua2 | py / conda env |
| jobs | `#C0A36E` | boatYellow2 | `bg:N` |

Implementation notes:

- Standalone: needs zsh >= 5.7 only (hex colors), not oh-my-zsh. Uses `add-zsh-hook` and
  `add-zle-hook-widget`.
- `_custom_precmd` builds segments, starts the async git worker, calls `_custom_render`, and
  sets `PROMPT` itself (this also wipes venv/conda prompt edits; side effect: switching themes
  in the same shell needs `exec zsh`).
- **Async git:** `_custom_git_worker` runs in a process substitution
  (`exec {fd}< <(...)`), registered with `zle -F`; `_custom_git_done` reads one line, re-renders,
  `zle reset-prompt` only if the result changed. Worker uses `GIT_OPTIONAL_LOCKS=0`,
  `git status --porcelain=v2 --branch --ignore-submodules=dirty`, `-uno` when
  `DISABLE_UNTRACKED_FILES_DIRTY=true` or `CUSTOM_GIT_UNTRACKED=false`. 3 git calls total
  (rev-parse, status, log for `--wip--`). Previous result is kept while PWD is unchanged.
- **Clock** = `%D{%H:%M:%S}`, left unexpanded in `_custom_line1` so `zle reset-prompt` in the
  `line-finish` hook re-stamps it with the command's start time; the next prompt shows the
  end time.
- **Right alignment:** `_custom_render` expands with `${(%)...}`, strips `\e[...m`, counts with
  `${(m)#...}`, fills with `─` up to `COLUMNS - 1`, drops the clock if too narrow.
  Pitfall that caused a real bug: don't strip prompt codes with a `%[BSUbfksu]` pattern before
  expanding, it also eats the `%S` (seconds) inside `%D{...}`.
- `zsh/nearcolor` is loaded when `COLORTERM` isn't truecolor, mapping hex to 256 colors.
- `VIRTUAL_ENV_DISABLE_PROMPT=1` is exported so venv doesn't prepend `(name)` itself.
- `GIT_OPTIONAL_LOCKS=0` in the worker: never take `index.lock`, so it can't race the user's own
  git commands. `git status` failing (inside `.git`, bare repo) means: print nothing.
- Branch names, paths and env names get `%` escaped to `%%` so they can't inject prompt codes.
- `_custom_git_start` kills any still-running worker first (a newer prompt makes it stale).
- The `bg:%j` entry is a prompt conditional; `_custom_precmd` drops extras that expand to nothing.
- `_custom_line_finish` only acts when `$CONTEXT == start` (not continuation lines or `vared`).

## tmux (`tmux/tmux.conf`, `tmux/custom.tmux`)

```
[main] 1:~ [2:nvim] 3:themes                         [PREFIX] [copy-mode] [SYNC] hostname
```
- Keep `custom.tmux` appearance-only (shareable); behavior goes in `tmux.conf`;
  per-machine overrides go in `~/.config/tmux/local.conf` (sourced last with `-q`, not in repo).
- No Nerd Font glyphs and no `#(...)` shell commands in the status line; `status-interval 0`
  because nothing is time-based.
- Theme uses tmux 3.2+ `%hidden CUSTOM_*` variables for the palette; adds
  `terminal-features ",*256col*:RGB"`. Status: `[session]` (orange while prefix held),
  windows (current bracketed), right side shows `[PREFIX] [copy-mode] [SYNC]` when active, then `#h`.
  Window list: current window bracketed and bright, others dim with spaces where the brackets
  would be (so the list doesn't shift); ` Z` = zoomed, yellow = activity, red = bell.
  Window names: `automatic-rename-format` = folder name (`~` for home) when the shell is idle,
  else the running program, max 20 columns; tmux reads this from /proc itself (no forks).
  Renaming a window by hand turns automatic-rename off for that window (name stays pinned).

  Palette (`%hidden` vars in `custom.tmux`):

  | Var | Hex | Kanagawa | Used for |
  |---|---|---|---|
  | CUSTOM_LINE | `#54546D` | sumiInk4 | borders, brackets |
  | CUSTOM_DIM | `#727169` | fujiGray | inactive windows, hostname |
  | CUSTOM_FG | `#DCD7BA` | fujiWhite | current window |
  | CUSTOM_ACCENT | `#7E9CD8` | crystalBlue | session, active pane border, clock mode |
  | CUSTOM_ALERT | `#FFA066` | surimiOrange | prefix held, current search match |
  | CUSTOM_MODE | `#957FB8` | oniViolet | copy / view mode |
  | CUSTOM_ERROR | `#FF5D62` | peachRed | bell, synchronized panes |
  | CUSTOM_ACTIVITY | `#C0A36E` | boatYellow2 | window activity |
  | CUSTOM_MSG | `#E6C384` | carpYellow | messages, command prompt |
  | CUSTOM_SEL | `#2D4F67` | waveBlue2 | copy-mode selection, search matches |

- Behavior: prefix `C-Space` (`C-b` unbound), `M-h/j/k/l` pane moves (no prefix), `prefix h/j/k/l`,
  `prefix H/J/K/L` resize (repeatable), `|`/`-`/`%`/`"` splits and `c` in current path,
  `prefix S` sync panes, `prefix r` rename (pre-filled), `prefix R` reload,
  vi copy mode `v`/`C-v`/`y`, copies go to `wl-copy` when on Wayland.
  Mouse: drag / double / triple click copy with `copy-pipe-no-clear` (stays in place, no jump
  to bottom); wheel 3 lines. No tpm/plugins (removed on purpose: startup cost, missing on new machines).
  `history-limit 50000` (was 9999999; RAM on the laptop).
- Why some settings exist: `escape-time 10` (default 500ms makes Esc lag in vim);
  `focus-events on` (nvim notices pane focus); `base-index 1` / `pane-base-index 1` /
  `renumber-windows on`; `bind C-Space send-prefix` (press twice to send it to the program);
  `wl-copy` is set as `copy-command` only when `$WAYLAND_DISPLAY` is set, otherwise copies use
  the terminal's OSC 52 clipboard; the mouse bindings replace tmux's `copy-pipe-and-cancel`
  (which leaves copy mode and jumps to the bottom) with `copy-pipe-no-clear`; `q`/Esc leaves
  copy mode, a click clears the selection.
- A reload (`prefix R`) does not restore tmux defaults that were unbound/changed earlier; when a
  change removes a setting, set it back explicitly (see `window-style default`) or restart tmux.

## install.sh

Bash, `set -uo pipefail` (no `-e`: parts are independent). zsh and tmux parts each skip when the
program is missing, warn on old versions (zsh < 5.7, tmux < 3.2), and record ok/skipped/FAILED;
prints a summary and next steps; exit 1 only on failure. Real files at targets are moved to
`<target>.bak.<timestamp>`, symlinks replaced; an existing `~/.tmux.conf` is moved aside too
because tmux reads it instead of `~/.config/tmux/tmux.conf`. It never edits `~/.zshrc`.

## Testing (what worked)

- Never touch the owner's live tmux: use separate sockets, e.g.
  `tmux -L test -f ~/.config/tmux/tmux.conf new-session -d -x 100 -y 30 'zsh -i'`, drive with
  `send-keys`, read with `capture-pane -p` (`-e` to see color escapes), then `kill-server`.
- Prompt rendering in a real interactive zsh: the tmux approach above, after `omz theme use custom`.
- Git states: scratch repos (with a bare "remote") to produce ahead/behind, merge/rebase conflicts.
- install.sh: `env -i HOME=<fake home> PATH=<dir without zsh/tmux symlinks> bash install.sh`.
- The agent's Bash tool runs **zsh**: `$var` isn't word-split (use functions, not `T="tmux -L x"`),
  and a local named `path` clobbers `PATH`.
