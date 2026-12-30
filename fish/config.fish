# make package manager installed app discoverable
fish_add_path /opt/homebrew/bin
fish_add_path /opt/homebrew/opt/coreutils/libexec/gnubin
fish_add_path /opt/homebrew/opt/gnu-sed/libexec/gnubin
fish_add_path /opt/homebrew/opt/gawk/libexec/gnubin
fish_add_path /opt/homebrew/opt/findutils/libexec/gnubin
fish_add_path /opt/homebrew/opt/grep/libexec/gnubin
fish_add_path ~/go/bin
fish_add_path ~/.cargo/bin
fish_add_path ~/.local/bin

# add custom fish function folder
if not contains -- ~/.config/fish/functions/custom $fish_function_path
    set -gp fish_function_path ~/.config/fish/functions/custom
end

# key-bind
# avoid accidentally killing fish shell
bind \cd end-of-line

# alias
alias ls "eza --icons --group-directories-first"
alias ll "eza --all --long --group --group-directories-first --icons --header --git --time-style long-iso"
alias lt "eza --tree --level=2 --icons --group-directories-first"
alias e "nvim"

# editor
set -gx EDITOR nvim
set -gx VISUAL nvim

# pager
set -gx MANPAGER "sh -c 'col -bx | bat -l man -p'"

# fzf (Gruvbox Dark)
set -gx FZF_DEFAULT_OPTS "--cycle --layout=reverse --border --height=90% --preview-window=wrap --marker='*' --color=bg+:#3c3836,bg:#1d2021,spinner:#fb4934,hl:#928374 --color=fg:#ebdbb2,header:#928374,info:#8ec07c,pointer:#fb4934 --color=marker:#b8bb26,fg+:#ebdbb2,prompt:#fabd2f,hl+:#fb4934,border:#504945"
set -gx fzf_fd_opts --hidden --exclude .git --exclude .terraform --exclude node_modules --exclude .venv

# brew
set -gx HOMEBREW_NO_AUTO_UPDATE 1

# rg config path
set -gx RIPGREP_CONFIG_PATH ~/.ripgreprc

# env specific config
if test -e ~/.config/fish/config.custom.fish
    source ~/.config/fish/config.custom.fish
end

if status is-interactive; and not set -q ZELLIJ; and not set -q NVIM; and not set -q SSH_CONNECTION; and not contains -- "$TERM_PROGRAM" vscode cursor
    # Commands to run in interactive sessions can go here
    eval (zellij setup --generate-auto-start fish | string collect)
end

# enable shell toolings
starship init fish | source
zoxide init fish | source
