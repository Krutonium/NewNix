{ self, ... }: {
  flake.overlays.cuda12 = final: prev: {
    cudaPackages = final.cudaPackages_12;
  };

  flake.nixosModules.llama-cpp = { pkgs, ... }: {
    nixpkgs.overlays = [ self.overlays.cuda12 ];
    nixpkgs.config.cudaCapabilities = [ "6.1" ];
    networking.firewall.allowedTCPPorts = [ 8070 ];
    services.llama-cpp = {
      enable = true;
      package = pkgs.llama-cpp.override { cudaSupport = true; };

      settings = {
        host = "0.0.0.0";
        port = 8070;
        model = "/var/lib/llama-models/UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf";
        mmproj = "/var/lib/llama-models/UD-IQ4_XS/mmproj-F16.gguf";
        no-mmproj-offload = true;

        n-gpu-layers = 99;
        n-cpu-moe = 28;
        ctx-size = 32768;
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
    };
  };
}
