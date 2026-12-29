{ self, inputs, ... }: {
  flake.overlays.cuda12 = final: prev: {
    cudaPackages = final.cudaPackages_12;
  };
  flake.nixosModules.llama-cpp =
    { pkgs, config, lib, mv, ... }:
    let
      useCuda = config.networking.hostName == "uServerHost";
      mvCuda = inputs.multiverse.lib.mkMultiverse {
        inherit (pkgs.stdenv.hostPlatform) system;
        config = {
          allowUnfree = true;
          cudaSupport = true;
          cudaCapabilities = [ "6.1" ];
        };
        overlays = [ self.overlays.cuda12 ];
      };
    in
    {
      networking.firewall.allowedTCPPorts = [ 8070 ];
      services.llama-cpp = {
        enable = true;
        package = if useCuda then mvCuda.tip.llama-cpp else mv.tip.llama-cpp;
        settings = {
          host = "0.0.0.0";
          port = 8070;
          #model = "/var/lib/llama-models/UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf";
          model = "/var/lib/llama-models/Qwen4-35B-A3B-abliterated-Mix-33G.gguf";
          mmproj = "/var/lib/llama-models/mmproj-F16.gguf";
          no-mmproj-offload = true;

          #ui-config = builtins.toJSON { enableMcp = true; };

          n-gpu-layers = 99;
          n-cpu-moe = 32;
          ctx-size = 65536;
          cache-type-k = "q8_0";
          cache-type-v = "q8_0";
          flash-attn = "on";
          threads = 8;

          jinja = true;
          reasoning = "on";
          temp = 0.7;
          top-p = 0.8;
          top-k = 20;
          min-p = 0;
          presence-penalty = 1.5;
        };
      };

      systemd.services.llama-cpp.serviceConfig = {
        Nice = 10;
        CPUWeight = 20;
      } // lib.optionalAttrs useCuda {
        Environment = "GGML_CUDA_PDL=0";
      };
    };
}
