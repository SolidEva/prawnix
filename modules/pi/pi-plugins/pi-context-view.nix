{ lib
, stdenv
, fetchFromGitHub
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "pi-context-view";
  version = "0.10.0";

  src = fetchFromGitHub {
    owner = "dimk90";
    repo = "pi-context-view";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ZpEzUC0RRSphPwKlZUalJyB3/VvPW3aiHXjuJNQI0CI=";
  };

  # pi transpiles ./src/index.ts at load time; config/state lives in the agent
  # dir, so only the manifest, sources, web assets and license are needed
  installPhase = ''
    runHook preInstall

    mkdir -p $out/
    cp -r package.json src web LICENSE $out/

    runHook postInstall
  '';

  meta = with lib; {
    description = "Pi extension to visualize context usage and inspect the hidden parts: base prompt, tools defs, and extension injections";
    homepage = "https://github.com/dimk90/pi-context-view";
    license = licenses.mit;
    platforms = platforms.all;
  };
})

