# custom zsh theme

autoload -Uz add-zsh-hook add-zle-hook-widget
setopt prompt_subst

[[ $COLORTERM == (truecolor|24bit) ]] || zmodload zsh/nearcolor 2>/dev/null

# --- colors (Kanagawa wave) ---
typeset -gA custom_colors
() {
  local -A defaults=(
    line      '#54546D'
    dim       '#727169'
    path      '#7E9CD8'
    clean     '#98BB6C'
    dirty     '#E46876'
    sync      '#7FB4CA'
    staged    '#98BB6C'
    modified  '#E6C384'
    untracked '#957FB8'
    error     '#FF5D62'
    alert     '#FFA066'
    env       '#7AA89F'
    jobs      '#C0A36E'
  )
  local k
  for k in ${(k)defaults}; do
    : ${custom_colors[$k]:=${defaults[$k]}}
  done
}

export VIRTUAL_ENV_DISABLE_PROMPT=1
typeset -g CUSTOM_PATH=${CUSTOM_PATH:-dir}

# --- state ---
typeset -g  _custom_line1=""
typeset -g  _custom_extras=""
typeset -g  _custom_git=""
typeset -g  _custom_git_pwd=""
typeset -gi _custom_git_fd=0
typeset -gi _custom_git_pid=0

# --- user@host ---
typeset -g _custom_host=""
if (( EUID == 0 )); then
  _custom_host="%B%F{${custom_colors[error]}}%n@%m%b%F{${custom_colors[line]}}:"
elif [[ -n $SSH_CONNECTION$SSH_CLIENT$SSH_TTY ]]; then
  _custom_host="%F{${custom_colors[alert]}}%n@%m%F{${custom_colors[line]}}:"
fi

