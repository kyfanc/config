# Terminal Config — 3-Layer Overlay Architecture

This repository holds personal terminal, editor, and SRE/DevOps dotfiles designed to be **forked for work workspaces** without painful merge conflicts and **without ever committing secrets**.

## The 3-Layer Model

Every configuration surface is split into three distinct layers:

| Layer | Location | Git Status | What Belongs Here |
| :--- | :--- | :--- | :--- |
| **1. Core** | Repo root (`main`) | Tracked in upstream | Portable personal defaults; auto-discovers optional drop-ins |
| **2. Work Overlay** | `*.work.*` / `work/` / `50–89` drop-ins | Tracked **only** in your work fork | Work CLIs, non-secret env vars, internal aliases/LSPs, cluster layouts |
| **3. Local & Secrets** | `~/.config/local/`, `~/.config/git/local.*`, Keychain, `op`, `direnv` | **Never committed** | Tokens, API keys, SSH keys, per-machine overrides, personal identity |

Because upstream never creates or edits Layer 2 files, syncing your work fork via `git rebase upstream/main` or `git merge upstream/main` stays **conflict-free**.

```text
~/Projects/config/                       # repo root
├── fish/
│   ├── config.fish                      # Layer 1 (core)
│   ├── conf.d/                          # (recommended drop-in pattern)
│   │   ├── 10-core-path.fish            # Layer 1 (optional split)
│   │   ├── 50-work-env.fish             # Layer 2 (work fork only)
│   │   └── 60-work-k8s.fish             # Layer 2 (work fork only)
│   └── functions/
│       ├── custom/                      # Layer 1 (shared SRE helpers)
│       └── work/                        # Layer 2 (work fork only)
├── git/
│   ├── ignore                           # Layer 1 (global ignore: .envrc, *.tfstate*)
│   └── work.gitconfig                   # Layer 2 (work fork only)
├── ghostty/
│   ├── config                           # Layer 1 (core)
│   └── config.work                      # Layer 2 (work fork only)
├── nvim/
│   ├── init.lua                         # Layer 1 (core)
│   └── lua/
│       └── work.lua                     # Layer 2 (work fork only)
├── starship/
│   ├── starship.toml                    # Layer 1 (core)
│   └── starship.work.toml               # Layer 2 (work fork only)
├── zellij/
│   └── layouts/
│       ├── default.kdl                  # Layer 1 (core)
│       └── work-incident.kdl            # Layer 2 (work fork only)
├── brewfile                             # Layer 1 (core CLIs)
├── brewfile.work                        # Layer 2 (work CLIs)
├── install.work.d/                      # Layer 2 (post-install hooks)
└── update_config.sh                     # Layer 1 (links core + optional work files)

~/.config/                               # outside repo (never committed)
├── fish/
│   ├── config.custom.fish               # Layer 3 (currently sourced by config.fish)
│   └── conf.d/99-local.fish             # Layer 3 (machine-local overrides)
├── git/
│   ├── ignore -> <repo>/git/ignore
│   └── local.gitconfig                  # Layer 3 (user name/email/signing)
├── ghostty/config.local                 # Layer 3 (machine-local display/font tweaks)
└── nvim/lua/local.lua                   # Layer 3 (machine-local editor tweaks)
```

