# shellcheck shell=bash
# age with YubiKeys, sourced by the key recipes and by age-yubikey, chezmoi's age.command

# `<listed>\t<recipient>\t<serial>\t<slot>\t<name>\t<pin>\t<touch>` for each age slot on the
# plugged in YubiKeys, listed is yes when the recipients file has the slot's recipient
yubikey_slots() {
  local recipients=$1 serial='' slot='' name='' pin='' touch='' legacy='' line recipient listed form
  while IFS= read -r line; do
    case $line in
      '#'*'Serial: '*) serial=${line#*Serial: } serial=${serial%%,*} slot=${line##*Slot: } legacy='' ;;
      '#'*'Name: '*) name=${line#*Name: } ;;
      '#'*'PIN policy: '*) pin=${line#*PIN policy: } pin=${pin%% *} ;;
      '#'*'Touch policy: '*) touch=${line#*Touch policy: } touch=${touch%% *} ;;
      '#'*'Legacy recipient: '*) legacy=${line#*Legacy recipient: } ;;
      age1*)
        # A slot made by age-plugin-yubikey 0.5 or earlier also goes by its age1yubikey1
        # recipient, which the plugin only prints in a comment. The slot shows up with the
        # form the recipients file has, otherwise the old one, which older plugins know too.
        recipient=${legacy:-$line} listed=no
        for form in "$line" "$legacy"; do
          if [ -n "$form" ] && grep -qxF -- "$form" "$recipients" 2>/dev/null; then
            recipient=$form listed=yes
          fi
        done
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$listed" "$recipient" "$serial" "$slot" "$name" "${pin,,}" "${touch,,}"
        ;;
    esac
  done < <(age-plugin-yubikey --list 2>/dev/null)
}

# A stub for every age slot on the plugged in YubiKeys, stubs only point at a slot and are not
# secret. The plugin tries them in order and stops at a slot that needs a PIN or touch, so the
# slots that need neither go first and the others only get used when nothing else matches.
yubikey_identities() {
  { age-plugin-yubikey --identity 2>/dev/null || true; } | awk '
    /^#/ {
      block = block $0 "\n"
      if ($0 ~ /(PIN|Touch) policy: / && $0 !~ /policy: Never/) asks = 1
      next
    }
    /^AGE-PLUGIN-YUBIKEY-/ {
      if (asks) later = later block $0 "\n"; else first = first block $0 "\n"
      block = ""; asks = 0
    }
    END { printf "%s%s", first, later }
  '
}

# The git repository in the current directory: its root, its recipients.txt and the command
# that runs the key recipes on it. In chezmoi's source a secret's plaintext is the deployed
# file, in any other repository it's the file next to the .age one.
# shellcheck disable=SC2034 # cmd is for the recipes' messages
repo() {
  root=$(git rev-parse --show-toplevel 2>/dev/null) || error "not in a git repository"
  recipients=$root/recipients.txt
  [ -f "$recipients" ] || error "$(short_path "$root") has no recipients.txt"
  chezmoi=false cmd='j key'
  if command -v chezmoi >/dev/null && [ "$root" = "$(chezmoi execute-template '{{ .chezmoi.workingTree }}' 2>/dev/null)" ]; then
    chezmoi=true cmd='j dot key'
  fi
}

# the plugged in YubiKeys' slots and identities, fails unless one of them is in recipients.txt
use_yubikeys() {
  slots=$(yubikey_slots "$recipients")
  grep -q '^yes' <<<"$slots" || error "no YubiKey from recipients.txt is readable (plugged in, pcscd running)"
  identities=$(yubikey_identities)
}

# `<plaintext>\t<.age file>` for every secret, or for the given files, which can be either.
# The .age file is empty for a plaintext that has none yet, it goes last so read keeps it.
# In chezmoi's source every secret means the ones chezmoi manages, the ones .chezmoiignore
# skips on this machine are left out.
pairs() {
  local file
  if [ $# -eq 0 ]; then
    if $chezmoi; then
      while IFS= read -r file; do
        printf '%s\t%s\n' "$file" "$(chezmoi source-path "$file")"
      done < <(chezmoi managed --include encrypted --path-style absolute)
    else
      while IFS= read -r file; do
        printf '%s\t%s\n' "$root/${file%.age}" "$root/$file"
      done < <(git -C "$root" ls-files --cached --others --exclude-standard -- '*.age')
    fi
    return
  fi
  for file; do
    file=$(realpath -m "$file")
    if [[ $file == *.age ]]; then
      if $chezmoi; then
        printf '%s\t%s\n' "$(chezmoi target-path "$file")" "$file"
      else
        printf '%s\t%s\n' "${file%.age}" "$file"
      fi
    elif $chezmoi; then
      # the source path can be an unencrypted file, callers check for .age
      printf '%s\t%s\n' "$file" "$(chezmoi source-path "$file" 2>/dev/null || true)"
    else
      printf '%s\t%s\n' "$file" "$([ ! -e "$file.age" ] || printf '%s' "$file.age")"
    fi
  done
}

# `<file>.age -decrypt` in .gitattributes keeps a secret off the disk, it's only ever decrypted
# where it's used
encrypted_only() {
  local attr
  attr=$(git -C "$root" check-attr decrypt -- "$1")
  [ "${attr##*: }" = unset ]
}

# a file relative to the repository, or to ~ outside of it
short_path() {
  case $1 in
    "$root"/*) printf '%s\n' "${1#"$root"/}" ;;
    *) printf '%s\n' "${1/#$HOME/\~}" ;;
  esac
}

# the identities go in on fd 3, so stdin is free for what decrypts with them
age_decrypt() {
  age --decrypt --identity /dev/fd/3 "$1" 3<<<"$identities"
}

# $1 or stdin encrypted to recipients.txt on stdout, armored so the .age files are text in git
age_encrypt() {
  age --encrypt --armor --recipients-file "$recipients" ${1:+"$1"}
}
