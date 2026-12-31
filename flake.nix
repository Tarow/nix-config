{
  description = "NixOS and Home Manager Configuration Flake for my Hosts";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      #url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:danth/stylix/release-26.05";
      #url = "github:danth/stylix/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nvf = {
      url = "github:notashelf/nvf";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    llm-agents = {
      url = "github:numtide/llm-agents.nix";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
    };

    nix-podman-stacks = {
      #url = "github:Tarow/nix-podman-stacks/v0.2.0";
      url = "github:Tarow/nix-podman-stacks";

      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-quadlet-stacks = {
      url = "github:silentnyte/nix-quadlet-stacks";
      # url = "path:/persist/storage/nix-platform/nix-quadlet-stacks";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    cmdmark = {
      url = "github:Tarow/cmdmark";
      #url = "path:/home/niklas/projects/cmdmark";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    openchamber = {
      url = "github:openchamber/openchamber";
      #inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  nixConfig = {
    extra-substituters = ["https://cache.numtide.com"];
    extra-trusted-public-keys = ["niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="];
  };

  outputs = {
    self,
    nixpkgs,
    nixpkgs-unstable,
    home-manager,
    ...
  } @ inputs: let
    outputs = self;
    mkLib = pkgs: pkgs.lib.extend (final: prev: (import ./lib final pkgs) // home-manager.lib);
    packages = nixpkgs.legacyPackages;
    hmPackages = home-manager.inputs.nixpkgs.legacyPackages;

    forAllSystems = nixpkgs.lib.genAttrs [
      "aarch64-linux"
      "i686-linux"
      "x86_64-linux"
      "aarch64-darwin"
      "x86_64-darwin"
    ];

    mkSystem = {
      name ? null,
      system ? "x86_64-linux",
      systemConfig,
      userConfigs ? null,
      lib ? mkLib packages.${system},
    }:
      nixpkgs.lib.nixosSystem {
        specialArgs = {
          inherit inputs outputs lib;
        };
        modules =
          [
            {
              nixpkgs.hostPlatform = system;
              tarow.core.flakeConfigKey = name;
            }
            ./modules/nixos
            ./modules/shared
            ./hosts/shared/shared.nix
            ./hosts/shared/configuration.nix
            systemConfig
          ]
          ++ lib.lists.optionals (userConfigs != null) [
            home-manager.nixosModules.home-manager
            {
              home-manager.sharedModules = [
                ./modules/home-manager
                ./modules/shared
                ./hosts/shared/shared.nix
                ./hosts/shared/home.nix
                {tarow.core.flakeConfigKey = name;}
              ];
              home-manager.backupFileExtension = "bak";
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = {inherit inputs outputs lib;};
              home-manager.users = userConfigs;
            }
          ];
      };

    mkHome = {
      name ? null,
      system ? "x86_64-linux",
      cfgPath,
      lib ? mkLib hmPackages.${system},
    }:
      home-manager.lib.homeManagerConfiguration {
        pkgs = hmPackages.${system};
        extraSpecialArgs = {inherit inputs outputs lib;};
        modules = [
          {tarow.core.flakeConfigKey = name;}
          ./modules/home-manager
          ./modules/shared
          ./hosts/shared/shared.nix
          ./hosts/shared/home.nix
          cfgPath
        ];
      };

    sharedCfg = import ./hosts/shared/shared.nix;
    hosts = ["wsl2" "thinkpad" "desktop" "homeserver" "relsat"];
    homes = hosts;
  in {
    overlays = import ./overlays {inherit inputs;};

    nixosConfigurations = nixpkgs.lib.genAttrs hosts (name:
      mkSystem {
        inherit name;
        systemConfig = ./hosts/${name}/configuration.nix;
        userConfigs.${sharedCfg.tarow.facts.username} = ./hosts/${name}/home.nix;
      });

    homeConfigurations = nixpkgs.lib.genAttrs homes (name:
      mkHome {
        inherit name;
        cfgPath = ./hosts/${name}/home.nix;
      });

    devShells = forAllSystems (system: import ./shell.nix {pkgs = nixpkgs.legacyPackages.${system};});

    formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.alejandra);
  };
}
