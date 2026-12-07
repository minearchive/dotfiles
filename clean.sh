#!/usr/bin/env bash
# Delete old generations, garbage-collect the Nix store, and drop build leftovers.
set -e
cd "$(dirname "$0")"

rm -f result result-*                 # nix build output symlinks
rm -rf ~/.cache/nix                   # flake/eval cache (rebuilt on demand)

nix-collect-garbage -d                # user profiles incl. home-manager generations
sudo nix-collect-garbage -d           # system generations + store GC
sudo nix-store --optimise             # hardlink duplicate store paths

df -h /nix/store
