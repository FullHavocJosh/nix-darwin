-- The aerospace alt- bindings, ported. A shortcut here takes over any default with the same chord.
-- Workspace numbers are the names in settings.luau: 1 Development, 2 Browser, 3 Communication,
-- 4 Audio-Video, 5 Nix-Darwin, 6..10 the 1st..5th workspaces.
-- Only chords the docs show are used; one bad chord rejects this whole file. Option+arrows,
-- Option+Shift+arrows (focus, move) already match aerospace as OmniWM defaults.
--
-- Not ported: alt-shift-tab (no "move workspace to next monitor" command), alt-slash, alt-shift-r and
-- alt-shift-semicolon (aerospace layout, resize and service modes; OmniWM has Option+= and Option+- to resize).

local function bind(chord: string, action: any)
    omniwm.keymap.set(chord, action)
end

-- focus and move, vim keys
for key, dir in { H = "left", J = "down", K = "up", L = "right" } do
    bind("Option+" .. key, omniwm.cmd.focus(dir))
    bind("Option+Shift+" .. key, omniwm.cmd.move(dir))
end

-- named workspaces
for key, n in { D = 1, B = 2, C = 3, A = 4, X = 5 } do
    bind("Option+" .. key, omniwm.cmd.switchWorkspace(n))
    bind("Option+Shift+" .. key, omniwm.cmd.moveToWorkspace(n))
end

-- numbered workspaces: alt-1..5 were the 1st..5th workspaces, which are 6..10 here
for i = 1, 5 do
    bind("Option+" .. i, omniwm.cmd.switchWorkspace(i + 5))
    bind("Option+Shift+" .. i, omniwm.cmd.moveToWorkspace(i + 5))
end

bind("Option+Shift+F", omniwm.cmd.toggleFocusedWindowFloating())

-- app launchers and the clipboard typer (OmniWM runs argv directly, not through a shell)
bind("Option+Z", omniwm.act.launch({ "/usr/bin/open", "-na", "/Applications/Zen.app" }))
bind("Option+S", omniwm.act.launch({ "/usr/bin/open", "-na", "/Applications/Slack.app" }))
bind("Option+E", omniwm.act.launch({ "/usr/bin/open", "-na", "/Applications/Element.app" }))
bind("Option+V", omniwm.act.launch({ "/bin/sh", "-c", 'exec "$HOME/.config/aerospace/scripts/type-clipboard.sh"' }))

-- alt-tab, alt-enter, alt-comma, alt-shift-equal. Chord names are the ones OmniWM itself writes.
bind("Option+Tab", omniwm.cmd.switchWorkspace("back-and-forth"))
bind("Option+Return", omniwm.act.launch({ "/usr/bin/osascript", "-e", 'tell application "Ghostty" to new window' }))
bind("Option+Comma", omniwm.cmd.toggleWorkspaceLayout())
bind("Option+Shift+Equal", omniwm.cmd.balanceSizes())
