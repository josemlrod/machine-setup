# Coding agents, the review setup in agents/, and third-party skills.
SKILL_AGENTS=(claude-code opencode codex)

step_agents() {
  if have opencode; then ok "opencode"; else
    run_installer OpenCode https://opencode.ai/v2/install bash --no-modify-path
  fi
  if have claude; then ok "claude"; else
    run_installer "Claude Code" https://claude.ai/install.sh bash
  fi
  if have codex; then ok "codex"; else
    CODEX_NON_INTERACTIVE=1 run_installer Codex https://chatgpt.com/codex/install.sh sh
  fi
  if have agy; then ok "agy"; else
    run_installer Antigravity https://antigravity.google/cli/install.sh bash
  fi

  needs python3 npx || return "$NEEDS_RC"
  # No "${args[@]}" here: bash 3.2 (macOS) treats an empty array as unbound under set -u.
  if [[ $DRY_RUN == 1 ]]; then
    python3 "$REPO/agents/install.py" --dry-run
  else
    python3 "$REPO/agents/install.py"
  fi

  local source skills skill missing gone=()
  while read -r source skills; do
    missing=()
    for skill in $skills; do
      if [[ -e $HOME/.agents/skills/$skill ]]; then ok "skill $skill"; else missing+=("$skill"); fi
    done
    if ((${#missing[@]})); then
      # </dev/null: npx reads stdin, which would swallow the rest of skills.txt.
      # env -u: agent shells set core.hooksPath through GIT_CONFIG_*, and the skills
      # CLI's git library refuses to clone while it's set. The clone only needs to
      # download files, so it doesn't need the review gate's hooks.
      # || warn: one failed source shouldn't stop the rest; the check below names what's missing.
      run env -u GIT_CONFIG_COUNT -u GIT_CONFIG_KEY_0 -u GIT_CONFIG_VALUE_0 \
        npx -y skills add "$source" -g -y --skill "${missing[@]}" --agent "${SKILL_AGENTS[@]}" </dev/null ||
        warn "npx skills add $source failed"
      [[ $DRY_RUN == 1 ]] && continue
      for skill in "${missing[@]}"; do
        [[ -e $HOME/.agents/skills/$skill ]] || gone+=("$source/$skill")
      done
    fi
  done < <(read_list "$REPO/skills.txt")
  if ((${#gone[@]})); then
    fail "these skills didn't install; see the errors above, or update skills.txt if they were renamed upstream: ${gone[*]}"
  fi
}

status_agents() {
  local cmd source skills skill
  for cmd in opencode claude codex agy; do
    if have "$cmd"; then ok "$cmd"; else warn "$cmd missing"; fi
  done
  while read -r source skills; do
    for skill in $skills; do
      [[ -e $HOME/.agents/skills/$skill ]] || warn "skill $skill missing"
    done
  done < <(read_list "$REPO/skills.txt")
}
