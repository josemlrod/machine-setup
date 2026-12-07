# Runtimes that come from their own installers, and global npm tools.
# node, pnpm and yarn come from packages/brew.txt.

step_languages() {
  if have bun; then
    ok "bun"
  else
    run_installer bun https://bun.sh/install bash
  fi

  if have rustup; then
    ok "rustup"
  else
    run_installer rustup https://sh.rustup.rs sh -y --no-modify-path
  fi

  if have vercel; then
    ok "vercel"
  else
    needs pnpm || return "$NEEDS_RC"
    run mkdir -p "$PNPM_HOME"
    run pnpm add -g vercel
  fi
}

status_languages() {
  local cmd
  for cmd in node pnpm yarn bun rustup cargo vercel; do
    if have "$cmd"; then ok "$cmd"; else warn "$cmd missing"; fi
  done
}
