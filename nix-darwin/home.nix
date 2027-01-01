{ config, pkgs, lib, ... }:

{
  programs.home-manager.enable = lib.mkDefault true;

  home.packages = with pkgs; [
    # Emacs (Emacs itself is installed via `programs.emacs` below)
    # https://github.com/NixOS/nixpkgs/blob/master/pkgs/development/libraries/aspell/aspell-with-dicts.nix
    (aspellWithDicts (dicts: with dicts; [ en ]))
    librime   # Rime C library for emacs-rime
    rime-data # Rime schemas and dictionaries

    # Terminal
    tmux
    htop
    ghostty-bin
    mosh

    # Development
    git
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

  # Exported by Home Manager-managed shells (via hm-session-vars.sh)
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

      # macOS-specific overrides (must come after ~/.core/bash/bashrc).
      # Hide default macOS home folders (including Library, since GNU ls ignores
      # `chflags hidden`) only when listing $HOME without explicit path arguments.
      unalias ls 2>/dev/null || true
      ls() {
        local has_path=false arg
        for arg in "$@"; do
          case "$arg" in
            --) has_path=true; break ;;
            -*) ;;
            *) has_path=true; break ;;
          esac
        done
        if [[ "$has_path" == false && "$PWD" == "$HOME" ]]; then
          "${pkgs.coreutils}/bin/ls" --color=auto \
            --hide={Applications,Desktop,Documents,Library,Movies,Music,Pictures,Public} "$@"
        else
          "${pkgs.coreutils}/bin/ls" --color=auto "$@"
        fi
      }
    '';
  };

  programs.emacs = {
    enable = lib.mkDefault true;
    package = lib.mkDefault pkgs.emacs;
  };

  # Leave `defaultEditor` unset so Home Manager does not export VISUAL to a GUI
  # emacsclient wrapper (conflicting with ~/.core/bash/bashrc's EDITOR setup).
  # `client.enable` is omitted because it only creates a Linux .desktop file.
  services.emacs = {
    enable = lib.mkDefault true;
  };

  launchd.agents.emacs = lib.mkIf config.services.emacs.enable {
    config.EnvironmentVariables = {
      PATH = lib.mkDefault "${config.home.homeDirectory}/.local/bin:${config.home.profileDirectory}/bin:/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin";
    };
  };
}
