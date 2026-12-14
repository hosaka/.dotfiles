# shellcheck source-path=SCRIPTDIR source=.config/just/log.sh
. ~/.config/just/log.sh
# shellcheck source-path=SCRIPTDIR source=.config/just/sudo.sh
. ~/.config/just/sudo.sh

hush() {
  "$@" >/dev/null 2>&1
}

has() {
  hush type -t "$@"
}

need() {
  if ! has "$1"; then
    error "need '$1' (command not found)"
  fi
}

ensure() {
  if ! "$@"; then
    error "command failed: $*"
  fi
}

# add to path if not already present
onpath() {
  if [ -d "$1" ]; then
    case ":${PATH:=$1}:" in
    *:"$1":*) ;;
    *) PATH="$1:$PATH" ;;
    esac
  fi
}

# source if exists
include() {
  if [ -e "$*" ]; then
    # shellcheck disable=SC1090 # arbitrary include
    . "$*"
  fi
}
