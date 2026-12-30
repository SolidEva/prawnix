# Shows how long pi worked on a request in the footer status, kept after it ends.
{ lib
, stdenvNoCC
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "pi-elapsed";
  version = "1.0.0";

  dontUnpack = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out

    # Quoted heredoc: the extension has no shell expansions of its own.
    cat > $out/index.ts <<'EOF'
    export default function (pi: any) {
      let timer: any;

      // One request spans auto-retries and compaction, so time to agent_settled, not agent_end.
      pi.on("before_agent_start", async (_event: unknown, ctx: any) => {
        clearInterval(timer);
        const start = Date.now();
        const tick = () =>
          ctx.ui.setStatus("elapsed", ctx.ui.theme.fg("dim", Math.round((Date.now() - start) / 1000) + "s"));
        tick();
        timer = setInterval(tick, 1000);
      });

      // Stop ticking but keep the last duration on screen.
      pi.on("agent_settled", async () => clearInterval(timer));
      pi.on("session_shutdown", async () => clearInterval(timer));
    }
    EOF

    cat > $out/package.json <<EOF
    {
      "name": "pi-elapsed",
      "version": "${finalAttrs.version}",
      "description": "Show elapsed time of the current request in the footer status line, kept after it ends",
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
    description = "Pi extension showing elapsed time of the current request in the footer status line";
    homepage = "https://github.com/SolidEva/prawnix";
    license = licenses.mit;
    platforms = platforms.all;
  };
})