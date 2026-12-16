# Skills for every agent and pi extensions (github:minearchive/agent-config).
# What gets installed is listed in that repository's list.nix.
{ inputs, ... }:
{
  imports = [ inputs.agent-config.homeModules.default ];

  programs.agent-config.enable = true;
}
