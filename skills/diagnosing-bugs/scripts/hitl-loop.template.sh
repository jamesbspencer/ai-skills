#!/usr/bin/env bash
# Human-in-the-loop reproduction loop.
# Copy this file, edit the steps below, and run it.
# The agent runs the script; the user follows prompts in their terminal.
#
# Usage:
#   bash hitl-loop.template.sh
#
# Two helpers:
#   step "<instruction>"          → show instruction, wait for Enter
#   capture VAR "<question>"      → show question, read response into VAR
#
# At the end, captured values are printed as KEY=VALUE for the agent to parse.
#
# `capture` prints its value back to the terminal, where the agent reads it,
# so capture observations, and leave signing in to the user as a `step`.

set -euo pipefail

step() {
  printf '\n>>> %s\n' "$1"
  read -r -p "    [Enter when done] " _ || { printf 'Aborted (EOF).\n' >&2; exit 1; }
}

capture() {
  local _var="$1" _question="$2" _answer
  [[ "$_var" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || {
    printf 'Invalid variable name: %s\n' "$_var" >&2
    return 1
  }
  printf '\n>>> %s\n' "$_question"
  read -r -p "    > " _answer || { printf 'Aborted (EOF).\n' >&2; exit 1; }
  printf -v "$_var" '%s' "$_answer"
}

# --- edit below ---------------------------------------------------------

step "Open the app at http://localhost:3000 and sign in."

capture ERRORED "Click the 'Export' button. Did it throw an error? (y/n)"

capture ERROR_MSG "Paste the error message (or 'none'):"

# --- edit above ---------------------------------------------------------

printf '\n--- Captured ---\n'
printf 'ERRORED=%s\n' "$ERRORED"
printf 'ERROR_MSG=%s\n' "$ERROR_MSG"
