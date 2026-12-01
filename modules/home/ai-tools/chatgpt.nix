# Chatgpt - OpenAI's AI coding agent
{ lib, ... }:

lib.my.mkFeature {
  description = "Chatgpt - OpenAI's AI coding agent app";
  homeModule = { pkgs, ... }: {
    home.packages = [ pkgs.chatgpt ];
  };
  homeModule =
    { pkgs, ... }:
    let
      chatgptWrapped = pkgs.symlinkJoin {
        name = "chatgpt";
        paths = [ pkgs.chatgpt ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/chatgpt \
            --add-flags "--force-device-scale-factor=1.25"
        '';
      };
    in
    {
      home.packages = [ chatgptWrapped ];
    };
}
