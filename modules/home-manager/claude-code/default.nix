{
  lib,
  config,
  pkgs,
  ...
}: let
  cfg = config.tarow.claude-code;
in {
  options.tarow.claude-code.enable = lib.mkEnableOption "Claude Code";

  config = lib.mkIf cfg.enable {
    home.packages = [pkgs.nodejs_26];
    programs.claude-code = {
      enable = true;
      package = pkgs.unstable.claude-code;

      context = ../opencode/AGENTS.md;
      skills = ../opencode/skills;

      /*
      mcpServers = {
        playwright = {
          type = "stdio";
          command = "${pkgs.nodejs_26}/bin/npx";
          args = [
            "-y"
            "@playwright/mcp@latest"
          ];
        };
      };
      */
    };
  };
}
