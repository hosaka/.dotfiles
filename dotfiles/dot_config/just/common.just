# the module's name (a <module>/justfile is named after its directory), or the
# directory's at the top level, loggger messages are prefixed with this tag
tag := if module_file() == justfile() { file_name(justfile_directory()) } else if file_name(module_file()) == 'justfile' { file_name(module_directory()) } else { file_stem(module_file()) }

# message functions of log.sh, `{{ logger }}` defines them in a recipe
logger := 'tag=' + quote(tag) + "\n" + '. ' + quote(source_directory() / 'log.sh')

# the prefix that runs a command as root, empty when already root
sudo := shell('. "$1" && which_sudo', source_directory() / 'sudo.sh')

# chezmoi as root on the system files, system/ in the repository applies to /
chezmoi_system := sudo + ' chezmoi --source ' + quote(home_directory() / '.local/share/chezmoi/system') + ' --destination /'

# my gpg key fingerprint
gpg_key := '2A420F2982E589326CA49D1B0644B87ED144C988'

[private]
@onpath tool:
    echo 'using {{ require(tool) }}' > /dev/null
