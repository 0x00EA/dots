#!/usr/bin/env bash
# A hermetic test to validate changes and demonstrate output.

set -e  # Exit on error.

# Ignore the user's global Git config (e.g., hooks) and use a fixed identity.
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_AUTHOR_NAME="Test User" GIT_AUTHOR_EMAIL="test@example.com"
export GIT_COMMITTER_NAME="Test User" GIT_COMMITTER_EMAIL="test@example.com"

test -f ./dots-install.sh || \
  (echo 'Run this in the same dir as dots-install.sh' && exit 1)

# Use tmpdirs for testing.
FAKE_HOME="$(mktemp -d)"
TEST_REPO_DIR="$(mktemp -d)"
DOTS_HOME="$FAKE_HOME"  # For safety because I rm -rf $FAKE_HOME below.
DOTS_BARE="${DOTS_HOME}/.dots"

# Create a friendly symlink for clearer example output.
SAMPLE_DOTFILES="/tmp/sample-dotfiles"
rm -f "$SAMPLE_DOTFILES"  # Remove any existing symlink.
ln -s "$TEST_REPO_DIR" "$SAMPLE_DOTFILES"
TEST_REMOTE="${SAMPLE_DOTFILES}/dotfiles.git"

cleanup() {
  rm -rf "$FAKE_HOME" "$TEST_REPO_DIR"
  rm -f "$SAMPLE_DOTFILES"
}
trap cleanup EXIT SIGINT SIGTERM

# Create a minimal test repository.
echo "[*] Creating test repository..."
(
  cd "$TEST_REPO_DIR"
  mkdir source && cd source
  git init -q
  git config user.email "test@example.com"
  git config user.name "Test User"

  # Create a single example dotfile.
  cat > .bashrc_example << 'EOF'
# Example bashrc for Dots testing
# This file demonstrates dotfile management with Dots
export DOTS_TEST="Hello from Dots!"
alias dots-test='echo "Dots is working!"'
EOF

  git add .bashrc_example
  git commit -q -m "Add example bashrc for Dots testing"
  cd ..
  git clone -q --bare source dotfiles.git
)

DOTS="git --git-dir=$DOTS_BARE --work-tree=$FAKE_HOME"
EXAMPLE_FILE="example.md"

# Write the initial part of example.md to show how the script is invoked.
cat > "$EXAMPLE_FILE" << 'END'
# Example: `dots-install.sh`

The following shows console output from `dots-install.sh` (via
the [test script](./test.sh)) to demonstrate what the setup looks like.

Note: This example uses a local test repository. In practice, you would use
your own dotfiles repository (e.g., `git@github.com:USER/dotfiles.git`).

```
$ ./dots-install.sh -r <YOUR_DOTFILES_REPO> -c -h -g
END

# Run dots-install.sh with flags, capturing output in example.md.
{
  ./dots-install.sh -r "file://${TEST_REMOTE}" \
    -c -h -g -B "$DOTS_BARE" -H "$DOTS_HOME"
  echo '```';
} &>> "$EXAMPLE_FILE"

cat >> "$EXAMPLE_FILE" << 'END'

Running `dots status` after modifying tracked file `.bashrc_example`:

```
$ dots status
END

echo "# Modified by test" >> $DOTS_HOME/.bashrc_example

{
  $DOTS status;
  cat << END
\`\`\`

And then \`dots add\` and \`dots commit\`:

\`\`\`
$ dots add $DOTS_HOME/.bashrc_example
$ dots commit -m 'Testing Dots'
END

  $DOTS add "$DOTS_HOME/.bashrc_example";
  $DOTS commit -m 'Testing Dots';
  echo '```';

} >> "$EXAMPLE_FILE"

echo "OK: dots-install.sh"

# Spot-check .gitignore_dots for a known SSH rule.
if ! grep -q '^.ssh/id_' "$FAKE_HOME/.gitignore_dots"; then
  echo "[!] .gitignore_dots is missing some rules." && exit 1
else
  echo "OK: .gitignore_dots"
fi

# Confirm the pre-commit hook is in place.
if [ ! -f "$DOTS_BARE/hooks/pre-commit" ]; then
  echo "[!] Missing pre-commit hook at $DOTS_BARE/hooks/pre-commit" && exit 1
else
  echo "OK: $DOTS_BARE/hooks/pre-commit"
fi

# Test the pre-commit hook.
for i in $(seq 1 22); do
  touch "$FAKE_HOME/testfile$i"
done
$DOTS add $FAKE_HOME/testfile*
if $DOTS commit -m 'big commit' >/dev/null 2>&1; then
  echo "[!] Pre-commit hook did not block a large commit." && exit 1
else
  echo "OK: pre-commit hook blocked large commit."
fi

# Clean up staged files and temp files.
$DOTS reset --quiet HEAD
rm $FAKE_HOME/testfile*

echo -e "\n[*] Don't forget to add example.md to your commit!"
