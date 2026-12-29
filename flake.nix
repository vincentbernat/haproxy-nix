{
  description = "HAProxy";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = nixpkgs.lib.systems.flakeExposed;
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (system: rec {
        haproxy = nixpkgs.legacyPackages.${system}.callPackage ./package.nix { };
        default = haproxy;
      });
    };
}
