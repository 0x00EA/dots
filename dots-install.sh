#!/usr/bin/env bash
# dots-install.sh - Setup script for minimalistic Git dotfile tracking.
# <https://github.com/0x00EA/dots>

set -e

usage() {
  echo "Usage: $0 [-r <REMOTE>] [-c] [-h] [-g] [-H <DOTS_HOME>] [-B <DOTS_BARE>]"
  echo
  echo "  -r <REMOTE>    Set remote repo URL (e.g., git@github.com:USER/REPO.git)."
  echo "  -c             Clobber local dotfiles with the remote version."
  echo "  -h             Install a pre-commit hook to prevent large commits."
  echo "  -g             Fetch a large excludesFile to ignore secrets/junk."
  echo
  echo "  -H <DOTS_HOME>  Working tree (default: \$HOME)."
  echo "  -B <DOTS_BARE>  Bare repo dir (default: \$DOTS_HOME/.dots)."
  echo
  echo "Examples:"
  echo "  # Basic usage"
  echo "  $0 -r git@github.com:USER/REPO.git -c -h -g"
  echo
  echo "  # Custom home and bare repo directory"
  echo "  $0 -r git@github.com:USER/REPO.git -c -h -g -H /tmp/dotstest -B /tmp/dotstest/.dots"
  exit 1
}

while getopts "r:H:B:chg" opt; do
  case "$opt" in
    r) DOTS_REMOTE="$OPTARG" ;;
    H) DOTS_HOME="$OPTARG"   ;;
    B) DOTS_BARE="$OPTARG"   ;;
    c) DOTS_CLOBBER='y'      ;;
    h) DOTS_HOOK='y'         ;;
    g) DOTS_GITIGNORE='y'    ;;
    *) usage                ;;
  esac
done

DOTS_HOME="${DOTS_HOME:-$HOME}"
DOTS_BARE="${DOTS_BARE:-$DOTS_HOME/.dots}"

fail_if_not_interactive() {
  if [ ! -t 0 ]; then
    echo "Non-interactive mode requires -r, -c, -h, and -g flags (no prompts)." >&2
    exit 1
  fi
}

if [ -d "$DOTS_BARE" ]; then
  if [[ $DOTS_CLOBBER =~ ^[yY] ]]; then
    DOTS_BACKUP="${DOTS_BARE}_backup_$(date +%s)"
    mv "$DOTS_BARE" "$DOTS_BACKUP"
    echo "[!] $DOTS_BARE -> $DOTS_BACKUP"
  else
    echo "$DOTS_BARE already exists." >&2
    echo "Move or remove it before re-running, or use -c." >&2
    exit 1
  fi
fi

cat << 'END'
This will create a bare local repo for managing dotfiles using your
homedir as the work tree and a remote repo for backup/sync.

WARNING! If you use a remote repo with existing dotfiles, local versions
will be overwritten.

END

# Prompt if DOTS_REMOTE is missing
while [[ -z "$DOTS_REMOTE" ]]; do
  fail_if_not_interactive
  read -p "Enter Git remote URL (e.g., git@github.com:USER/REPO.git): " \
    -r DOTS_REMOTE
done

# Prompt if DOTS_CLOBBER isn't set.
if [[ -z "$DOTS_CLOBBER" ]]; then
  fail_if_not_interactive
  read -p "Overwrite local dotfiles with $DOTS_REMOTE? (y/N): " -r DOTS_CLOBBER
  [ -z "$DOTS_CLOBBER" ] && DOTS_CLOBBER='n'
fi

if [[ "$DOTS_CLOBBER" =~ ^[nN] ]]; then
  echo "This setup overwrites any local dotfiles with those in your remote " \
       "repo. Exiting."
  exit
else
  echo "DOTS_CLOBBER='y' => local files may be overwritten."
  echo
fi

DOTS="git --git-dir=$DOTS_BARE --work-tree=$DOTS_HOME"

# Clone remote as a bare repo.
git clone --bare "$DOTS_REMOTE" "$DOTS_BARE"
chmod 700 "$DOTS_BARE"

# Local untracked files remain hidden in Git status.
$DOTS config --local status.showUntrackedFiles no

# Overwrite local files from remote HEAD.
$DOTS reset --hard HEAD
$DOTS checkout-index -f -a

echo -e "\n[*] $DOTS_REMOTE cloned into $DOTS_BARE as a bare repo."

# Optional pre-commit hook.
if [[ -z "$DOTS_HOOK" ]]; then
  fail_if_not_interactive
  read -p "Install pre-commit hook to prevent accidental commits? (Y/n): " \
    -r DOTS_HOOK
  [ -z "$DOTS_HOOK" ] && DOTS_HOOK='y'
fi
if [[ "$DOTS_HOOK" =~ ^[yY] ]]; then
  mkdir -p "$DOTS_BARE/hooks"
  HOOK="$DOTS_BARE/hooks/pre-commit"
  cat << 'END' > "$HOOK"
#!/usr/bin/env bash
MAX_ALLOWED=20
STAGED_COUNT=$(git diff --cached --name-only | wc -l)
WORK_TREE=$(git rev-parse --work-tree)
if [[ "$STAGED_COUNT" -gt "$MAX_ALLOWED" ]]; then
  echo "[!] You are about to commit $STAGED_COUNT files from: $WORK_TREE"
  echo "If you really want to do this, use '--no-verify'."
  exit 1
fi
END
  chmod +x "$HOOK"
  echo "[*] Pre-commit hook installed at: $HOOK"
fi

# Optional excludesFile.
if [[ -z "$DOTS_GITIGNORE" ]]; then
  fail_if_not_interactive
  read -p "Fetch a big excludesFile to ignore secrets/junk? (Y/n): " \
    -r DOTS_GITIGNORE
  [ -z "$DOTS_GITIGNORE" ] && DOTS_GITIGNORE='y'
fi
if [[ "$DOTS_GITIGNORE" =~ ^[yY] ]]; then
  IGNORE_FILE="$DOTS_HOME/.gitignore_dots"
  # Fetch the pre-generated compressed gitignore file.
  curl -fsSL "https://raw.githubusercontent.com/0x00EA/dots/main/gitignore_dots.gz" \
    | gunzip > "$IGNORE_FILE"
  $DOTS config --local core.excludesFile "$IGNORE_FILE"
  ls -lh "$IGNORE_FILE"
  echo -e "\nTip: Use \"dots check-ignore -v \$(basename \"$IGNORE_FILE\")\" " \
          "to troubleshoot matching rules."
fi

cat << END

[*] All done!

Add an alias in your shell rc:

  alias dots='git --git-dir=\$HOME/.dots --work-tree=\$HOME'

Then "dots add", "dots commit", etc.

One-liner for new machine setup:

curl -fsSL "https://raw.githubusercontent.com/0x00EA/dots/main/dots-install.sh" \\
  | bash -s -- -r "$DOTS_REMOTE" -c -h -g

END
