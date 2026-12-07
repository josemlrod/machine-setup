# My Neovim config, which is its own repo.
NVIM_REPO=https://github.com/josemlrod/nvim-config.git
NVIM_DIR=$HOME/.config/nvim

nvim_is_mine() {
  [[ $(git -C "$NVIM_DIR" remote get-url origin 2>/dev/null) == *josemlrod/nvim-config* ]]
}

step_nvim() {
  needs git || return "$NEEDS_RC"
  if nvim_is_mine; then
    ok "$NVIM_DIR is josemlrod/nvim-config"
    return 0
  fi
  if [[ -e $NVIM_DIR || -L $NVIM_DIR ]]; then
    local backup
    backup="$HOME/.machine-setup-backup/$(date +%Y%m%d-%H%M%S)/.config"
    info "moving the existing $NVIM_DIR (Omarchy ships LazyVim there) to $backup/nvim"
    run mkdir -p "$backup"
    run mv "$NVIM_DIR" "$backup/nvim"
  fi
  run git clone "$NVIM_REPO" "$NVIM_DIR"
  info "plugins install the first time you open nvim"
}

status_nvim() {
  if nvim_is_mine; then ok "$NVIM_DIR is josemlrod/nvim-config"; else warn "$NVIM_DIR is not josemlrod/nvim-config"; fi
}
