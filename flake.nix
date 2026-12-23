{
  description = "A Nix flake for VPinball";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    vpx-editor = {
      type = "github";
      owner = "jsm174";
      repo = "vpx-editor";
      flake = false;
    };

    vpinball = {
      type = "github";
      owner = "vpinball";
      repo = "vpinball";
      flake = false;
    };

    bgfx-cmake = {
      type = "tarball";
      url = "https://github.com/bkaradzic/bgfx.cmake/releases/download/v1.175.9682-625/bgfx.cmake.v1.175.9682-625.tar.gz";
      flake = false;
    };

    vpinfe = {
      type = "github";
      owner = "superhac";
      repo = "vpinfe";
      flake = false;
      ref = "v2.6.6";
    };

    vpxtool = {
      type = "github";
      owner = "francisdb";
      repo = "vpxtool";
      ref = "v0.26.0";
      flake = false;
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      ...
    }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];

      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;

      # Pure Nix extraction and git fetch of upstream dependency SHAs
      upstreamSources = import ./upstream-sources.nix {
        vpinball = inputs.vpinball;
        bgfx-cmake = inputs.bgfx-cmake;
      };

      # vpinfe release tag pinned by scripts/update_vpinfe.sh (from flake.lock).
      # Null when the input is not pinned to a tag.
      vpinfeRelease =
        let
          lock = builtins.fromJSON (builtins.readFile (self.sourceInfo.outPath + "/flake.lock"));
        in
          lock.nodes.vpinfe.original.ref or null;

      # Merged inputs accessible by derivations in pkgs/
      allInputs = inputs // upstreamSources // { inherit vpinfeRelease; };

      # SHA-pinned custom packages for vpinball and its dependencies, built
      # as a scope on top of a given nixpkgs set (`base`).
      #
      # Deliberately NOT applied as a global overlay: packages in pkgs/
      # reference these explicitly via their `vpinPkgs` argument, so
      # unrelated nixpkgs packages (chromium, etc.) keep their standard
      # builds and stay substitutable from the binary cache.
      #
      # The scope's callPackage resolves arguments from `base // self`, so
      # inside pkgs/ the `pkgs` argument is still plain nixpkgs while
      # `vpinPkgs` provides the custom builds (custom names shadow nixpkgs
      # only within the scope). Cross-dependencies between custom packages
      # (e.g. opusfile -> libogg/libopus) resolve through
      # the scope lazily, so attribute order here does not matter.
      vpinPkgs =
        base: buildType:
        let
          # Import Linux dependencies from the dedicated file
          linuxDepsResult = import ./linux-nixpkgs-deps.nix {
            pkgs = base;
            inputs = allInputs;
            supportedSystems = supportedSystems;
            inherit buildType;
          };

          # ADR 0001: on Darwin, dependencies come from nixpkgs when their
          # upstream pin matches, or from the nixpkgs recipe with the pinned
          # source when it differs; libraries nixpkgs lacks keep the
          # handwritten recipes below. The file's attributes shadow those
          # recipes by name; Linux keeps them.
          darwinDeps = import ./darwin-nixpkgs-deps.nix {
            pkgs = base;
            inputs = allInputs;
          };

          # Start with the Linux scope, then overlay Darwin deps if on Darwin
          linuxScope = linuxDepsResult.scope;
          finalScope = if base.stdenv.hostPlatform.isDarwin
            then linuxScope // darwinDeps
            else linuxScope;
        in
        finalScope;

      # Plain nixpkgs: the custom vpinball packages are NOT applied as an
      # overlay here, so unrelated packages (chromium, ...) keep their
      # standard, binary-cache-friendly builds.
      pkgsFor = forAllSystems (
        system:
        import nixpkgs {
          inherit system;
          # Required for pinmame: legacy MAME files in the tree carry the
          # original non-commercial MAME license, so nixpkgs classifies the
          # package as unfreeRedistributable. Everything else in this flake
          # is free software.
          config.allowUnfree = true;
        }
      );
    in
    {
      legacyPackages = forAllSystems (
        system: {
          sources = upstreamSources;
          inherit (upstreamSources) configs;
        }
      );

      packages = forAllSystems (
        system:
        let
          pkgs = pkgsFor.${system};

          # vpinball plus its custom dependency tree, all built with the
          # given build type (Release or Debug) so internal shared libraries
          # (libpinmame.so, libdof.so, ...) carry matching debug symbols.
          makeVPinball =
            buildType:
            pkgs.callPackage ./pkgs/vpinball {
              inputs = allInputs;
              inherit buildType;
              vpinPkgs = vpinPkgs pkgs buildType;
            };
        in
        {
          vpinball = makeVPinball "Release";
          vpinball-debug = makeVPinball "Debug";

          default = self.packages.${system}.vpinball;
        }
        # VP infe, VPX tool, and VPX editor are not yet supported on all platforms (macos is missing).
        # Therefore, they will be filtered out until they are declared as supported
        // pkgs.lib.filterAttrs (
          _: tool: pkgs.lib.meta.availableOn pkgs.stdenv.hostPlatform tool
        ) {
          vpinfe = pkgs.callPackage ./pkgs/vpinfe { inputs = allInputs; };
          vpxtool = pkgs.callPackage ./pkgs/vpxtool { inputs = allInputs; };
          vpx-editor = pkgs.callPackage ./pkgs/vpx-editor { inputs = allInputs; };
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = pkgsFor.${system};
        in
        {
          # Default shell provides a proper dev environment for working on vpinball
          default = pkgs.mkShell {
            inputsFrom = [ self.packages.${system}.vpinball ];
            packages = with pkgs; [
              git
              cmake
              ninja
              pkg-config
              (if stdenv.hostPlatform.isDarwin then lldb else gdb)
            ];
          };
        }
      );

      # Verify that dependencies build successfully for the current platform.
      # This catches regressions when updating dependencies or nixpkgs.
      # Builds the dependency set used by vpinball on each platform.
      checks = forAllSystems (
      system:
      let
      pkgs = pkgsFor.${system};

      # Darwin: use darwin-nixpkgs-deps
      darwinDeps = import ./darwin-nixpkgs-deps.nix {
      inherit pkgs;
      inputs = allInputs;
      };

      # The handwritten graphics stack builds from the same recipes on both
      # platforms (ADR 0001 rule 3: forks and vpinball-specific builds stay
      # handwritten), so the Darwin deps build covers it too. darwinDeps wins
      # if it ever grows an override for one of these names.
      darwinGraphics = {
      inherit (linuxDepsResult.scope) freeimage bgfx bgfx-shaderc;
      };

      darwinPinballStack = {
      inherit (linuxDepsResult.scope)
      pinmame pinmame-data libwinevbs libaltsound libzedmd libframeutil
      libdmdutil libserum libpupdmd libvni libftdi libdof cargs sockpp;
      };

      # Linux: use linux-nixpkgs-deps
      linuxDepsResult = import ./linux-nixpkgs-deps.nix {
      inherit pkgs;
      inputs = allInputs;
      supportedSystems = supportedSystems;
      buildType = "Release";
      };
      linuxDeps = linuxDepsResult.filterDerivations linuxDepsResult.scope;

      # Select dependency set based on platform
      deps = if pkgs.stdenv.hostPlatform.isDarwin then darwinPinballStack // darwinGraphics // darwinDeps else linuxDeps;

        in
        {
        # Build all dependencies together to verify they compile
        deps-build = pkgs.symlinkJoin {
          name = "deps-build-check";
          paths = builtins.attrValues deps;
        };
        }
      );
      };
    }
