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
            minimal = null;
            low = "low";
            medium = null;
            high = "high";
            xhigh = "xhigh";
            max = null;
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
    settings = {
      defaultThinkingLevel = "xhigh";
    };
  };
}
