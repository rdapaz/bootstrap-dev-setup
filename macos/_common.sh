#!/usr/bin/env bash
# Shared helpers for the macOS bootstrap scripts.

set -euo pipefail

TS="$(date +%Y%m%d-%H%M%S)"

c_cyan='\033[0;36m'; c_green='\033[0;32m'; c_yellow='\033[0;33m'; c_reset='\033[0m'
step() { printf "\n${c_cyan}==> %s${c_reset}\n" "$1"; }
ok()   { printf "    ${c_green}[ok]${c_reset} %s\n" "$1"; }
warn() { printf "    ${c_yellow}[!] ${c_reset} %s\n" "$1"; }

assert_brew() {
  if ! command -v brew >/dev/null 2>&1; then
    warn "Homebrew not found. Installing it now..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    # Make brew available in this session (Apple Silicon vs Intel)
    if [ -x /opt/homebrew/bin/brew ]; then eval "$(/opt/homebrew/bin/brew shellenv)"; fi
    if [ -x /usr/local/bin/brew ]; then eval "$(/usr/local/bin/brew shellenv)"; fi
  fi
}

brew_install() {       # brew_install <formula>
  if brew list --formula "$1" >/dev/null 2>&1; then ok "$1 already installed"; return; fi
  printf "    installing %s ...\n" "$1"; brew install "$1" >/dev/null; ok "$1 installed"
}

# Install the package, or upgrade it when an older version is already installed.
brew_latest() {        # brew_latest <--formula|--cask> <name>
  if brew list "$1" "$2" >/dev/null 2>&1; then
    printf "    upgrading %s if outdated ...\n" "$2"
    if brew upgrade "$1" "$2" >/dev/null; then ok "$2 is the latest version"
    else warn "$2 upgrade failed; keeping the installed version"; fi
  else
    printf "    installing %s ...\n" "$2"; brew install "$1" "$2" >/dev/null; ok "$2 installed"
  fi
}

backup_if_exists() {   # backup_if_exists <path>
  if [ -e "$1" ]; then cp -R "$1" "$1.bak-$TS"; warn "Backed up $1 -> $1.bak-$TS"; fi
}

wezterm_bg_dir() { local d="$HOME/.config/wezterm/backgrounds"; mkdir -p "$d"; printf '%s' "$d"; }

# True if the directory contains at least one image. NOTE: don't test this with
# a single `ls dir/*.png dir/*.jpg ...` -- ls exits non-zero when ANY glob has
# no match, even if the others do.
has_images() {   # has_images <dir>
  local f
  for f in "$1"/*.png "$1"/*.jpg "$1"/*.jpeg "$1"/*.webp; do
    [ -f "$f" ] && return 0
  done
  return 1
}

# Touch ~/.wezterm.lua so a RUNNING WezTerm auto-reloads and re-rolls the image.
touch_wezterm_config() {
  local cfg="$HOME/.wezterm.lua"
  if [ -f "$cfg" ]; then touch "$cfg"; ok "Touched $cfg (a running WezTerm will reload)"; fi
}

# Download N fresh random SFW anime images into the backgrounds folder.
get_random_backgrounds() {   # get_random_backgrounds [count]
  local count="${1:-7}" dir got=0 url
  dir="$(wezterm_bg_dir)"
  for i in $(seq 1 "$count"); do
    if url="$(curl -fsSL --max-time 20 https://nekos.best/api/v2/neko | python3 -c 'import sys,json; print(json.load(sys.stdin)["results"][0]["url"])' 2>/dev/null)"; then
      curl -fsSL --max-time 60 -o "$dir/waifu-$i.png" "$url" && got=$((got+1))
    fi
  done
  if [ "$got" -gt 0 ]; then ok "Downloaded $got image(s) -> $dir"; else warn "Could not download images."; fi
}

get_anime_background() {   # get_anime_background [pinned_source_dir] [force]
  step "Installing WezTerm background images"
  local srcdir="${1:-}" force="${2:-0}" dst n=0
  local dir; dir="$(wezterm_bg_dir)"
  if [ "$force" = "1" ]; then
    rm -f "$dir"/*.png "$dir"/*.jpg "$dir"/*.jpeg "$dir"/*.webp 2>/dev/null || true
    warn "Removed existing background(s) (refresh)"
  fi
  # Prefer the pinned images bundled in the repo: sync any that are missing or
  # changed, leaving extra user-added images alone.
  if [ -n "$srcdir" ] && has_images "$srcdir"; then
    for f in "$srcdir"/*.png "$srcdir"/*.jpg "$srcdir"/*.jpeg "$srcdir"/*.webp; do
      [ -f "$f" ] || continue
      dst="$dir/$(basename "$f")"
      if [ ! -f "$dst" ] || ! cmp -s "$f" "$dst"; then cp "$f" "$dst"; n=$((n+1)); fi
    done
    if [ "$n" -gt 0 ]; then ok "Synced $n pinned background(s) -> $dir"; touch_wezterm_config
    else ok "Pinned backgrounds already up to date"; fi
    return
  fi
  # No pinned images in the repo: keep whatever is there, or download a random set
  if has_images "$dir"; then
    ok "background(s) already present"; return
  fi
  get_random_backgrounds 7
  touch_wezterm_config
}

copy_nvim_config() {   # copy_nvim_config <config_dir> <nvim_cfg>
  local src="$1/nvim/lua" cfg="$2"
  mkdir -p "$cfg/lua/configs" "$cfg/lua/plugins"
  backup_if_exists "$cfg/lua/chadrc.lua";            cp "$src/chadrc.lua"            "$cfg/lua/chadrc.lua"
  backup_if_exists "$cfg/lua/configs/lspconfig.lua"; cp "$src/configs/lspconfig.lua" "$cfg/lua/configs/lspconfig.lua"
  backup_if_exists "$cfg/lua/configs/conform.lua";   cp "$src/configs/conform.lua"   "$cfg/lua/configs/conform.lua"
  backup_if_exists "$cfg/lua/plugins/init.lua";      cp "$src/plugins/init.lua"      "$cfg/lua/plugins/init.lua"
}
