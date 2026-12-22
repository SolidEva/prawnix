{
  ...
}:
let

  piQwenProvider = {
    localhost = {
      baseUrl = "http://inference.minnixsoda.internal/v1";
      api = "openai-completions";
      apiKey = "minnixsoda";
      models = [
        {
          id = "default";
          reasoning = true;
          contextWindow = 131072;
          compat = {
            thinkingFormat = "qwen";
            supportsReasoningEffort = true;
          };
          thinkingLevelMap = {
            off = "none";
            low = "low";
            medium = "none";
            high = "high";
            xhigh = "xhigh";
          };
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
      providers = piQwenProvider;
    };
  };
}
