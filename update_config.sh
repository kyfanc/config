#!/bin/bash

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

link_path()
{
	local src=$1
	local dst=$2
	echo "linking $src as $dst"
	ln -sfn "$src" "$dst"
}

echo "updating configs"
mkdir -p "$HOME/.config"

link_path "$REPO_DIR/.gitconfig" "$HOME/.gitconfig"
link_path "$REPO_DIR/.ripgreprc" "$HOME/.ripgreprc"
mkdir -p "$HOME/.config/git"
link_path "$REPO_DIR/git/ignore" "$HOME/.config/git/ignore"
mkdir -p "$HOME/.config/fish"
link_path "$REPO_DIR/fish/config.fish" "$HOME/.config/fish/config.fish"
link_path "$REPO_DIR/fish/functions" "$HOME/.config/fish/functions"
link_path "$REPO_DIR/starship/starship.toml" "$HOME/.config/starship.toml"
link_path "$REPO_DIR/ghostty" "$HOME/.config/ghostty"
link_path "$REPO_DIR/helix" "$HOME/.config/helix"
link_path "$REPO_DIR/nvim" "$HOME/.config/nvim"
link_path "$REPO_DIR/zellij" "$HOME/.config/zellij"
link_path "$REPO_DIR/gitui" "$HOME/.config/gitui"
link_path "$REPO_DIR/bat" "$HOME/.config/bat"

echo "all configs are updated"
