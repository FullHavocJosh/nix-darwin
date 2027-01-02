return {
    profile = "default",
    profiles = {
        default = {
            -- The bar is the OmniShell one, so its height comes from this profile (shipped default 32), not settings.luau.
            -- 38 pt is the notch height on the M2 Pro 14" (NSScreen safeAreaInsets.top); the menu bar is 39.
            -- Catppuccin: the dark variant is Mocha (accent #CBA6F7 Mauve), matching the window border; light mode uses Latte.
            theme = "catppuccin",
            widgets = {
                ["battery-details"] = { percent = "off" },
            },
            workspaceBar = {
                height = 38,
                -- Mocha Mantle (#181825) behind the bar: the theme's surface role. The shipped profile sets backgroundOpacity 0.
                barFill = "surface",
                backgroundOpacity = 1,
                -- Empty inactive workspaces leave the bar; Option+workspace still reaches them.
                hideEmptyWorkspaces = true,
            },
        },
    },
}
