{ config, pkgs, specialArgs, ... }:
let 
  fsType = "xfs";
  formatOptions = " -s size=4096 -l size=64m ";
  autoFormat = true;
  noCheck = true;

in
{
  services.clickhouse-keeper.enable = true;
#  fileSystems = {
#    "/var/lib/clickhouse-keeper" = {
#      inherit fsType autoFormat noCheck;
#      device = "/dev/nvme1n1";
#    }; 
#    "/var/log/clickhouse-keeper" = {
#      inherit fsType autoFormat noCheck;
#      device = "/dev/nvme2n1";
#    };
#  };
  services.ckhDiscovery.enable = true;
  # services.mountDevices.mountUser = "clickhouse";
  services.mountDevices.mountPaths = ["/var/log/clickhouse-keeper" "/var/lib/clickhouse-keeper"];
}
