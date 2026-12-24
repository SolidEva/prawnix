{ lib
, stdenvNoCC
, fetchFromGitHub
, nodejs
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "ponytail";
  version = "5.4.0";

  src = fetchFromGitHub {
    owner = "DietrichGebert";
    repo = "ponytail";
    tag = "v${finalAttrs.version}";
    hash = "sha256-kNRJM+H0I8UQxFu32lFKUZIgwU7jwZzi5vlVH7XzuAg=";
  };

  # pi-extension/index.js is not self-contained: it requires ../hooks/ponytail-config.js
  # and ../hooks/ponytail-instructions.js, and those read ../skills/ponytail/SKILL.md by
  # relative path. So the package keeps the upstream directory layout and only drops the
  # other hosts (opencode, cursor, claude, ...), which pi never reads.
  installPhase = ''
    runHook preInstall

    mkdir -p $out/pi-extension $out/hooks $out/skills

    cp pi-extension/index.js pi-extension/package.json $out/pi-extension/
    cp hooks/ponytail-config.js hooks/ponytail-instructions.js $out/hooks/
    cp -r skills/. $out/skills/
    cp LICENSE $out/

    # Upstream's root package.json is written for npm/opencode: its main and exports point
    # at .opencode/, which this package does not ship. Pi only needs the `pi` manifest.
    cat > $out/package.json <<EOF
    {
      "name": "ponytail",
      "version": "${finalAttrs.version}",
      "description": "Lazy senior dev mode for AI agents. The best code is the code you never wrote.",
      "license": "MIT",
      "pi": {
        "extensions": ["./pi-extension/index.js"],
        "skills": ["./skills"]
      }
    }
    EOF

    runHook postInstall
  '';

  # Upstream's own test suite runs against the installed layout below, so a package
  # that pi cannot load fails the build instead of failing quietly at startup.
  # node is only needed for that suite.
  nativeBuildInputs = [ nodejs ];
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    cp -r $out package
    cp -r $src/pi-extension/test package/pi-extension/test
    chmod -R u+w package
    cd package/pi-extension
    node --test ./test/*.test.js

    runHook postInstallCheck
  '';

  meta = with lib; {
    description = "Lazy senior dev mode pi extension: per-turn ruleset plus /ponytail level switching";
    homepage = "https://github.com/DietrichGebert/ponytail";
    license = licenses.mit;
    platforms = platforms.all;
  };
})
