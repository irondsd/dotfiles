#!/usr/bin/env bash

set -euo pipefail

dotfiles=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)
config_home=${XDG_CONFIG_HOME:-$HOME/.config}

if [[ $(uname -s) != Linux || ! -r /etc/os-release ]]; then
  printf 'This profile requires Debian.\n' >&2
  exit 1
fi
# shellcheck source=/dev/null
. /etc/os-release
if [[ ${ID:-} != debian ]]; then
  printf 'This profile requires Debian.\n' >&2
  exit 1
fi
if (( EUID == 0 )); then
  printf 'Run this as your regular user. The --packages option uses sudo for APT.\n' >&2
  exit 1
fi

case "$#:${1:-}" in
  0:) ;;
  1:--packages)
    sudo apt-get update
    sudo apt-get install -y git gnupg pinentry-curses micro zsh starship \
      zsh-autosuggestions zsh-syntax-highlighting zoxide eza
    ;;
  *)
    printf 'Usage: %s [--packages]\n' "$0" >&2
    exit 2
    ;;
esac

for command in git micro zsh starship; do
  if ! command -v "$command" >/dev/null; then
    printf '%s is missing. Run the bootstrap with --packages.\n' "$command" >&2
    exit 1
  fi
done

link_config() {
  local source=$1 destination=$2 parent backup stage
  if [[ -L $destination && $(readlink "$destination") == "$source" ]]; then
    return
  fi
  if [[ -d $destination && ! -L $destination ]]; then
    printf 'Expected a config file at %s, found a directory.\n' "$destination" >&2
    return 1
  fi

  parent=$(dirname "$destination")
  mkdir -p "$parent"
  if [[ -e $destination || -L $destination ]]; then
    backup=$(mktemp -d "$destination.backup.XXXXXX")
    cp -a -- "$destination" "$backup/"
    printf 'Backed up %s to %s\n' "$destination" "$backup"
  fi

  stage=$(mktemp -d "$parent/.dotfiles-link.XXXXXX")
  ln -s -- "$source" "$stage/config"
  mv -Tf -- "$stage/config" "$destination"
  rmdir "$stage"
}

zsh -n "$dotfiles/zsh/.zshrc.debian"
STARSHIP_CONFIG="$dotfiles/starship/config.toml" starship prompt --status 0 >/dev/null
link_config "$dotfiles/zsh/.zshrc.debian" "$HOME/.zshrc"
link_config "$dotfiles/starship/config.toml" "$config_home/starship.toml"

bash "$dotfiles/install/debian/git.sh" "$dotfiles/git/.gitconfig"

printf 'Debian dotfiles installed. Open a new session or run zsh.\n'
