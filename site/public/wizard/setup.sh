#!/bin/sh
# Bluejay SDK setup. Starts the coding agent installed on this machine with the Bluejay setup prompt.
# Usage: curl -fsSL https://docs.getbluejay.ai/wizard/setup.sh | sh
#        curl -fsSL https://docs.getbluejay.ai/wizard/setup.sh | sh -s -- --simulations --python
set -eu

PROMPT_URL="${BLUEJAY_PROMPT_URL:-https://docs.getbluejay.ai/wizard/prompt.md}"
API_KEYS_URL="https://app.getbluejay.ai/settings/api-keys"
MANUAL_URL="https://docs.getbluejay.ai/sdk/overview#install-manually"
SUPPORTED_AGENTS="claude codex cursor-agent gemini"

say() { printf '%s\n' "$*"; }
die() { printf 'bluejay setup: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<EOF
Bluejay SDK setup

Options:
  --observability     only trace production conversations
  --simulations       only add a script that runs a Bluejay simulation
  --python, --node    pick the SDK language instead of detecting it
  --agent NAME        use this coding agent: claude, codex, cursor-agent or gemini
  -y, --yes           skip the confirmation
  -h, --help          show this help

No coding agent? Set up by hand: $MANUAL_URL
EOF
}

find_agent() {
  for candidate in $SUPPORTED_AGENTS; do
    if command -v "$candidate" >/dev/null 2>&1; then
      printf '%s' "$candidate"
      return 0
    fi
  done
  return 1
}

open_url() {
  if command -v open >/dev/null 2>&1; then open "$1" >/dev/null 2>&1 || true
  elif command -v xdg-open >/dev/null 2>&1; then xdg-open "$1" >/dev/null 2>&1 || true
  fi
}

has_api_key() {
  [ -n "${BLUEJAY_API_KEY:-}" ] || grep -qs '^BLUEJAY_API_KEY=.' .env
}

save_api_key() {
  say "Create an API key at $API_KEYS_URL"
  open_url "$API_KEYS_URL"
  stty -echo
  printf 'Paste your Bluejay API key (hidden): '
  read -r api_key || api_key=""
  stty echo
  printf '\n'
  [ -n "$api_key" ] || die "no API key entered"
  printf 'BLUEJAY_API_KEY=%s\n' "$api_key" >> .env
  # the key must never be committed
  if [ -d .git ] && ! grep -qsx '.env' .gitignore; then
    printf '.env\n' >> .gitignore
    say "Saved the key to .env and added .env to .gitignore."
  else
    say "Saved the key to .env."
  fi
}

scope_note() {
  note=""
  if [ -n "$goals" ]; then
    note="Only do these goals from \"What I want\":$goals."
  fi
  if [ -n "$language" ]; then
    note="$note Use the $language SDK."
  fi
  [ -z "$note" ] || printf '\n## Scope for this run\n\n%s\n' "$note"
}

start_agent() {
  case "$agent" in
    claude) exec claude "$prompt" ;;
    codex) exec codex "$prompt" ;;
    cursor-agent) exec cursor-agent "$prompt" ;;
    gemini) exec gemini --prompt-interactive "$prompt" ;;
    *) die "unsupported agent: $agent (use one of: $SUPPORTED_AGENTS)" ;;
  esac
}

main() {
  goals=""
  language=""
  agent=""
  skip_confirm=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --observability) goals="$goals observability" ;;
      --simulations) goals="$goals simulations" ;;
      --python) language="Python" ;;
      --node) language="Node.js" ;;
      --agent) [ $# -ge 2 ] || die "--agent needs a name"; agent="$2"; shift ;;
      -y|--yes) skip_confirm=1 ;;
      -h|--help) usage; exit 0 ;;
      *) usage >&2; die "unknown option: $1" ;;
    esac
    shift
  done

  command -v curl >/dev/null 2>&1 || die "curl is required"
  # piped through sh, stdin is this script, so prompts and the agent read the terminal instead
  if [ ! -t 0 ]; then
    if (exec </dev/tty) 2>/dev/null; then exec </dev/tty
    else die "run this from an interactive terminal"
    fi
  fi

  if [ -z "$agent" ]; then
    agent="$(find_agent)" || {
      say "No coding agent found. Install Claude Code, Codex, Cursor CLI or Gemini CLI, or set up by hand:"
      say "  $MANUAL_URL"
      exit 1
    }
  elif ! command -v "$agent" >/dev/null 2>&1; then
    die "$agent is not installed"
  fi

  say "Bluejay will start $agent in $(pwd) to add the SDK. $agent asks before it changes files."
  if [ -z "$skip_confirm" ]; then
    printf 'Continue? [Y/n] '
    read -r answer || answer="n"
    case "$answer" in [nN]*) say "Stopped."; exit 0 ;; esac
  fi

  has_api_key || save_api_key

  prompt="$(curl -fsSL "$PROMPT_URL")" || die "could not download the setup prompt from $PROMPT_URL"
  prompt="$prompt$(scope_note)"
  start_agent
}

main "$@"
