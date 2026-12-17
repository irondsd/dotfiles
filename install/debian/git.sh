#!/usr/bin/env bash

set -euo pipefail
umask 077

shared=$(realpath -e -- "${1:?Pass the path to the shared Git config.}")
config_dir=${XDG_CONFIG_HOME:-$HOME/.config}/git
global=$config_dir/config
profile=$config_dir/dotfiles-debian.conf

mkdir -p "$config_dir"
if [[ -e $global ]]; then
  git config --file "$global" --list >/dev/null
fi
stage=$(mktemp -d "$config_dir/.dotfiles-git.XXXXXX")
trap 'rm -f "$stage/profile" "$stage/global"; rmdir "$stage"' EXIT

git config --file "$stage/profile" include.path "$shared"

configure_git_signing() {
  local format email entry selector
  local -a keys=()

  format=$(git -C / config --includes --get gpg.format || true)
  if [[ ${format:-openpgp} != openpgp ]]; then
    return
  fi

  email=$(git -C / config --includes --get user.email ||
    git config --file "$shared" --get user.email)
  entry=$(git -C / config --includes --show-origin --get user.signingkey || true)
  selector=
  if [[ -n $entry && ${entry%%$'\t'*} != "file:$profile" ]]; then
    selector=${entry#*$'\t'}
  fi
  if command -v gpg >/dev/null && [[ -d ${GNUPGHOME:-$HOME/.gnupg} ]]; then
    mapfile -t keys < <(
      gpg --batch --with-colons --fingerprint --list-secret-keys "${selector:-<$email>}" 2>/dev/null |
        awk -F: '
          $1 == "sec" { primary = 1; usable = ($2 !~ /[redi]/ && $12 ~ /S/) }
          $1 == "fpr" && primary { if (usable) print $10; primary = 0 }
        '
    )
  fi

  if (( ${#keys[@]} == 1 )); then
    git config --file "$stage/profile" user.signingkey "${keys[0]}"
    printf 'Git signing key: %s\n' "${keys[0]}"
  else
    git config --file "$stage/profile" commit.gpgsign false
    printf 'Generate or select one OpenPGP signing key and rerun the bootstrap to enable signing.\n'
  fi
}

configure_git_signing

if ! git config --file "$global" --fixed-value --get-all include.path "$profile" >/dev/null; then
  if [[ -L $global || -d $global ]]; then
    printf 'Add %s as an include in %s, then rerun the bootstrap.\n' "$profile" "$global" >&2
    exit 1
  fi
  git config --file "$stage/global" include.path "$profile"
  if [[ -f $global ]]; then
    printf '\n' >> "$stage/global"
    cat "$global" >> "$stage/global"
    chmod --reference="$global" "$stage/global"
  fi
fi

if ! cmp -s "$stage/profile" "$profile"; then
  mv -f -- "$stage/profile" "$profile"
fi
if [[ -f $stage/global ]]; then
  mv -f -- "$stage/global" "$global"
fi
