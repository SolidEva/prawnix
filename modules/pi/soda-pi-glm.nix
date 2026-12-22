{
  ...
}:
let

  piGlmProvider = {
    localhost = {
      baseUrl = "http://inference.minnixsoda.internal/v1";
      api = "openai-completions";
      apiKey = "minnixsoda";
      models = [
        {
          id = "default";
          reasoning = true;
          contextWindow = 1000000;
          maxTokens = 128000;
        }
      ];
    };
  };
in
{
  imports = [
    ./soda-pi.nix
  ];
  programs.pi-coding-agent = {
    models = {
      providers = piGlmProvider;
    };
  };
}
