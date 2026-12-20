# Example: `dots-install.sh`

The following shows console output from `dots-install.sh` (via
the [test script](./test.sh)) to demonstrate what the setup looks like.

Note: This example uses a local test repository. In practice, you would use
your own dotfiles repository (e.g., `git@github.com:USER/dotfiles.git`).

```
$ ./dots-install.sh -r <YOUR_DOTFILES_REPO> -c -h -g
This will create a bare local repo for managing dotfiles using your
homedir as the work tree and a remote repo for backup/sync.

WARNING! If you use a remote repo with existing dotfiles, local versions
will be overwritten.

DOTS_CLOBBER='y' => local files may be overwritten.

Cloning into bare repository '/tmp/tmp.R6U0uEGb9L/.dots'...
HEAD is now at 128a600 Add example bashrc for Dots testing

[*] file:///tmp/sample-dotfiles/dotfiles.git cloned into /tmp/tmp.R6U0uEGb9L/.dots as a bare repo.
[*] Pre-commit hook installed at: /tmp/tmp.R6U0uEGb9L/.dots/hooks/pre-commit
-rw-r--r-- 1 e e 266K Dec 20 10:49 /tmp/tmp.R6U0uEGb9L/.gitignore_dots

Tip: Use "dots check-ignore -v $(basename "/tmp/tmp.R6U0uEGb9L/.gitignore_dots")"  to troubleshoot matching rules.

[*] All done!

Add an alias in your shell rc:

  alias dots='git --git-dir=$HOME/.dots --work-tree=$HOME'

Then "dots add", "dots commit", etc.

One-liner for new machine setup:

curl -fsSL "https://raw.githubusercontent.com/0x00EA/dots/main/dots-install.sh" \
  | bash -s -- -r "file:///tmp/sample-dotfiles/dotfiles.git" -c -h -g

```

Running `dots status` after modifying tracked file `.bashrc_example`:

```
$ dots status
On branch master
Changes not staged for commit:
  (use "git add <file>..." to update what will be committed)
  (use "git restore <file>..." to discard changes in working directory)
	modified:   .bashrc_example

no changes added to commit (use "git add" and/or "git commit -a")
```

And then `dots add` and `dots commit`:

```
$ dots add /tmp/tmp.R6U0uEGb9L/.bashrc_example
$ dots commit -m 'Testing Dots'
[master 71ebfa0] Testing Dots
 1 file changed, 1 insertion(+)
```
