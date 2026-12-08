# custom tmux theme

# --- palette (Kanagawa wave) ---
%hidden CUSTOM_LINE="#54546d"
%hidden CUSTOM_DIM="#727169"
%hidden CUSTOM_FG="#dcd7ba"
%hidden CUSTOM_ACCENT="#7e9cd8"
%hidden CUSTOM_ALERT="#ffa066"
%hidden CUSTOM_MODE="#957fb8"
%hidden CUSTOM_ERROR="#ff5d62"
%hidden CUSTOM_ACTIVITY="#c0a36e"
%hidden CUSTOM_MSG="#e6c384"
%hidden CUSTOM_SEL="#2d4f67"

# --- truecolor ---
set -s terminal-features[100] "*256col*:RGB"

# --- status line ---
set -g status on
set -g status-position bottom
set -g status-justify left
set -g status-interval 0
set -g status-style "bg=default,fg=$CUSTOM_DIM"

set -g status-left-length 40
set -g status-left "#[fg=$CUSTOM_LINE][#{?client_prefix,#[fg=$CUSTOM_ALERT],#[fg=$CUSTOM_ACCENT]}#[bold]#S#[nobold,fg=$CUSTOM_LINE]] "

set -g status-right-length 80
set -g status-right "\
#{?client_prefix,#[fg=$CUSTOM_LINE][#[fg=$CUSTOM_ALERT#,bold]PREFIX#[nobold#,fg=$CUSTOM_LINE]] ,}\
#{?pane_in_mode,#[fg=$CUSTOM_LINE][#[fg=$CUSTOM_MODE#,bold]#{pane_mode}#[nobold#,fg=$CUSTOM_LINE]] ,}\
#{?pane_synchronized,#[fg=$CUSTOM_LINE][#[fg=$CUSTOM_ERROR#,bold]SYNC#[nobold#,fg=$CUSTOM_LINE]] ,}\
#[fg=$CUSTOM_DIM]#h"

# --- window names ---
set -g automatic-rename on
set -g automatic-rename-format "#{=20:#{?#{m/r:^-?(zsh|bash|sh|fish)$,#{pane_current_command}},#{?#{==:#{pane_current_path},$HOME},~,#{b:pane_current_path}},#{?#{==:#{pane_current_command},ssh},#{?#{m:*@*,#{pane_title}},#{s/^[^@]*@([^ #:]+).*$/\\1/:pane_title},#{s/^.* //:pane_title}},#{pane_current_command}}}}"

# --- window list ---
set -g window-status-separator ""
set -g window-status-format " #I:#W#{?window_zoomed_flag, Z,} "
set -g window-status-current-format "#[fg=$CUSTOM_LINE][#[fg=$CUSTOM_FG,bold]#I:#W#{?window_zoomed_flag, Z,}#[nobold,fg=$CUSTOM_LINE]]"
set -g window-status-style "fg=$CUSTOM_DIM"
set -g window-status-current-style "fg=$CUSTOM_FG"
set -g window-status-activity-style "fg=$CUSTOM_ACTIVITY"
set -g window-status-bell-style "fg=$CUSTOM_ERROR,bold"

# --- panes ---
set -g pane-border-lines single
set -g pane-border-style "fg=$CUSTOM_LINE"
set -g pane-active-border-style "fg=$CUSTOM_ACCENT"
set -g window-style default
set -g window-active-style default
set -g display-panes-colour "$CUSTOM_DIM"
set -g display-panes-active-colour "$CUSTOM_ACCENT"

# --- messages, copy mode, popups ---
set -g message-style "bg=default,fg=$CUSTOM_MSG"
set -g message-command-style "bg=default,fg=$CUSTOM_MSG"
set -g mode-style "bg=$CUSTOM_SEL,fg=$CUSTOM_FG"
set -g copy-mode-match-style "bg=$CUSTOM_SEL,fg=$CUSTOM_FG"
set -g copy-mode-current-match-style "bg=$CUSTOM_ALERT,fg=#1f1f1f"
set -g popup-border-style "fg=$CUSTOM_LINE"
set -g menu-border-style "fg=$CUSTOM_LINE"
set -g clock-mode-colour "$CUSTOM_ACCENT"
