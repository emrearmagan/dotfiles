#!/usr/bin/env bash

# Apply macOS preferences.
#
# Usage:
#   ./setup --tag macos

# Show three recent apps in the Dock; restart it to apply the limit.
defaults write com.apple.dock show-recents -bool true
defaults write com.apple.dock show-recent-count -int 3
killall Dock

# Enable key repeat in WezTerm. Fully quit and reopen it afterward.
defaults write com.github.wez.wezterm ApplePressAndHoldEnabled -bool false

# OmniWM needs "Displays have separate Spaces". Takes effect after logging out.
defaults write com.apple.spaces spans-displays -bool false

# Start OmniWM at login instead of AeroSpace.
osascript -e 'tell application "System Events" to if exists login item "AeroSpace" then delete login item "AeroSpace"'
osascript -e 'tell application "System Events" to if not (exists login item "OmniWM") then make login item at end with properties {path:"/Applications/OmniWM.app", hidden:false}'

# Start Spark hidden at login.
osascript -e 'tell application "System Events" to if not (exists login item "Spark Desktop") then make login item at end with properties {path:"/Applications/Spark Desktop.app", hidden:true}'

brew services restart sketchybar
skhd --start-service

# Set the wallpaper on every desktop.
osascript -e "tell application \"System Events\" to tell every desktop to set picture to \"$REPO_ROOT/config/wallpaper/forest.png\""

defaults write mo.com.sleeplessmind.kindaVim appsToIgnore -string '["com.abueammar.tinycast","net.kovidgoyal.kitty","com.mitchellh.ghostty","com.github.wez.wezterm","com.googlecode.iterm2","com.raycast-x.macos","net.kovidgoyal.kitty-quick-access"]'
