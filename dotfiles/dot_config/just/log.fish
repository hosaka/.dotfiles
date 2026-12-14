set -g _log_bold (tput bold 2>/dev/null)
set -g _log_red (tput setaf 1 2>/dev/null)
set -g _log_green (tput setaf 2 2>/dev/null)
set -g _log_yellow (tput setaf 3 2>/dev/null)
set -g _log_blue (tput setaf 4 2>/dev/null)
set -g _log_magenta (tput setaf 5 2>/dev/null)
set -g _log_reset (tput sgr0 2>/dev/null)

# CI runners timestamp every line of their log themselves.
function _log_prefix
  set -l name fish
  set -q tag[1]; and set name $tag
  switch "$CI"
    case '' false
      printf '[%s][%s]' $name (date +%T)
    case '*'
      printf '[%s]' $name
  end
end

function _log_tagged
  if isatty stderr
    printf '%s\n' "$argv[1]"(_log_prefix)"$_log_reset $argv[2..]" >&2
  else
    printf '%s\n' (_log_prefix)" $argv[2..]" >&2
  end
end

function _log_whole
  if isatty stderr
    printf '%s\n' "$argv[1]"(_log_prefix)" $argv[2..]$_log_reset" >&2
  else
    printf '%s\n' (_log_prefix)" $argv[2..]" >&2
  end
end

function info -d 'print an info message'
  _log_tagged "$_log_bold$_log_blue" $argv
end

function success -d 'print a success message'
  _log_tagged "$_log_bold$_log_green" $argv
end

function header -d 'print a header message'
  _log_tagged "$_log_bold$_log_magenta" $argv
end

function warning -d 'print a warning message'
  _log_whole "$_log_yellow" $argv
end

function fail -d 'print an error message and fail'
  _log_whole "$_log_red" $argv
  return 1
end

function error -d 'print an error message and exit'
  fail $argv; or exit 1
end

function yono -d 'ask a yes or no question, no is the default unless -y, succeeds on yes'
  set -l default n
  set -l choices '[y/N]'
  if test "$argv[1]" = -y
    set default y
    set choices '[Y/n]'
    set -e argv[1]
  end
  set -l question (_log_prefix)" $argv $choices "
  isatty stderr; and set question "$_log_bold$_log_yellow"(_log_prefix)"$_log_reset $argv $choices "
  set -l answer
  read -P "$question" answer; or set answer ''
  test -n "$answer"; or set answer $default
  string match -qir '^(y|yes)$' -- $answer
end
