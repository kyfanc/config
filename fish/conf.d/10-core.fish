# Core Fish configuration (Layer 1).
# Fish automatically sources ~/.config/fish/conf.d/*.fish in lexicographical
# order before config.fish, so work overlays (50-work-*.fish) and machine-local
# overrides (99-local.fish) naturally take precedence over defaults here.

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

# add custom and optional work fish function folders (guarded global prepend)
for dir in ~/.config/fish/functions/custom ~/.config/fish/functions/work
    if test -d "$dir"; and not contains -- "$dir" $fish_function_path
        set -gp fish_function_path "$dir"
    end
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
