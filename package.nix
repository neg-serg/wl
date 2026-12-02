##
# Package: wl
# Purpose: Vulkan-accelerated wallpaper daemon for Wayland compositors — the
#   `wl` CLI client and the `wl-daemon` background process.
#
# Owned by this repository: the host flake (/etc/nixos) calls this file through
#   `final.callPackage` against its own package set, so this derivation builds
#   against the same nixpkgs the running system uses.
#
# `glslc` (shaderc) is a build-time dependency: daemon/build.rs compiles the
#   transition shaders. The binaries dlopen the Vulkan loader at runtime, which
#   NixOS does not put on the default search path, so both are wrapped with
#   LD_LIBRARY_PATH pointing at vulkan-loader.
#
# The version comes from the client crate's manifest, because the CLI prints
#   `CARGO_PKG_VERSION`; the workspace keeps wl-daemon at the same version.
{
  lib,
  rustPlatform,
  shaderc,
  pkg-config,
  makeWrapper,
  wayland,
  vulkan-loader,
  libxkbcommon,
}:

rustPlatform.buildRustPackage {
  pname = "wl";
  version = (lib.importTOML ./client/Cargo.toml).package.version;

  src = ./.;

  cargoLock.lockFile = ./Cargo.lock;

  # Silence the "recovering lost surface" warning on monitor restore (DPMS
  # off→on): the recovery itself still runs, the message is just demoted to
  # debug so it only shows with RUST_LOG=debug.
  patches = [
    ./silence-surface-recovery-log.patch
  ];

  nativeBuildInputs = [
    makeWrapper
    shaderc # for glslc (Vulkan shader compilation)
    pkg-config
  ];

  buildInputs = [
    wayland
    vulkan-loader
    libxkbcommon
  ];

  postFixup = ''
    wrapProgram "$out/bin/wl" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ vulkan-loader ]}
    wrapProgram "$out/bin/wl-daemon" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ vulkan-loader ]}
  '';

  meta = {
    description = "Vulkan-accelerated wallpaper daemon for Wayland compositors";
    homepage = "https://github.com/neg-serg/wl";
    license = lib.licenses.gpl3Only;
    mainProgram = "wl";
    platforms = lib.platforms.linux;
  };
}
