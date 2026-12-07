# Every file in the links file: symlinks, JSON merges, TOML tables.

step_config() {
  needs python3 || return "$NEEDS_RC"

  # ~/.config/git/config links to the repo. When ~/.gitconfig is missing, git writes
  # `git config --global` there instead, so gh auth's credential helper would land in
  # the repo. An empty ~/.gitconfig keeps those writes on this machine. Make it before
  # the links, so it exists even if a later link fails.
  if [[ -e $HOME/.gitconfig ]]; then
    ok "$HOME/.gitconfig exists"
  else
    run touch "$HOME/.gitconfig"
  fi

  local args=(apply)
  [[ $DRY_RUN == 1 ]] && args+=(--dry-run)
  python3 "$REPO/lib/config.py" "${args[@]}"
}

status_config() {
  python3 "$REPO/lib/config.py" status
  if [[ -e $HOME/.gitconfig ]]; then ok "$HOME/.gitconfig"; else warn "$HOME/.gitconfig missing, so global git settings would go into the repo"; fi
}
