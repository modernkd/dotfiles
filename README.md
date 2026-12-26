# Dotfiles (2026 AI-Native Mac Setup)

Idempotent, secret-free macOS dotfiles for a fast terminal and AI-native development workflow. Everything is symlinked, dry-run friendly, and verified with `bash -n`, `zsh -n`, `shellcheck`, and a sandboxed smoke test.

## What's Included

### Shell & Prompt

- **Oh My Zsh** with `fzf-tab`, `zsh-autosuggestions`, and `zsh-syntax-highlighting`
- **Starship** prompt with git status, command duration, time, and Node.js detection (`.nvmrc`, `.node-version`, `.tool-versions`, `mise.toml`)
- **Ghostty** configuration (Catppuccin Mocha palette, JetBrainsMono Nerd Font)
- **tmux** configuration (`Ctrl+a` prefix, vim navigation, macOS clipboard copy, Catppuccin Mocha status bar)
- **lazygit** configuration (Catppuccin Mocha borders, file tree, command log)
- **git** configuration (`main` default branch, `pull.rebase`, `zdiff3`, `git-continue-editor` shim, worktree and log aliases)
- **Modular Zsh** split across `~/.zsh/{aliases,functions,dev,cloudflare-accounts}.zsh` plus untracked `~/.zsh/local.zsh` for machine-local or private repo helpers

### Core CLI Toolchain

Installed by `scripts/brew.sh`:

| Tool | Purpose |
| --- | --- |
| `gh` | GitHub CLI |
| `jq` | JSON processor |
| `ripgrep` (`rg`) | Fast recursive text search |
| `fd` | Fast file finder (unshadowed; fuzzy dir jump renamed to `fcd`) |
| `fzf` | Fuzzy finder for files, history, and git workflows |
| `bat` | Syntax-highlighted file viewer and git pager |
| `eza` | Modern `ls` with icons and git status |
| `zoxide` | Smarter `cd` navigation |
| `starship` | Fast cross-shell prompt |
| `tmux` | Terminal multiplexer |
| `lazygit` | Terminal UI for git and worktrees |
| `mise` | Polyglot runtime version manager |
| `pnpm` | Fast Node.js package manager |
| `bun` | JavaScript runtime, bundler, and test runner |

Optional Homebrew packages (`--with-optional`): `htop`, `tldr`, `tree`, `wget`, `git-delta`, `shellcheck`.
Recommended casks (`--with-casks`): `ghostty`, `visual-studio-code`.

### JS / TS Runtime Alignment

Target runtime: **Node.js `24.22.1`**.

`zsh/.zshrc` supports `mise`, `fnm` (when `nvm` is absent), and `nvm` (with `chpwd` auto-switching via `.nvmrc`). Align your machine with whichever manager you prefer:

```bash
# mise (recommended for new setups)
mise use -g node@24.22.1

# fnm
fnm install 24.22.1 && fnm default 24.22.1

# nvm
nvm install 24.22.1 && nvm alias default 24.22.1
```

Optional unified web toolchain (`vp` / Vite+):

```bash
curl -fsSL https://vite.plus | bash
```

When present, `~/.vite-plus/env` is sourced automatically while keeping `~/.local/bin` first on `PATH`.

### Optional AI-Native Mac Setup

These tools are intentionally **not** auto-installed by `scripts/brew.sh` and are audited read-only by `./install.sh --check`:

| Tool | Role | Notes |
| --- | --- | --- |
| `T3 Code` | Desktop agent workspace | Installed under `/Applications/T3 Code.app` or `/Applications/T3 Code (Beta).app` |
| `agy` | Agent CLI | Placed in `~/.local/bin/agy` |
| `ardia` | Browser automation CLI | Symlinked to `~/.local/bin/ardia` from `Ardia.app` |
| `cua-driver` | Desktop automation CLI | Symlinked to `~/.local/bin/cua-driver` |
| `executor` | Local tool runner CLI | Symlinked to `~/.local/bin/executor` |
| `portless` | Named `.localhost` dev proxy | `npm install -g portless` (requires Node 24+) |