> **Current repo status:** Implemented overlay hooks in core (`main`):
> - **Fish (`conf.d/` & `functions/`)**: `fish/conf.d/10-core.fish` holds core defaults, `fish/config.fish` acts as the finalizer (auto-selecting `~/.config/starship.work.toml` when present), and `update_config.sh` links each `fish/conf.d/*.fish` file individually plus `functions/custom` and optional `functions/work` (migrating legacy `~/.config/fish/functions` symlinks into a real directory so Fisher doesn't dirty git).
> - **Git**: `.gitconfig` loads `~/.config/git/work.gitconfig`, `~/.user.gitconfig` (legacy), and `~/.config/git/local.gitconfig` at the **bottom**; `git/ignore` is symlinked to `~/.config/git/ignore`.
> - **Ghostty**: `ghostty/config` ends with `config-file = ?config.work` and `config-file = ?config.local`.
> - **Bootstrap & Linker**: `install.sh` loops over `brewfile`, `brewfile.work`, and `~/.brewfile.local`, then runs `install.work.d/*.sh`; `update_config.sh` uses `link_if_exists` and runs optional `update_config.work.sh`.
> - **Starship & Zellij**: `starship.work.toml` is auto-linked and auto-selected via `STARSHIP_CONFIG`; Zellij reads any `zellij/layouts/work-*.kdl` alongside `default.kdl`.
> - **`.gitignore`**: Ignores Layer 3 files (`brewfile.local`, `fish/conf.d/99-local.fish`, `ghostty/config.local`, `git/local.gitconfig`).
>
> **Still optional / not yet wired into core:** `direnv` & secret-manager helpers, Fish 4+ `fish_should_add_to_history`, and Neovim `lua/work.lua` / `lua/local.lua` module hooks (templates below).

---

## 1. Custom Tooling & Packages

Keep work-specific CLIs, internal taps, and setup steps out of the core `brewfile` and `install.sh`.

### Brewfile Split

Keep core packages in `brewfile`, and add work tools in `brewfile.work` (Layer 2) or `~/.brewfile.local` (Layer 3):

```ruby
# brewfile.work (Layer 2 — tracked only in work fork)
tap "your-org/internal-tap"
brew "your-org/internal-tap/internal-cli"
brew "awscli"
brew "kubernetes-cli"
brew "kubectx"
brew "k9s"
brew "stern"
brew "yq"
brew "direnv"
brew "sops"
brew "age"
```

Hook in `install.sh`:

```bash
for bf in "$REPO_DIR/brewfile" "$REPO_DIR/brewfile.work" "$HOME/.brewfile.local"; do
    if [ -f "$bf" ]; then
        echo "installing packages from $bf"
        brew bundle install --file="$bf"
    fi
done
```

### Post-Install Hooks (`install.work.d/`)

Place executable scripts in `install.work.d/*.sh` for work-only setup (internal CA certs, kubectl plugins, npm/pip registries, corporate LSPs):

```bash
# install.work.d/10-krew-plugins.sh (Layer 2)
#!/usr/bin/env bash
set -euo pipefail

if command -v kubectl-krew >/dev/null 2>&1; then
    kubectl krew install ctx ns oidc-login
fi
```

Run them at the end of `install.sh`:

```bash
if [ -d "$REPO_DIR/install.work.d" ]; then
    for hook in "$REPO_DIR/install.work.d/"*.sh; do
        [ -f "$hook" ] || continue
        echo "running work hook: $hook"
        bash "$hook"
    done
fi
```

### Conditional Symlinking & Work Hook in `update_config.sh`

`update_config.sh` uses `link_if_exists` for optional Layer 2 files (so upstream runs cleanly without them) and executes `update_config.work.sh` at the end if present:

```bash
link_if_exists "$REPO_DIR/git/work.gitconfig" "$HOME/.config/git/work.gitconfig"
link_if_exists "$REPO_DIR/fish/functions/work" "$HOME/.config/fish/functions/work"
link_if_exists "$REPO_DIR/starship/starship.work.toml" "$HOME/.config/starship.work.toml"

if [ -f "$REPO_DIR/update_config.work.sh" ]; then
    echo "running work link hook"
    bash "$REPO_DIR/update_config.work.sh"
fi
```

Note that `ghostty/config.work` and `zellij/layouts/work-*.kdl` are already exposed through the `~/.config/ghostty` and `~/.config/zellij` folder symlinks.

---

## 2. Environment Variables

### Rule of Thumb

- **Always use `set -gx`** (global exported), **not** `set -Ux` (universal), in tracked Fish config files. Universal variables persist in `~/.config/fish/fish_variables`, get rewritten on every startup, and make overlay overrides sticky.
- **Keep shell-global env vars minimal and non-sensitive.** Prefer `direnv` for project-specific `AWS_PROFILE`, `KUBECONFIG`, or `TF_VAR_*` so prod credentials aren't active in every terminal pane.

### Fish Startup Order (`conf.d/` — No Manual Loop Needed)

Fish **natively** sources every `~/.config/fish/conf.d/*.fish` file in lexicographical order *before* `config.fish` — do **not** add a manual `for f in ~/.config/fish/conf.d/*.fish; source "$f"; end` loop (that would source files twice).

The effective startup order in this repo is:
1. `10-core.fish` — Layer 1 core defaults (`PATH`, `fish_function_path`, aliases, env vars)
2. `50-work-*.fish` — Layer 2 work fork overlays (tracked only in your work fork)
3. `99-local.fish` — Layer 3 untracked machine-local overrides
4. Fisher plugins — e.g. `fzf.fish`, `nvm.fish` (managed directly in `~/.config/fish/conf.d/` by Fisher)
5. `config.fish` — finalizer (legacy `config.custom.fish`, auto-selecting `~/.config/starship.work.toml` when `STARSHIP_CONFIG` is unset, guarded `zellij` auto-start, `starship` and `zoxide` init)

`update_config.sh` symlinks each tracked `fish/conf.d/*.fish` file individually into `~/.config/fish/conf.d/` so Fisher-managed files and `99-local.fish` are never overwritten.

### Work Overlay Template (`fish/conf.d/50-work-env.fish`)

```fish
# Layer 2 — non-secret work defaults (tracked only in work fork)

# Add internal binaries to PATH
fish_add_path ~/work/bin

# Corporate / internal endpoints (non-secret)
set -gx INTERNAL_REGISTRY "registry.example.internal"
set -gx GOPRIVATE "github.com/your-org/*"
set -gx NPM_CONFIG_REGISTRY "https://npm.example.internal/"

# Override Starship config if work fork defines cluster aliases
if test -f ~/.config/starship.work.toml
    set -gx STARSHIP_CONFIG ~/.config/starship.work.toml
end

# Enable direnv per-directory environment loading
if command -v direnv >/dev/null 2>&1
    direnv hook fish | source
end
```

### Machine-Local Template (`~/.config/fish/conf.d/99-local.fish`)

```fish
# Layer 3 — NEVER committed (machine-specific overrides)
set -gx HOMEBREW_NO_AUTO_UPDATE 1
# Prefer loading secrets on demand (see section 3) rather than static exports here
```

### Per-Workspace Context with `direnv`

Put a `.envrc` inside each workspace/cluster directory (already ignored globally by `git/ignore`), then run `direnv allow`:

```bash
# ~/work/prod-infra/.envrc (Layer 3 — ignored globally)
export AWS_PROFILE="prod-readonly"
export AWS_REGION="ap-east-1"
export KUBECONFIG="$HOME/.kube/prod-eks.yaml"
export TF_WORKSPACE="prod"

# Load a secret on demand instead of hardcoding it here:
# export DATADOG_API_KEY="$(op read 'op://Work/Datadog/api-key')"
```

---

## 3. Secrets Management

**Never store tokens, API keys, passwords, or private keys in git** — not even in a private work fork. Use one of these patterns instead.

### Option A: macOS Keychain (zero extra tools)

Store a secret once:

```bash
security add-generic-password -a "$USER" -s "WORK_API_TOKEN" -w
```

Retrieve on demand in a Fish helper (`fish/functions/work/with-work-token.fish`):

```fish
function load-work-secrets --description "Load work secrets from macOS Keychain into current shell"
    set -gx WORK_API_TOKEN (security find-generic-password -a "$USER" -s "WORK_API_TOKEN" -w)
end
```

### Option B: 1Password CLI (`op`)

Inject secrets only for the duration of a single command (nothing left in shell env):

```bash
# Run terraform with secrets injected via a template file
op run --env-file="$HOME/.config/local/prod.env.op" -- terraform plan
```

Where `~/.config/local/prod.env.op` contains only references, not values:

```env
TF_VAR_api_token="op://Work/Platform/api-token"
GITHUB_TOKEN="op://Work/GitHub/pat"
```

### Option C: `sops` + `age` (encrypted env files)

Encrypt a file with your `age` public key so encrypted blobs can be backed up safely while decryption stays local:

```bash
# Decrypt into current command environment
sops exec-env ~/.config/local/secrets.enc.env 'kubectl apply -f manifest.yaml'
```

### Guard Fish History Against Accidental Secret Leaks

Add this function to `fish/functions/custom/fish_should_add_to_history.fish` (Fish 4+):

```fish
function fish_should_add_to_history
    string match -qr '(TOKEN=|SECRET=|PASSWORD=|API_KEY=|Bearer |AWS_SECRET_ACCESS_KEY=)' -- $argv[1]
    and return 1
    return 0
end
```

Commands matching those patterns will not be written to Fish history.

---

## 4. Fish Functions & Abbreviations

### Avoid Symlinking `~/.config/fish/functions` Directly

Fisher writes plugin files directly into `~/.config/fish/functions/`. If that entire folder is symlinked into the repo, plugin installs/updates dirty your git working tree.

**Recommended setup:**
1. Let Fisher own `~/.config/fish/functions/`.
2. Add your repo function directories via **guarded global prepend** (`set -gp`, never `set -Up` which bloats `fish_variables`):

```fish
# Inside fish/config.fish (Layer 1)
for dir in ~/.config/fish/functions/custom ~/.config/fish/functions/work
    if test -d "$dir"; and not contains -- "$dir" $fish_function_path
        set -gp fish_function_path "$dir"
    end
end
```

3. `update_config.sh` migrates any legacy `~/.config/fish/functions` symlink into a real directory (copying existing `*.fish` files without overwriting) and links only the subdirectories:

```bash
link_path "$REPO_DIR/fish/functions/custom" "$HOME/.config/fish/functions/custom"
link_if_exists "$REPO_DIR/fish/functions/work" "$HOME/.config/fish/functions/work"
```

> **Upgrading an existing machine:** Run `./update_config.sh` once after pulling these changes to migrate your legacy `~/.config/fish/functions` symlink and link `~/.config/fish/conf.d/10-core.fish`.

### Work Function Template (`fish/functions/work/wklogin.fish`)

```fish
function wklogin --description "Authenticate to work AWS SSO and update kubeconfig"
    set -l profile (test (count $argv) -ge 1; and echo $argv[1]; or echo "dev-admin")
    aws sso login --profile "$profile"
    and echo "Logged in with profile: $profile"
end
```

### Work Abbreviations Template (`fish/conf.d/60-work-abbr.fish`)

Prefer `abbr` over `alias` for ops commands so they expand inline (you can inspect flags before pressing Enter and your history records real commands for runbooks/postmortems):

```fish
if status is-interactive
    abbr -a -- k kubectl
    abbr -a -- kgp 'kubectl get pods'
    abbr -a -- kl 'kubectl logs -f'
    abbr -a -- tf terraform
    abbr -a -- tfp 'terraform plan'
end
```

---

## 5. Per-Tool Overlay Templates

### Git

These includes sit at the **very bottom** of `.gitconfig` (last wins in Git):

```ini
[include]
	path = ~/.config/git/work.gitconfig    # Layer 2 (tracked in work fork)
[include]
	path = ~/.user.gitconfig               # Legacy include (backwards compatibility)
[include]
	path = ~/.config/git/local.gitconfig   # Layer 3 (untracked: identity/signing)
```

Work overlay template (`git/work.gitconfig`):

```ini
[includeIf "gitdir:~/work/"]
    path = ~/.config/git/work-profile.gitconfig

[url "ssh://git@github.com/your-org/"]
    insteadOf = https://github.com/your-org/
```

Machine-local identity template (`~/.config/git/local.gitconfig`):

```ini
[user]
    name = Your Name
    email = you@example.com
    signingkey = ~/.ssh/id_ed25519.pub

[gpg]
    format = ssh

[commit]
    gpgsign = true
```

### Ghostty

Ghostty natively supports optional includes via the `?` prefix. Append to `ghostty/config`:

```ini
config-file = ?config.work
config-file = ?config.local
```

```ini
# ghostty/config.work (Layer 2)
font-size = 18
title = "Work"
```

### Neovim

Append to `nvim/init.lua`:

```lua
pcall(require, "work")   -- nvim/lua/work.lua (Layer 2)
pcall(require, "local")  -- ~/.config/nvim/lua/local.lua (Layer 3)
```

Work module template (`nvim/lua/work.lua`):

```lua
-- Layer 2 — work-specific LSPs, schemas, or keymaps
vim.lsp.config("yamlls", {
  settings = {
    yaml = {
      schemas = {
        ["https://schemas.example.internal/service.json"] = "services/*.yaml",
      },
    },
  },
})
```

> **Note:** If a work fork adds extra plugins via `vim.pack.add`, `nvim/nvim-pack-lock.json` may conflict on rebase. Keep fork-only plugins minimal or define a merge strategy in `.gitattributes`.

### Starship & Zellij

- **Starship** has no native `include` directive. Override `STARSHIP_CONFIG` in `fish/conf.d/50-work-env.fish` to point at `~/.config/starship.work.toml`.
- **Zellij** loads any layout file in `zellij/layouts/`. Add work layouts as `zellij/layouts/work-*.kdl` (e.g. `zellij --layout work-incident`) — zero conflict with `default.kdl`.

---

## 6. Work Fork Git Workflow

One-time setup in your work fork clone:

```bash
git remote add upstream git@github.com:kyfanc/config.git
```

Syncing updates from upstream:

```bash
git fetch upstream
git rebase upstream/main
```

### Golden Rules to Avoid Conflicts

1. **Put new work behavior in new Layer 2 files** (`*.work.*`, `conf.d/50-*.fish`, `functions/work/`, `install.work.d/`, `layouts/work-*.kdl`).
2. **Only edit Layer 1 files to add generic discovery hooks** — upstream those hooks to `main` once, then every fork benefits.
3. **Never commit Layer 3 files or secrets** (`~/.config/local/`, `.envrc`, tokens, private keys, `fish_variables`).

---

## 7. Pre-Commit Secret Hygiene Checklist

- [ ] No hardcoded tokens, passwords, or `AWS_SECRET_*` values in any tracked file.
- [ ] Per-workspace credentials live in globally ignored `.envrc` files (`git check-ignore -v .envrc`).
- [ ] Secrets are fetched on demand via Keychain, `op`, or `sops`.
- [ ] Only Layer 1/2 files are staged (`git status --short` before committing — avoid blind `git add .`).
