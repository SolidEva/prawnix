# Prints the machine's hostname in pi's footer status line.
{ lib
, stdenvNoCC
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "pi-hostname";
  version = "1.0.0";

  dontUnpack = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out

    # Quoted heredoc: the extension has no shell expansions of its own.
    cat > $out/index.ts <<'EOF'
    import { hostname } from "node:os";

    export default function (pi: any) {
      pi.on("session_start", async (_event: unknown, ctx: any) => {
        ctx.ui.setStatus("hostname", ctx.ui.theme.fg("dim", hostname()));
      });
    }
    EOF

    cat > $out/package.json <<EOF
    {
      "name": "pi-hostname",
      "version": "${finalAttrs.version}",
      "description": "Show the machine's hostname in pi's footer status line",
      "license": "MIT",
      "pi": {
        "extensions": ["./index.ts"]
      }
    }
    EOF

    runHook postInstall
  '';

  # pi skips a plugin whose manifest entry does not resolve, without a word, so
  # fail the build if the entry and the file it names ever drift apart.
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    grep -q '"./index.ts"' $out/package.json
    test -f $out/index.ts

    runHook postInstallCheck
  '';

  meta = with lib; {
    description = "Pi extension to print the machine's hostname in the footer status line";
    homepage = "https://github.com/SolidEva/prawnix";
    license = licenses.mit;
    platforms = platforms.all;
  };
})
