{ self, mv, inputs, ... }: {
  flake.overlays.cuda12 = final: prev: {
    cudaPackages = final.cudaPackages_12;
  };
  flake.overlays.llama-cpp-new = final: prev: {
    llama-cpp = final.callPackage "${toString mv.tip.path}/pkgs/by-name/ll/llama-cpp/package.nix" { };
  };
  flake.nixosModules.llama-cpp =
    { pkgs, ... }:
    let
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
      mv.tip.config.cudaCapabilities = [ "6.1" ];
      networking.firewall.allowedTCPPorts = [ 8070 ];
      services.llama-cpp = {
        enable = true;
        package = mvCuda.tip.llama-cpp { cudaSupport = true; };
        settings = {
          host = "0.0.0.0";
          port = 8070;
          model = "/var/lib/llama-models/Qwen3.6-35B-A3B-UD-IQ4_XS.gguf";
          mmproj = "/var/lib/llama-models/mmproj-F16.gguf";
          no-mmproj-offload = true;

          n-gpu-layers = 99;
          n-cpu-moe = 28;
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
        Environment = "GGML_CUDA_PDL=0";
      };
    };
}
