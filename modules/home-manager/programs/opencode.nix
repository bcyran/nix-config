{
  config,
  lib,
  my,
  pkgs,
  ...
}: let
  cfg = config.my.programs.opencode;

  agentLib = my.inputs.agent-skills.lib.agent-skills;
  skillSources = agentLib.sourcesFromLock {
    manifestsDir = "${my}/agent-skills/sources";
    lockFile = "${my}/agent-skills/sources.lock.json";
  };

  providers =
    lib.mapAttrs (_: provider:
      {
        inherit (provider) name;
        package = "@opencode/ai/providers/openai-compatible";
        settings = {
          baseURL = provider.baseUrl;
        };
        compatibility.maxTokensField = "max_tokens";
        models =
          lib.mapAttrs (_: model: {
            inherit (model) name;
            limit = {
              context = model.contextSize;
              output = lib.max 4096 (model.contextSize / 5);
            };
            capabilities = {
              tools = true;
              input = ["text"];
              output = ["text"];
            };
          })
          provider.models;
      }
      // lib.optionalAttrs (provider.apiKeyEnvVar != null) {
        env = [provider.apiKeyEnvVar];
      })
    cfg.customProviders;

  ocScript =
    pkgs.writeShellScriptBin "oc"
    (lib.optionalString (cfg.server.url != null && cfg.server.passwordFile != null) ''
        if [ -f "${cfg.server.passwordFile}" ]; then
          set -a
          . "${cfg.server.passwordFile}"
          set +a
        fi
      ''
      + ''
        exec ${lib.getExe config.programs.opencode.package} ${lib.optionalString (cfg.server.url != null) ''--server "${cfg.server.url}"''} "$@"
      '');
in {
  options.my.programs.opencode = {
    enable = lib.mkEnableOption "opencode";

    customProviders = lib.mkOption {
      default = {};
      description = "Custom OpenAI-compatible providers";
      type = lib.types.attrsOf (lib.types.submodule ({name, ...}: {
        options = {
          name = lib.mkOption {
            type = lib.types.str;
            default = name;
            example = "llama-swap";
            description = "Display name in opencode. Defaults to the provider ID.";
          };
          baseUrl = lib.mkOption {
            type = lib.types.str;
            example = "https://llama.example.com/v1";
            description = "OpenAI-compatible base URL of the provider.";
          };
          apiKeyEnvVar = lib.mkOption {
            type = with lib.types; nullOr str;
            default = null;
            example = "LLAMA_SWAP_API_KEY";
            description = "Name of the environment variable containing the API key.";
          };
          models = lib.mkOption {
            default = {};
            description = "Models served by the provider, keyed by the model ID used in API requests.";
            type = lib.types.attrsOf (lib.types.submodule {
              options = {
                name = lib.mkOption {
                  type = lib.types.str;
                  example = "Qwen3.8 27B";
                  description = "Display name in opencode.";
                };
                contextSize = lib.mkOption {
                  type = lib.types.ints.positive;
                  example = 65536;
                  description = "Context size in tokens.";
                };
              };
            });
          };
        };
      }));
    };

    server = {
      url = lib.mkOption {
        type = with lib.types; nullOr str;
        default = null;
        example = "http://127.0.0.1:49374";
        description = ''
          URL of the OpenCode server. `oc` is an alias for `opencode`;
          when this is set, `oc` connects to the server instead, sharing
          sessions with remote clients.
        '';
      };

      passwordFile = lib.mkOption {
        type = with lib.types; nullOr path;
        default = null;
        description = "Environment file with `OPENCODE_PASSWORD` sourced by `oc` when `server.url` is set.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.server.url == null || cfg.server.passwordFile != null;
        message = "my.programs.opencode.server.passwordFile is required when my.programs.opencode.server.url is set.";
      }
    ];

    home.packages = [
      pkgs.rtk
      pkgs.codegraph
      ocScript
    ];

    programs.opencode = {
      enable = true;
      settings =
        {
          autoupdate = false;
          plugin = [
            "opencode-rules@latest"
            "${pkgs.rtk.src}/hooks/opencode/rtk.ts"
          ];
          permission = {
            external_directory = {
              "/nix/store/**" = "allow";
            };
            read = {
              "*" = "allow";
              "*.env" = "deny";
              "*.env.*" = "deny";
              "*.env.example" = "allow";
              "~/.ssh" = "deny";
              "~/.ssh/**" = "deny";
            };
            edit = {
              "*" = "allow";
              "/nix/**" = "deny";
              "/etc/**" = "deny";
              "~/.ssh" = "deny";
              "~/.ssh/**" = "deny";
            };
            bash = {
              "ssh *" = "deny";
              "scp *" = "deny";
              "sftp *" = "deny";
              "* ~/.ssh" = "deny";
              "* ~/.ssh/*" = "deny";
            };
          };
          # Background compaction is too much for my self-hosted llama to handle.
          compaction.background = false;
          mcp.servers = {
            codegraph = {
              type = "local";
              command = [
                (lib.getExe pkgs.codegraph)
                "serve"
                "--mcp"
              ];
            };
            nixos = {
              type = "local";
              command = [(lib.getExe pkgs.mcp-nixos)];
            };
            context7 = {
              type = "local";
              command = [(lib.getExe pkgs.context7-mcp)];
            };
          };
        }
        // lib.optionalAttrs (providers != {}) {inherit providers;};
      cli = {
        theme.name = "tokyonight";
        session = {
          thinking = "hide";
          grouping = "auto";
          verbosity = "medium";
          image_preview = true;
          permissions = "prompt";
        };
        tabs = {
          mode = "off";
          layout = "horizontal";
          indicators = "status";
        };
        diffs = {
          view = "unified";
          wrap = "word";
          tree = true;
          single = false;
        };
        prompt.image_preview = true;
        attention.notifications = true;
      };
    };

    programs.agent-skills = {
      enable = true;
      sources = skillSources;
      skills.enable = [
        "simple-english"
        "engineering/grill-with-docs"
        "productivity/grilling"
        "engineering/domain-modeling"
        "caveman"
        "ponytail"
        "i-have-adhd"
      ];
      targets.opencode.enable = true;
    };
  };
}
