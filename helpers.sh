# Dots Helpers. Source from .bashrc or similar.
# <https://github.com/0x00EA/dots>

export DOTS_REMOTE="git@github.com:USER/dotfiles.git"
export DOTS_HOME="$HOME"

# Main command for interacting with the local dotfile repo.
dots () {
  # Remove leftover alias.
  unalias dots 2>/dev/null || true
  # Don't allow dots commands inside another Git repo.
  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "Can't use 'dots' while inside another Git repo." >&2
    return 1
  fi
  git --git-dir="$DOTS_HOME/.dots" --work-tree="$DOTS_HOME" "$@"
}

# (Destructive!) Re-run Dots setup and fetch latest dotfiles from DOTS_REMOTE.
alias dots-install='curl -fsSL "https://raw.githubusercontent.com/0x00EA/dots/main/dots-install.sh" | bash -s -- -r "$DOTS_REMOTE" -c -h -g'

# Create a tarball with tracked dotfiles only (no .git dir).
alias dots-export='(f="$DOTS_HOME/dots-$(date +%Y%m%d).tar.gz" && \
                   cd "$DOTS_HOME" && dots ls-files -z | \
                   tar --null -T - -czvf $f; ls -lh $f)'

# (Destructive!) Write files from Dots to remote host.
# Usage: dots-deploy user@hostname
dots-deploy () {
  (cd ~ && dots ls-files -z | tar --null -T - -cf - | ssh "$1" 'tar xvf - -C ~')
}

# Grab Dots dotfiles from a remote host to local work-tree and show changes.
# This won't run if there are local changes.
# Usage: dots-yoink user@hostname
dots-yoink () {
  if [[ -n "$(dots status --porcelain)" ]]; then
    echo "[!] You have uncommitted changes. Stash or commit them first."
    return 1
  fi

  echo "[*] Pulling dotfiles from $1 into $DOTS_HOME"
  echo

  dots ls-files -z \
    | ssh "$1" 'cd ~ && xargs -0 tar -cf -' \
    | tar -xf - -C "$DOTS_HOME"

  if [[ -z "$(dots status --porcelain)" ]]; then
    echo "[*] No changes from $1."
    return 0
  fi

  dots status
  echo
  echo "[!] CAREFULLY REVIEW ALL CHANGES."
  echo
  echo "[*] You can add/commit changes or use: dots restore $DOTS_HOME"
}

# Create a new Issue for Dots/dotfiles repo. Requires GitHub CLI.
alias dots-issue='(cd ~/.dots ; gh issue create --assignee @me)'

# vim: set ft=bash :
