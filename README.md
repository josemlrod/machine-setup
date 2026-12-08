# machine-setup

One script that installs my coding tools and links my config on a new machine. It works on Arch Linux (including Omarchy). The macOS side has a stub in `os/macos.sh`; see [macOS](#macos).

## New machine

Omarchy ships `gh`. Signing in first lets you clone the repo even while it's private, and the `github` step needs it anyway:

```sh
gh auth login
gh repo clone josemlrod/machine-setup ~/dev/machine-setup
cd ~/dev/machine-setup
./install.sh --dry-run   # print what would change
./install.sh
```

It asks for your password for `sudo` (pacman, systemd) and for `chsh`. At the end it prints what's left to do by hand: signing in to each agent and to Tailscale, and making an SSH key for GitHub.

## Commands

| Command | What it does |
| --- | --- |
| `./install.sh` | Run every step. |
| `./install.sh agents nvim` | Run only these steps. |
| `./install.sh --dry-run` | Print each command and file change without making it. Works with step names too. |
| `./install.sh status` | Show each tool and config as ok or missing. Changes nothing. |
| `./install.sh capture` | Copy app settings you changed on this machine back into the repo (see [Config files](#config-files)). |

Running it again is safe. Every step checks first and skips what's already there:

- Homebrew formulas are skipped when their command is on `PATH`, whoever installed it. Omarchy's pacman copies of `nvim`, `lazygit`, `gh` and others count.
- pacman and AUR packages are skipped when `pacman -Q` finds them.
- Tools with their own installer (OpenCode, Claude Code, Codex, agy, T3 Code, Herdr, bun, rustup) are skipped when their command exists.
- Config links already pointing at the repo, and JSON files that already hold the repo's values, are left alone.
- Skills are skipped when `~/.agents/skills/<name>` exists.

If a step fails, the others still run, and the summary names the failed steps to rerun.

## Steps

| Step | What it sets up |
| --- | --- |
| `packages` | pacman packages from `packages/arch.txt` (zsh, Ghostty, Nerd Fonts, the ssh client, tailscale), AUR packages from `packages/aur.txt` (Helium), Homebrew, and the formulas in `packages/brew.txt`. Builds `yay` first if it's missing. |
| `shell` | oh-my-zsh, and zsh as the login shell. |
| `config` | Every entry in the `links` file. |
| `languages` | bun and rustup from their installers, `vercel` with pnpm. node, pnpm and yarn come from brew. |
| `nvim` | Clones [nvim-config](https://github.com/josemlrod/nvim-config) into `~/.config/nvim`. Omarchy's LazyVim config is moved to `~/.machine-setup-backup/` first. |
| `github` | The `gh dash` and `gh stack` extensions, and `gh auth setup-git`. Skipped until `gh auth login` is done. |
| `agents` | OpenCode (v2), Claude Code, Codex, Antigravity (`agy`), then `agents/install.py` (review gate, my skills, hooks), then the skills in `skills.txt`. |
| `t3` | The `t3` CLI, then the T3 Code desktop app. On Omarchy the app comes from `omarchy-install-ai-t3-code` (a self-updating AppImage, themed, with a launcher entry); on plain Arch from the `t3code-bin` AUR package. |
| `herdr` | The Herdr desktop app and herdr-core (`hc`). |
| `remote` | Turns on `tailscaled` and Tailscale SSH, so the Herdr phone app can reach the machine over your tailnet. `sshd` stays off: its defaults accept passwords on every network, and Tailscale SSH answers only on the tailnet and needs no keys. The T3 Code phone app doesn't use SSH. It connects through T3 Connect, which needs a sign-in, so the closing list tells you to turn it on. |

## Config files

The `links` file lists every config file, where it goes, and how it gets there. There are three modes:

- `link` makes the home path a symlink to the repo file, so editing either one edits the repo. Use it for files only you edit: `.zshrc`, Ghostty, gh-dash, OpenCode agents, themes.
- `merge` is for JSON files that apps or installers also write: Claude Code's `settings.json`, OpenCode's `opencode.json`, T3 Code and Herdr settings. The repo file holds only the keys I care about. The script sets those keys in the live file and keeps every other key, such as hooks that `agents/install.py`, Herdr or Rex add with machine-specific paths. After changing one of those settings in the app, run `./install.sh capture` to copy the new values into the repo, then commit.
- `toml` is for Codex's `config.toml`, which Codex also writes to. The script adds any table the live file lacks, and `{{HOME}}` becomes the home folder.

The shared git config goes to `~/.config/git/config`, not `~/.gitconfig`. The `config` step creates an empty `~/.gitconfig` if there is none, because git only writes `git config --global` (and `gh auth setup-git`) to `~/.gitconfig` when that file exists. Otherwise it writes to `~/.config/git/config`, which is the repo. `~/.gitconfig` stays on each machine, so machine-specific settings like credential helpers never reach the repo.

Before replacing a file, the script moves it to `~/.machine-setup-backup/<time>/`, keeping its path under your home folder. `agents/install.py` keeps its own backups in `~/.agents-install-backup/`.

Third-party installers like to append `PATH` lines to `~/.zshrc`. Since that file links into the repo, the script saves the shell files before each installer runs and undoes any edit afterward. `.zshrc` already puts `~/.local/bin`, `~/.opencode/bin` and `~/.bun/bin` on `PATH`.

## Adding something

- **A CLI tool from Homebrew:** add a line to `packages/brew.txt`. Add the command name after the formula when they differ (`ripgrep rg`).
- **An Arch package:** add it to `packages/arch.txt`, or `packages/aur.txt` for the AUR.
- **A tool with its own installer:** add a `have <cmd> || run_installer ...` block to the step it belongs in, and a line to that step's `status_` function.
- **A config file:** copy it into `config/<tool>/` and add a line to `links`.
- **A skill:** add it to `skills.txt`, or for my own skills, put it in `agents/skills/` and add its name to `SKILLS` in `agents/install.py`.
- **A new step:** add `steps/<name>.sh` with `step_<name>` and `status_<name>` functions, and add the name to `STEPS` in `install.sh`.

## macOS

The steps for Homebrew formulas, installers, links, agents, nvim, GitHub, T3 Code and Herdr already run on macOS. `os/macos.sh` still needs:

- a cask list (Ghostty, T3 Code, Helium as `helium-browser`, Rex, fonts) for `os_packages`
- Rex appearance settings: run `config/rex/defaults.sh` with Rex closed. After changing Rex's appearance, run `config/rex/save-defaults.sh` and commit. Rex keeps these in macOS preferences, so the link to `init.lua` doesn't cover them.

The script runs on macOS's bash 3.2, so stay away from bash 4 features (associative arrays, `mapfile`, `${var,,}`). Under `set -u`, bash 3.2 also treats an empty array as unbound, so only expand `"${arr[@]}"` when the array can't be empty.

## Known gaps

- Herdr's shortcuts come in two files: `config/herdr-app/keys.macos.json` and `config/herdr-app/keys.linux.json`. The `ctrl-f` prefix keys and `ctrl-1..9` for spaces are the same in both. Linux can't use `cmd` and leaves `super` to Hyprland, so it uses these instead: `alt-1..9` for tabs (alt sits where cmd does), `ctrl-alt-arrows` to move between panes and `ctrl-alt-shift-arrows` to swap them, `ctrl-alt-]`/`[` for the next or previous space, and Herdr's Linux defaults (`ctrl-shift-t`, `ctrl-shift-w`, `ctrl-shift-p`, ...) for the rest. Once you edit `keys.json`, Herdr no longer adds new default shortcuts to it, so add new ones to both files yourself.
- The `gh-dash-*` scripts call the Herdr TUI's `herdr` command (`herdr tab create`, `herdr agent start`). Only the desktop app gets installed, so the gh-dash `C`, `X` and `I` keys fail until the scripts move to `hc` or the TUI gets added (`herdr` in `packages/brew.txt`).
