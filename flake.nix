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
      legacyPackages = forAllSystems (
        system:
        nixpkgs.legacyPackages.${system}.extend (
          final: prev: { haproxy = final.callPackage ./package.nix { }; }
        )
      );
      packages = forAllSystems (system: rec {
        haproxy = self.legacyPackages.${system}.haproxy;
        default = haproxy;
      });
    };
}
