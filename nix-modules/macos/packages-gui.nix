# GUI applications for laptop and work
# Desktop is SSH-only (TUI tools from packages-tui.nix)
# TUI/CLI apps shared across all profiles are in packages-tui.nix
#
# PACKAGE POLICY: Prefer Homebrew for all new packages (brews/casks below).
# Only use environment.systemPackages for packages not available on Homebrew.
{ pkgs, ... }:
{
  homebrew = {
    enable = true;
    casks = [
      # Replaced by omniwm. The config stays in .config/aerospace for now. With cleanup = "check" (laptop),
      # run `brew uninstall --cask aerospace` before darwin-rebuild or activation aborts on the unmanaged cask.
      # "nikitabobko/tap/aerospace"
      "omniwm"
      "zen"
      "helium-browser"
      "vlc"
      "balenaetcher"
      "xykong/tap/flux-markdown"
      "insta360-link-controller"
      "keepingyouawake"
      "neovide-app"
      "sf-symbols"
      "shottr"
      "raspberry-pi-imager"
      "ollama-app"
      "openchamber"
    ];
  };
}
