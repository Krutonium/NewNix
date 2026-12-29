# flake.lib.homeModules.aider - Aider configured for the local llama.cpp server
{ ... }: {
  flake.lib.homeModules.aider =
    { pkgs, ... }:
    let
      metadata = pkgs.writeText "aider-model-metadata.json" (builtins.toJSON {
        "openai/local" = {
          max_input_tokens = 24576;
          max_output_tokens = 8192;
          litellm_provider = "openai";
          mode = "chat";
        };
      });
    in
    {
      programs.aider-chat = {
        enable = true;
        package = pkgs.aider-chat-full;
        settings = {
          model = "openai/local";
          weak-model = "openai/local";
          openai-api-base = "http://10.0.0.3:8070/v1";
          openai-api-key = "sk-no-key-needed";
          model-metadata-file = "${metadata}";
        };
      };
    };
}
