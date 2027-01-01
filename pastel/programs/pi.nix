{
  inputs,
  ...
}:
let
  # OpenKodo: OpenAI-compatible subscription API. The key is the sops secret
  # env/openkodo_api_key (hosts/shared/configuration.nix, hosts/wsl/configuration.nix).
  # /v1/models lists each model's accepted reasoning_effort values. pi offers
  # off..high by default and xhigh/max only when explicitly mapped, so missing
  # efforts are hidden with null and remapped ones are spelled out here.
  deepseekLevels = {
    off = "none";
    minimal = "low";
    low = "low";
    medium = "high";
    high = "high";
    max = "max";
  };
  mediumOnlyLevels = {
    off = null;
    minimal = null;
  };
  mediumMaxLevels = mediumOnlyLevels // {
    max = "max";
  };
  gptLevels = mediumOnlyLevels // {
    xhigh = "xhigh";
    max = "max";
  };
  museLevels = {
    off = null;
    minimal = "minimal";
    low = "low";
    medium = "medium";
    high = "high";
    xhigh = "xhigh";
    max = "max";
  };
  subqLevels = {
    off = null;
    minimal = "low";
    low = "low";
    medium = "high";
    high = "high";
    max = "max";
  };
  mkModel =
    {
      id,
      contextWindow,
      maxTokens,
      input ? [ "text" ],
      thinkingLevelMap ? null,
    }:
    {
      inherit id;
      reasoning = true;
      inherit contextWindow maxTokens input;
    }
    // (if thinkingLevelMap == null then { } else { inherit thinkingLevelMap; });
  mkModels = common: ids: map (id: mkModel (common // { inherit id; })) ids;
  openkodoModels =
    mkModels
      {
        contextWindow = 1000000;
        maxTokens = 393216;
        input = [
          "text"
          "image"
        ];
        thinkingLevelMap = deepseekLevels;
      }
      [
        "deepseek-v4.1-flash-1017"
        "deepseek-v4.1-flash-1214"
        "deepseek-v4.1-flash-1214-fast"
        "deepseek-v4.1-flash-economy"
        "deepseek-v4.1-flash-economy-1214"
      ]
    ++
      mkModels
        {
          contextWindow = 1052672;
          maxTokens = 128000;
          input = [
            "text"
            "image"
          ];
          thinkingLevelMap = gptLevels;
        }
        [
          "gpt-6.2-sol"
          "gpt-6.2-astra"
          "gpt-6.3-astra"
        ]
    ++
      mkModels
        {
          contextWindow = 1050000;
          maxTokens = 128000;
          input = [
            "text"
            "image"
          ];
          thinkingLevelMap = gptLevels;
        }
        [
          "gpt-6.1-terra"
          "gpt-6-luna"
        ]
    ++
      mkModels
        {
          contextWindow = 4194304;
          maxTokens = 4194304;
          input = [
            "text"
            "image"
          ];
          thinkingLevelMap = subqLevels;
        }
        [
          "subq-savant-1.4"
          "subquadratic/subq-savant-1.5"
        ]
    ++
      mkModels
        {
          contextWindow = 1048576;
          maxTokens = 262144;
          input = [
            "text"
            "image"
          ];
          thinkingLevelMap = mediumOnlyLevels;
        }
        [
          "mistral/mistral-5-nano"
          "mistral/mistral-5-flash"
        ]
    ++
      mkModels
        {
          contextWindow = 1048576;
          maxTokens = 131072;
          thinkingLevelMap = mediumOnlyLevels;
        }
        [
          "beam-1.0-contributor"
          "amazon/ergo-1.0"
        ]
    ++ [
      (mkModel {
        id = "deepseek-v4-pro-0813";
        contextWindow = 1000000;
        maxTokens = 131072;
        thinkingLevelMap = deepseekLevels;
      })
      (mkModel {
        id = "claude-haiku-5-5";
        contextWindow = 1000000;
        maxTokens = 64000;
        input = [
          "text"
          "image"
        ];
        thinkingLevelMap = mediumOnlyLevels;
      })
      (mkModel {
        id = "glm-5.3";
        contextWindow = 1000000;
        maxTokens = 131072;
        input = [
          "text"
          "image"
        ];
        thinkingLevelMap = mediumOnlyLevels;
      })
      (mkModel {
        id = "glm-5.3-flash";
        contextWindow = 1000000;
        maxTokens = 131072;
        input = [
          "text"
          "image"
        ];
        thinkingLevelMap = mediumOnlyLevels;
      })
      (mkModel {
        id = "kimi-k3.2-flash";
        contextWindow = 1000000;
        maxTokens = 131072;
        input = [
          "text"
          "image"
        ];
        thinkingLevelMap = mediumOnlyLevels;
      })
      (mkModel {
        id = "MiniMax-M4";
        contextWindow = 1000000;
        maxTokens = 131072;
        input = [
          "text"
          "image"
        ];
        thinkingLevelMap = mediumMaxLevels;
      })
      (mkModel {
        id = "hy4";
        contextWindow = 1000000;
        maxTokens = 65536;
        thinkingLevelMap = mediumOnlyLevels;
      })
      (mkModel {
        id = "hy4-flash";
        contextWindow = 1000000;
        maxTokens = 131072;
        input = [
          "text"
          "image"
        ];
        thinkingLevelMap = mediumOnlyLevels;
      })
      (mkModel {
        id = "tencent/hy4.1-flash";
        contextWindow = 1000000;
        maxTokens = 64000;
        input = [
          "text"
          "image"
        ];
        thinkingLevelMap = mediumOnlyLevels;
      })
      (mkModel {
        id = "muse-ember-1.1";
        contextWindow = 1048576;
        maxTokens = 524288;
        input = [
          "text"
          "image"
        ];
        thinkingLevelMap = museLevels;
      })
      (mkModel {
        id = "meta-llama/muse-glimmer-1.5";
        contextWindow = 1048576;
        maxTokens = 524288;
        input = [
          "text"
          "image"
        ];
        thinkingLevelMap = museLevels;
      })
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
  # Built into pi, so the key alone enables its bundled Gemini models. pi only:
  # omp shares the providers above, not this one.
  piProviders = providers // {
    google.apiKey = "!cat /run/secrets/env/gemini_api_key";
  };
  mkModelsFile = providers: {
    text = builtins.toJSON { inherit providers; };
    force = true;
  };
in
{
  imports = [ inputs.pi.homeModules.default ];

  programs.pi.coding-agent.enable = true;

  # Not the module's `models` option: it copies the file only when missing, so
  # later changes never land. force replaces that old copy. JSON is valid YAML.
  home.file.".pi/agent/models.json" = mkModelsFile piProviders;
  home.file.".omp/agent/models.yml" = mkModelsFile providers;
}
