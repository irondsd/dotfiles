#!/usr/bin/env bash

set -euo pipefail

profile_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
caddy_config="$profile_dir/caddy/Caddyfile"
samba_config="$profile_dir/samba/smb.conf"

case "$#:${1:-}" in
  0:|1:--apply) ;;
  *)
    printf 'Usage: %s [--apply]\n' "$0" >&2
    exit 2
    ;;
esac

for command in caddy testparm; do
  if ! command -v "$command" >/dev/null; then
    printf 'Missing %s. Install the caddy and samba packages first.\n' "$command" >&2
    exit 1
  fi
done

caddy validate --config "$caddy_config" --adapter caddyfile
testparm -s "$samba_config" >/dev/null

if (( $# == 0 )); then
  printf 'Caddy and Samba configuration validated.\n'
  exit 0
fi

if ! mountpoint -q /srv/hdd || [[ ! -d /home/irondsd/dev ]]; then
  printf 'Mount /srv/hdd and create /home/irondsd/dev before applying this profile.\n' >&2
  exit 1
fi

sudo -v
backup_dir=

install_config() {
  local source=$1 target=$2 staged_config

  if sudo test -f "$target" && sudo cmp -s -- "$source" "$target"; then
    return
  fi

  if sudo test -e "$target" || sudo test -L "$target"; then
    if [[ -z $backup_dir ]]; then
      backup_dir=$(sudo mktemp -d /var/backups/dotfiles-server.XXXXXX)
      printf 'Saving previous configuration in %s\n' "$backup_dir"
    fi
    sudo cp -a -- "$target" "$backup_dir/"
  fi

  staged_config=$(sudo mktemp "${target}.XXXXXX")
  if ! sudo install -m 0644 -o root -g root -- "$source" "$staged_config" ||
     ! sudo mv -fT -- "$staged_config" "$target"; then
    sudo rm -f -- "$staged_config"
    return 1
  fi
}

install_config "$caddy_config" /etc/caddy/Caddyfile
install_config "$samba_config" /etc/samba/smb.conf
sudo systemctl enable caddy.service smbd.service nmbd.service
sudo systemctl reload-or-restart caddy.service smbd.service nmbd.service
