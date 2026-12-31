{
  description = "Haqor packages and development environment";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };
  outputs = {
    self,
    nixpkgs,
    flake-utils,
    ...
  } @ inputs:
    flake-utils.lib.eachDefaultSystem (system: let
      pkgs = import nixpkgs {
        inherit system;
        config = {
          android_sdk.accept_license = true;
          allowUnfree = true;
        };
      };
      ndkVersion = let
        kt = builtins.readFile "${pkgs.flutter.unwrapped or pkgs.flutter}/packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt";
        lines = pkgs.lib.splitString "\n" kt;
        ndkLine = pkgs.lib.findFirst (l: builtins.match ".*val ndkVersion.*" l != null) null lines;
      in
        builtins.head (builtins.match "[^\"]*\"([0-9.]+)\".*" ndkLine);
      androidComposition = pkgs.androidenv.composeAndroidPackages {
        buildToolsVersions = ["35.0.0"];
        platformVersions = ["34" "35" "36"];
        cmakeVersions = ["3.22.1"];
        abiVersions = ["x86_64" "armeabi-v7a" "arm64-v8a"];
        ndkVersions = [ndkVersion];
        includeNDK = true;
        useGoogleAPIs = false;
        extraLicenses = [
          "android-googletv-license"
          "android-sdk-arm-dbt-license"
          "android-sdk-license"
          "android-sdk-preview-license"
          "google-gdk-license"
          "intel-android-extra-license"
          "intel-android-sysimage-license"
          "mips-android-sysimage-license"
        ];
      };
      androidSdk = androidComposition.androidsdk;

      # Rust via rustup (flutter rinf uses rustup rust-overlay doesn't work)
      # Might be able to modify the plugin to not require rustup?
      overrides = builtins.fromTOML (builtins.readFile (self + "/rust-toolchain.toml"));
      updateLocalCoreLock = pkgs.writeShellApplication {
        name = "update-local-core-lock";
        runtimeInputs = [pkgs.cargo];
        text = builtins.readFile ./scripts/update-local-core-lock.sh;
      };
    in {
      packages = pkgs.lib.optionalAttrs (system == "x86_64-linux") rec {
        haqor = pkgs.callPackage ./pkgs/haqor {};
        default = haqor;
      };
      apps = pkgs.lib.optionalAttrs (system == "x86_64-linux") rec {
        haqor = {
          type = "app";
          program = "${self.packages.${system}.haqor}/bin/haqor";
        };
        default = haqor;
        update-local-core-lock = {
          type = "app";
          program = "${updateLocalCoreLock}/bin/update-local-core-lock";
        };
      };
      devShells = {
        default = pkgs.mkShell rec {
          nativeBuildInputs = [pkgs.pkg-config];
          buildInputs = with pkgs; [
            sqlitebrowser
            libwebp # cwebp for tool/build_relief.dart
            jq # scripts/sync-flutter-preferences-to-android.sh
            git-lfs # haqor-core's push hooks, when it is pushed from this shell

            # Flutter deps
            flutter
            jdk
            gtk3
            androidSdk
            google-chrome

            # rinf
            rustup # required by dart rinf plugin which uses it to interrogate the rust toolchain
            clang
            llvmPackages.bintools

            # Linux target build deps
            pango
            libsysprof-capture
            gtk3
            pcre2.dev
            util-linux.dev
            libselinux
            libsepol
            libthai
            libdatrie
            libxdmcp
            libxtst
            lerc.dev
            libxkbcommon
            libepoxy
            libGL
            libGLU
            vulkan-loader # the walkthroughs' GPU renderer (wgpu), for Vulkan and its ray queries

            # audioplayers (Linux): GStreamer, with the good plugins for MP3
            gst_all_1.gstreamer
            gst_all_1.gst-plugins-base
            gst_all_1.gst-plugins-good

            # If the dependencies need system libs, you usually need pkg-config + the lib
            openssl
            sqlite
          ];

          # Flutter and Android SDK
          ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
          ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";
          ANDROID_NDK_ROOT = "${androidSdk}/libexec/android-sdk/ndk/${ndkVersion}";
          CHROME_EXECUTABLE = "google-chrome-stable";
          DART_ROOT = "${pkgs.flutter}/bin/cache/dart-sdk";
          FLUTTER_ROOT = pkgs.flutter;
          JAVA_HOME = pkgs.jdk.home;

          # Rust config
          RUSTC_VERSION = overrides.toolchain.channel;
          # sqlite-wasm-rs needs an unwrapped compiler when targeting the
          # browser; the Nix clang wrapper injects host-only flags.
          WASM_CC = "${pkgs.llvmPackages.clang-unwrapped}/bin/clang";
          # Rustup's bundled host lld wrapper can point at a collected Nix
          # store path. Link host build scripts and macros with this shell.
          WASM_HOST_LINKER = pkgs.lib.optionalString (system == "x86_64-linux")
            (toString (pkgs.writeShellScript "wasm-host-linker" ''
              exec cc "$@" -fuse-ld=bfd
            ''));

          # https://github.com/rust-lang/rust-bindgen#environment-variables
          LIBCLANG_PATH = pkgs.lib.makeLibraryPath [pkgs.llvmPackages_latest.libclang.lib];

          shellHook = ''
            export PATH=$PATH:''${CARGO_HOME:-~/.cargo}/bin
            export PATH=$PATH:''${RUSTUP_HOME:-~/.rustup}/toolchains/$RUSTC_VERSION-x86_64-unknown-linux-gnu/bin/
            export LD_LIBRARY_PATH="/run/opengl-driver/lib:$LD_LIBRARY_PATH"
            export __EGL_VENDOR_LIBRARY_DIRS="/run/opengl-driver/share/glvnd/egl_vendor.d"
            export GDK_BACKEND=x11
            # GTK aborts the app when its file chooser opens without its settings
            # schemas. The packaged app gets them from wrapGAppsHook3.
            export XDG_DATA_DIRS="${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}:${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}:$XDG_DATA_DIRS"

            # Write the SDK path so Gradle finds it without trying to install.
            # NDK is configured directly from ANDROID_NDK_ROOT in android/app/build.gradle.kts.
            {
              echo "sdk.dir=${androidSdk}/libexec/android-sdk"
            } > "$PWD/android/local.properties"

            # The rustup-installed toolchain has the same failure mode: Nix's
            # rustup patchelfs it against the glibc current at install time, so
            # a GC leaves cargo unrunnable (and the rinf reinstall below with
            # it). Reinstall from rust-toolchain.toml (channel + components).
            if ! cargo --version &>/dev/null; then
              echo "Reinstalling Rust toolchain $RUSTC_VERSION..."
              rustup toolchain uninstall "$RUSTC_VERSION"
              rustup toolchain install
            fi

            # rinf_cli is not in nixpkgs — install via cargo if missing.
            # The CLI version should match the rinf pub package (currently ^8.6.0).
            # Test that it RUNS, not just that it is on PATH: a cargo-installed
            # binary keeps a hardcoded ELF interpreter, so a Nix GC of the glibc
            # it was linked against leaves an unrunnable file that `command -v`
            # still finds. Reinstalling relinks it against the current store.
            if ! rinf --help &>/dev/null; then
              echo "Installing rinf_cli..."
              cargo install rinf_cli --force
            fi

            # Regenerate Dart signal bindings from Rust structs (lib/src/bindings/ is gitignored).
            # Stale bindings fail the build far from the cause, so surface it here.
            if ! bash tool/generate-bindings.sh; then
              echo "warning: 'bash tool/generate-bindings.sh' failed — lib/src/bindings/ may be stale" >&2
            fi
          '';

          # Add precompiled library to rustc search path
          RUSTFLAGS = builtins.map (a: ''-L ${a}/lib'') [
            # add libraries here (e.g. pkgs.libvmi)
          ];

          LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath (buildInputs ++ nativeBuildInputs);

          # Add glibc, clang, glib, and other headers to bindgen search path
          BINDGEN_EXTRA_CLANG_ARGS =
            # Includes normal include path
            (builtins.map (a: ''-I"${a}/include"'') [
              # add dev libraries here (e.g. pkgs.libvmi.dev)
              pkgs.glibc.dev
            ])
            # Includes with special directory paths
            ++ [
              ''-I"${pkgs.llvmPackages_latest.libclang.lib}/lib/clang/${pkgs.llvmPackages_latest.libclang.version}/include"''
              ''-I"${pkgs.glib.dev}/include/glib-2.0"''
              ''-I${pkgs.glib.out}/lib/glib-2.0/include/''
            ];
        };
      };
      formatter = nixpkgs.legacyPackages.${system}.alejandra;
    });
}
