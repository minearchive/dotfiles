# dotfiles

NixOS + Home Manager configuration.

## Usage

### Setup

```bash
git clone https://github.com/minearchive/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
sh init.sh
```

`init.sh` prompts for a host and profile, then generates `rebuild.sh` and `update-home.sh`.

### Apply

```bash
# System (NixOS)
sh rebuild.sh

# User (Home Manager)
sh update-home.sh
```

### Cleanup

```bash
sh clean.sh
```