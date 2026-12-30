# Launching omp in a worktree

Run these from the checkout to branch from:

```sh
omp-worktree my-branch "Fix the flaky importer test"
implement-ticket https://linear.app/acme/issue/ABC-123/some-title "Open a draft PR"
```

[`omp-worktree`](../stow-modules/omp/.local/bin/omp-worktree) opens a branch or
PR in its own worktree and Rex session, then starts omp there with the prompt.
[`implement-ticket`](../stow-modules/omp/.local/bin/implement-ticket) calls it
with a branch named after the Linear ticket and the
[`implement-ticket` skill](../stow-modules/agents/.agents/skills/implement-ticket/SKILL.md)
as the prompt. Run either with `--help` for its arguments.

Install with `just stow omp` and `just stow agents`. Rex's **Remote Control**
must be on; see [rex-configuration.md](rex-configuration.md).
