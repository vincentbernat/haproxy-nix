{
  description = "HAProxy";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      systems = lib.systems.flakeExposed;
      forAllSystems = lib.genAttrs systems;
      branches = lib.attrNames (lib.importJSON ./versions.json);
      overlay =
        final: prev:
        {
          haproxy = final.callPackage ./package.nix { };
        }
        // lib.genAttrs' branches (branch: {
          name = "haproxy_" + lib.replaceStrings [ "." ] [ "_" ] branch;
          value = final.callPackage ./package.nix { inherit branch; };
        });
    in
    {
      overlays.default = overlay;
      legacyPackages = forAllSystems (system: nixpkgs.legacyPackages.${system}.extend overlay);
      packages = forAllSystems (
        system:
        let
          pkgs = self.legacyPackages.${system};
        in
        overlay pkgs pkgs // { default = pkgs.haproxy; }
      );
    };
}
