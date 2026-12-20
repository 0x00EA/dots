# Dots

Manage dotfiles with a bare Git repository at `$HOME/.dots` and `$HOME` as the work tree. Requires only Git and bash, with no symlinks or template layers.

This repository provides [`dots-install.sh`](dots-install.sh), a compressed excludes file ([`gitignore_dots.gz`](generate-gitignore.sh)), and shell helpers ([`helpers.sh`](helpers.sh)).

## Quick Start

### First machine (new repository)

```shell
git init --bare "$HOME/.dots"
chmod 700 "$HOME/.dots"
alias dots='git --git-dir=$HOME/.dots --work-tree=$HOME'
dots config --local status.showUntrackedFiles no
dots add ~/.bashrc
dots commit -m 'Initial dotfiles'
dots remote add origin git@github.com:USER/REPO.git
dots push -u origin main
```

### Additional machines (existing repository)

[`dots-install.sh`](dots-install.sh) requires a remote repository with at least one commit and overwrites matching local files during checkout.

```shell
curl -fsSL "https://raw.githubusercontent.com/0x00EA/dots/main/dots-install.sh" \
  | bash -s -- -r git@github.com:USER/REPO.git -c -h -g
```

Add the `dots` alias (or source [`helpers.sh`](helpers.sh)) in `~/.bashrc` or `~/.zshrc`:

```shell
alias dots='git --git-dir=$HOME/.dots --work-tree=$HOME'
```

## Installer Reference

```shell
./dots-install.sh [-r <REMOTE>] [-c] [-h] [-g] [-H <DOTS_HOME>] [-B <DOTS_BARE>]
```

| Flag | Purpose |
|---|---|
| `-r <REMOTE>` | Remote repository URL to clone (for example, `git@github.com:USER/REPO.git`). |
| `-c` | Clobber local dotfiles with remote `HEAD` and move an existing `$DOTS_BARE` directory to `${DOTS_BARE}_backup_<timestamp>`. |
| `-h` | Install the pre-commit hook at `$DOTS_BARE/hooks/pre-commit`. |
| `-g` | Download `gitignore_dots.gz` to `$DOTS_HOME/.gitignore_dots` and configure `core.excludesFile`. |
| `-H <DOTS_HOME>` | Override the work tree path (default: `$HOME`). |
| `-B <DOTS_BARE>` | Override the bare repository path (default: `$DOTS_HOME/.dots`). |

Piped non-interactive execution (`curl ... | bash`) requires `-r`, `-c`, `-h`, and `-g`. Running `./dots-install.sh` directly in a terminal prompts for any omitted value.

## Safeguards

- **Directory permissions:** Sets mode `700` on `$DOTS_BARE`.
- **Untracked files hidden:** Sets `status.showUntrackedFiles no` locally so untracked files in `$HOME` do not clutter `dots status`.
- **Pre-commit file limit:** Aborts commits staging more than 20 files (`MAX_ALLOWED=20`), overridable with `--no-verify`. The hook checks file count only and does not inspect file contents.
- **Excludes file:** Configures `$HOME/.gitignore_dots` as `core.excludesFile` to ignore common secret filenames, key material, and build artifacts. Inspect matching rules with `dots check-ignore -v <path>`.

## Daily Usage

```shell
dots status
dots add ~/.bashrc
dots commit -m 'Update bashrc'
dots push
```

## Host-Specific Configuration

Keep shared configuration in `~/.bashrc` and source domain- or host-specific overrides conditionally:

```shell
for FILE in \
  "${HOME}/.bashrc_$(dnsdomainname -s)" \
  "${HOME}/.bashrc_$(hostname -s)"; do
  [[ -f "${FILE}" ]] && source "${FILE}"
done
```

For machines that diverge structurally, track per-host Git branches and rebase or merge updates from `main`.

## Helpers, Example, and Verification

Source [`helpers.sh`](helpers.sh) after setting `DOTS_REMOTE`:

| Command | Behavior |
|---|---|
| `dots` | Function wrapper that refuses to run when inside another Git work tree. |
| `dots-install` | **Destructive.** Re-runs `dots-install.sh` against `$DOTS_REMOTE` with `-c -h -g`. |
| `dots-export` | Archives tracked dotfiles to `$HOME/dots-YYYYMMDD.tar.gz` without `$HOME/.dots`. |
| `dots-deploy <user@host>` | **Destructive.** Streams tracked dotfiles directly into `~` on a remote host over SSH. |
| `dots-yoink <user@host>` | Fetches tracked file copies from a remote host into `$DOTS_HOME` for review when clean. |
| `dots-issue` | Runs `gh issue create --assignee @me` inside `~/.dots`. |

See [`example.md`](example.md) for recorded installer output. Run `./test.sh` to execute the local hermetic test suite.

## Security and Attribution

Inspect [`dots-install.sh`](dots-install.sh) or fork this repository before piping remote scripts to bash. Pattern derived from [Hacker News #11071754](https://news.ycombinator.com/item?id=11071754).
