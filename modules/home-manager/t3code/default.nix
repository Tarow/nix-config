{
  lib,
  pkgs,
  config,
  ...
}: let
  cfg = config.tarow.t3code;
in {
  options.tarow.t3code = {
    enable = lib.mkEnableOption "T3 Code";
    expose = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Expose T3 Code via Traefik and Homepage";
    };
    port = lib.mkOption {
      type = lib.types.port;
      default = 3773;
      description = "Port the T3 Code server listens on";
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      programs.t3code = {
        enable = true;
        package = pkgs.unstable.t3code;
      };

      systemd.user.services.t3code-web = {
        Unit = {
          Description = "T3 Code Web Server";
          After = ["network.target"];
        };
        Service = {
          Type = "simple";
          ExecStart = "${lib.getExe' config.programs.t3code.package "t3"} serve --port ${toString cfg.port} --host 0.0.0.0 --no-browser";
          Environment = [
            "PATH=/run/wrappers/bin:${
              lib.makeBinPath [
                "/run/current-system/sw"
                config.home.profileDirectory
              ]
            }"
          ];
          Restart = "always";
          KillMode = "mixed";
          OOMPolicy = "continue";
        };
        Install.WantedBy = ["default.target"];
      };
    })
    (lib.mkIf cfg.expose {
      nps.stacks = let
        domain = "t3code.${config.nps.stacks.traefik.domain}";
        url = "http://host.containers.internal:${toString cfg.port}";
      in {
        traefik.dynamicConfig.http = {
          routers.t3code = {
            entryPoints = ["websecure" "websecure-internal"];
            service = "t3code";
            middlewares = ["private@file" "t3code-forwarded-proto@file"];
            rule = "Host(`${domain}`)";
          };
          # Traefik sends "wss" on WebSocket upgrades, which breaks the phone app login:
          # https://github.com/pingdotgg/t3code/issues/40725
          middlewares.t3code-forwarded-proto.headers.customRequestHeaders."X-Forwarded-Proto" = "https";
          services.t3code = {
            loadBalancer.servers = [{inherit url;}];
          };
        };
        homepage.services."General"."T3 Code" = {
          description = "Web GUI for Coding Agents";
          href = "https://${domain}";
          siteMonitor = url;
          icon = "https://raw.githubusercontent.com/pingdotgg/t3code/main/assets/prod/black-universal-1024.png";
        };
      };
    })
  ];
}