# --- git (async worker) ---
_custom_git_worker() {
  emulate -L zsh
  export GIT_OPTIONAL_LOCKS=0

  local gitdir out
  gitdir=$(git rev-parse --git-dir 2>/dev/null) || return 0

  local -a args=( status --porcelain=v2 --branch --ignore-submodules=dirty )
  [[ $DISABLE_UNTRACKED_FILES_DIRTY == true || $CUSTOM_GIT_UNTRACKED == false ]] && args+=( -uno )
  out=$(git $args 2>/dev/null) || return 0

  local line head oid
  local -i ahead=0 behind=0 staged=0 modified=0 untracked=0 conflicts=0
  for line in ${(f)out}; do
    case $line in
      ('# branch.oid '*)  oid=${line#\# branch.oid } ;;
      ('# branch.head '*) head=${line#\# branch.head } ;;
      ('# branch.ab '*)   line=${line#\# branch.ab +}
                          ahead=${line%% *}; behind=${line##*-} ;;
      ([12]' '*)          [[ ${line[3]} != . ]] && staged+=1
                          [[ ${line[4]} != . ]] && modified+=1 ;;
      ('u '*)             conflicts+=1 ;;
      ('? '*)             untracked+=1 ;;
    esac
  done

  # in-progress operation
  local state step total
  if [[ -d $gitdir/rebase-merge ]]; then
    state=REBASE
    step=$(<$gitdir/rebase-merge/msgnum) total=$(<$gitdir/rebase-merge/end)
    head=$(<$gitdir/rebase-merge/head-name)
  elif [[ -d $gitdir/rebase-apply ]]; then
    step=$(<$gitdir/rebase-apply/next) total=$(<$gitdir/rebase-apply/last)
    if [[ -f $gitdir/rebase-apply/rebasing ]]; then
      state=REBASE; head=$(<$gitdir/rebase-apply/head-name)
    elif [[ -f $gitdir/rebase-apply/applying ]]; then
      state=AM
    else
      state=AM/REBASE
    fi
  elif [[ -f $gitdir/MERGE_HEAD ]];       then state=MERGING
  elif [[ -f $gitdir/CHERRY_PICK_HEAD ]]; then state=CHERRY-PICK
  elif [[ -f $gitdir/REVERT_HEAD ]];      then state=REVERT
  elif [[ -f $gitdir/BISECT_LOG ]];       then state=BISECT
  fi 2>/dev/null
  head=${head#refs/heads/}

  [[ $head == '(detached)' ]] && head="@${oid[1,7]}"
  head=${head//\%/%%}

  # output
  local -A c=( ${(kv)custom_colors} )
  local s="%F{$c[line]}["
  [[ $(git -c log.showSignature=false log -1 --format=%s 2>/dev/null) == *--wip--* ]] &&
    s+="%B%F{$c[alert]}WIP%b "

  local color=$c[clean]
  (( staged + modified + untracked + conflicts )) && color=$c[dirty]
  s+="%F{$color}$head"

  local ab=""
  (( ahead ))  && ab+="↑$ahead"
  (( behind )) && ab+="↓$behind"
  [[ -n $ab ]]     && s+=" %F{$c[sync]}$ab"
  (( staged ))     && s+=" %F{$c[staged]}+$staged"
  (( modified ))   && s+=" %F{$c[modified]}~$modified"
  (( untracked ))  && s+=" %F{$c[untracked]}?$untracked"
  (( conflicts ))  && s+=" %F{$c[error]}!$conflicts"
  s+="%F{$c[line]}]"

  [[ -n $state ]] && s+="─[%B%F{$c[alert]}$state${step:+ $step/$total}%b%F{$c[line]}]"

  print -r -- "$s"
}

_custom_git_stop() {
  (( _custom_git_fd )) || return 0
  zle -F $_custom_git_fd 2>/dev/null
  exec {_custom_git_fd}<&-
  kill $_custom_git_pid 2>/dev/null
  _custom_git_fd=0
}

_custom_git_start() {
  _custom_git_stop
  exec {_custom_git_fd}< <(_custom_git_worker)
  _custom_git_pid=$!
  zle -F $_custom_git_fd _custom_git_done
}

_custom_git_done() {
  local fd=$1 out
  IFS= read -r -u $fd out
  zle -F $fd
  exec {fd}<&-
  (( fd == _custom_git_fd )) && _custom_git_fd=0

  [[ $out == $_custom_git ]] && return
  _custom_git=$out
  _custom_render
  zle reset-prompt
}

# --- prompt ---
_custom_path() {
  local p=${(%):-%~}
  local leaf=${p:t} parent=""
  if [[ $p == / ]]; then
    leaf=/
  elif [[ $p == */* && $CUSTOM_PATH == full ]]; then
    parent=${p%/*}/
  fi
  REPLY="%F{${custom_colors[dim]}}${parent//\%/%%}%B%F{${custom_colors[path]}}${leaf//\%/%%}%b"
}

_custom_render() {
  local l=${custom_colors[line]}
  _custom_path
  _custom_line1="%F{$l}┌─[${_custom_host}${REPLY}%F{$l}]"
  [[ -n $_custom_git ]] && _custom_line1+="─${_custom_git}"
  [[ -n $_custom_extras ]] && _custom_line1+="%F{$l}─${_custom_extras}"
}

_custom_precmd() {
  local -a extras

  # python / conda env
  if [[ -n $VIRTUAL_ENV ]]; then
    local name=${VIRTUAL_ENV:t}
    [[ $name == (.|)venv ]] && name=${VIRTUAL_ENV:h:t}
    extras+=( "%F{${custom_colors[env]}}py:${name//\%/%%}" )
  elif [[ -n $CONDA_DEFAULT_ENV && $CONDA_DEFAULT_ENV != base ]]; then
    extras+=( "%F{${custom_colors[env]}}conda:${CONDA_DEFAULT_ENV//\%/%%}" )
  fi

  # background jobs
  extras+=( "%(1j.%F{${custom_colors[jobs]}}bg:%j.)" )

  local -a shown
  local e
  for e in $extras; do
    [[ -n ${(%)e} ]] && shown+=( $e )
  done
  _custom_extras=${shown:+ ${(j: :)shown}}

  # git
  if [[ $PWD != $_custom_git_pwd ]]; then
    _custom_git=""
    _custom_git_pwd=$PWD
  fi
  _custom_git_start

  _custom_render
  PROMPT=$_custom_prompt_full
}

custom-path-toggle() {
  [[ $CUSTOM_PATH == full ]] && CUSTOM_PATH=dir || CUSTOM_PATH=full
  _custom_render
  zle reset-prompt
}
zle -N custom-path-toggle

# transient prompt
_custom_line_finish() {
  [[ $CONTEXT == start ]] || return 0
  PROMPT=$_custom_prompt_transient
  zle reset-prompt
}

typeset -g _custom_prompt_full='${_custom_line1}%f
%F{${custom_colors[line]}}└─%(?.%F{${custom_colors[clean]}}.%F{${custom_colors[error]}})%B$%b%f '
typeset -g _custom_prompt_transient='%F{${custom_colors[line]}}──[%B%F{${custom_colors[path]}}%1~%b%F{${custom_colors[line]}}]─[%F{${custom_colors[dim]}}%D{%H:%M:%S}%F{${custom_colors[line]}}]─%(?.%F{${custom_colors[clean]}}.%F{${custom_colors[error]}})%B$%b%f '

# --- hooks ---
add-zsh-hook precmd _custom_precmd
add-zle-hook-widget line-finish _custom_line_finish
bindkey '^[o' custom-path-toggle

PROMPT=$_custom_prompt_full
