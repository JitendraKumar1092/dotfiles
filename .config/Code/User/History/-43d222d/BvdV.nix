{config, lib, pkgs, modulesPath, specialArgs, ...}:

let
  cfg = config.services.ckh-discovery;
  inherit (lib) mkOption mkDefault types mkIf mdDoc literalExpression mkEnableOption;
  scriptText =
    "${pkgs.ckh-discovery}/bin/clickhouse-node-discovery" ;
  shellApp = pkgs.writeShellApplication {
    name = "ckh-discovery";
    text = scriptText;
  };
in
{
  options.services.mountDevices = {
    enable = mkEnableOption (lib.mdDoc ''ClickHouse Node Discovery Service'');

  user = mkOption {
      type = types.str;
      default = "root";
      description = mdDoc "Run the service as user.";
    };

    group = mkOption {
      type = types.str;
      default = "root";
      description = mdDoc "Run the service as group.";
    };
    
  };

  config = mkIf cfg.enable {
    systemd.services.ckh-discovery = {
      description = "ClickHouse Node Discovery Service";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      startLimitBurst = 1;
      startLimitIntervalSec = 1;
      serviceConfig = {
        User = cfg.user;
        Group = cfg.group;
        Type = "oneshot";
        ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p /etc/clickhouse-server/config.d";
        ExecStart = "${shellApp}/bin/ckh-discovery";
      };
    };
};
}
