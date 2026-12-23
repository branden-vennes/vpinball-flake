# Dependencies for Linux builds. These are the handwritten pkgs/ recipes
# that vpinball uses on Linux. Unlike Darwin (which sources from nixpkgs
# where possible), Linux builds everything from SHA-pinned sources.
#
# This file exports the full scope including scope internals like
# upstreamPlatform and vpinPkgs itself. Use filterDerivations if you
# only want the actual derivations (e.g., for checks).
{ pkgs, inputs, supportedSystems, buildType ? "Release" }:
let
  # Create the upstreamPlatform that all packages need
  upstreamPlatform = pkgs.callPackage ./platform.nix { inherit supportedSystems; };

  # Create a proper lazy scope for packages that depend on each other
  # This allows packages to access other packages in the scope without circular dependencies
  vpinPkgsScope = pkgs.lib.makeScope pkgs.newScope (self: {
    inherit upstreamPlatform;
    vpinPkgs = self;

    # Core libraries
    zlib = pkgs.callPackage ./pkgs/zlib { inputs = inputs; inherit buildType; inherit upstreamPlatform; };
    libogg = pkgs.callPackage ./pkgs/libogg { inputs = inputs; inherit buildType; inherit upstreamPlatform; };
    libopus = pkgs.callPackage ./pkgs/libopus { inputs = inputs; inherit buildType; inherit upstreamPlatform; };
    opusfile = pkgs.callPackage ./pkgs/opusfile { inputs = inputs; inherit buildType; inherit upstreamPlatform; vpinPkgs = self; };
    libmysofa = pkgs.callPackage ./pkgs/libmysofa { inputs = inputs; inherit buildType; inherit upstreamPlatform; vpinPkgs = self; };
    libspatialaudio = pkgs.callPackage ./pkgs/libspatialaudio { inputs = inputs; inherit buildType; inherit upstreamPlatform; vpinPkgs = self; };

    # Graphics/rendering
    bgfx = pkgs.callPackage ./pkgs/bgfx {
      bgfx-cmake = inputs.bgfx-cmake;
      bgfx-patch = inputs.bgfx-patch;
      inherit buildType;
      inherit upstreamPlatform;
    };
    bgfx-shaderc = pkgs.callPackage ./pkgs/bgfx-shaderc {
      bgfx-cmake = inputs.bgfx-cmake;
      bgfx-patch = inputs.bgfx-patch;
      inherit upstreamPlatform;
    };
    freeimage = pkgs.callPackage ./pkgs/freeimage { inputs = inputs; inherit buildType; inherit upstreamPlatform; };

    # Input/IO
    hidapi = pkgs.hidapi;
    libusb = pkgs.libusb1;
    libusbDof = (pkgs.libusb1.override { withDocs = false; }).overrideAttrs (_: prev: {
      version = "1.0.29";
      src = inputs.libusbDof;
    });
    libserialport = pkgs.libserialport.overrideAttrs (_: prev: {
      src = inputs.libserialport;
      nativeBuildInputs = prev.nativeBuildInputs ++ [ pkgs.autoreconfHook ];
    });
    libserialportDof = pkgs.libserialport.overrideAttrs (_: prev: {
      src = inputs.libserialportDof;
      nativeBuildInputs = prev.nativeBuildInputs ++ [ pkgs.autoreconfHook ];
    });
    libftdi = pkgs.callPackage ./pkgs/libftdi { inputs = inputs; inherit buildType; inherit upstreamPlatform; vpinPkgs = self; };

    # SDL
    sdl3 = pkgs.callPackage ./pkgs/sdl3 { inputs = inputs; inherit buildType; inherit upstreamPlatform; };
    sdl3-ttf = pkgs.callPackage ./pkgs/sdl3-ttf { inputs = inputs; inherit buildType; inherit upstreamPlatform; vpinPkgs = self; };
    sdl3-image = pkgs.callPackage ./pkgs/sdl3-image { inputs = inputs; inherit buildType; inherit upstreamPlatform; vpinPkgs = self; };

    # OpenXR
    openxr = pkgs.callPackage ./pkgs/openxr { inputs = inputs; inherit buildType; inherit upstreamPlatform; };

    # PinMAME
    pinmame = pkgs.callPackage ./pkgs/pinmame { inputs = inputs; inherit buildType; inherit upstreamPlatform; };
    pinmame-data = pkgs.callPackage ./pkgs/pinmame-data { inputs = inputs; inherit upstreamPlatform; };

    # Utilities
    cargs = pkgs.callPackage ./pkgs/cargs { inputs = inputs; inherit buildType; inherit upstreamPlatform; };
    sockpp = pkgs.callPackage ./pkgs/sockpp { inputs = inputs; inherit buildType; inherit upstreamPlatform; };
    libframeutil = pkgs.callPackage ./pkgs/libframeutil { inputs = inputs; inherit upstreamPlatform; };
    libaltsound = pkgs.callPackage ./pkgs/libaltsound { inputs = inputs; inherit buildType; inherit upstreamPlatform; };
    libwinevbs = pkgs.callPackage ./pkgs/libwinevbs { inputs = inputs; inherit buildType; inherit upstreamPlatform; };
    libpupdmd = pkgs.callPackage ./pkgs/libpupdmd { inputs = inputs; inherit buildType; inherit upstreamPlatform; };

    # DMD/display libs that need vpinPkgs
    libdmdutil = pkgs.callPackage ./pkgs/libdmdutil { inputs = inputs; inherit buildType; inherit upstreamPlatform; vpinPkgs = self; };
    libdof = pkgs.callPackage ./pkgs/libdof { inputs = inputs; inherit buildType; inherit upstreamPlatform; vpinPkgs = self; };
    libserum = pkgs.callPackage ./pkgs/libserum { inputs = inputs; inherit buildType; inherit upstreamPlatform; vpinPkgs = self; };
    libvni = pkgs.callPackage ./pkgs/libvni { inputs = inputs; inherit buildType; inherit upstreamPlatform; vpinPkgs = self; };
    libzedmd = pkgs.callPackage ./pkgs/libzedmd { inputs = inputs; inherit buildType; inherit upstreamPlatform; vpinPkgs = self; };
  });
in
{
  # Export the full scope
  scope = vpinPkgsScope;

  # Helper to get only derivations (useful for checks)
  filterDerivations = pkgs.lib.filterAttrs (n: v:
    builtins.isAttrs v && v ? type && v.type == "derivation"
  );
}
