export XDG_DATA_HOME := x'${HOME}/.local/share'
export XDG_STATE_HOME := x'${HOME}/.local/state'
export XDG_CONFIG_HOME := x'${HOME}/.config'
export XDG_CACHE_HOME := x'${HOME}/.cache'
export USER_BIN_DIR := x'${HOME}/.local/bin'

bootstrap:
	# make sure dir exists before calling stow so stow doesn't manage it entirely
	mkdir -p $HOME/.ssh

	just stow git true
	just stow git_spice true
	just stow zsh true
	just stow ssh true
	just stow nvim true
	just stow ghostty true
	just stow direnv true
	just stow mise true
	just stow claude-code true
	just bootstrap-pi
	just bootstrap-omp
	just bootstrap-agents
	just setup-dev-secrets

bootstrap-pi:
	mkdir -p $HOME/.pi/agent/{skills,extensions/subagent,prompts}
	just stow pi true 

bootstrap-agents:
	# ~/.agents/skills is a shared cross-harness skill store; other skills there
	# are installed by their own tooling, so pre-create the directory to keep
	# stow linking the linear skill individually instead of symlinking the whole
	# ~/.agents tree (which would hide the unmanaged skills).
	mkdir -p $HOME/.agents/skills
	just stow agents true

bootstrap-omp: xdg-base-dirs
	# PI_CONFIG_DIR relocates omp's config root to ~/.config/omp; pre-create the
	# agent dir so stow links files individually instead of symlinking the whole
	# directory (omp writes config.yml.lock next to config.yml).
	mkdir -p $HOME/.config/omp/agent
	# config.yml is written in place, so its symlink survives normal settings
	# changes. mcp.json is deliberately not stowed: omp rewrites it via
	# write-temp + rename(2), so it stays a local file for `/mcp add` and
	# `disabledServers`. Managed MCP servers come from nix instead
	# (programs.omp.mcpServers, see nix-modules/shared/omp).
	# omp only splits runtime state (DBs, sessions, logs, caches) out of the
	# config root when these already exist; otherwise it writes them next to
	# config.yml. See docs: config-usage.md -> Profiles.
	mkdir -p $XDG_DATA_HOME/omp $XDG_STATE_HOME/omp $XDG_CACHE_HOME/omp
	just stow omp true

stow module adopt="false": xdg-base-dirs
	#!/usr/bin/env bash
	set -euox pipefail
	if [ "{{ adopt }}" = "true" ]; then 
		extra="--adopt"
	else
		extra=""
	fi
	stow ${extra} -t $HOME -d {{ justfile_directory() }}/stow-modules {{ module }}

# Pin omp to its latest release, then build; see docs/bumping.md.
bump-omp:
	{{ justfile_directory() }}/scripts/bump-omp
	{{ justfile_directory() }}/scripts/check-systems

# Pin rex (Linux snapshot + macOS app) to the latest builds, then build.
bump-rex:
	{{ justfile_directory() }}/scripts/bump-rex
	{{ justfile_directory() }}/scripts/check-systems

# Bump omp and rex, then build once.
bump:
	{{ justfile_directory() }}/scripts/bump-omp
	{{ justfile_directory() }}/scripts/bump-rex
	{{ justfile_directory() }}/scripts/check-systems

setup-dev-secrets:
	op item get dev-secrets --fields notesPlain --account my.1password.com > $XDG_CONFIG_HOME/zsh/zshenv.d/10-secrets.sh

# Register the YubiKey with pam_u2f; needs the key plugged in and one touch.
[linux]
setup-u2f:
	#!/usr/bin/env bash
	set -euo pipefail
	# Touch factor for sudo, polkit-1 and hyprlock - see
	# nix-modules/nixos/configuration.nix.
	#
	# Pre-create before stowing so stow links files individually instead of
	# symlinking the directory, which would put the mapping in the repo
	# (docs/stow-module-patterns.md).
	mkdir -p "$XDG_CONFIG_HOME/Yubico"
	just stow yubico true
	keys="$XDG_CONFIG_HOME/Yubico/u2f_keys"
	if [ -s "$keys" ]; then
		printf 'refusing to overwrite %s\n' "$keys" >&2
		printf 'to add a second key, append it to the same line (pam_u2f only keeps the\n' >&2
		printf 'last line per user):\n  pamu2fcfg -n >> %s\n' "$keys" >&2
		exit 1
	fi
	pamu2fcfg > "$keys"
	chmod 600 "$keys"
	printf 'registered %s - verify with: sudo -k; sudo true\n' "$keys"

xdg-base-dirs:
	mkdir -p $XDG_DATA_HOME
	mkdir -p $XDG_STATE_HOME
	mkdir -p $XDG_CONFIG_HOME
	mkdir -p $XDG_CACHE_HOME
	mkdir -p $HOME/.local/bin
