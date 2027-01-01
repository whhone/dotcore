{ config, pkgs, lib, ... }:

{
  # Default to false for externally managed Nix (e.g. Determinate Nix).
  # `nix.settings.*` only takes effect if a host overrides `nix.enable = true`.
  nix.enable = lib.mkDefault false;
  nix.settings.experimental-features = lib.mkDefault "nix-command flakes";

  # By default, per-user profiles under /etc/profiles/per-user/<user> only link
  # /bin and selected /share subdirs (not /include, /lib, or /share/rime-data).
  # Link headers, libraries, and Rime data directly so emacs-rime can compile
  # against emacs-module.h/librime and read /etc/profiles/per-user/<user>/share/rime-data
  # without relying on a brittle symlink traversal from lib/librime.dylib (which
  # fails if librime and rime-data are not in the same combined store path).
  environment.pathsToLink = [ "/include" "/lib" "/share/rime-data" ];

  # Register Nix's Bash 5+ in /etc/shells and enable system-wide bash completion
  # (nix-darwin's completion module requires Bash 4+, not macOS's stock Bash 3.2).
  programs.bash.completion.enable = lib.mkDefault true;
  environment.shells = [ pkgs.bashInteractive ];

  # The platform the configuration will be used on.
  nixpkgs.hostPlatform = lib.mkDefault "aarch64-darwin";
  nixpkgs.config.allowUnfree = lib.mkDefault true;

  system.defaults = {
    # Make the Fn / Globe key do nothing.
    # https://nix-darwin.github.io/nix-darwin/manual/#opt-system.defaults.hitoolbox.AppleFnUsageType
    hitoolbox.AppleFnUsageType = lib.mkDefault "Do Nothing";

    NSGlobalDomain = {
      AppleInterfaceStyle = lib.mkDefault "Dark";
      KeyRepeat = lib.mkDefault 2;          # fast key repeat
      InitialKeyRepeat = lib.mkDefault 15;  # short delay before repeat
      AppleShowAllExtensions = lib.mkDefault true;

      # Set to true for Natural Scrolling (default macOS behavior)
      # Set to false for Traditional/Reverse Scrolling
      "com.apple.swipescrolldirection" = lib.mkDefault false;
    };

    dock.autohide = lib.mkDefault false;
    finder.CreateDesktop = lib.mkDefault false;          # clean desktop
    finder.FXPreferredViewStyle = lib.mkDefault "Nlsv";  # list view by default
    finder.QuitMenuItem = lib.mkDefault true;            # Allow quitting of the Finder!
    trackpad.Clicking = lib.mkDefault true;              # tap to click
  };

  system.activationScripts.postActivation.text = ''
    ${lib.optionalString (config.system.primaryUser != null) (
      let
        userHome = (config.users.users.${config.system.primaryUser} or {}).home or null;
        primaryHome = if userHome != null then userHome else "/Users/${config.system.primaryUser}";
      in ''
        /usr/bin/chflags hidden \
          "${primaryHome}/Applications" \
          "${primaryHome}/Desktop" \
          "${primaryHome}/Documents" \
          "${primaryHome}/Movies" \
          "${primaryHome}/Music" \
          "${primaryHome}/Pictures" \
          "${primaryHome}/Public" 2>/dev/null || true
      ''
    )}
    /usr/bin/pmset -c sleep 0
  '';

  system.defaults.CustomUserPreferences."com.apple.symbolichotkeys".AppleSymbolicHotKeys = {
    "32".enabled = lib.mkDefault false;   # Control + Up (Mission Control)
    "33".enabled = lib.mkDefault false;   # Control + Down (Application Windows / Expose)
    "190".enabled = lib.mkDefault false;  # Quick Note shortcut (Fn + Q)

    # Select the previous input source
    # Control + Space -> Option + Space (Avoid Emacs collision)
    "60" = lib.mkDefault {
      enabled = true;
      value = {
        parameters = [
          32       # ASCII character code (' ')
          49       # Virtual keycode (Spacebar)
          524288   # Modifier flag for Option (⌥)
        ];
        type = "standard";
      };
    };
    "61".enabled = lib.mkDefault false; # Select next source in Input menu (Control + Option + Space)

    # Dictation shortcut (double-press Fn / Globe).
    # Explicitly clear `value` so macOS does not fall back to its built-in default.
    "164" = lib.mkDefault {
      enabled = false;
      value = {
        parameters = [ 65535 65535 0 ];
        type = "standard";
      };
    };
  };
  # Suppress the "Do you want to enable Dictation?" popup when pressing the
  # Dictation trigger (e.g. double-pressing Fn / Globe or F5) while Dictation is off.
  system.defaults.CustomUserPreferences."com.apple.HIToolbox" = {
    AppleDictationAutoEnable = lib.mkDefault 0;
  };
  # https://github.com/nix-darwin/nix-darwin/issues/1008#issuecomment-2240962777
  system.defaults.CustomUserPreferences.NSGlobalDomain = {
    "com.apple.mouse.linear" = lib.mkDefault false;
    "com.apple.mouse.scaling" = lib.mkDefault 1.75;
    "com.apple.scrollwheel.scaling" = lib.mkDefault 0.5;
  };
  # Enable Touch ID for sudo authentication.
  security.pam.services.sudo_local.touchIdAuth = lib.mkDefault true;

  # Required inside tmux (pam_reattach).
  security.pam.services.sudo_local.reattach = lib.mkDefault true;
}
