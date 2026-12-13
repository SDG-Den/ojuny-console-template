#!/usr/bin/env bash
set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

nix flake check --no-build
nix build ./ci/checks#hydraJobs.x86_64-linux.fixture --no-link
nix build .#checks.x86_64-linux.derived-kernel --no-link
nix build .#prepare-repo .#regenerate-hardware --no-link
nix build .#ojuny-cli .#ojuny-patches-cli --no-link

printf 'template baseline ok: %s\n' "$(git rev-parse --short HEAD)"
