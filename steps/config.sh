# Every file in the links file: symlinks, JSON merges, TOML tables.

step_config() {
  needs python3 || return "$NEEDS_RC"
  local args=(apply)
  [[ $DRY_RUN == 1 ]] && args+=(--dry-run)
  python3 "$REPO/lib/config.py" "${args[@]}"
}

status_config() {
  python3 "$REPO/lib/config.py" status
}
