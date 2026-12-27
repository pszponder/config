{
  description = "NixOS workstations";
  # These URLs choose the sources. flake.lock records the exact revisions.
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Temporary fallback for devenv and cmake-language-server until both build on unstable.
    nixpkgs-devtools.url = "github:NixOS/nixpkgs/23bf3288d87fd6d46b0f2ef6e7050b770839f5d6";
    llm-agents.url = "github:numtide/llm-agents.nix";
    # Track CI-published builds and keep their upstream dependency pins.
    noctalia.url = "github:noctalia-dev/noctalia/cachix";
    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    luciole.url = "github:noctalia-dev/luciole/cachix";
    umbriel.url = "github:noctalia-dev/umbriel/cachix";
    disko = {
      url = "github:nix-community/disko";
      # Use the same nixpkgs revision for Disko and the host.
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # Nix calls this function with all the resolved inputs. The @ keeps the
  # whole set as inputs while also giving nixpkgs a short local name.
  outputs =
    inputs@{ nixpkgs, ... }:
    let
      # Read the names under hosts/ and keep those with a default.nix.
      # Inside a string, ${name} inserts the current directory name.
      hosts = builtins.filter (name: builtins.pathExists (./hosts + "/${name}/default.nix")) (
        builtins.attrNames (builtins.readDir ./hosts)
      );
      # mkHost takes two arguments in order, the host name and a module.
      # Tests can supply a small stand-in for the real hardware module.
      mkHost =
        name: hardware:
        nixpkgs.lib.nixosSystem {
          # Modules can request inputs to access Disko and llm-agents.
          specialArgs = { inherit inputs; };
          # NixOS merges these modules into one configuration. A directory
          # like ./hosts/kamigawa resolves to its default.nix.
          modules = [
            hardware
            ./hosts/${name}
            { networking.hostName = name; }
          ];
        };
      # The installer lists templates. Only complete hosts can be rebuilt.
      ready =
        name:
        builtins.all (file: builtins.pathExists (./hosts + "/${name}/${file}")) [
          "hardware-configuration.nix"
          "disk.nix"
        ];
    in
    {
      # import loads tests/default.nix. The braces pass its arguments,
      # with "inherit hosts" meaning "hosts = hosts" and likewise for the others.
      checks.x86_64-linux = import ./tests { inherit inputs hosts mkHost; };

      # Build from the same Git-visible inputs as a regular local rebuild.
      packages.x86_64-linux = {
        remote-installer = import ./scripts/installer.nix { inherit inputs; };
      }
      // nixpkgs.lib.mapAttrs' (
        name: machine:
        nixpkgs.lib.nameValuePair "install-${name}" (
          import ./scripts/remote-build.nix { inherit inputs machine name; }
        )
      ) inputs.self.nixosConfigurations;

      # genAttrs makes one entry per ready host. For example, a ready tpx1
      # becomes nixosConfigurations.tpx1, selected with .#tpx1 when rebuilding.
      nixosConfigurations = nixpkgs.lib.genAttrs (builtins.filter ready hosts) (
        name:
        mkHost name {
          imports = [
            ./hosts/${name}/hardware-configuration.nix
            ./hosts/${name}/disk.nix
          ];
        }
      );
    };
}
