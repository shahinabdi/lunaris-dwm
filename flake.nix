{
  description = "Lunaris dwm: patched dwm and its helper scripts (dwm-shot, dwm-clip, dwm-power, …)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      # pkgs.lunaris-dwm, keyboard profile with .override { keyboard = "qwerty"; }
      overlays.default = final: prev: { lunaris-dwm = final.callPackage ./nix/package.nix { }; };

      packages = forAllSystems (
        pkgs:
        let
          lunaris-dwm = pkgs.callPackage ./nix/package.nix { };
        in
        {
          inherit lunaris-dwm;
          lunaris-dwm-azerty = lunaris-dwm;
          lunaris-dwm-qwerty = lunaris-dwm.override { keyboard = "qwerty"; };
          default = lunaris-dwm;
        }
      );

      # `nix develop`: everything `make` needs (user-local builds, hacking on dwm.c)
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          inputsFrom = [ self.packages.${pkgs.stdenv.hostPlatform.system}.lunaris-dwm ];
          packages = [ pkgs.shellcheck ];
        };
      });

      checks = forAllSystems (pkgs: {
        inherit (self.packages.${pkgs.stdenv.hostPlatform.system}) lunaris-dwm-azerty lunaris-dwm-qwerty;
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
