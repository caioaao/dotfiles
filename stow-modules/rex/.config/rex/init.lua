package.path = "/run/current-system/sw/share/rex/?.lua;"
	.. "/run/current-system/sw/share/rex/?/init.lua;"
	.. package.path

require("worktrees").setup{
	base = "@",
	remotes = false,
	slugify = false,
	script = "/run/current-system/sw/bin/rex-worktree-picker",
}

require("scrollback").setup()

-- Familiar tmux keys on Rex's own panes, tabs, and persistent sessions.
-- Keep the client's default shortcuts; Ctrl+Q is an additional entry point.
-- Escape cancels a sequence; Ctrl+Q twice sends Ctrl+Q to the terminal.
rex.bind("ctrl+q>ctrl+q", "pane.send_key", { key = "ctrl+q" })

rex.bind("ctrl+q>v", "pane.split", { direction = "right" })
rex.bind("ctrl+q>s", "pane.split", { direction = "down" })
rex.bind("ctrl+q>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+q>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+q>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+q>l", "pane.focus", { direction = "right" })
rex.bind("ctrl+q>z", "pane.zoom")
rex.bind("ctrl+q>x", "pane.close")
-- tmux prefix+[ for vi copy mode; v, V, y and motions inside it are built into the client.
rex.bind("ctrl+q>[", "pane.copy_mode.enter")

-- A tmux window corresponds to a Rex tab, not a native app window.
rex.bind("ctrl+q>c", "client.tab.new")
rex.bind("ctrl+q>n", "client.tab.next")
rex.bind("ctrl+q>p", "client.tab.previous")
rex.bind("ctrl+q>shift+h", "client.tab.previous")
rex.bind("ctrl+q>shift+l", "client.tab.next")
for index = 1, 9 do
	rex.bind("ctrl+q>" .. index, "client.tab.goto", { index = index })
end

-- Use Rex's session picker instead of recreating tms or nesting tmux.
rex.bind("ctrl+q>w", "session.switch")
rex.bind("ctrl+q>shift+w", "session.new")

-- Repository-scoped worktrees complement Rex's native session picker.
rex.bind("ctrl+q>g", "worktree")
rex.bind("ctrl+q>shift+g", "worktree_pr")
rex.bind("ctrl+q>d", "worktree_remove")
rex.bind("ctrl+q>u", "open_url")
rex.bind("ctrl+q>f", "open_file")
-- Native program activity replaces the tmux agent-pane popup/status plugin.
rex.bind("ctrl+q>a", "client.sidebar.activity.toggle")
rex.bind("ctrl+q>r", "client.config.reload")
rex.bind("ctrl+q>shift+;", "client.palette.toggle")

-- Persistent font, theme, and tab layout settings live in nix-modules/darwin/rex.plist.
-- nix-darwin imports them into the native client's preferences on activation.
