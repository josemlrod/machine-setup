# gh extensions and git's GitHub credentials. Needs `gh auth login` first.
GH_EXTENSIONS=(dlvhdr/gh-dash github/gh-stack)

step_github() {
  needs gh || return "$NEEDS_RC"
  if ! gh auth status >/dev/null 2>&1; then
    warn "gh is not signed in. Run \`gh auth login\`, then \`./install.sh github\`"
    return 0
  fi
  ok "gh signed in"

  local installed ext
  installed=$(gh extension list 2>/dev/null)
  for ext in "${GH_EXTENSIONS[@]}"; do
    if grep -q "$ext" <<<"$installed"; then
      ok "gh extension $ext"
    else
      run gh extension install "$ext"
    fi
  done

  # `git config --global` writes to ~/.gitconfig only if it exists; otherwise to
  # ~/.config/git/config, which links to the repo. The config step creates it.
  if git config --global --get-regexp '^credential\..*helper$' >/dev/null 2>&1; then
    ok "git credential helper"
  elif [[ ! -e $HOME/.gitconfig && $DRY_RUN != 1 ]]; then
    fail "$HOME/.gitconfig is missing, so gh auth setup-git would write into the repo. Run ./install.sh config first"
  else
    run gh auth setup-git
  fi
}

status_github() {
  if gh auth status >/dev/null 2>&1; then ok "gh signed in"; else warn "gh not signed in"; fi
  local installed ext
  installed=$(gh extension list 2>/dev/null)
  for ext in "${GH_EXTENSIONS[@]}"; do
    if grep -q "$ext" <<<"$installed"; then ok "gh extension $ext"; else warn "gh extension $ext missing"; fi
  done
}
