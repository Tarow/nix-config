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
  homeDir = "/home/${user}";
  mainUser = config.tarow.facts.username;

  mkAcl = lib.concatStringsSep ",";

  # Applied to everything already in the tree. X = execute only for directories and executables.
  existingFilesAcl = [
    "u:${mainUser}:rwX"
    "u:${user}:rwX"
    "m::rwX"
    "o::---"
  ];

  # Template stored on each directory and copied to anything created inside it.
  # Lists both users so each can access what the other creates.
  newFilesAcl = [
    "default:u::rwx"
    "default:u:${mainUser}:rwx"
    "default:u:${user}:rwx"
    "default:g::---"
    "default:m::rwx"
    "default:o::---"
  ];
in {
  options.tarow.ai.enable = lib.mkEnableOption "AI coding agent user";

  config = lib.mkIf cfg.enable {
    users.groups.${user}.gid = gid;

    users.users.${user} = {
      isNormalUser = true;
      uid = uid;
      group = user;
      home = homeDir;
      createHome = true;
      linger = true;
      shell = pkgs.fish;
      description = "AI coding agent";
      extraGroups = ["hm-nix-users"];
      # Group-writable would make sshd reject ~/.ssh keys, 700 would lock out the main user.
      homeMode = "750";
      openssh.authorizedKeys.keys = ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHIXXNaT9EAkkPca2IZbkTXDsBT6FMdOEvvgfkWdtZQ+ herdr-mobile"];
    };

    # Removing entries here does not revoke ACLs already on disk, use setfacl for that.
    systemd.tmpfiles.settings."10-ai" = {
      # Pass through only. Not recursive, so ~/.ssh stays untouched.
      ${homeDir}."a+".argument = mkAcl ["u:${mainUser}:--x" "o::---"];

      "${homeDir}/projects" = {
        d = {
          inherit user;
          group = user;
          mode = "0770";
        };
        "A+".argument = mkAcl (existingFilesAcl ++ newFilesAcl);
      };
    };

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
