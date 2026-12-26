#!/usr/bin/env bash
set -euo pipefail

msg() { echo ":: $1"; }

ensure_deps() {
  local -A deps=(
    [curl]=curl
    [tar]=tar
    [xz]=xz-utils
    [fc-cache]=fontconfig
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

fonts=(
  "JetBrainsMono"
  "RobotoMono"
  "SourceCodePro"
  "NerdFontsSymbolsOnly"
)

FONT_VERSION="v3.4.0"
FONTS_DIR="$HOME/.local/share/fonts"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$FONTS_DIR"

installed=0
skipped=0
failed=0

msg "Installing Nerd Fonts $FONT_VERSION to $FONTS_DIR"

for font in "${fonts[@]}"; do
  if find "$FONTS_DIR/$font" -name '*.ttf' ! -name '*NerdFontMono-*' 2>/dev/null | grep -q .; then
    echo "  - $font already installed, skipping"
    ((skipped++)) || true
    continue
  fi

  echo "  - Downloading $font..."
  if ! curl -fsSL --retry 3 --connect-timeout 30 \
    "https://github.com/ryanoasis/nerd-fonts/releases/download/${FONT_VERSION}/${font}.tar.xz" \
    -o "$tmp/${font}.tar.xz"; then
    echo "    Failed to download $font" >&2
    ((failed++)) || true
    continue
  fi

  mkdir -p "$FONTS_DIR/$font"
  if tar -xJf "$tmp/${font}.tar.xz" -C "$FONTS_DIR/$font/"; then
    echo "    Installed $font"
    ((installed++)) || true
  else
    echo "    Failed to extract $font" >&2
    rm -rf "${FONTS_DIR:?}/${font:?}"
    ((failed++)) || true
  fi
  rm -f "$tmp/${font}.tar.xz"
done

msg "Updating font cache..."
fc-cache -f

echo
echo "Nerd Fonts installation summary:"
echo "  Installed: $installed"
echo "  Skipped (already present): $skipped"
echo "  Failed: $failed"
echo "Fonts directory: $FONTS_DIR"

[ "$failed" -eq 0 ]
