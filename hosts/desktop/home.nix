{
  config,
  lib,
  pkgs,
  inputs,
  osConfig,
  ...
}: {
  imports = [
    ./stacks.nix
    {
      tarow = lib.tarow.enableModules [
        "aichat"
        "angular"
        "cmdmark"
        "core"
        "copilot"
        "direnv"
        "firefox"
        "ghostty"
        "git"
        "golang"
        "gnome"
        "java"
        "mpv"
        "neovim"
        "nh"
        "npm"
        "react"
        "shells"
        "starship"
        "sshClient"
        "sops"
        "stylix"
        "vscode"
        "zen-browser"
        "podman"
        "opencode"
      ];
    }
  ];

  tarow = {
    facts.ip4Address = osConfig.tarow.facts.ip4Address;
    opencode.expose = true;
    opencode.openchamber.enable = true;
    git-clone.repos = {
      nix-config = {
        uri = "https://github.com/Tarow/nix-config.git";
        location = "~";
      };
      pkm = {
        uri = "https://github.com/Tarow/pkm.git";
        location = "~";
      };
    };
    monitors.configuration = ./monitors.xml;

    sops.extraSopsFiles = [../../secrets/desktop/secrets.yaml ../../secrets/homeserver/secrets.yaml];
  };

  home.stateVersion = "24.11";

  home.packages = with pkgs; [
    bruno
    discord
    obsidian
    telegram-desktop
    unstable.teams-for-linux
    #unstable.bitwarden-desktop

    pinta
    glow
    spotify
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-desktop
  ];

  wayland.windowManager.hyprland.settings = {
    monitor = [
      "DP-1, 3440x1440@143.97, 0x0, 1"
      "HDMI-A-1, 2560x1440@59.95, 3440x0, 1"
    ];
  };

  programs.zellij.enable = true;
}
