{
  config,
  inputs,
  ...
}: {
  imports = [
    inputs.nix-quadlet-stacks.homeModules.default
  ];

  virtualisation.quadlet = {
    enable = true;
    autoEscape = true;
  };

  hmStacks = {
    common = {
      hostName = "homeserver";
      domain = config.nps.stacks.traefik.domain;
      uid = config.tarow.facts.uid;
      gid = config.tarow.facts.gid;
      hostIP = config.tarow.facts.ip4Address;
      timeZone = config.nps.defaultTz;
      adminUser = {
        userName = config.tarow.facts.username;
        email = config.tarow.facts.person.email;
        displayName = config.tarow.facts.person.name;
      };
      # Separate from nps.storageBaseDir (~/stacks) to avoid path collisions
      stacksConfigDir = "${config.home.homeDirectory}/quadlet-stacks/config";
      stacksDataDir = "${config.home.homeDirectory}/quadlet-stacks/data";
      stacksMediaDir = "${config.home.homeDirectory}/quadlet-stacks/media";
    };

    # Zero-secret, standalone container not enabled in nps; binds no host ports
    actualbudget.enable = true;
  };
}
