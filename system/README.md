# System files

Files outside of `$HOME` (mostly `/etc`) that deviate from a default Void install. This is a separate chezmoi source state with `/` as the destination, so a plain `chezmoi apply` never touches it (`.chezmoiroot` points at `dotfiles/`).

Use `just dot system`, it runs chezmoi as root with this source and `/` as the destination:

```bash
just dot system diff                           # what would change in /etc
just dot system apply                          # apply everything
just dot system apply /etc/greetd/config.toml  # apply a single file
```

Root keeps its own chezmoi state in `/root/.config/chezmoi`, separate from the dotfiles state. Edit files here as your own user, never with `just dot system add` or `just dot system edit` (they would leave root owned files in the repo).

There is no data to render templates with (root has no chezmoi config), so the files are static. One exception to this is [.chezmoiignore](.chezmoiignore) - it skips the config for software that is not installed. `just profile sync` applies these files after installing the profiles' packages.

These files are also baked into the [vast-mklive](https://code.hosaka.cc/hosaka/vast-mklive) ISO, which also reads the repositories and ignored packages from `etc/xbps.d/`.
