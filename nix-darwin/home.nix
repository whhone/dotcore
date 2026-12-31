{ config, pkgs, lib, ... }:

{
  programs.home-manager.enable = lib.mkDefault true;

  home.packages = with pkgs; [
    # Emacs
    emacs
    # https://github.com/NixOS/nixpkgs/blob/master/pkgs/development/libraries/aspell/aspell-with-dicts.nix
    (aspellWithDicts (dicts: with dicts; [ en ]))
    librime rime-data  # Rime

    # Terminal
    tmux
    htop
    ghostty-bin
    mosh

    # Development
    ripgrep
    fd
    jq
    gh # github CLI
    pre-commit
    tealdeer

    # Python
    uv
    pyright

    # Nix
    nixd
  ];

  # Variables here are automatically exported for all shells
  home.sessionVariables = {
    COLORTERM = lib.mkDefault "truecolor";
  };

  home.sessionPath = [ "$HOME/.local/bin" ];

  programs.bash = {
    enable = lib.mkDefault true;

    initExtra = ''
      # Git prompt support for ~/.core/bash/bashrc
      [ -f "${pkgs.git}/share/git/contrib/completion/git-prompt.sh" ] && . "${pkgs.git}/share/git/contrib/completion/git-prompt.sh"

      # Shared cross-platform bash config
      [ -f "$HOME/.core/bash/bashrc" ] && . "$HOME/.core/bash/bashrc"

      # macOS-specific overrides (must come after ~/.core/bash/bashrc)
      alias ls="${pkgs.coreutils}/bin/ls --color=auto --hide={Applications,Desktop,Documents,Library,Movies,Music,Pictures,Public}"
    '';
  };

  services.emacs = {
    enable = lib.mkDefault true;
    package = lib.mkDefault pkgs.emacs;
    client.enable = lib.mkDefault true;
    defaultEditor = lib.mkDefault true;
  };
  
  launchd.agents.emacs.config.EnvironmentVariables = {
    PATH = lib.mkDefault "${config.home.profileDirectory}/bin:/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:/usr/bin:/bin:/usr/sbin:/sbin";
  };
  programs.git = {
    enable = lib.mkDefault true;
  
    # Global ignore patterns (writes to ~/.config/git/ignore)
    ignores = [
      ".DS_Store"
      "*~"
      "*.swp"
    ];
  
    # Git configuration (writes to ~/.config/git/config)
    settings = {
      init.defaultBranch = lib.mkDefault "main";
      pull.rebase = lib.mkDefault true;
      push.autoSetupRemote = lib.mkDefault true;
    };
  };
  programs.ssh = {
    enable = lib.mkDefault true;
  
    # New recommendation in Home Manager
    enableDefaultConfig = lib.mkDefault false;
  
    settings = {
      "*" = {
        # Disconnect earlier. I use tmux remotely.
        ServerAliveInterval = lib.mkDefault 5;
        ServerAliveCountMax = lib.mkDefault 1;
      };
    };
  };
}
