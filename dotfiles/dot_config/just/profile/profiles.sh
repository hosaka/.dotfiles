#!/bin/bash
# shellcheck disable=SC2016 # jq variables in single quotes
#
# Sourced; the profiles of .chezmoidata/packages.toml for the profile recipes (`{{ profiles }}`), the chezmoi script
# that says when to sync and vast-mklive's build.sh. `dev:python` is the [packages.dev.python] table, `common` is always
# on, the others are on when they are in the `profiles` list of the chezmoi config.
#
# Reads `chezmoi data` once, VAST_PROFILE_DATA stands in for it. VAST_PROFILES replaces the list of the profiles that
# are on, `on` and `off` pass the list they are about to write.

data=${VAST_PROFILE_DATA:-$(chezmoi data --format json)}
if [ -n "${VAST_PROFILES:-}" ]; then
  data=$(jq --argjson list "$VAST_PROFILES" '.profiles = $list' <<<"$data")
fi

_profiles_defs='
  def profiles:
    def tree($p): to_entries[] | select(.value | type == "object") | ($p + .key) as $n
      | {name: $n, packages: (.value.packages // []), services: (.value.services // [])},
        (.value | tree($n + ":"));
    [.packages | tree("")];
  def on: ["common"] + (.profiles // []);
  def on_profiles: on as $on | profiles[] | select(.name | IN($on[]));
  def meta: "vast-profile-" + gsub(":"; "-");
'

# a jq filter on the data, with the definitions above
query() { jq -r "$_profiles_defs$1" <<<"$data"; }

csort() { LC_ALL=C sort; }

# "a, b, c"
list_of() {
  local s
  printf -v s '%s, ' "$@"
  printf '%s' "${s%, }"
}

# whether the first argument is one of the others
contains() {
  local item=$1
  shift
  grep -qxF -- "$item" < <(printf '%s\n' "$@")
}

# a config from before the list would turn every profile off
has_list() { [ "$(query 'has("profiles")')" = true ]; }

# every profile but common, and the ones in the list
names() { query 'profiles[] | select(.name != "common") | .name'; }
listed() { query '.profiles // [] | .[]'; }

# names in the list that packages.toml does not have
unknown() { query '(on - [profiles[].name])[]'; }

# "<package> <profile> <dependencies>" for every profile that is on
wanted() { query 'on_profiles | [(.name | meta), .name, (.packages | map(. + ">=0") | unique)[]] | join(" ")'; }
wanted_packages() { query '[on_profiles | .packages[]] | unique[]'; }
wanted_services() { query '[on_profiles | .services[]] | unique[]'; }
all_services() { query '[profiles[].services[]] | unique[]'; }

# the vast-profile-* packages that are installed, and the dependencies of one
installed() { xbps-query -l | awk '$2 ~ /^vast-profile-/ { sub(/-[^-]+$/, "", $2); print $2 }'; }
deps_of() { xbps-query -x "$1" | csort | paste -sd' '; }

# the profile of a vast-profile-* package, the package when packages.toml no longer has it
profile_of() { query "profiles[] | select((.name | meta) == \"$1\") | .name" | grep . || echo "$1"; }

# installed profiles that are off
stale() { LC_ALL=C comm -13 <(wanted | cut -d' ' -f1 | csort) <(installed | csort); }

# whether the installed profiles and the linked services match the list
in_sync() {
  local meta deps service
  while read -r meta _ deps; do
    xbps-query "$meta" >/dev/null 2>&1 && [ "$(deps_of "$meta")" = "$deps" ] || return 1
  done < <(wanted)
  [ -z "$(stale)" ] || return 1
  for service in $(wanted_services); do
    [ ! -d "/etc/sv/$service" ] || [ -e "/var/service/$service" ] || return 1
  done
}
