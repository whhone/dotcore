{ config, pkgs, lib, ... }:

{
  nix.enable = lib.mkDefault false;

  # By default the profiles under /etc/profiles/per-user only link /bin,
  # /share, ... Link the headers and libraries too, so things like
  # emacs-module.h and librime can be compiled/linked against.
  environment.pathsToLink = [ "/include" "/lib" ];

  # Necessary for using flakes on this system.
  nix.settings.experimental-features = lib.mkDefault "nix-command flakes";

  # Enable alternative shell support in nix-darwin.
  programs.bash.completion.enable = lib.mkDefault true;
  environment.shells = [ pkgs.bashInteractive ];

  # The platform the configuration will be used on.
  nixpkgs.hostPlatform = lib.mkDefault "aarch64-darwin";
  nixpkgs.config.allowUnfree = lib.mkDefault true;

  system.defaults = {
    # Make fn/global/caplock do nothing.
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
    ${lib.optionalString (config.system.primaryUser != null) ''
      /usr/bin/chflags hidden \
        "/Users/${config.system.primaryUser}/Applications" \
        "/Users/${config.system.primaryUser}/Desktop" \
        "/Users/${config.system.primaryUser}/Documents" \
        "/Users/${config.system.primaryUser}/Movies" \
        "/Users/${config.system.primaryUser}/Music" \
        "/Users/${config.system.primaryUser}/Pictures" \
        "/Users/${config.system.primaryUser}/Public" 2>/dev/null || true
    ''}
    /usr/bin/pmset -c sleep 0
  '';

  system.defaults.CustomUserPreferences."com.apple.symbolichotkeys".AppleSymbolicHotKeys = {
    "32".enabled = false;   # Control + Up (Mission Control)
    "33".enabled = false;   # Control + Down (Application Windows / Expose)
    "190".enabled = false;  # Quick Note shortcut (Fn + Q)
  
    # Select the next input source
    # Control + Space -> Option + Space (Avoid Emacs collision)
    "60".value = {
      parameters = [
        32       # ASCII character code (' ')
        49       # Virtual keycode (Spacebar)
        524288   # Modifier flag for Option (⌥)
      ];
      type = "standard";
    };
    "61".enabled = false; # Select next source in Input menu (Control + Option + Space)
  
    # Dictation shortcut (double-press Fn / Globe).
    # Explicitly clear `value` so macOS does not fall back to its built-in default.
    "164" = {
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
    AppleDictationAutoEnable = 0;
  };
  # https://github.com/nix-darwin/nix-darwin/issues/1008#issuecomment-2240962777
  system.defaults.CustomUserPreferences.NSGlobalDomain = {
    "com.apple.mouse.linear" = lib.mkDefault false;
    "com.apple.scaling" = lib.mkDefault 1.75;
    "com.apple.scrollwheel.scaling" = lib.mkDefault 0.5;
  };
  # enable touch ID for sudo authentication
  security.pam.services.sudo_local.touchIdAuth = lib.mkDefault true;
  
  # required for tmux
  security.pam.services.sudo_local.reattach = lib.mkDefault true;
}
