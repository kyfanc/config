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

link_if_exists()
{
	local src=$1
	local dst=$2
	if [ -e "$src" ]; then
		link_path "$src" "$dst"
	fi
}

echo "updating configs"
mkdir -p "$HOME/.config"

link_path "$REPO_DIR/.gitconfig" "$HOME/.gitconfig"
link_path "$REPO_DIR/.ripgreprc" "$HOME/.ripgreprc"
mkdir -p "$HOME/.config/git"
link_path "$REPO_DIR/git/ignore" "$HOME/.config/git/ignore"
link_if_exists "$REPO_DIR/git/work.gitconfig" "$HOME/.config/git/work.gitconfig"

mkdir -p "$HOME/.config/fish/conf.d"
link_path "$REPO_DIR/fish/config.fish" "$HOME/.config/fish/config.fish"
if [ -d "$REPO_DIR/fish/conf.d" ]; then
	for f in "$REPO_DIR/fish/conf.d/"*.fish; do
		[ -f "$f" ] || continue
		link_path "$f" "$HOME/.config/fish/conf.d/$(basename "$f")"
	done
fi

# Let Fisher own ~/.config/fish/functions so plugin updates never dirty git.
if [ -L "$HOME/.config/fish/functions" ]; then
	echo "migrating legacy symlink $HOME/.config/fish/functions to a directory"
	rm "$HOME/.config/fish/functions"
	mkdir -p "$HOME/.config/fish/functions"
	for fn in "$REPO_DIR/fish/functions/"*.fish; do
		[ -f "$fn" ] || continue
		cp -n "$fn" "$HOME/.config/fish/functions/"
	done
else
	mkdir -p "$HOME/.config/fish/functions"
fi
link_path "$REPO_DIR/fish/functions/custom" "$HOME/.config/fish/functions/custom"
link_if_exists "$REPO_DIR/fish/functions/work" "$HOME/.config/fish/functions/work"

link_path "$REPO_DIR/starship/starship.toml" "$HOME/.config/starship.toml"
link_if_exists "$REPO_DIR/starship/starship.work.toml" "$HOME/.config/starship.work.toml"
link_path "$REPO_DIR/ghostty" "$HOME/.config/ghostty"
link_path "$REPO_DIR/helix" "$HOME/.config/helix"
link_path "$REPO_DIR/nvim" "$HOME/.config/nvim"
link_path "$REPO_DIR/zellij" "$HOME/.config/zellij"
link_path "$REPO_DIR/gitui" "$HOME/.config/gitui"
link_path "$REPO_DIR/bat" "$HOME/.config/bat"

if [ -f "$REPO_DIR/update_config.work.sh" ]; then
	echo "running work link hook"
	bash "$REPO_DIR/update_config.work.sh"
fi

echo "all configs are updated"
