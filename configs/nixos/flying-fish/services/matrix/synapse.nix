{
  config,
  pkgs,
  ...
}:
let
  domain = config.funkcia.os.domains.mat.value;
  port = 8008;

  owner = config.systemd.services.matrix-synapse.serviceConfig.User;
in
{
  sops.secrets."synapse/signing-key" = {
    inherit owner;
  };

  sops.secrets."synapse-secrets.yaml" = {
    inherit owner;
    format = "yaml";
    key = "";
    sopsFile = ./secret-config.yaml;
  };

  sops.secrets."matrix-rtc/as_token" = {
    inherit owner;
  };

  sops.secrets."matrix-rtc/hs_token" = {
    inherit owner;
  };

  sops.templates."lk-jwt-service-registration.yaml" = {
    inherit owner;
    restartUnits = [ "matrix-synapse.service" ];
    content = ''
      id: lk-jwt-service
      url: null
      as_token: "${config.sops.placeholder."matrix-rtc/as_token"}"
      hs_token: "${config.sops.placeholder."matrix-rtc/hs_token"}"
      sender_localpart: _lk_jwt_service
      namespaces:
        users:
          - exclusive: false
            regex: ".*"
      io.element.msc4502.scopes:
        - "urn:matrix:client:io.element.msc4502:rooms:is_joined"
      io.element.msc4512.proxy_prefix: "rtc/livekit"
      io.element.msc4512.proxy_url: "https://rtc.li7g.com/livekit/jwt-stelpolva"
    '';
  };

  environment.systemPackages = with pkgs; [
    rust-synapse-compress-state
  ];

  funkcia.os.domains.mat = { };

  services.matrix-synapse = {
    enable = true;

    plugins = with config.services.matrix-synapse.package.plugins; [
      (matrix-synapse-s3-storage-provider.overrideAttrs (_: {
        dontCheckPythonMetadata = true;
      }))
    ];

    settings = {
      server_name = domain;

      signing_key_path = config.sops.secrets."synapse/signing-key".path;

      listeners = [
        {
          inherit port;
          bind_addresses = [
            "::1"
            "127.0.0.1"
          ];
          type = "http";
          tls = false;
          resources = [
            {
              names = [
                "client"
                "federation"
              ];
              compress = true;
            }
          ];
        }
      ];

      enable_registration = true;
      registration_requires_token = true;

      url_preview_enabled = true;

      # MSC4140 延迟事件（delayed events）：设成任意正时长即开启
      max_event_delay_duration = "24h";

      rc_delayed_event_mgmt = {
        per_second = 1;
        burst_count = 20;
      };

      experimental_features = {
        # MSC4075 认证路由 / MSC4143 MatrixRTC / MSC4502、MSC4512 Appservice 代理
        msc4075_enabled = true;
        msc4143_enabled = true;
        msc4502_enabled = true;
        msc4512_enabled = true;

        # MSC4354 粘性事件（sticky events）
        msc4354_enabled = true;

        # MSC2654 未读数（unread counts）
        msc2654_enabled = true;
      };

      matrix_rtc = {
        transports = [
          {
            type = "m.livekit";
            url = "wss://rtc.li7g.com/livekit/sfu";
          }
          {
            type = "livekit";
            url = "wss://rtc.li7g.com/livekit/sfu";
            livekit_service_url = "https://rtc.li7g.com/livekit/jwt-stelpolva";
          }
        ];
        advertise_msc4195_stable = true;
      };

      app_service_config_files = [
        config.sops.templates."lk-jwt-service-registration.yaml".path
      ];

      room_list_publication_rules = [
        { action = "allow"; }
      ];

      # 本机 PostgreSQL，走 unix socket + peer auth（不需要密码）
      database.args = {
        host = "/run/postgresql";
        database = "matrix-synapse";
        user = "matrix-synapse";
      };
    };

    # secrets (registration_shared_secret / macaroon_secret_key / form_secret)
    # 放在机器上的文件里，不进 nix store / git
    extraConfigFiles = [
      config.sops.secrets."synapse-secrets.yaml".path
    ];
  };

  services.postgresql = {
    enable = true;
    # Synapse 要求数据库 collation 为 'C'
    initdbArgs = [ "--locale=C" ];
    # 针对 3.8Gi 内存宿主机（同时运行 bun / linquebot_rs / synapse）的保守基线：
    # 留出足够页缓存与常驻业务空间，避免 Swap 进一步膨胀
    settings = {
      shared_buffers = "512MB";
      effective_cache_size = "1536MB";
      work_mem = "8MB";
      maintenance_work_mem = "128MB";
      checkpoint_completion_target = 0.9;
      wal_buffers = "16MB";
      random_page_cost = 1.1;
      effective_io_concurrency = 200;
      max_connections = 150;
    };
    ensureDatabases = [ "matrix-synapse" ];
    ensureUsers = [
      {
        name = "matrix-synapse";
        ensureDBOwnership = true;
      }
    ];
  };

  # 确保 synapse 在 postgres 之后就绪
  systemd.services.matrix-synapse = {
    requires = [ "postgresql.target" ];
    after = [ "postgresql.target" ];
  };

  # 定期压缩 state_groups_state，减少行数、缩小数据库
  systemd.services.synapse-auto-compressor = {
    description = "Compress Synapse state groups";
    requires = [ "postgresql.target" ];
    after = [ "postgresql.target" ];
    serviceConfig = {
      Type = "oneshot";
      User = owner;
      # 处理可能很慢，默认 90s 不够
      TimeoutStartSec = "6h";
      Nice = 10;
      IOWeight = 50;
      ExecStart = "${pkgs.rust-synapse-compress-state}/bin/synapse_auto_compressor -p 'host=/run/postgresql dbname=matrix-synapse user=matrix-synapse' -c 500 -n 1000";
    };
  };

  systemd.timers.synapse-auto-compressor = {
    description = "Periodically compress Synapse state groups";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 04:00:00";
      Persistent = true;
      RandomizedDelaySec = "30m";
    };
  };

  services.nginx = {
    enable = true;

    virtualHosts.${domain} = {
      forceSSL = true;
      enableACME = true;

      locations = {
        "~ ^/\\.well-known/matrix/server" = {
          extraConfig = ''
            default_type application/json;
          '';
          return = "200 '${
            builtins.toJSON {
              "m.server" = "${domain}:443";
            }
          }'";
        };

        "= /.well-known/matrix/client" = {
          extraConfig = ''
            default_type application/json;
            add_header Access-Control-Allow-Origin * always;
          '';
          return = "200 '${
            builtins.toJSON {
              "m.homeserver" = {
                base_url = "https://${domain}";
              };
              "org.matrix.msc4143.rtc_foci" = [
                {
                  type = "livekit";
                  livekit_service_url = "https://rtc.li7g.com/livekit/jwt-stelpolva";
                }
              ];
            }
          }'";
        };

        "~ ^/(_matrix|_synapse/client|_synapse/admin)" = {
          proxyPass = "http://127.0.0.1:${toString port}";
          recommendedProxySettings = true;

          extraConfig = ''
            proxy_http_version 1.1;
            proxy_buffering off;
            proxy_read_timeout 120s;
            proxy_send_timeout 120s;
            client_max_body_size 50M;
          '';
        };
      };
    };
  };
}
