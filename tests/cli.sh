#!/usr/bin/env bash
# Requires Aura runtime dependencies. All Git writes and links stay in a fixture.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
aura=$root/cli/target/release/aura
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" XDG_STATE_HOME="$tmp/state" XDG_CONFIG_HOME="$tmp/config"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR
mkdir "$HOME" "$tmp/test source"
cd "$tmp/test source"
git init -qb main
cp "$root/.gitignore" .
for name in btop kitty nvim nwg-look scripts swaync quickshell hypr; do
    mkdir "$name"
    touch "$name/example"
done
touch hypr/{colors.lua,colors.conf,hyprland.lua,wall.jpg} kitty/colors.conf quickshell/{shell.qml,gtk-palette.css}
revision() {
    echo "$1" > VERSION
    git add .
    git -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm "$1"
}
revision one
"$aura" install --source "$PWD" --dry-run
test ! -e "$XDG_STATE_HOME"
test ! -e "$XDG_CONFIG_HOME"
mkdir -p "$XDG_CONFIG_HOME/kitty"
echo keep >"$XDG_CONFIG_HOME/kitty/local"
ln -s ../original "$XDG_CONFIG_HOME/hypr"
if "$aura" install --source "$PWD"; then exit 1; fi
"$aura" install --source "$PWD" --backup-existing
"$aura" install
"$aura" doctor
current="$XDG_STATE_HOME/aurashell/cli/active/current"
test ! -e "$current/hypr/wall.jpg"
echo theme > "$current/kitty/colors.generated.conf"
revision two
"$aura" update --dry-run
test "$(cat "$current/VERSION")" = one
"$aura" update
test "$(cat "$current/VERSION")" = two
test "$(cat "$current/kitty/colors.generated.conf")" = theme
"$aura" update
"$aura" rollback --dry-run
test "$(cat "$current/VERSION")" = two
"$aura" rollback
test "$(cat "$current/VERSION")" = one
"$aura" uninstall --dry-run
test -L "$XDG_CONFIG_HOME/kitty"
"$aura" uninstall
test "$(cat "$XDG_CONFIG_HOME/kitty/local")" = keep
test "$(readlink "$XDG_CONFIG_HOME/hypr")" = ../original
"$aura" uninstall
echo PASS

export XDG_CONFIG_HOME="$tmp/empty-config"
# Restricted PATH: only test doubles can handle package requests.
mkdir "$tmp/mock"
printf '%s\n' '#!/bin/sh' 'echo "core git 1"; echo "extra kitty 1"; echo "extra cava 1"' > "$tmp/mock/pacman"
printf '%s\n' '#!/bin/sh' 'echo "$*" >> "$HOME/calls"' > "$tmp/mock/sudo"
chmod +x "$tmp/mock/"*
old_path=$PATH; export PATH="$tmp/mock"
trap 'PATH=$old_path; rm -rf -- "$tmp"' EXIT
if "$aura" install --with-deps --dry-run 2>"$tmp/log"; then exit 1; fi
[[ $(<"$tmp/log") == *"Unavailable in local core/extra"* && ! -e "$HOME/calls" ]]
if "$aura" install --with-deps <<< n 2>"$tmp/log"; then exit 1; fi
[[ ! -e "$HOME/calls" ]]
if "$aura" install --with-deps <<< y 2>"$tmp/log"; then exit 1; fi
[[ $(<"$HOME/calls") == "pacman -S --needed core/git extra/kitty" ]]
[[ $(<"$tmp/log") == *"Missing requirements"* ]]
echo "PASS package simulation"
