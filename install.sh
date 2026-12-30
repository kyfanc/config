#!/bin/bash

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# install brew
if ! command -v brew >/dev/null 2>&1; then
	echo "installing brew..."
	bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

#
# install brew packages
#
for bf in "$REPO_DIR/brewfile" "$REPO_DIR/brewfile.work" "$HOME/.brewfile.local"; do
	if [ -f "$bf" ]; then
		echo "installing packages from $bf"
		brew bundle install --file="$bf"
	fi
done
brew install --no-quarantine --cask ghostty

#
# zellij plugins
#
echo "downloading zellij plugins"
mkdir -p "$REPO_DIR/zellij/plugins"
curl -L https://github.com/dj95/zjstatus/releases/download/v0.20.2/zjstatus.wasm > "$REPO_DIR/zellij/plugins/zjstatus.wasm"
echo "zellij plugins are downloaded"
echo "!! ACTION_ITEM: might require granting permission on first launch!"

echo "all tools are installed"

bash "$REPO_DIR/update_config.sh"

#
#  fish
#
echo "configuring fish"
FISH_BIN="$(command -v fish)"
if ! grep -qxF "$FISH_BIN" /etc/shells; then
	echo "$FISH_BIN" | sudo tee -a /etc/shells >/dev/null
fi
if [ "${SHELL:-}" != "$FISH_BIN" ]; then
	chsh -s "$FISH_BIN"
fi
echo "set fish as default shell"
echo "install fisher"
fish -c '
	curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source
	fisher install jorgebucaran/fisher
	fisher install jorgebucaran/nvm.fish
	fisher install PatrickF1/fzf.fish
'
echo "fish is ready"

#
#  screenshots
#
mkdir -p "$HOME/Screenshots"
defaults write com.apple.screencapture location "$HOME/Screenshots"

#
#  work post-install hooks
#
if [ -d "$REPO_DIR/install.work.d" ]; then
	for hook in "$REPO_DIR/install.work.d/"*.sh; do
		[ -f "$hook" ] || continue
		echo "running work install hook: $hook"
		bash "$hook"
	done
fi

echo "done"

