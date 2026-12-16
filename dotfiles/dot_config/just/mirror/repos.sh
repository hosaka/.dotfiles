#!/bin/bash
#
# The Void repository functions of the mirror recipes (`{{ repos }}`).
# Mirrors rsync with timestamps, so the Last-Modified times of a repodata on
# both sides differ by how far the mirror lags, give or take a few seconds.

# the repositories of the official mirrors as repo:arch, status leaves out the
# ones the mirror does not carry
# shellcheck disable=SC2034 # used by the recipes
void_repos=(
  current:x86_64 current/nonfree:x86_64 current/debug:x86_64
  current/multilib:x86_64 current/multilib/nonfree:x86_64
  current:i686 current/nonfree:i686 current/debug:i686
  current:armv7l current/nonfree:armv7l current/debug:armv7l
  current:armv6l current/nonfree:armv6l current/debug:armv6l
  current/musl:x86_64-musl current/musl/nonfree:x86_64-musl current/musl/debug:x86_64-musl
  current/musl:armv7l-musl current/musl/nonfree:armv7l-musl current/musl/debug:armv7l-musl
  current/musl:armv6l-musl current/musl/nonfree:armv6l-musl current/musl/debug:armv6l-musl
  current/aarch64:aarch64 current/aarch64/nonfree:aarch64 current/aarch64/debug:aarch64
  current/aarch64:aarch64-musl current/aarch64/nonfree:aarch64-musl current/aarch64/debug:aarch64-musl
)

# the repo of an arch's main repository, the same as xbps' 00-repository-main.conf
repo_of() {
  case $1 in
  aarch64*) echo current/aarch64 ;;
  *-musl) echo current/musl ;;
  *) echo current ;;
  esac
}

# the Last-Modified time of a URL as epoch seconds, fails with 2 when the URL
# does not exist and 1 when it can't be read
mtime() {
  local headers modified
  headers=$(curl -sSI --max-time 20 -- "$1" | tr -d '\r') || return 1
  case $(awk 'NR == 1 { print $2 }' <<<"$headers") in
  200) ;;
  404) return 2 ;;
  *) return 1 ;;
  esac
  modified=$(grep -i '^last-modified:' <<<"$headers" | cut -d' ' -f2-) || return 1
  date -ud "$modified" +%s
}

# seconds as 1d 2h 3m
duration() {
  local s=$1 out=()
  if [ "$s" -ge 86400 ]; then out+=("$((s / 86400))d"); fi
  if [ $((s % 86400)) -ge 3600 ]; then out+=("$((s % 86400 / 3600))h"); fi
  if [ $((s % 3600)) -ge 60 ]; then out+=("$((s % 3600 / 60))m"); fi
  if [ ${#out[@]} -eq 0 ]; then out=("${s}s"); fi
  echo "${out[*]}"
}

# epoch seconds as a UTC date
utc() {
  date -ud "@$1" '+%F %T'
}

# the lag of a mirror from the upstream and mirror times: `4h 12m behind`,
# `3m ahead` or `in sync`, fails when behind
lag() {
  local drift=$(($1 - $2)) tolerance=60
  if [ "$drift" -gt "$tolerance" ]; then
    echo "$(duration "$drift") behind"
    return 1
  elif [ "$drift" -lt "-$tolerance" ]; then
    echo "$(duration $((-drift))) ahead"
  else
    echo "in sync"
  fi
}
