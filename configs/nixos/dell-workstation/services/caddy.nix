# 内网 HTTPS：Caddy 用自己的内部 CA 签证书，不接触公网 ACME。
#
# 这里只管 Caddy 本身。每个服务在自己的模块里加一条 virtualHosts，
# 名字各用各的；某条需要额外名字（例如同时用 ws.xxx 访问）时，才在那一条上写
# serverAliases。
{
  ...
}:
{
  funkcia.os.domain.suffix = "workstation.internal";

  # 裸 workstation.internal（value 覆盖默认的 <name>.<suffix>）
  funkcia.os.domains.host.value = "workstation.internal";

  services.caddy = {
    enable = true;

    # 只开 443，不需要 80 上的 HTTP -> HTTPS 跳转
    globalConfig = ''
      auto_https disable_redirects
    '';

    # 由各服务模块填充，例如：
    #
    #   "foo.workstation.internal" = {
    #     serverAliases = [ "ws.workstation.internal" ];
    #     extraConfig = ''
    #       tls internal
    #       reverse_proxy 127.0.0.1:8080
    #     '';
    #   };
    virtualHosts = { };

    openFirewall = true;
  };
}
