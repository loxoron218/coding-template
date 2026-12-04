# Zed terminal project resolver + pi autostart.
#
# Sourced from ~/.bashrc. Self-guarding: no-op unless interactive and
# ZED_TERM_RESOLVE (set via Zed settings.json terminal.env) or
# ZED_PI_AUTOSTART (set by the "pi here" task) is present.
#
# Behavior: file focus -> its dir; plain terminals already start there.
# Then settle on the containing project (git toplevel, staying on the same
# path chain). A focused file in a pi-task shell always lands directly in
# its project, no questions asked; a regular shell settling out of a
# subdir does the same (certain file focus). Everything else uncertain
# (panel/diff focus with no file location, container root, external dir,
# or a regular shell starting directly in a project dir) with at least
# one dirty project prompts — pi-task AND regular alike (Ctrl-C escapes
# to a clean shell); Enter stays where the shell started. Zero dirty
# stays silent. Nested task shells and non-tty shells never prompt.
# Launch pi only for the task (ZED_PI_AUTOSTART); quitting pi drops back
# to a normal shell in that terminal (no second picker).
if [[ $- == *i* && -n "${ZED_TERM_RESOLVE:-$ZED_PI_AUTOSTART}" ]]; then
  # One-shot consume of the autostart flag FIRST, before anything
  # interruptible: a Ctrl-C during the picker aborts .bashrc sourcing
  # midway, so anything after the prompt (like unsetting the flag) would
  # never run. Consuming now guarantees nested/re-sourced shells can never
  # launch a nested pi, even when sourcing is aborted. Marker remembers
  # pi-task shells so the picker only ever runs once, before the first pi
  # launch — never again after pi exits (which looked like a "post-pi
  # picker").
  _zed_pi_should_launch=0
  if [[ -n "${ZED_PI_AUTOSTART:-}" ]]; then
    export _ZED_PI_TASK_SHELL=1
    _zed_pi_should_launch=1
    unset ZED_PI_AUTOSTART
  fi
  # Task shells start at the worktree root and Zed exports ZED_DIRNAME only
  # when a file is focused; plain terminals already start in the focused
  # file's dir. Prefer the file's dir, then settle on the containing
  # project (git toplevel, staying on the same path chain).
  _zed_pi_start="$PWD"
  _zed_pi_had_focus=0
  if [ -n "$ZED_DIRNAME" ] && [ -d "$ZED_DIRNAME" ]; then
    _zed_pi_had_focus=1
    cd "$ZED_DIRNAME" || true
  fi
  if command -v git >/dev/null 2>&1; then
    _zed_pi_top="$(git rev-parse --show-toplevel 2>/dev/null || true)"
    # Task shells start at the worktree root (top within start); plain Zed
    # terminals start in the focused file's dir (start within top). Either
    # way, never leave that path chain.
    if [[ -n "$_zed_pi_top" && ( "$_zed_pi_top/" == "$_zed_pi_start/"* || "$_zed_pi_start/" == "$_zed_pi_top/"* ) ]]; then
      cd "$_zed_pi_top" || true
    fi
    unset _zed_pi_top
  fi
  # Uncertain-path scan: only when the focus gave no location (a focused
  # file in a pi-task shell, or a regular shell settling out of a
  # subdir, already placed us). Scope is the start dir — or the parent
  # for a regular shell starting directly in a project dir (real file?
  # staged view? panel fallback?), with that project as Enter default.
  # At least one dirty subproject -> prompt (both shell kinds, tty only,
  # single-shot per shell); non-tty shells just list and stay so
  # `bash -i -c` never hangs.
  if [ "$PWD" = "$_zed_pi_start" ] && [ "$_zed_pi_had_focus" -eq 0 ] && command -v git >/dev/null 2>&1; then
    _zed_pi_scope="$_zed_pi_start"
    _zed_pi_enter="stay"
    if [[ "$_zed_pi_should_launch" -eq 0 && -z "${_ZED_PI_TASK_SHELL:-}" ]] \
      && [ "$PWD" != "/" ] \
      && [ "$(git -C "$PWD" rev-parse --show-toplevel 2>/dev/null || true)" = "$PWD" ]; then
      _zed_pi_scope="$(dirname "$PWD")"
      _zed_pi_enter="${PWD##*/}"
    fi
    _zed_pi_names=()
    _zed_pi_dirs=()
    for _zed_pi_d in "$_zed_pi_scope"/*/; do
      [ -d "$_zed_pi_d" ] || continue
      _zed_pi_d="${_zed_pi_d%/}"
      if [ "$(git -C "$_zed_pi_d" rev-parse --show-toplevel 2>/dev/null || true)" = "$_zed_pi_d" ] \
        && [ -n "$(git -C "$_zed_pi_d" status --porcelain 2>/dev/null || true)" ]; then
        _zed_pi_names+=("${_zed_pi_d##*/}")
        _zed_pi_dirs+=("$_zed_pi_d")
      fi
    done
    unset _zed_pi_d
    if [ "${#_zed_pi_dirs[@]}" -ge 1 ]; then
      if [[ -t 0 && -z "${_ZED_PI_PROMPTED:-}" ]] && [[ "$_zed_pi_should_launch" -eq 1 || -z "${_ZED_PI_TASK_SHELL:-}" ]]; then
        # Single-shot per shell: even if .bashrc gets sourced twice,
        # the header can never print twice (which is what forced ^C^C).
        # Regular terminals prompt too when the path is uncertain (root,
        # external, project dir, location-less diff focus) — Ctrl-C still
        # escapes to a clean shell; nested task shells (marker set)
        # never prompt.
        export _ZED_PI_PROMPTED=1
        echo "Multiple projects have changes:"
        _zed_pi_i=1
        for _zed_pi_n in "${_zed_pi_names[@]}"; do
          printf '  %d) %s\n' "$_zed_pi_i" "$_zed_pi_n"
          _zed_pi_i=$((_zed_pi_i + 1))
        done
        unset _zed_pi_i _zed_pi_n
        # No INT trap here on purpose: with a trapped SIGINT bash restarts
        # `read` instead of failing it, swallowing the ^C. Untouched,
        # Ctrl-C aborts `read` AND the rest of .bashrc sourcing, dropping
        # straight to a clean shell (flag already consumed above, so no
        # pi and no re-prompt on re-source). Cancel via EOF (Ctrl-D) is
        # handled explicitly below and also skips pi. Enter (empty) stays
        # where the shell started; the pi-task then launches pi there.
        _zed_pi_cancelled=0
        while true; do
          read -r -p "Project (number, name/initial, Enter for ${_zed_pi_enter}): " _zed_pi_reply || { _zed_pi_cancelled=1; break; }
          [ -z "$_zed_pi_reply" ] && break
          _zed_pi_pick=""
          if [[ "$_zed_pi_reply" =~ ^[0-9]+$ ]] && [ "$_zed_pi_reply" -ge 1 ] 2>/dev/null && [ "$_zed_pi_reply" -le "${#_zed_pi_dirs[@]}" ]; then
            _zed_pi_pick="${_zed_pi_dirs[$((_zed_pi_reply-1))]}"
          else
            _zed_pi_lc="${_zed_pi_reply,,}"
            _zed_pi_n=0
            for _zed_pi_j in "${!_zed_pi_dirs[@]}"; do
              if [[ "${_zed_pi_names[$_zed_pi_j],,}" == "$_zed_pi_lc"* ]]; then
                _zed_pi_pick="${_zed_pi_dirs[$_zed_pi_j]}"
                _zed_pi_n=$((_zed_pi_n + 1))
              fi
            done
            unset _zed_pi_j
            [ "$_zed_pi_n" -ne 1 ] && _zed_pi_pick=""
          fi
          if [ -n "$_zed_pi_pick" ]; then
            cd "$_zed_pi_pick" || true
            [[ "$_zed_pi_should_launch" -eq 1 ]] && clear 2>/dev/null || true
            break
          fi
          echo "No unique match, try again (Enter for ${_zed_pi_enter})."
        done
        if [ "$_zed_pi_cancelled" -eq 1 ]; then
          _zed_pi_should_launch=0
        fi
        unset _zed_pi_reply _zed_pi_pick _zed_pi_lc _zed_pi_n _zed_pi_cancelled _zed_pi_enter
      elif [ -z "${_ZED_PI_TASK_SHELL:-}" ]; then
        echo "Dirty projects (staying in ${PWD##*/} — cd to one):"
        _zed_pi_i=1
        for _zed_pi_n in "${_zed_pi_names[@]}"; do
          printf '  %d) %s\n' "$_zed_pi_i" "$_zed_pi_n"
          _zed_pi_i=$((_zed_pi_i + 1))
        done
        unset _zed_pi_i _zed_pi_n
      fi
    fi
    unset _zed_pi_names _zed_pi_dirs
  fi
  unset _zed_pi_start _zed_pi_had_focus _zed_pi_scope _zed_pi_enter
  # Flag was already consumed (unset) at the top before the prompt, so a
  # Ctrl-C abort during `read` still leaves nested/re-sourced shells clean.
  # Launch only if the picker wasn't cancelled (EOF path sets the local
  # flag; SIGINT path aborts sourcing before reaching here anyway).
  if [[ "$_zed_pi_should_launch" -eq 1 ]] && command -v pi >/dev/null 2>&1; then
    pi || true
  fi
  unset _zed_pi_should_launch
fi
