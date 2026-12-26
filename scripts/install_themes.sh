#!/usr/bin/env bash
set -euo pipefail

msg() { echo ":: $1"; }

ensure_deps() {
  local -A deps=(
    [git]=git
    [sassc]=sassc
    [gtk-update-icon-cache]=gtk-update-icon-cache
  )
  local -a missing=()

  for cmd in "${!deps[@]}"; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("${deps[$cmd]}")
  done

  if ((${#missing[@]})); then
    msg "Installing missing dependencies: ${missing[*]}"
    sudo apt-get update
    sudo apt-get install -y "${missing[@]}"
  fi
}

ensure_deps

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

msg "Cloning Orchis and Colloid sources..."
git clone --depth 1 https://github.com/vinceliuice/Orchis-theme.git "$tmp/orchis"
git clone --depth 1 https://github.com/vinceliuice/Colloid-icon-theme.git "$tmp/colloid"

msg "Installing GTK themes..."
mkdir -p "$HOME/.themes"
(
  cd "$tmp/orchis"
  ./install.sh -d "$HOME/.themes" -c dark -s standard -t default grey green purple orange pink
  ./install.sh -d "$HOME/.themes" -c dark -s standard -t default --tweaks nord
  ./install.sh -d "$HOME/.themes" -c dark -s standard -t purple --tweaks dracula
)

msg "Installing icon themes..."
mkdir -p "$HOME/.local/share/icons"
(
  cd "$tmp/colloid"
  ./install.sh -d "$HOME/.local/share/icons" -t default grey orange
  ./install.sh -d "$HOME/.local/share/icons" -s dracula -t default grey
  ./install.sh -d "$HOME/.local/share/icons" -s nord -t default
  ./install.sh -d "$HOME/.local/share/icons" -s gruvbox -t default
  ./install.sh -d "$HOME/.local/share/icons" -s everforest -t default
  ./install.sh -d "$HOME/.local/share/icons" -s catppuccin -t default
)

APPLY_GTK="Orchis-Grey-Dark"
APPLY_ICON="Colloid-Grey-Dracula-Dark"

SETTINGS_INI="$HOME/.config/gtk-3.0/settings.ini"
if [ -f "$SETTINGS_INI" ]; then
  cur_gtk=$(sed -n 's/^gtk-theme-name=//p' "$SETTINGS_INI")
  cur_icon=$(sed -n 's/^gtk-icon-theme-name=//p' "$SETTINGS_INI")
  [ -n "$cur_gtk" ] && APPLY_GTK="$cur_gtk"
  [ -n "$cur_icon" ] && APPLY_ICON="$cur_icon"
fi

msg "Applying theme: $APPLY_GTK + $APPLY_ICON"
mkdir -p "$HOME/.config/gtk-3.0"
cat >"$SETTINGS_INI" <<EOF
[Settings]
gtk-theme-name=$APPLY_GTK
gtk-icon-theme-name=$APPLY_ICON
EOF

echo "Done. Installed themes:"
ls "$HOME/.themes"
echo "Installed icons:"
ls "$HOME/.local/share/icons"
