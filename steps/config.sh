# Every file in the links file: symlinks, JSON merges, TOML tables.

step_config() {
  needs python3 || return "$NEEDS_RC"
  local args=(apply)
  [[ $DRY_RUN == 1 ]] && args+=(--dry-run)
  python3 "$REPO/lib/config.py" "${args[@]}"

  # ~/.config/git/config links to the repo. When ~/.gitconfig is missing, git writes
  # `git config --global` there instead, so gh auth's credential helper would land in
  # the repo. An empty ~/.gitconfig keeps those writes on this machine.
  if [[ -e $HOME/.gitconfig ]]; then
    ok "$HOME/.gitconfig exists"
  else
    run touch "$HOME/.gitconfig"
  fi
}

status_config() {
  python3 "$REPO/lib/config.py" status
  if [[ -e $HOME/.gitconfig ]]; then ok "$HOME/.gitconfig"; else warn "$HOME/.gitconfig missing, so global git settings would go into the repo"; fi
}
