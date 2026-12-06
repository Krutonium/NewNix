{ ... }: {
  flake.nixosModules.llama-cpp = { pkgs, ... }: {
    nixpkgs.config.cudaCapabilities = [ "6.1" ];

    services.llama-cpp = {
      enable = true;
      package = pkgs.llama-cpp.override {
        cudaSupport = true;
        cudaPackages = pkgs.cudaPackages_12;
      };

      settings = {
        host = "0.0.0.0";
        port = 8080;
        model = "/var/lib/llama-models/Qwen3.6-35B-A3B-UD-IQ4_XS.gguf";
        mmproj = "/var/lib/llama-models/mmproj-F16.gguf";
        no-mmproj-offload = true;

        n-gpu-layers = 99;
        n-cpu-moe = 28;
        ctx-size = 32768;
        cache-type-k = "q8_0";
        cache-type-v = "q8_0";
        flash-attn = "on";
        threads = 4;

        jinja = true;
        reasoning = "off";
        temp = 0.7;
        top-p = 0.8;
        top-k = 20;
        min-p = 0;
        presence-penalty = 1.5;
      };
    };

    # Keep Minecraft's tick thread from being starved by expert layers running on CPU
    systemd.services.llama-cpp.serviceConfig = {
      Nice = 10;
      CPUWeight = 20;
    };
  };
}