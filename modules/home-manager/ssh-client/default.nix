{
  lib,
  config,
  ...
}: let
  cfg = config.tarow.sshClient;
in {
  options.tarow.sshClient = {
    enable = lib.options.mkEnableOption "SSH Client Config";
  };
  config = lib.mkIf cfg.enable {
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings = rec {
        homeserver = {
          HostName = "ntasler.de";
          User = "niklas";
        };
        homeserver-ai = homeserver // {User = "ai";};
        jkammering = {
          HostName = "jkammering.de";
          User = "jonvus";
        };
        relsat = {
          HostName = "relsat.de";
          User = "niklas";
        };
      };
    };
  };
}
