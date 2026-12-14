# Bumping omp and rex

Run `just bump` to bump both, or `just bump-omp` / `just bump-rex` for one.
Each recipe runs the matching pin script, then
[`scripts/check-systems`](../scripts/check-systems) once. That script builds
this host's system and evaluates the other host's system. Nothing switches.

The scripts also run on their own. For example, run `scripts/bump-rex` to
change pins without building, then `sudo darwin-rebuild switch` yourself.

## What the pin scripts change

| Script | Pin | Source of truth | Change |
| --- | --- | --- | --- |
| [`bump-omp`](../scripts/bump-omp) | omp | [latest GitHub release](https://github.com/can1357/oh-my-pi/releases/latest) | Sets the tag in `oh-my-pi.url` in `flake.nix`, then runs `nix flake update oh-my-pi` |
| [`bump-rex`](../scripts/bump-rex) | rex (Linux server) | `snapshot.tar.gz` flake input | Runs `nix flake update rex`. The lock records the versioned tarball the snapshot URL points to |
| [`bump-rex`](../scripts/bump-rex) | rex (macOS app) | [Sparkle appcast](https://blob.superlogical.com/public/rex-app/preview/appcast.xml) | Picks the DMG with the highest build number and writes its `version` and `nix store prefetch-file` hash to `nix-modules/darwin/rex.nix` |

## After bumping

1. Read the omp release notes. `bump-omp` prints the compare link. If a
   release changes behavior, note it in the comment above `oh-my-pi.url`.
2. Review `git diff`, then commit.
3. Switch:
   - macOS: quit Rex first (see [rex-configuration.md](rex-configuration.md)),
     then run `sudo darwin-rebuild switch --flake .#darwin`.
   - Linux: run `sudo nixos-rebuild switch --flake .#nixos`, then
     `systemctl --user restart rex`.
4. macOS: launch Rex again. A Rex process started before the switch keeps
   running the old build and its server. The `rex` that comes first on `PATH`
   is the server copy the app installs under
   `~/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current`.
   After the relaunch, `rex version` should report the release from the
   appcast notes (for example `1.0.2-preview.2`).
5. Check the running Rex server with `rex whoami --json` (`api_revision`).

## When a script fails

- `unexpected DMG URL` (`bump-rex`): the appcast's DMG naming or location no longer matches
  the `url` template in `nix-modules/darwin/rex.nix`. Update the template, then
  rerun.
- Build failure after an omp bump: omp keeps its own locked inputs (see the
  `flake.nix` comment), so the failure is usually upstream. Pin the previous
  tag and rerun `nix flake update oh-my-pi`.
