{ lib
, stdenv
, fetchFromGitHub
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "pi-notify";
  version = "1.5.0";

  src = fetchFromGitHub {
    owner = "ferologics";
    repo = "pi-notify";
    tag = "v${finalAttrs.version}";
    hash = "sha256-T+SnYvPcfHEDThPgsX6E/vAxg3ZU0h8vCg9VlITRnHw=";
  };

  installPhase = ''
    runHook preInstall

    mkdir -p $out/
    cp package.json index.ts LICENSE $out/

    runHook postInstall
  '';

  meta = with lib; {
    description = "Desktop notifications for the Pi coding agent via OSC 777/99/9 and Windows toast";
    homepage = "https://github.com/ferologics/pi-notify";
    license = licenses.mit;
    platforms = platforms.all;
  };
})
