---
name: rex-worktree
description: Create or open a Git worktree in Rex, check out a PR in Rex, launch Omp in the resulting session, or remove a managed worktree.
---

# Rex worktrees

Use Worktrunk for checkout changes and the configured Rex actions for session
ownership. Don't create a parallel session with `rex new` or drive `fzf`
with keystrokes. Use `rex skill show` for general Rex targeting and inspection.

## Open or create

Use the requested source checkout, or the current checkout if none was named.
Use the checkout itself for `-C`, not the repository's main checkout: `@`
means the source checkout's current HEAD. If the user asked for the focused
terminal specifically, inspect that terminal's cwd instead of assuming yours.

Run the matching command and capture its JSON stdout:

```bash
# Existing branch
wt -C "$source" switch --no-cd --format=json "$branch"

# New branch; substitute a different base only if requested
wt -C "$source" switch --create --base @ --no-cd --format=json "$branch"

# GitHub PR: target is pr:<number> or the PR URL
wt -C "$source" switch --no-cd --format=json "$target"
```

If the request doesn't distinguish an existing branch from a new one, resolve
the exact ref first. Don't treat a failed switch as evidence that the branch
doesn't exist. Preserve Worktrunk hooks and approval prompts; if a hook needs
approval, surface the prompt instead of bypassing it.

After a successful switch, read `.path` and confirm it names the checkout.
Use Worktrunk's output rather than constructing the path from the branch name.
If the checkout already exists and its path is known, go straight to:

```bash
rex do worktree_go --json "path=$path"
```

Use the returned `session_id` and canonical `path`. `created: false` means Rex
reused the session and kept its tabs. If Remote Control blocks selection,
report the failure and the checkout path; retry only the Rex action after
permission is fixed, not the checkout operation.

## Launch Omp

Only when requested. `omp-worktree` does the checkout, the Rex session and the
Omp launch in one step, so use it instead of the commands above. Run it from
the source checkout; new branches start from its HEAD:

```bash
cd "$source"
omp-worktree "$target"                    # open Omp idle
omp-worktree "$target" "$prompt"          # hand off a task
omp-worktree "$target" - <<'EOF'          # hand off a longer task
...
EOF
```

`$target` is a branch, `pr:<number>` or a PR URL. A branch that doesn't exist
is created. Every call starts another Omp, also in an existing worktree.

To hand off a Linear ticket that needs no context from this conversation, run
`implement-ticket "$url" "$instructions"`; it names the branch and prompt.

Success means Omp is running: report the `path` and `branch` from the JSON
output. On failure, report the step it names and the checkout it left behind.
To read the Omp tab later, pass both IDs:
`rex capture -s "$session_id" -b "$block_id" --trim`.

## Remove

Only on explicit request. Resolve the exact named, non-main checkout and
canonicalize both its path and the main checkout's path before deletion.
Tell the user that closing the managed session stops all its processes,
including Omp. Don't remove the checkout hosting this agent without an
explicit handoff.

```bash
wt -C "$main" remove --foreground "$path"
# Only after successful removal:
rex do worktree_close --json "path=$path" "main=$main"
```

Use no force flags. If Worktrunk refuses removal, leave Rex alone. If removal
succeeds but Rex close fails, report those outcomes separately.
