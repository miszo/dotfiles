# Window and pane helpers that work in tmux and in Rex, and dev_layout, which builds
# a project's windows with them. sesh (startup_command) and Rex's Open Project type
# the dev_layout call into the session's shell.
#
# Every helper takes an optional directory; relative paths resolve against $PWD.
#   mux_rename NAME              rename the current window
#   mux_window NAME [DIR]        add a window in the background; prints its pane ID
#   mux_split PANE right|below [DIR]
#                                split PANE without taking focus; prints the new pane ID
#   dev_layout [-d DIR] LAYOUT [PANE_DIR...]
#                                cd to DIR, name this window "editor", add the LAYOUT
#                                window (shell, server or servers) with one directory
#                                per pane (servers: left, top right, bottom right),
#                                then start nvim here

function _mux_backend {
  if [[ -n "$TMUX" ]]; then
    print tmux
  elif [[ -n "$REX_BLOCK" ]]; then
    print rex
  else
    print -u2 "mux: not inside tmux or Rex"
    return 1
  fi
}

function _mux_rex {
  "${REX_BIN_DIR:+$REX_BIN_DIR/}rex" "$@"
}

# Absolute path of $1, or $PWD when empty.
function _mux_dir {
  local dir="${1:-$PWD}"
  dir="${dir/#\~/$HOME}"
  print -r -- "${dir:a}"
}

function mux_rename {
  local backend
  backend=$(_mux_backend) || return 1
  case $backend in
    tmux) tmux rename-window "$1" ;;
    rex) _mux_rex window rename "$1" >/dev/null ;;
  esac
}

function mux_window {
  local name="$1" dir backend
  dir=$(_mux_dir "$2")
  backend=$(_mux_backend) || return 1
  case $backend in
    tmux) tmux new-window -d -P -F '#{pane_id}' -n "$name" -c "$dir" ;;
    rex) _mux_rex window new "$name" -c "$dir" --focus=false --json | jq -r '.block_ids[0]' ;;
  esac
}

function mux_split {
  local pane="$1" direction="$2" dir backend
  dir=$(_mux_dir "$3")
  backend=$(_mux_backend) || return 1
  case $direction in
    right | below) ;;
    *)
      print -u2 "mux_split: direction must be right or below"
      return 1
      ;;
  esac
  case $backend in
    tmux)
      local flag=-h
      [[ $direction == below ]] && flag=-v
      tmux split-window -d -P -F '#{pane_id}' -t "$pane" "$flag" -c "$dir"
      ;;
    rex)
      _mux_rex split -b "$pane" --split="$direction" --focus=false -c "$dir" --json | jq -r '.block_ids[0]'
      ;;
  esac
}

function dev_layout {
  local base=""
  if [[ "$1" == -d ]]; then
    base="$2"
    shift 2
  fi
  local layout="${1:-shell}"
  shift
  case $layout in
    shell | server | servers) ;;
    *)
      print -u2 "dev_layout: unknown layout '$layout' (shell, server or servers)"
      return 1
      ;;
  esac
  _mux_backend >/dev/null || return 1
  if [[ -n "$base" ]]; then
    cd "$(_mux_dir "$base")" || return 1
  fi
  # Pane directories, resolved now so relative paths mean relative to the base.
  local -a dirs
  local d
  for d in "$@"; do
    dirs+=("$(_mux_dir "$d")")
  done

  mux_rename editor || return 1
  local first right
  first=$(mux_window "$layout" "${dirs[1]}") || return 1
  if [[ $layout == servers ]]; then
    right=$(mux_split "$first" right "${dirs[2]}") || return 1
    mux_split "$right" below "${dirs[3]}" >/dev/null || return 1
  fi
  nvim
}
