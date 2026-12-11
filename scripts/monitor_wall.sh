#!/bin/bash
# Compatibility for old autostart entries. The shell owns WallpaperSync.
set -eu
exec qs -n -d -p "${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"
