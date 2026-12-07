# OS packages, then Homebrew and the formulas in packages/brew.txt.

step_packages() {
  os_packages

  if have brew; then
    ok "brew"
  else
    [[ $DRY_RUN == 1 ]] || sudo -v  # the Homebrew installer runs sudo without a prompt
    NONINTERACTIVE=1 run_installer Homebrew https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh bash
    [[ $DRY_RUN == 1 ]] || eval "$("$BREW_PREFIX/bin/brew" shellenv)"
  fi

  local formula cmd missing=()
  while read -r formula cmd; do
    cmd=${cmd:-$formula}
    if have "$cmd"; then
      ok "$formula ($(command -v "$cmd"))"
    else
      missing+=("$formula")
    fi
  done < <(read_list "$REPO/packages/brew.txt")
  if ((${#missing[@]})); then
    run brew install "${missing[@]}"
  fi
}

status_packages() {
  os_packages_status
  if have brew; then ok "brew"; else warn "brew missing"; fi
  local formula cmd
  while read -r formula cmd; do
    cmd=${cmd:-$formula}
    if have "$cmd"; then ok "$formula"; else warn "$formula missing"; fi
  done < <(read_list "$REPO/packages/brew.txt")
}
