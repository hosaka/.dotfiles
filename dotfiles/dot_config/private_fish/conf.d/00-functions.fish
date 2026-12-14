source ~/.config/just/log.fish

function hush -d 'redirect stdin and stdout to null'
  $argv >/dev/null 2>&1
end

function has -d 'check if a given command exists'
  hush type -t $argv
end

function need -d 'require a command to exist'
  if not has $argv
    error "need '$argv' (command not found)"
  end
end

function ensure -d 'ensure a command to succeed'
  if not $argv
    error "command failed: $argv"
  end
end

function onpath -d 'add an item to PATH ignoring duplicates'
  if test -d "$argv"
    fish_add_path --path "$argv"
  end
end

function include -d 'source a fish shell script'
  if test -e "$argv"
    . "$argv"
  end
end

function which_sudo -d 'print the prefix that runs a command as root'
  sh -c '. "$1" && which_sudo' sh ~/.config/just/sudo.sh
end

