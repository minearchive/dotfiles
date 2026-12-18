{
  pkgs,
  inputs,
  ...
}:
let
  agents = inputs.llm-agents-nix.packages.x86_64-linux;
in
{
  home = rec {
    username = "MineArchive";
    homeDirectory = "/home/${username}";
    stateVersion = "25.05";

    packages =
      with pkgs;
      [
        git
        github-cli
        direnv
        nil
        nixd
        nodejs
        kdePackages.kdenlive
      ]
      ++ [
        agents.claude-code
        agents.antigravity-cli
        agents.codex
      ];

  };

  imports = [
    ../pastel/programs/agent-config.nix
    ../pastel/programs/pi.nix
    ./programs/fish.nix
    ./programs/git.nix
    ./programs/starship.nix
  ];
}
