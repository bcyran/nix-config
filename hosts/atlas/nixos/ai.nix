{
  config,
  my,
  pkgs,
  ...
}: let
  intraDomain = my.lib.const.domains.intra;
in {
  sops.secrets = {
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
        # llama.cpp defaults to top_k 40 and min_p 0.05; vendors that only
        # specify temp/top_p want both filters disabled.
        noExtraFilters = ["--top-k 0" "--min-p 0"];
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
          # One KV pool shared by all 4 server slots, not per conversation.
          contextSize = 262144;
          extraArgs =
            # Thinking-mode sampling per the Qwen4 model card.
            ["--temp 1.0" "--top-p 0.95" "--top-k 20" "--min-p 0"]
            ++ kvCacheCompact
            ++ [
              # The MTP head is built into the GGUF (no draft file); depth 2 is Unsloth's recommended default.
              "--spec-type draft-mtp"
              "--spec-draft-n-max 2"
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
              "--load-mode mmap"
              "--lazy-mode on"
              "-ot per_layer_token_embd=CPU"
              # No VRAM to spare for the vision tower, same tradeoff as qwen38.
              "--no-mmproj-offload"
            ];
        };
        north-mini-code1 = {
          name = "North Mini Code";
          hf = "unsloth/North-Mini-Code-1.0-GGUF:UD-Q4_K_S";
          contextSize = 131072;
          extraArgs = ["--temp 1.0" "--top-p 0.95"] ++ noExtraFilters;
        };
        glm47-flash = {
          name = "GLM 4.7 Flash";
          hf = "unsloth/GLM-4.7-Flash-GGUF:UD-Q4_K_XL";
          contextSize = 131072;
          extraArgs = ["--temp 0.7" "--top-p 1.0" "--min-p 0.01"];
        };
        nemotron-cascade2 = {
          name = "Nemotron Cascade 2";
          hf = "bartowski/nvidia_Nemotron-Cascade-2-30B-A3B-GGUF:IQ4_XS";
          contextSize = 131072;
          extraArgs = ["--temp 1.0" "--top-p 0.95"] ++ noExtraFilters;
        };
        devstral-small2 = {
          name = "Devstral Small 2";
          hf = "unsloth/Devstral-Small-2-24B-Instruct-2512-GGUF:UD-Q3_K_XL";
          contextSize = 131072;
          extraArgs =
            ["--temp 0.15" "--top-p 1.0"]
            ++ noExtraFilters
            ++ kvCacheExtraCompact;
        };
        flint = {
          name = "Flint";
          hf = "unsloth/flint-GGUF:UD-Q3_K_XL";
          contextSize = 131072;
          extraArgs = ["--temp 1.0" "--top-p 0.95" "--top-k 20" "--min-p 0"];
        };
        gemma4-26b = {
          name = "Gemma 4 26B A4B";
          hf = "unsloth/gemma-4-26B-A4B-it-qat-GGUF:UD-Q4_K_XL";
          contextSize = 131072;
          extraArgs = ["--temp 1.0" "--top-p 0.95" "--top-k 64" "--min-p 0"];
        };
        gemma4-31b = {
          name = "Gemma 4 31B";
          hf = "unsloth/gemma-4-31B-it-qat-GGUF:UD-Q4_K_XL";
          contextSize = 65536;
          extraArgs =
            ["--temp 1.0" "--top-p 0.95" "--top-k 64" "--min-p 0"]
            ++ kvCacheCompact
            ++ [
              "--spec-type draft-mtp"
              "--spec-draft-model ${my.lib.const.paths.atlas.models}/llama/mtp-gemma-4-31B-it.gguf"
              "--spec-draft-n-max 3"
              "--no-mmproj"
            ];
        };
        gemma-small = {
          name = "Gemma 4 12B";
          hf = "unsloth/gemma-4-12B-it-qat-GGUF:UD-Q4_K_XL";
          contextSize = 16384;
          extraArgs = ["--temp 1.0" "--top-p 0.95" "--top-k 64" "--min-p 0"];
        };
      };
    };
    wyoming-openai-gateway.enable = true;
    open-webui = {
      enable = true;
      reverseProxy.domain = "openwebui.${intraDomain}";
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
