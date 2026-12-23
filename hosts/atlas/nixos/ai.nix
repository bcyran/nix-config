{
  config,
  my,
  pkgs,
  ...
}: let
  intraDomain = my.lib.const.domains.intra;
in {
  sops.secrets = {
    opencode_env_file = {
      owner = config.my.user.name;
      restartUnits = ["opencode-server.service"];
    };
    kiwix_mcp_env_file = {
      owner = config.my.services.kiwix-mcp.user;
      restartUnits = ["${config.virtualisation.oci-containers.backend}-kiwix-mcp.service"];
    };
    llama_swap_env_file = {
      restartUnits = ["llama-swap.service"];
    };
    nextcloud_context_agent_env_file = {
      owner = config.my.services.nextcloud-context-agent.user;
      restartUnits = ["${config.virtualisation.oci-containers.backend}-nextcloud-context-agent.service"];
    };
  };

  systemd.tmpfiles.rules = [
    "d ${my.lib.const.paths.atlas.models} 0755 root root -"
  ];

  my.services = {
    llama-swap = {
      enable = true;
      llamaCppPackage = pkgs.llama-cpp-cuda;
      gpuMonitoringTools = [config.hardware.nvidia.package.bin];
      modelsDir = "${my.lib.const.paths.atlas.models}/llama";
      ttl = 900;
      reverseProxy.domain = "llama.${intraDomain}";
      environmentFile = config.sops.secrets.llama_swap_env_file.path;
      models = let
        kvCacheCompact = ["--cache-type-k q8_0" "--cache-type-v q8_0"];
        kvCacheExtraCompact = ["--cache-type-k q8_0" "--cache-type-v q4_0"];
      in {
        qwen38 = {
          name = "Qwen 3.8 27B";
          hf = "unsloth/Qwen3.8-27B-GGUF:UD-Q4_K_M";
          contextSize = 131072;
          extraArgs =
            ["--temp 1.0" "--top-p 0.95" "--top-k 20" "--min-p 0"]
            ++ kvCacheExtraCompact
            ++ [
              "--spec-type draft-mtp"
              "--spec-draft-model ${my.lib.const.paths.atlas.models}/llama/mtp-Qwen3.8-27B-Q4_0.gguf"
              "--spec-draft-n-max 3"
              # The GPU has no room for the vision tower at this context size.
              # Keep it in host RAM: image requests are slower but I use it only occasionally so it's a good compromise.
              "--no-mmproj-offload"
              "--image-min-tokens 1024"
            ];
        };
        qwen4-35b-a3b = {
          name = "Qwen 4 35B A3B";
          hf = "unsloth/Qwen4-35B-A3B-GGUF:UD-Q4_K_XL";
          contextSize = 262144;
          extraArgs =
            ["--temp 1.0" "--top-p 0.95" "--top-k 20" "--min-p 0"]
            ++ kvCacheCompact
            ++ [
              # The MTP head is built into the GGUF (no draft file).
              "--spec-type draft-mtp"
              "--spec-draft-n-max 3"
              # The draft context ignores --cache-type-*; q8_0 here saves ~300M.
              "--spec-draft-type-k q8_0"
              "--spec-draft-type-v q8_0"
              # --fit refuses to run when -ot or --n-gpu-layers is set (logs "failed to fit
              # params", then loads everything on the GPU -> OOM), so the placement is manual.
              # Measured on the 4090 at 262k: 18 leaves ~300M free after a 113k prompt.
              # The first 18 layers' experts live in RAM, hot ones cached in VRAM.
              "--n-cpu-moe 18"
              "--moe-cache-mib 1536"
              # Keep the 11.5G engram table out of VRAM, read from SSD on demand.
              # load-mode none avoids mmap overhead on CPU-side tensors.
              "--load-mode none"
              "--lazy-mode on"
              "-ot per_layer_token_embd=CPU"
              # No VRAM to spare for the vision tower, same tradeoff as qwen38.
              "--no-mmproj-offload"
            ];
        };
        qwen4-35b-a3b-fast = {
          name = "Qwen 4 35B A3B Fast";
          hf = "unsloth/Qwen4-35B-A3B-GGUF:UD-IQ4_XS";
          contextSize = 163840;
          extraArgs =
            # Thinking-mode sampling per the Qwen4 model card.
            ["--temp 1.0" "--top-p 0.95" "--top-k 20" "--min-p 0"]
            ++ kvCacheExtraCompact
            ++ [
              "--spec-type draft-mtp"
              "--spec-draft-n-max 3"
              "--spec-draft-type-k q8_0"
              "--spec-draft-type-v q8_0"
              "--load-mode none"
              "--lazy-mode on"
              "-ot per_layer_token_embd=CPU"
              "--no-mmproj-offload"
            ];
        };
        muse-glimmer-15-30b = {
          name = "Muse Glimmer 1.5 30B";
          hf = "unsloth/Muse-Glimmer-1.5-30B-GGUF:UD-Q4_K_XL";
          contextSize = 524288;
          extraArgs =
            ["--temp 1.0" "--top-p 0.95" "--top-k 64"]
            ++ kvCacheCompact
            ++ [
              "--spec-type draft-dflash2"
              "--spec-draft-n-max 15"
              # Text only: the muse-glimmer-1.5 projector type landed in llama.cpp b4db4eb, not released yet.
              "--no-mmproj"
            ];
        };
        flint = {
          name = "Flint 1.1";
          hf = "unsloth/flint-v1.1-GGUF:UD-Q3_K_XL";
          contextSize = 131072;
          extraArgs = ["--temp 1.0" "--top-p 0.95" "--top-k 20" "--min-p 0"];
        };
      };
    };
    opencode = {
      enable = true;
      reverseProxy.domain = "opencode.${intraDomain}";
      environmentFile = config.sops.secrets.opencode_env_file.path;
    };
    wyoming-openai-gateway.enable = true;
    open-webui = {
      enable = true;
      reverseProxy.domain = "openwebui.${intraDomain}";
    };
    kiwix-mcp = {
      enable = true;
      environmentFiles = [config.sops.secrets.kiwix_mcp_env_file.path];
    };
    comfyui = {
      enable = true;
      socketActivation.enable = true;
      modelsDir = "${my.lib.const.paths.atlas.models}/comfyui";
      reverseProxy.domain = "comfyui.${intraDomain}";
    };
    forgejo-mcp = {
      enable = true;
      reverseProxy.domain = "forgejo-mcp.${intraDomain}";
    };
    glances.mcp.enable = true;
    joplin-server-mcp.enable = true;
    nextcloud.taskProcessingWorkers = 1;
    nextcloud-context-agent = {
      enable = true;
      environmentFile = config.sops.secrets.nextcloud_context_agent_env_file.path;
    };
  };
}
