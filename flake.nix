{
  description = "wl — Vulkan-accelerated wallpaper daemon for Wayland compositors";

  # The host flake (/etc/nixos) consumes `package.nix` through
  # `final.callPackage` against its own package set, so this pin only decides
  # what `nix build` and `nix flake check` do in this repository. It copies the
  # host's rev, which keeps those builds on the same package set the system
  # runs.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/113c61690ba6e41a3ad5d24e97c0e34f87667543";

  outputs =
    {
      self,
      nixpkgs,
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (
        _system: pkgs: rec {
          default = pkgs.callPackage ./package.nix { };
          wl = default;
          # The Vicinae extension that drives `wl img` from the launcher; it is
          # a directory of CommonJS files with no build step of its own.
          wl-switcher = pkgs.callPackage ./vicinae/package.nix { };
        }
      );

      checks = forAllSystems (
        system: pkgs:
        let
          version = (pkgs.lib.importTOML ./client/Cargo.toml).package.version;
        in
        {
          # Builds both binaries and runs the cargo test suite.
          build = self.packages.${system}.default;

          # The CLI surface, not the GPU: `--version` has to agree with the
          # manifest and the subcommands have to stay listed. Clap answers both
          # before the client opens a socket or touches Vulkan, so the check
          # runs on a build machine without a Wayland session.
          cli =
            pkgs.runCommand "wl-cli-check"
              {
                nativeBuildInputs = [ pkgs.gnugrep ];
              }
              ''
                test "$(${self.packages.${system}.default}/bin/wl --version)" = "wl ${version}"

                help="$(${self.packages.${system}.default}/bin/wl --help)"
                for command in init img clear query list restore kill pause clear-cache rotate random; do
                  grep -F "  $command" <<< "$help" > /dev/null
                done

                touch "$out"
              '';
        }
      );

      devShells = forAllSystems (
        _system: pkgs: {
          default = pkgs.mkShell {
            nativeBuildInputs = with pkgs; [
              pkg-config
              shaderc # glslc, compiles the transition shaders from daemon/build.rs
            ];
            buildInputs = with pkgs; [
              wayland
              vulkan-loader
              libxkbcommon
            ];
            packages = with pkgs; [
              cargo
              rustc
              clippy
              rustfmt
              rust-analyzer
            ];
          };
        }
      );

      formatter = forAllSystems (_system: pkgs: pkgs.nixfmt);
    };
}
