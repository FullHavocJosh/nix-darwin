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
                -- Mocha Mantle (#181825), the theme's surface role, at 60% so the wallpaper shows through ("/0.6" is the docs'
                -- opacity suffix). Lower it for more see-through; removing barFill gives the shipped fully clear bar.
                barFill = "surface/0.6",
                -- Empty inactive workspaces leave the bar; Option+workspace still reaches them.
                hideEmptyWorkspaces = true,
            },
        },
    },
}
