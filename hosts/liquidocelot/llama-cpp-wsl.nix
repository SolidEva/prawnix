{
  symlinkJoin,
  lib,
  llama-cpp-cuda,
  makeWrapper,
}:

symlinkJoin {
  pname = "llama-cpp-cuda-wsl";
  inherit (llama-cpp-cuda) version;

  paths = [
    llama-cpp-cuda.out
  ];

  nativeBuildInputs = [
    makeWrapper
  ];
  # buildInputs = [ cudaPackages.cudatoolkit ];

  preferLocalBuild = true;
  passthru.unwrapped = llama-cpp-cuda;

  postBuild = ''
    rm -rf $out/bin
    mkdir $out/bin
    ln -s ${llama-cpp-cuda}/bin/* $out/bin
    rm $out/bin/llama-cli
    rm $out/bin/llama-server

    makeWrapper ${llama-cpp-cuda}/bin/llama-server $out/bin/llama-server \
      --prefix LD_LIBRARY_PATH : /usr/lib/wsl/lib::$LD_LIBRARY_PATH \

    makeWrapper ${llama-cpp-cuda}/bin/llama-cli $out/bin/llama-cli \
      --prefix LD_LIBRARY_PATH : /usr/lib/wsl/lib::$LD_LIBRARY_PATH \

  '';

  meta = llama-cpp-cuda.meta // {
    priority = (llama-cpp-cuda.meta.priority or lib.meta.defaultPriority) - 1;
  };
}

