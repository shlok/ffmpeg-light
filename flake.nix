{
  description = "Haskell wrapper for the ffmpeg library";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let pkgs = import nixpkgs { 
            inherit system;
          };

          # @shlok: Avoid having to include nix-filter in flake.lock.
          # (I prefer using my same standard flake.lock everywhere.)
          nix-filter-src = pkgs.fetchFromGitHub {
            owner = "numtide";
            repo = "nix-filter";
            rev = "f54d82f341662c8b5c3ae92e614fe0a8c256b995";
            hash = "sha256-/vtxTQyuha8ssLhL5a1zsHoZM8R5gwWXZNun5CG+DrQ=";
          };

          # @shlok: In the below I did not think about “nix develop” at all.
          # (I don’t want to develop this package; only use it.)
          compiler = "9103";

          hspkgs =
            let doJailbreak = pkgs.haskell.lib.doJailbreak;
                dontCheck = pkgs.haskell.lib.dontCheck;
            in pkgs.haskell.packages."ghc${compiler}".override {
            overrides = final: prev:
              if compiler == "921"
              then {
                linear = prev.callHackage "linear" "1.21.8" {};
                sdl2 = dontCheck (prev.callHackage "sdl2" "2.5.3.1" {});
              }
              else { };
          };
          ffmpeg-light = hspkgs.callPackage (import ./default.nix) {
            nix-filter = import "${nix-filter-src}/default.nix";
          };
          ghc = hspkgs.ghc.withHoogle (ps: ffmpeg-light.passthru.getBuildInputs.haskellBuildInputs);
      in {
        devShell = pkgs.mkShell {
          buildInputs = [
            pkgs.SDL2 pkgs.ffmpeg pkgs.pkgconfig
            ghc hspkgs.cabal-install
            # hspkgs.haskell-language-server
          ];
        };
        packages.ffmpeg-light = ffmpeg-light;
        defaultPackage = self.packages.${system}.ffmpeg-light;
      }
    );
}
