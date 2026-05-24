# mac-bootstrap

Public bootstrap script for fresh Macs. Fetches the private `mac-config` repo.

This repo exists for one reason: so you can `curl | bash` from any new Mac (including ones you're accessing remotely via Screens 5) without first having to copy files over.

## One-liner for a fresh Mac

```bash
mkdir -p ~/setup && \
  curl -fsSL https://raw.githubusercontent.com/johnnymackcodes/mac-bootstrap/main/stage-0.sh \
    -o ~/setup/stage-0.sh && \
  bash ~/setup/stage-0.sh --hostname mac-mini-01 --tailscale-key tskey-auth-...
```

Replace `mac-mini-01` with your machine's name and `tskey-auth-...` with a pre-authorized Tailscale key from https://login.tailscale.com/admin/settings/keys.

## What stage-0.sh does

1. Installs Xcode Command Line Tools (gives you `git`)
2. Installs Homebrew
3. Installs `gh` (GitHub CLI)
4. Walks you through `gh auth login` (browser device-code flow)
5. Clones the private `johnnymackcodes/mac-config` repo to `~/code/mac-config`
6. Creates a `~/.mac-config` compatibility symlink
7. Chains into `bootstrap.sh` which provisions the machine

## Why public

The script itself contains no secrets — just the GitHub username (`johnnymackcodes`) and the repo name (`mac-config`). Anyone fetching this script gets the bootstrap logic. To actually access the private `mac-config` repo, you still need to authenticate via `gh auth login` interactively.

If the script someday needs a secret (e.g., a default Tailscale auth key), this repo would need to go private and we'd use a different distribution mechanism.

## Updating

The canonical source is `johnnymackcodes/mac-config:scripts/stage-0.sh`. This repo's `stage-0.sh` is a published copy. Updates flow one direction:

```bash
cd ~/code/mac-config
~/.mac-config/scripts/publish-stage-0.sh
```

That script copies the latest `stage-0.sh` from mac-config to this repo, commits, and pushes.
