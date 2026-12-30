# Finalizer configuration — runs after ~/.config/fish/conf.d/*.fish:
#   1. 10-core.fish      (Layer 1: core defaults)
#   2. 50-work-*.fish    (Layer 2: work fork overlays)
#   3. 99-local.fish     (Layer 3: untracked machine-local overrides)
#   4. Fisher plugins    (e.g. fzf.fish, nvm.fish)

# Legacy env-specific config (kept for backwards compatibility)
if test -e ~/.config/fish/config.custom.fish
    source ~/.config/fish/config.custom.fish
end

# Auto-select work Starship config overlay if present and not overridden
if not set -q STARSHIP_CONFIG; and test -f ~/.config/starship.work.toml
    set -gx STARSHIP_CONFIG ~/.config/starship.work.toml
end

if status is-interactive; and not set -q ZELLIJ; and not set -q NVIM; and not set -q SSH_CONNECTION; and not contains -- "$TERM_PROGRAM" vscode cursor
    # Commands to run in interactive sessions can go here
    eval (zellij setup --generate-auto-start fish | string collect)
end

# enable shell toolings
starship init fish | source
zoxide init fish | source
