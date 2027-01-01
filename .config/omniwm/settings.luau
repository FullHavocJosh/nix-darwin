--!strict
-- Ported from .config/aerospace/aerospace.toml. Workspace names are numbers so Option+1..9 reach them;
-- displayName keeps the old names. Hotkeys are not set here: OmniWM defaults apply until chosen.
local settings: OmniWMSettings = {
    -- 8 matches the margin macOS Sequoia adds to tiled windows (reported as about 8, not documented by Apple).
    -- outer.top is measured from the physical screen top and OmniWM subtracts the menu bar first (clamped at 0), so it is
    -- menu bar (39 on the M2 Pro 14", from NSScreen) + 8. fullscreenUsesOuterGaps makes a lone window (singleWindowFit
    -- "fill") keep the outer gaps too.
    gaps = {
        -- The border adds about 3.5 pt between windows (11.5 pt measured at 8), so 12.5 gives about 16 pt: two macOS-style
        -- 8 pt margins side by side (an assumption, not measured on macOS tiling). Screen edges stay 8.
        size = 12.5,
        fullscreenUsesOuterGaps = true,
        outer = { left = 8, right = 8, top = 47, bottom = 8 },
    },
    -- Focused-window border: Catppuccin Mocha Mauve (#cba6f7) to Blue (#89b4fa). The dark variant falls back to this.
    borders = {
        -- Width 1 is the minimum.
        width = 1,
        -- The glow widened the gap between windows from 11.5 pt to 18.5 pt (measured), so it stays off.
        glow = { enabled = false, radius = 16, opacity = 0.7 },
        gradient = {
            enabled = true,
            direction = "topLeftToBottomRight",
            start = { red = 0.796, green = 0.651, blue = 0.969, alpha = 1 },
            ["end"] = { red = 0.537, green = 0.706, blue = 0.980, alpha = 1 },
        },
    },
    -- Finger counts must not overlap, so only these fit: workspace swipe 3 (horizontal), Overview 4.
    -- Column scrolling is Niri-only and every workspace here is dwindle. Window move and resize have
    -- no free count left. macOS's own 3 and 4 finger gestures are already off in config/defaults.nix.
    gestures = {
        scrollEnabled = false,
        workspaceSwipeEnabled = true,
        workspaceSwipeFingerCount = 3,
        workspaceSwipeAxis = "horizontal",
        overviewGestureEnabled = true,
        overviewGestureFingerCount = 4,
    },
    workspaces = {
        {
            id = "9021367B-2C79-4DBB-9584-D4ABC0B621E4",
            name = "1",
            displayName = "Development",
            layoutType = "dwindle",
            monitorAssignment = { type = "main" },
        },
        {
            id = "2870F2F8-9646-4109-9725-7182EBBA96D0",
            name = "2",
            displayName = "Browser",
            layoutType = "dwindle",
            monitorAssignment = { type = "main" },
        },
        {
            id = "07B526B3-4E0E-43BB-A78A-9F70B6DEA780",
            name = "3",
            displayName = "Communication",
            layoutType = "dwindle",
            monitorAssignment = { type = "main" },
        },
        {
            id = "B090DCC9-7F9E-4637-89F0-8BA032B04948",
            name = "4",
            displayName = "Audio-Video",
            layoutType = "dwindle",
            monitorAssignment = { type = "main" },
        },
        {
            id = "9F83EC48-6B60-4B10-BA2C-A1AA4DE20FED",
            name = "5",
            displayName = "Nix-Darwin",
            layoutType = "dwindle",
            monitorAssignment = { type = "main" },
        },
        {
            id = "B6A3CD25-11F3-4AA4-B179-B0D08D36C6CB",
            name = "6",
            displayName = "1st-Workspace",
            layoutType = "dwindle",
            monitorAssignment = { type = "secondary" },
        },
        {
            id = "E9044BAB-0975-4BC8-9DCF-A1D4854EEC18",
            name = "7",
            displayName = "2nd-Workspace",
            layoutType = "dwindle",
            monitorAssignment = { type = "secondary" },
        },
        {
            id = "11FB4612-0E21-4D06-B47B-C917BF1F6108",
            name = "8",
            displayName = "3rd-Workspace",
            layoutType = "dwindle",
            monitorAssignment = { type = "secondary" },
        },
        {
            id = "014C19BB-F874-40E4-8FB4-A230B678685C",
            name = "9",
            displayName = "4th-Workspace",
            layoutType = "dwindle",
            monitorAssignment = { type = "secondary" },
        },
        {
            id = "0E08049C-02B0-49A0-B851-4E793A40AE5A",
            name = "10",
            displayName = "5th-Workspace",
            layoutType = "dwindle",
            monitorAssignment = { type = "secondary" },
        },
    },
    appRules = {
        {
            id = "E2E408B8-3368-4350-B9E3-B9BAE4CED286",
            bundleId = "app.zen-browser.zen",
            titleSubstring = "Picture-in-Picture",
            assignToWorkspace = "2",
            layout = "float",
        },
        {
            id = "645A8F40-465F-49CC-AC40-22989CB1D9B9",
            bundleId = "com.mitchellh.ghostty",
            assignToWorkspace = "1",
        },
        {
            id = "AFAA7F3E-A2FB-4FB6-B75F-39D9A731A008",
            bundleId = "com.neovide.neovide",
            assignToWorkspace = "1",
        },
        {
            id = "29DB0877-F59C-4E77-A759-B479CAFF8A31",
            bundleId = "md.obsidian",
            assignToWorkspace = "6",
        },
        {
            id = "780BE016-5FFF-44F0-B1D0-4169D96DE7D1",
            bundleId = "app.zen-browser.zen",
            assignToWorkspace = "2",
        },
        {
            id = "451BE5D4-31F2-46A7-9088-B2A4230B393F",
            bundleId = "com.apple.Safari",
            assignToWorkspace = "2",
        },
        {
            id = "A99334E4-4383-4334-8BE2-F9A4CF998121",
            bundleId = "net.imput.helium",
            assignToWorkspace = "2",
        },
        {
            id = "1CC79C4A-5B59-4B94-87F9-93ECB5462A17",
            bundleId = "com.apple.SafariTechnologyPreview",
            assignToWorkspace = "2",
        },
        {
            id = "D2362F61-7D4E-43FE-AF9C-4424F3C50EF7",
            bundleId = "im.riot.app",
            assignToWorkspace = "3",
        },
        {
            id = "7C87A8BB-40B1-45BB-8488-C048F0E35C80",
            bundleId = "moe.sable.client",
            assignToWorkspace = "3",
        },
        {
            id = "636D7478-AAAF-4007-9A2E-8D193E78237D",
            bundleId = "com.tinyspeck.slackmacgap",
            assignToWorkspace = "3",
        },
        {
            id = "B9A9283A-A729-4EEB-9536-0BCC7F6EC016",
            bundleId = "com.apple.MobileSMS",
            assignToWorkspace = "3",
        },
        {
            id = "1437CE88-30EF-4508-8A27-86F94B884E5F",
            bundleId = "ch.protonmail.desktop",
            assignToWorkspace = "3",
        },
        {
            id = "AF327F10-B594-4058-970B-D133A69D22B3",
            bundleId = "com.microsoft.Outlook",
            assignToWorkspace = "3",
        },
        {
            id = "9C0A90BC-22E5-4B0A-8211-C55808D5C34C",
            bundleId = "com.microsoft.teams2",
            assignToWorkspace = "3",
        },
        {
            id = "57F01EFD-92E8-473B-A9B6-ACBC7B8D8B2D",
            bundleId = "com.apple.Notes",
            assignToWorkspace = "6",
        },
        {
            id = "0EE562E8-5391-440F-A742-A0C4687A7648",
            bundleId = "com.apple.freeform",
            assignToWorkspace = "6",
        },
        {
            id = "76DA4067-A912-4C2B-8E12-C613B739FCF8",
            bundleId = "com.apple.systempreferences",
            assignToWorkspace = "10",
            layout = "float",
        },
        {
            id = "22713CCA-69C0-454C-830F-5B9894CA7DFB",
            bundleId = "tv.plex.desktop",
            assignToWorkspace = "4",
        },
        {
            id = "A19DC503-568B-4ED4-BEC0-7EF0E66D6B8A",
            bundleId = "tv.plex.plexamp",
            assignToWorkspace = "4",
        },
        {
            id = "42E8BA3F-3D0E-4980-A112-26B8A943DA13",
            bundleId = "org.videolan.vlc",
            assignToWorkspace = "4",
        },
        {
            id = "61E0B3B0-CE23-482C-846F-96A67187EA8F",
            bundleId = "sh.cider.Cider",
            assignToWorkspace = "4",
        },
        {
            id = "C7AF0EA7-0B20-4C9D-AA1E-C3E35B9BF0FA",
            bundleId = "me.proton.pass.electron",
            assignToWorkspace = "10",
            layout = "float",
        },
    },
}
return settings
