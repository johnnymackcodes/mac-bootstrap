#!/bin/bash
# Stage 0 — get a fresh Mac from factory to cloned-repo, then chain into bootstrap.
#
# Remote-friendly: designed to be fetched via curl over Screens 5.
# On the new mini's Terminal:
#
#   mkdir -p ~/.local/state/mac-config && \
#     curl -fsSL https://raw.githubusercontent.com/johnnymackcodes/mac-bootstrap/main/stage-0.sh \
#       -o ~/.local/state/mac-config/stage-0.sh && \
#     bash ~/.local/state/mac-config/stage-0.sh --tailscale-key tskey-auth-...
#
# --hostname is optional: omit it to keep the machine's current name.
#
# Flags (all passed through to bootstrap.sh):
#   --hostname NAME       set ComputerName/HostName/LocalHostName (optional)
#   --tailscale-key KEY   pre-authorized Tailscale auth key
#   --editor              this machine EDITS the config

set -e

GITHUB_USER="johnnymackcodes"
CONFIG_REPO="mac-config"
DEV_ROOT="$HOME/Projects"
REPO_DIR="$DEV_ROOT/$CONFIG_REPO"
STATE_DIR="$HOME/.local/state/mac-config"
COMPAT_LINK="$HOME/.mac-config"

PASSTHROUGH_ARGS=("$@")

say() { printf '\033[36m[stage-0]\033[0m %s\n' "$*"; }
ask() { printf '\033[33m[stage-0]\033[0m %s ' "$*"; read -r REPLY; }

# Ensure the dev root and the bootstrapper's runtime dir exist
mkdir -p "$DEV_ROOT" "$STATE_DIR/setup"

# 1. Xcode Command Line Tools (gives us git)
if ! xcode-select -p >/dev/null 2>&1; then
  say "Step 1: Installing Xcode Command Line Tools (provides git, clang, make)..."
  xcode-select --install || true
  say "A GUI dialog should have appeared. Accept it and let the install finish."
  ask "Press ENTER when the CLT installer has completed."
  if ! xcode-select -p >/dev/null 2>&1; then
    echo "[stage-0] CLT still not installed. Aborting." >&2
    exit 1
  fi
fi
say "CLT OK ($(xcode-select -p)). git: $(git --version)"

# 2. Homebrew
if ! command -v brew >/dev/null 2>&1; then
  say "Step 2: Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi
say "Homebrew OK ($(brew --version | head -1))"

# 3. gh CLI
if ! command -v gh >/dev/null 2>&1; then
  say "Step 3: Installing gh..."
  brew install gh
fi

# 4. GitHub auth
if ! gh auth status >/dev/null 2>&1; then
  say "Step 4: Logging in to GitHub. A browser will open (or paste the device code shown)."
  gh auth login -h github.com -p https -w
fi
say "GitHub auth OK ($(gh api user --jq .login))"

# 5. Clone repo to ~/Projects/mac-config
if [[ ! -d "$REPO_DIR/.git" ]]; then
  say "Step 5: Cloning $GITHUB_USER/$CONFIG_REPO -> $REPO_DIR ..."
  gh repo clone "$GITHUB_USER/$CONFIG_REPO" "$REPO_DIR"
else
  say "Step 5: $REPO_DIR already cloned. Pulling latest..."
  git -C "$REPO_DIR" pull --ff-only
fi

# 6. Compat symlink so all scripts that reference ~/.mac-config keep working
if [[ ! -L "$COMPAT_LINK" ]]; then
  if [[ -e "$COMPAT_LINK" ]]; then
    say "WARNING: $COMPAT_LINK exists and is not a symlink. Renaming to $COMPAT_LINK.bak"
    mv "$COMPAT_LINK" "$COMPAT_LINK.bak"
  fi
  ln -s "$REPO_DIR" "$COMPAT_LINK"
  say "Step 6: Symlinked $COMPAT_LINK -> $REPO_DIR"
fi

# 7. Hand off to bootstrap.sh
chmod +x "$REPO_DIR"/scripts/*.sh

cat <<EOF

================================================================
Stage 0 complete.
================================================================

Dev root:       $DEV_ROOT       (repos, top level)
Repo:           $REPO_DIR
Compat symlink: $COMPAT_LINK -> $REPO_DIR
Runtime files:  $STATE_DIR
This script:    $STATE_DIR/stage-0.sh

Next: this script will offer to run bootstrap.sh for you (the step that
installs iTerm/Slack/etc., links dotfiles, and sets up launch agents).
If you skip the prompt, finish it yourself with:

  $REPO_DIR/scripts/bootstrap.sh ${PASSTHROUGH_ARGS[*]:-[--editor]}

  # bare        → agent box, keeps current hostname
  # --editor    → an MBP you edit the config from (no auto-pull / power tweaks)

================================================================
EOF

# Chain into bootstrap.sh — this is what actually provisions the machine
# (brew bundle installs iTerm/Slack/etc., dotfiles, shell, launch agents).
# Defaults to yes; runs with whatever flags you passed stage-0 (e.g. --editor).
ask "Run bootstrap.sh now to finish provisioning? [Y/n]"
case "${REPLY:-Y}" in
  [yY]*|"") exec "$REPO_DIR/scripts/bootstrap.sh" "${PASSTHROUGH_ARGS[@]}" ;;
  *) say "Skipped. Finish it yourself when ready:"
     say "  $REPO_DIR/scripts/bootstrap.sh ${PASSTHROUGH_ARGS[*]}" ;;
esac
