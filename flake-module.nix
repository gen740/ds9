{ ... }:
{
  perSystem =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      source = {
        version = "8.7";
        owner = "SAOImageDS9";
        repo = "SAOImageDS9";
        rev = "5323d10ea67015a3af2c94418675d77c9f0be74e";
        hash = "sha256-N63uuftrfluUR1zq1mjos5qwD25a92LlNgsKXg1IQJI=";
      };

      src = pkgs.fetchFromGitHub {
        inherit (source)
          owner
          repo
          rev
          hash
          ;
      };

      ds9-macos = pkgs.stdenv.mkDerivation {
        pname = "ds9";
        inherit src;
        inherit (source) version;

        nativeBuildInputs = with pkgs; [
          darwin.system_cmds
          which
          autoconf
          perl
        ];

        buildInputs = with pkgs; [
          libxslt
          libxml2
          tcl
          tk
          zlib
          bash
          apple-sdk_26
        ];

        hardeningDisable = [ "all" ];

        preConfigure = ''
          find . -type f -exec sed -i 's/^\s*register\s\+//g' {} +
          mv tkmacosx/tkmacosx.M tkmacosx/tkmacosx.C
          find . -type f -exec sed -i 's/tkmacosx\.M/tkmacosx\.C/g' {} +
        '';

        configureScript = "./macos/configure";

        preBuild = ''
          find . -type f -exec sed -i 's/ln -fsh/ln -fs/g' {} +
        '';

        installPhase = ''
          runHook preInstall

          mkdir -p $out/bin
          cp -r bin/SAOImageDS9.app $out/

          printf '%s\n' \
            '#!${pkgs.bash}/bin/bash' \
            'exec '"$out"'/SAOImageDS9.app/Contents/MacOS/ds9 "$@"' \
            > $out/bin/ds9
          chmod +x $out/bin/ds9

          runHook postInstall
        '';

        NIX_CFLAGS_COMPILE = toString [
          "-Wno-error=unguarded-availability-new"
          "-Wno-unguarded-availability-new"
        ];

        meta = {
          license = lib.licenses.gpl3;
          mainProgram = "ds9";
          platforms = lib.platforms.darwin;
        };
      };

      ds9-x11 = pkgs.stdenv.mkDerivation {
        pname = "ds9-x11";
        inherit src;
        inherit (source) version;

        nativeBuildInputs =
          with pkgs;
          [
            llvmPackages_20.libcxxClang
            zip
            which
            autoconf
            perl
            coreutils
          ]
          ++ lib.optionals stdenv.isDarwin [
            darwin.system_cmds
          ];

        buildInputs = with pkgs; [
          openssl.dev
          libxslt
          libxml2
          libX11
          libXft
          tcl
          tk.dev
          zlib
        ];

        configureScript = "unix/configure";

        installPhase = ''
          runHook preInstall

          mkdir -p $out
          cp -rf ./bin $out/bin

          runHook postInstall
        '';

        NIX_CFLAGS_COMPILE = toString [
          "-std=gnu17"
        ];

        meta = {
          license = lib.licenses.gpl3;
          mainProgram = "ds9";
          platforms = lib.platforms.linux;
        };
      };

      ds9 = if pkgs.stdenv.isDarwin then ds9-macos else ds9-x11;
    in
    {
      packages = {
        default = config.packages.ds9;
        inherit ds9;
      }
      // lib.optionalAttrs pkgs.stdenv.isDarwin {
        inherit ds9-macos;
      }
      // lib.optionalAttrs pkgs.stdenv.isLinux {
        inherit ds9-x11;
      };
    };
}
