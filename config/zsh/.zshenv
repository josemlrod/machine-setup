[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
# >>> agent review gate (managed by machine-setup/agents/install.py) >>>
# Cursor's agent shells set CURSOR_AGENT, and OpenCode's bash tool sets
# OPENCODE_SESSION_ID. In those shells, point git's hooks at the review gate.
# Your own terminals, including OpenCode's terminal panel, don't set either.
if [ -n "${CURSOR_AGENT:-}${OPENCODE_SESSION_ID:-}" ]; then
  export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0="$HOME/.agents/git-hooks"
fi
# <<< agent review gate <<<
