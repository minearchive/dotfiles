{
  inputs,
  ...
}:
let
  # OpenKodo: OpenAI-compatible subscription API. The key is the sops secret
  # env/openkodo_api_key (hosts/shared/configuration.nix).
  openkodoModels =
    map
      (id: {
        inherit id;
        reasoning = true;
        contextWindow = 1000000;
        maxTokens = 65536;
      })
      [
        "deepseek-v4.1-flash-1017"
        "deepseek-v4.1-flash-1214"
        "deepseek-v4.1-flash-economy"
        "deepseek-v4-pro-0813"
        "glm-5.3"
        "glm-5.3-flash"
        "MiniMax-M4"
        "claude-haiku-5-5"
        "hy4"
        "hy4-flash"
      ]
    ++ [
      {
        id = "glm-5.3-flashx";
        reasoning = true;
        contextWindow = 131072;
        maxTokens = 65536;
      }
    ];
  providers = {
    # Read the sops secret directly: an env var would only reach shells started
    # after a fresh login (set-environment runs once per session).
    openkodo = {
      name = "OpenKodo";
      baseUrl = "https://api.openkodo.dev/v1";
      api = "openai-completions";
      apiKey = "!cat /run/secrets/env/openkodo_api_key";
      models = openkodoModels;
    };
  };
  modelsFile = {
    text = builtins.toJSON { inherit providers; };
    force = true;
  };
in
{
  imports = [ inputs.pi.homeModules.default ];

  programs.pi.coding-agent.enable = true;

  # Not the module's `models` option: it copies the file only when missing, so
  # later changes never land. force replaces that old copy. JSON is valid YAML.
  home.file.".pi/agent/models.json" = modelsFile;
  home.file.".omp/agent/models.yml" = modelsFile;
}
