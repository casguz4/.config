#!/bin/sh

if defaults read -g AppleInterfaceStyle 2>/dev/null | grep -q 'Dark'; then
	sed -i '' 's/^palette = .*/palette = "catppuccin_mocha"/' ~/.config/starship.toml
else
	sed -i '' 's/^palette = .*/palette = "catppuccin_latte"/' ~/.config/starship.toml
fi
