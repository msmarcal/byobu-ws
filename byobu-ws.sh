#!/bin/bash
#
# byobu-setup.sh — Provision a reproducible byobu/tmux workspace.
#
# Author: Marcelo Marcal <marcelo.marcal@canonical.com>
#
# Self-contained: scp to a remote host and run. Builds a named session with a
# fixed window/pane layout and disables the runtime/return-code prompt elements.
#
# Layout produced:
#   window 0: deploy
#   window 1: editing
#   window 2: debug
#   window 3: infras (three even-vertical panes)
#   window 4: scratch
#
# `set -e` aborts on a hard failure rather than building a half-configured
# session.
set -e

# ---------------------------------------------------------------------------
# Session name
# ---------------------------------------------------------------------------
SESSION="${1:-msmarcal}"

# ---------------------------------------------------------------------------
# 0. Install kitty-terminfo only when the connecting terminal is Kitty.
#    Kitty propagates TERM=xterm-kitty over SSH, so we gate the install on
#    that value. dpkg-query checks the package state directly: -W prints a
#    line only if the package is known, and -f exposes its install Status.
#    We treat "install ok installed" as already-present and skip; anything
#    else triggers the install.
# ---------------------------------------------------------------------------
if [[ "$TERM" == "xterm-kitty" ]]; then
  if dpkg-query -W -f='${Status}' kitty-terminfo 2>/dev/null | grep -q "install ok installed"; then
    echo "kitty-terminfo already installed; skipping."
  else
    echo "Installing kitty-terminfo..."
    sudo apt install -y kitty-terminfo
  fi

  # Make the current shell resolve the terminal WITHOUT a reconnect.
  # `tput init` forces an immediate re-resolution of $TERM against the
  # now-updated database. If xterm-kitty still isn't resolvable for any
  # reason, fall back to a TERM every system has rather than emit garbage.
  export TERM=xterm-kitty
  tput init 2>/dev/null || export TERM=xterm-256color
else
  echo "Not running under Kitty; skipping kitty-terminfo."
fi
# ---------------------------------------------------------------------------
# 1. Force Ctrl-a as the byobu escape key (screen-style) with no interactive
#    prompt, and select tmux as the backend.
# ---------------------------------------------------------------------------
mkdir -p ~/.byobu
echo "BYOBU_CTRL_A=screen" >~/.byobu/keybindings
byobu-select-backend tmux

# ---------------------------------------------------------------------------
# 2. Tear down any pre-existing session so we always start from a clean state.
#    Errors are swallowed because on a fresh machine nothing exists to kill.
# ---------------------------------------------------------------------------
byobu kill-session -t "${SESSION}" 2>/dev/null || true
pkill -f "screen.*${SESSION}" 2>/dev/null || true

# ---------------------------------------------------------------------------
# 3. Disable the runtime (time) and status (return-code) prompt elements
#    BEFORE attaching.
#
#    `grep -qF ... || echo` keeps it idempotent (no duplicate lines on reruns).
# ---------------------------------------------------------------------------
PROMPT_FILE=~/.byobu/prompt
touch "${PROMPT_FILE}"

grep -qF 'byobu_prompt_runtime() { return; }' "${PROMPT_FILE}" ||
  echo 'byobu_prompt_runtime() { return; }' >>"${PROMPT_FILE}"
grep -qF 'byobu_prompt_status() { return; }' "${PROMPT_FILE}" ||
  echo 'byobu_prompt_status() { return; }' >>"${PROMPT_FILE}"

# Re-source so the CURRENT shell adopts the no-ops immediately.
# Guarded so a sourcing error doesn't abort the whole script.
# shellcheck disable=SC1090
source "${PROMPT_FILE}" 2>/dev/null || true

# ---------------------------------------------------------------------------
# 4. Set the default terminal for the tmux/byobu config.
# ---------------------------------------------------------------------------
if [[ "$TERM" == "xterm-kitty" ]]; then
  echo 'set -g default-terminal "xterm-kitty"' >~/.byobu/.tmux.conf
else
  echo 'set -g default-terminal "xterm-256color"' >~/.byobu/.tmux.conf
fi

# ---------------------------------------------------------------------------
# 5. Build the session and its windows.
# ---------------------------------------------------------------------------
byobu new-session -d -s "${SESSION}" -n deploy
byobu new-window -t "${SESSION}":1 -n editing
byobu new-window -t "${SESSION}":2 -n debug
byobu new-window -t "${SESSION}":3 -n infras
byobu new-window -t "${SESSION}":4 -n scratch

# ---------------------------------------------------------------------------
# 6. Split window 3 ("infras") into three evenly-stacked vertical panes.
#    The ";" tokens chain tmux commands in a single invocation.
# ---------------------------------------------------------------------------
byobu split-window -t "${SESSION}":3 ";" \
  split-window -t "${SESSION}":3 ";" \
  select-layout -t "${SESSION}":3 even-vertical

# ---------------------------------------------------------------------------
# 7. Focus the first window and attach.
# ---------------------------------------------------------------------------
byobu select-window -t "${SESSION}":0
byobu attach-session -t "${SESSION}"
