-- The aerospace alt- bindings, ported. A shortcut here takes over any default with the same chord.
-- Workspace numbers are the names in settings.luau: 1 Development, 2 Browser, 3 Communication,
-- 4 Audio-Video, 5 Nix-Darwin, 6..10 the 1st..5th workspaces.
-- Only chords the docs show are used; one bad chord rejects this whole file. Option+arrows,
-- Option+Shift+arrows (focus, move) already match aerospace as OmniWM defaults.
--
-- Not ported yet, because the docs do not show their chord names (try after the first launch):
--   alt-tab          omniwm.cmd.switchWorkspace("back-and-forth")  (default is Control+Option+Tab)
--   alt-shift-tab    move workspace to the other monitor (no "next" command exists)
--   alt-enter        new Ghostty window (Option+Return is OmniWM fullscreen by default)
--   alt-slash, alt-comma, alt-shift-equal, alt-shift-r, alt-shift-semicolon: aerospace layout, resize
--                    and service modes. OmniWM has toggle-workspace-layout (Option+Shift+L),
--                    balance-sizes (Option+Shift+B) and Option+= / Option+- for resizing.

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
