{
  lib,
  pkgs,
  config,
  ...
}: let
  cfg = config.tarow.ai;
  user = "ai";
  uid = 1001;
  gid = 1001;
in {
  options.tarow.ai.enable = lib.mkEnableOption "AI coding agent user";

  config = lib.mkIf cfg.enable {
    users.groups.${user}.gid = gid;

    users.users.${user} = {
      isNormalUser = true;
      uid = uid;
      group = user;
      home = "/home/${user}";
      createHome = true;
      linger = true;
      shell = pkgs.fish;
      description = "AI coding agent";
      extraGroups = ["hm-nix-users"];
      homeMode = "750";
      openssh.authorizedKeys.keys = ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHIXXNaT9EAkkPca2IZbkTXDsBT6FMdOEvvgfkWdtZQ+ herdr-mobile"];
    };

    systemd.tmpfiles.rules = [
      # home dir itself, NOT recursive (keeps ~/.ssh, ~/.gnupg untouched)
      "a+ /home/${user} - - - - u:niklas:--x,o::---"
      # shared tree, recursive, with default ACLs so new files inherit the entries
      "d /home/${user}/projects 0770 ${user} ${user} -"
      "A+ /home/${user}/projects - - - - u:niklas:rwX,u:${user}:rwX,m::rwX,o::---,default:u::rwx,default:u:niklas:rwx,default:u:${user}:rwx,default:g::---,default:m::rwx,default:o::---"
    ];

    home-manager.users.${user} = {
      home.stateVersion = "26.05";

      home.packages = [pkgs.unstable.herdr pkgs.unstable.herdr-core];

      programs.t3code = {
        enable = true;
        package = pkgs.unstable.t3code;
      };

      tarow = {
        facts = {
          username = lib.mkForce user;
          uid = lib.mkForce uid;
          gid = lib.mkForce gid;
        };
        direnv.enable = true;
        git.enable = true;
        claude-code.enable = true;
        podman.enable = true;

        opencode = {
          enable = true;
          expose = false;
          openchamber.enable = true;
        };
      };
    };
  };
}
