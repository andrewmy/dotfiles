# Dotfiles

My macOS and Linux dotfiles with a fast setup path:

1. Auto-detect platform (`DOTFILES_TARGET=auto` by default)
2. Install shared and profile-specific Homebrew packages on macOS
3. Symlink tracked config from `home/` into `$HOME`, with XDG files under `home/.config/` and app-specific exceptions under `app-config/`
4. Keep secrets in local-only files and select tracked machine profiles by hostname

## Setup on a target machine

1. Clone this repo and run bootstrap:

```bash
git clone https://github.com/andrewmy/dotfiles
cd dotfiles
./bin/bootstrap
```

2. Create local-only files (documented below), then restart shell:

```bash
exec zsh
```

`bin/bootstrap` defaults to `DOTFILES_TARGET=auto` (detected from `uname -s`).
You can override with `DOTFILES_TARGET=darwin` or `DOTFILES_TARGET=linux`.

On macOS, `LocalHostName` selects one profile for Homebrew, Git identity, and the
1Password SSH agent. Profiles normally match the lowercase hostname, with one alias:

- `suanpan` uses the `abacus` profile
- All other hostnames use a profile with the same name

Bootstrap runs the shared `packages/Brewfile`, then `packages/Brewfile.<profile>`
when present. Git and 1Password profile files are linked independently when present.
Machines without a profile Brewfile install shared packages only.
Run `./bin/brew-diff` to list installed packages missing from those Brewfiles, and the reverse.

Suanpan temporarily follows Abacus; remove its mapping when Suanpan is retired.
On Linux, it installs some core tools with `apt` (including `build-essential`), installs Neovim and eza from upstream binaries, installs Powerlevel10k manually, and manages symlinks.

## Make an existing machine use this config

If your machine already has local config files you want to preserve before linking:

```bash
cd dotfiles
./bin/source
```

This creates a backup directory like `~/.dotfiles-backup-YYYYMMDD-HHMMSS`.

## Local Files

These files are expected to be created manually on each machine:

- `~/.zshrc.local`
  - Machine-local aliases, functions, and interactive shell config
- `~/.zshenv.local`
  - Machine-local environment variables (tokens, private env vars)
- `~/.gitconfig.local`
  - Git identity and personal overrides
  - Example:

```ini
[user]
    name = Your Name
    email = you@example.com
```

- `~/.local/share/opencode/auth.json`
  - OpenCode provider credentials; the tracked `home/.config/opencode/opencode.json` stays key-free
  - Fill it with `/connect` in the OpenCode app (pick the provider, paste the key)

- `~/.gemini/config/config.json`
  - Antigravity machine-local state (remote control hostname, sidecar IDs, permission grants; rewritten atomically at mode `0600`)

- `~/.ssh/`, `~/.aws/`, `~/.kube/`, etc.


## Workflow

1. Edit files in this repo
2. Validate changes locally
3. Commit and push
4. On other machines: `git pull` and re-run `./bin/bootstrap`

## Shared Tool Manifests

```Shell
./bin/vscode-insiders-extensions update
./bin/vscode-insiders-extensions install
./bin/vscode-insiders-extensions sync

./bin/npm-globals update
./bin/npm-globals install
./bin/npm-globals sync

./bin/gh-extensions update
./bin/gh-extensions install
./bin/gh-extensions upgrade
./bin/gh-extensions sync

./bin/agy-plugins update
./bin/agy-plugins install
./bin/agy-plugins upgrade
./bin/agy-plugins sync

./bin/agent-skills update
./bin/agent-skills install
./bin/agent-skills upgrade
./bin/agent-skills sync
```

These helpers use the same basic shape:

- `update` overwrites the tracked manifest from the current machine
- `install` is add-only and installs anything missing from the manifest
- `sync` is strict and uninstalls anything not listed in the manifest, except `agent-skills`, where global skills are only restored/upgraded (and `agy-plugins`, which only reconciles git-backed plugins)

`gh-extensions` also has `upgrade`, which runs `gh extension upgrade --all`.
`agy-plugins` tracks git-backed Antigravity plugins in `packages/agy-plugins.txt` (applied only on the `abacus` profile, along with `~/.gemini/config/` symlinks), and `upgrade` runs `git pull --ff-only` on each installed git plugin.
`agent-skills` tracks the skills CLI global lock at `home/.agents/.skill-lock.json` and links it to `~/.agents/.skill-lock.json`.

`./bin/bootstrap` runs the add-only `install` step automatically for all active helpers, then upgrades installed GitHub CLI extensions, Antigravity plugins (`abacus` profile only), and agent skills.
`update` stays manual so one machine does not silently rewrite the shared manifest.
