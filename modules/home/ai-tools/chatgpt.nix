# Chatgpt - OpenAI's AI coding agent
{ lib, ... }:

lib.my.mkFeature {
  description = "Chatgpt - OpenAI's AI coding agent app";
  homeModule = { pkgs, ... }: {
    home.packages = [ pkgs.chatgpt ];
  };
}
