# nix-darwin

Reusable literate `nix-darwin` and Home Manager configuration for macOS.

See [nix.org](nix.org) for the full configuration and source of truth (tangling to `configuration.nix` and `home.nix`).

## Usage

Nix Flakes evaluate purely by default, so your machine's `~/.config/nix-darwin/flake.nix` cannot directly `import ~/.core/...`. Instead, declare `dotcore` as a `flake = false` input and import its modules alongside your local `configuration.nix` and `home.nix`.

### 1. Add `dotcore` to `~/.config/nix-darwin/flake.nix`

Point `dotcore.url` to your local `~/.core` checkout (so edits take effect immediately on rebuild, matching how `bash`, `tmux`, and `emacs` load from `~/.core`), or to `github:whhone/dotcore` if you prefer `flake.lock`-pinned updates:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dotcore = {
      # Local checkout (replace <user> with your macOS username).
      # Alternatively use "github:whhone/dotcore" to pin in flake.lock.
      url = "path:/Users/<user>/.core";
      flake = false;
    };
  };

  outputs = { self, nix-darwin, nixpkgs, home-manager, dotcore }:
    let
      user = "<user>";
    in {
      darwinConfigurations."my-mac" = nix-darwin.lib.darwinSystem {
        modules = [
          "${dotcore}/nix-darwin/configuration.nix"
          ./configuration.nix
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "backup";
            home-manager.users.${user} = {
              imports = [
                "${dotcore}/nix-darwin/home.nix"
                ./home.nix
              ];
            };
          }
        ];
      };
    };
}
```

Note: Nix requires flake `inputs` URLs to be static string literals (they cannot reference `$HOME` or `let` bindings).

### 2. Keep Machine-Specific Settings Local

Your local `configuration.nix` sets machine identity and any host-specific services or overrides:

```nix
{ ... }:

{
  system.stateVersion = 6;
  system.primaryUser = "<user>";
  users.users."<user>".home = "/Users/<user>";

  # Optional overrides (shared scalar defaults use lib.mkDefault):
  # system.defaults.dock.autohide = true;
}
```

Your local `home.nix` sets user identity and extra host-specific packages or dotfiles:

```nix
{ pkgs, ... }:

{
  home.username = "<user>";
  home.homeDirectory = "/Users/<user>";
  home.stateVersion = "26.05";

  # Extra packages merge automatically with dotcore's home.packages
  # home.packages = with pkgs; [ bazelisk ];
}
```

## Overriding Shared Defaults

- Scalar options in `dotcore` use `lib.mkDefault` (Nix module priority `1000`, versus `100` for plain assignments and `50` for `lib.mkForce`), so a plain assignment in your local `configuration.nix` or `home.nix` overrides them cleanly without `lib.mkForce`.
- List options (`home.packages`, `environment.pathsToLink`) and line options (`system.activationScripts.postActivation.text`, `programs.bash.initExtra`) merge automatically across modules.
- `environment.pathsToLink` includes `"/include"`, `"/lib"`, and `"/share/rime-data"` so per-user profiles under `/etc/profiles/per-user/<user>` expose headers, libraries, and Rime data directly (preventing `emacs-rime` from relying on a brittle `lib/librime.dylib` -> `../share/rime-data` symlink fallback).
- If you use `url = "path:/Users/<user>/.core"`, Nix records its `narHash` in `flake.lock`; after editing `~/.core`, run `nix flake update dotcore` (or pass `--override-input dotcore "path:$HOME/.core"` to `darwin-rebuild`).
- If you use `url = "github:whhone/dotcore"`, you can still test uncommitted local edits with `--override-input dotcore "path:$HOME/.core"`.