#### Generic `~/.agents` Layout

Keep shared agent instructions and reusable skills in a portable user directory outside this repository:

```text
~/.agents/
├── AGENTS.md          # Personal global agent instructions (not tracked here)
└── skills/            # Reusable skill directories (<skill-name>/SKILL.md)
```

Helpers in `zsh/dev.zsh`:

- `agents-dir`: jump to `${AGENTS_DIR:-$HOME/.agents}`
- `skills-list`: list installed skill directory names
- `pldev <name> <cmd...>`: run a local dev server behind `portless`

## Quick Install

```bash
git clone https://github.com/modernkd/dotfiles.git ~/code/dotfiles
cd ~/code/dotfiles

# Preview every planned action with zero changes
./install.sh --dry-run

# Inspect current symlinks, Node 24.22.1, core CLIs, and optional AI tools
./install.sh --check

# Run full idempotent setup
./install.sh
```

Common flags:

```bash
./install.sh --yes --with-optional --with-casks --install-node --no-macos
./install.sh --yes --skip-brew --skip-omz --skip-node --no-macos
```

Run `./install.sh --help`, `./scripts/brew.sh --help`, `./scripts/macos.sh --help`, or `./uninstall.sh --help` for full option lists.

## Local Overrides & Secret Hygiene

This repository is public and keeps zero tokens, API keys, personal paths, or private repository references.

- **Machine-local overrides:** put private aliases, repo shortcuts, and `WEATHER_LOCATION` in `~/.zsh/local.zsh`. It is sourced automatically and never tracked or removed by `install.sh` / `uninstall.sh`.
- **Cloudflare accounts (`cfp` / `cfw`):** `zsh/cloudflare-accounts.zsh` refuses plaintext tokens and requires either 1Password local `.env` FIFO mounts or `op://` references under `~/.config/cloudflare-accounts/{personal,work}.env`.
- **Git identity:** `install.sh` never overwrites an existing `~/.gitconfig`. If you symlink the starter file, update `user.name` and `user.email`:

```bash
git config --global user.name "Your Name"
git config --global user.email "your@email.com"
```

## Verification & Testing

Run the full check suite (static checks plus sandboxed `HOME=$(mktemp -d)` install, idempotency, `--check`, `zsh` source, and uninstall tests; cleans up the temp directory automatically):

```bash
./tests/smoke.sh
```

## Repository Structure

```text
dotfiles/
├── README.md
├── install.sh
├── uninstall.sh
├── bin/
│   └── git-continue-editor
├── ghostty/
│   └── config
├── git/
│   └── .gitconfig
├── lazygit/
│   └── config.yml
├── scripts/
│   ├── brew.sh
│   ├── check.sh
│   └── macos.sh
├── starship/
│   └── starship.toml
├── tests/
│   └── smoke.sh
├── tmux/
│   └── .tmux.conf
└── zsh/
    ├── .zshrc
    ├── aliases.zsh
    ├── cloudflare-accounts.zsh
    ├── dev.zsh
    └── functions.zsh
```

## Uninstallation

Preview and remove symlinks (safe by default: restores backups, keeps Homebrew packages, Oh My Zsh, and plugins unless explicitly requested):

```bash
./uninstall.sh --dry-run
./uninstall.sh --yes
```

## Notable Changes & Key Aliases

- `fcd` replaces the old `fd()` shell function so the Homebrew `fd` binary works normally.
- `git lg` stays mapped to commit history (`log --oneline --graph --decorate -20`); `git lz` opens `lazygit` and `lg` remains the shell alias for `lazygit`.
- `lgw <branch> [base]`, `cw [branch]`, and `lw` manage git worktrees under `~/code/worktrees`.
- `vpd`, `vpb`, `vpc`, and `vpt` wrap Vite+ (`vp`) commands when installed.
- `weather [location]` falls back to `${WEATHER_LOCATION:-}` or IP geolocation via `wttr.in`.

## License

MIT License
