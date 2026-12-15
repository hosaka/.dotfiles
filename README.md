# Dotfiles

[![AI:W WRITE](https://img.shields.io/badge/AI-WRITE-grey?style=flat&logoSize=auto&labelColor=13171f)](https://0rwx.com)

My dotfiles and system config for Void Linux machines. [chezmoi](https://www.chezmoi.io/) deploys the files, [just](https://just.systems/) recipes handle everything around them: packages, system files, secrets.

<details><summary>

#### Previously
</summary>

- I used bare git repo with a work tree and my own bootstrap scripts prior to switching to chezmoi. For the last version before the switch see commit 65f7c44de8b03638395dd65d07c43a533098c76c.

</details>

## New Machine

On a machine installed from [my image](#void-linux-image) all of this is done, skip to `just profile on`. On a plain Void install:

```bash
sudo xbps-install -S chezmoi just git jq
chezmoi init --apply https://code.hosaka.cc/hosaka/.dotfiles.git
git -C ~/.local/share/chezmoi remote set-url --push origin ssh://git@git.hosaka.cc/hosaka/.dotfiles

just dot system apply                # /etc first, packages come from the repos in etc/xbps.d
just profile on desktop personal dev # enable the necessary profile, common is always on
```

The first `chezmoi apply` starts with no profiles, so only the common dotfiles land. `just profile on` installs the packages, applies the system files, links the services and runs `chezmoi apply` again with the new profiles.

### Secrets

A few files are age encrypted to the YubiKeys in `recipients.txt`. Decrypting needs the `personal` profile and one of those YubiKeys plugged in. Until then chezmoi will skip the encrypted files that aren't deployed yet, so nothing fails.

```bash
just dot key status   # recipients, plugged in keys, state of each encrypted file
just dot apply        # deploys the skipped files once a key is readable
```

## Just

`~/.justfile` holds the personal recipes, `just <recipe>` runs them from anywhere in `$HOME`. Inside a project with its own justfile use the `j` alias instead.

```bash
just                 # list recipes
just list            # list recipes with the modules' recipes
just usage dot       # arguments of a recipe
just profile         # a module on its own lists its recipes
```

## Managing Dotfiles

`just dot <args>` runs a recipe of the `dot` module, anything else goes straight to chezmoi. So the whole chezmoi CLI is there, plus a few extras:

```bash
just dot update               # pull and apply
just dot diff
just dot add ~/.config/foo
just dot cd                   # shell in the source directory
just dot gg                   # lazygit on the repo

just dot system diff          # system/ against /, as root
just dot system apply

just dot key encrypt          # changed secrets back into the source
just dot key decrypt          # source secrets out to $HOME
just dot key add|remove       # add or drop a YubiKey in recipients.txt, re-encrypts everything
```

Edit secrets where they're deployed and `just dot key encrypt` them, not with `chezmoi edit`. Without arguments, encrypt and decrypt only touch the files that differ and skip one whose other side is newer.

The plain `dot` shell alias for chezmoi still exists, `just dot` is the one to use.

## Using Keys

`j key` handles the age secrets of the git repository you're in, encrypted to the YubiKeys in the `recipients.txt` at its root. In this repository it works on the deployed files instead, and `just dot key` runs the same recipes on it from anywhere.

```bash
j key status                  # recipients, plugged in keys, state of each secret
j key decrypt                 # .age files out to their plaintext, only the ones that changed
j key encrypt                 # plaintext back into the .age files, only the ones that changed
j key encrypt path/new.key    # a new secret, path/new.key.age
j key add|remove              # add or drop a YubiKey in recipients.txt
j key generate <name>         # a new age identity on a YubiKey
j key gpg status              # the OpenPGP card
j key gpg add <uid>           # a user ID on the gpg key
```

A secret that is only ever decrypted where it's used, never to disk, can have a line in the repository's `.gitattributes`, `decrypt` then skips it:

```gitattributes
state.key.age -decrypt
```

## Managing Profiles

> [!NOTE]
> Profiles are Void only feature, it manages xbps packages. Although nothing is preventing this from being adopted to other package managers.

A profile is a group of packages with runit services and dotfiles that apply to them, listed in [packages.toml](dotfiles/.chezmoidata/packages.toml). `common` profile is always on. Available profiles are:

| Profile | Purpose |
| --- | --- |
| `desktop` | niri and noctalia, plus everything else for a working desktop |
| `nvidia` | proprietary NVIDIA driver |
| `personal` | keys management and age tooling, atuin, aerc, firefox |
| `printing` | CUPS with Avahi for using network printers |
| `dev` | development CLIs, language servers, lazygit, mise |
| `dev:android` | adb, fastboot, udev rules and the emulator dependencies |
| `dev:docker` | docker with buildx and compose |
| `dev:python` | uv, ruff and ty |
| `dev:zig` | zig and zls |

Each profile is an empty `vast-profile-<name>` xbps package that depends on the profile packages, so turning one off lets xbps remove what is no longer needed.

```bash
just profile status
just profile on dev:python    # turns on dev as well
just profile off dev          # turns off dev:python as well
just profile sync             # after packages.toml changed
```

`chezmoi apply` warns when packages.toml no longer matches what's installed. To keep a package that was installed by hand, add it to a profile and sync, it then belongs to that profile.

With both `personal` and `dev` on, `~/.config/nvim` is cloned from its [own repo](https://code.hosaka.cc/hosaka/nvim) as a chezmoi external, `just dot update` pulls it.

## Atuin

Shell history in a searchable database, synced through `atuin.hosaka.cc`. Installed and configured by the `personal` profile, see [docs.atuin.sh](https://docs.atuin.sh/). Log in on a new machine (with the password prompt):

```bash
atuin login -u <USERNAME> -k <KEY>
atuin sync
```

`atuin key` on an existing machine prints the key.

## Mise

Comes with the `dev` profile, for per-project toolchains. Put a GitHub token in `~/.mise.toml` so installs aren't rate limited:

```toml
[env]
GITHUB_TOKEN = "github_pat_"
```

## Void Linux Image

[vast-mklive](https://code.hosaka.cc/hosaka/vast-mklive) builds my personal Void Linux image from this repo. It installs the packages of a few profiles and bakes in the system files and dotfiles, so an installed machine is ready to go. Changes in the dotfiles eventually end up in pre-built images.

## AI Use
> | How | Why |
> | :--- | :--- |
> | ![AI:W](https://github.com/jdonszelmann/0rwx.com/blob/main/static/50x50/AI-W-50x50.png?raw=true) | [AI:W](http://0rwx.com) **I use LLMs to write justfile recipes and scripts for frequently used commands and track down a problems when a config is not correct.** |

## Mirrors

This repository is hosted on [Forgejo](https://code.hosaka.cc/hosaka/.dotfiles) which mirrors to the following git forges:
- [<img src="https://raw.githubusercontent.com/humanetech-community/awesome-humane-tech/main/logo/codeberg.svg?sanitize=true" width="16"/>](https://codeberg.org/hosaka/.dotfiles) - https://codeberg.org/hosaka/.dotfiles
- [<img src="https://raw.githubusercontent.com/humanetech-community/awesome-humane-tech/main/logo/github.svg?sanitize=true" width="16"/>](https://github.com/hosaka/.dotfiles) - https://github.com/hosaka/.dotfiles


