{
  symlinkJoin,
  lib,
  vllm,
  makeWrapper,
  cudaPackages,
}:

symlinkJoin {
  pname = "vllm-wsl";
  inherit (vllm) version;

  paths = [
    vllm.out
  ];

  nativeBuildInputs = [
    makeWrapper
  ];
  buildInputs = [ cudaPackages.cudatoolkit ];

  preferLocalBuild = true;
  passthru.unwrapped = vllm;

  postBuild = ''
    rm -rf $out/bin
    mkdir $out/bin
    ln -s ${vllm}/bin/* $out/bin
    rm $out/bin/vllm

    makeWrapper ${vllm}/bin/vllm $out/bin/vllm \
      --prefix CUDA_PATH : ${cudaPackages.cudatoolkit} \
      --prefix LD_LIBRARY_PATH : /usr/lib/wsl/lib:${cudaPackages.cudatoolkit}/lib:$LD_LIBRARY_PATH \

  '';

  meta = vllm.meta // {
    priority = (vllm.meta.priority or lib.meta.defaultPriority) - 1;
  };
}

