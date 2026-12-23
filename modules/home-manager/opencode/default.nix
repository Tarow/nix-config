{
  lib,
  pkgs,
  config,
  inputs,
  ...
}: let
  cfg = config.tarow.opencode;
  #opencodePkg = inputs.openchamber.packages.${pkgs.stdenv.hostPlatform.system}.opencode-cli;
  #openchamberPkg = inputs.openchamber.packages.${pkgs.stdenv.hostPlatform.system}.openchamber;

  opencodePkg = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.opencode;
  openchamberPkg = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.openchamber;
in {
  options.tarow.opencode = {
    enable = lib.mkEnableOption "OpenCode";
    expose = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Expose OpenCode/OpenChamber via Traefik, Authelia and Homepage";
    };
    openchamber = {
      enable = lib.mkEnableOption "OpenChamber (web interface for OpenCode)";
      port = lib.mkOption {
        type = lib.types.port;
        default = 3000;
        description = "Port the OpenChamber web server listens on";
      };
      password = lib.mkOption {
        type = lib.types.str;
        default = "openchamber";
        description = "UI password for OpenChamber";
      };
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      programs.opencode = {
        enable = true;
        package = opencodePkg;
        context = ./AGENTS.md;
        agents = {
          debug = ./agents/debug.md;
          docs = ./agents/docs.md;
          engineer = ./agents/engineer.md;
          orchestrator = ./agents/orchestrator.md;
          refactor = ./agents/refactor.md;
          reviewer = ./agents/reviewer.md;
          security = ./agents/security.md;
          tester = ./agents/tester.md;
        };
        commands = {
          commit = ./commands/commit.md;
          review-pr = ./commands/review-pr.md;
          security-pr = ./commands/security-pr.md;
          test = ./commands/test.md;
        };
        settings = {
          #model = "github-copilot/gpt-5-mini";
          #small_model = "github-copilot/gpt-4.1";
          username = config.tarow.facts.person.name;
          compaction = {
            auto = false;
            prune = true;
          };
          agent = {
            explore = {
              # model = "github-copilot/gpt-5-mini";
            };
            general = {
              #model = "github-copilot/gpt-5-mini";
            };
            title = {
              #model = "github-copilot/gpt-4.1";
            };
            summary = {
              #model = "github-copilot/gpt-5-mini";
            };
            compaction = {
              #model = "github-copilot/gpt-5-mini";
            };
            plan = {
              #model = "github-copilot/claude-sonnet-4.5";
            };
            build = {
              #model = "github-copilot/gpt-5.2-codex";
              prompt = ''
                You are a senior software engineer. Follow established project conventions as documented in AGENTS.md. Write clean, maintainable, production-ready code.

                When working on complex tasks, consider delegating to specialized subagents:
                - @engineer for focused implementation subtasks
                - @tester for writing tests
                - @reviewer for code quality review
                - @security for security-focused review
                - @refactor for targeted refactoring
                - @debug for investigating bugs
                - @docs for documentation

                For simple, straightforward changes, handle them directly without delegation.
              '';
            };
          };
          mcp = {
            chrome-devtools = {
              type = "local";
              command = [
                "npx"
                "-y"
                "chrome-devtools-mcp@latest"
                "--executable-path"
                (lib.getExe pkgs.chromium)
              ];
            };
          };
        };
      };

      home.file.".config/opencode/skills".source = ./skills;

      systemd.user.services.opencode-web = {
        Unit = {
          Description = "OpenCode Web Server";
          After = ["network.target"];
        };
        Service = {
          Type = "simple";
          ExecStart = "${lib.getExe opencodePkg} serve --port 4096 --hostname 0.0.0.0";
          Restart = "on-failure";
        };
        Install.WantedBy = ["default.target"];
      };

      systemd.user.services.openchamber-web = lib.mkIf cfg.openchamber.enable {
        Unit = {
          Description = "OpenChamber Web Server";
          After = ["opencode-web.service"];
        };
        Service = {
          Type = "simple";
          ExecStart = "${lib.getExe openchamberPkg} serve --port ${toString cfg.openchamber.port} --host 0.0.0.0 --foreground";
          Environment = [
            #"OPENCODE_HOST=http://localhost:4096"
            #"OPENCODE_SKIP_START=true"
            "OPENCHAMBER_ALLOW_UNAUTHENTICATED_LAN=true"
            "OPENCHAMBER_UI_PASSWORD=${cfg.openchamber.password}"
            "OPENCODE_BINARY=${opencodePkg}/bin/opencode"
            #"OPENCODE_BINARY=${config.home.homeDirectory}/.opencode/bin/opencode2"
            "PATH=${
              lib.makeBinPath [
                pkgs.nodejs
                pkgs.bun

                "/run/current-system/sw"
                config.home.profileDirectory
              ]
            }"
          ];
          Restart = "on-failure";
        };
        Install.WantedBy = ["default.target"];
      };
    })
    (lib.mkIf cfg.expose {
      nps.stacks = let
        domain = "opencode.${config.nps.stacks.traefik.domain}";
        openchamberDomain = "openchamber.${config.nps.stacks.traefik.domain}";
      in {
        traefik.dynamicConfig.http = {
          routers.opencode = {
            entryPoints = ["websecure" "websecure-internal"];
            service = "opencode";
            middlewares = ["private@file" "authelia@file"];
            rule = "Host(`${domain}`)";
          };
          services.opencode = {
            loadBalancer.servers = [{url = "http://host.containers.internal:4096";}];
          };
          routers.openchamber = {
            entryPoints = ["websecure" "websecure-internal"];
            service = "openchamber";
            middlewares = ["private@file" "authelia@file"];
            rule = "Host(`${openchamberDomain}`)";
          };
          services.openchamber = {
            loadBalancer.servers = [{url = "http://host.containers.internal:${toString cfg.openchamber.port}";}];
          };
        };
        authelia.settings.access_control.rules = [
          {
            domain = "${domain}";
            policy = "one_factor";
          }
          {
            domain = "${openchamberDomain}";
            policy = "one_factor";
          }
        ];
        homepage.services."General"."OpenCode" = {
          description = "AI Coding Agent";
          href = "https://${domain}";
          siteMonitor = "http://host.containers.internal:4096";
          icon = "opencode";
        };
        homepage.services."General"."OpenChamber" = {
          description = "Web interface for OpenCode";
          href = "https://${openchamberDomain}";
          siteMonitor = "http://host.containers.internal:${toString cfg.openchamber.port}";
          icon = "https://raw.githubusercontent.com/openchamber/openchamber/refs/heads/main/docs/references/badges/openchamber-logo-dark.png";
        };
      };
    })
  ];
}
