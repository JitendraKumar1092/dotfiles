{ pkgs, lib, config, specialArgs, ...}:
{
  imports = [
    ../../modules/srv.nix
    ../../modules/services/mountEphemeralVolume/mountEphemeralInit.nix
    ../../modules/services/mounts3/mounts3.nix
    ../../modules/services/mountFS/mountFS.nix
    ../../modules/services/mountDevices/mountDevices.nix
    ../../modules/services/ckhDiscovery/ckhDiscovery.nix

    specialArgs.inputs.security-flake.nixosModules.default
  ];

  services.clamscan.enable = lib.mkForce false; # Till we have a clear understanding on how to proceed with antiviruses
  services.wazuh-agent.enable = lib.mkDefault true;

  # overriding default ExecStart from the imported module github:paulvictor/wazuh.nix 
  systemd.services.wazuh-agent-auth = {
      enable = true;
      path = with pkgs; [ curl awscli2 ];
      
      serviceConfig = {
        ExecStart = lib.mkForce (pkgs.callPackage ./wazuhParamsScript.nix { inherit pkgs; managerIP = config.services.wazuh-agent.managerIP; });
      };
      wantedBy = [ "multi-user.target" ];
  };

  virtualisation.diskSize = 16*1024;

  services.amazon-ssm-agent.enable = true;
  
  services.mountDevices.enable = true;
 r544444444444444444444444444444444444444444444444444444444444444444444444444

  boot.growPartition = true;

  environment.systemPackages = with pkgs;[
    # TODO get disk stats
    pkgs.amazon-ec2-utils # https://docs.aws.amazon.com/ebs/latest/userguide/nvme-detailed-performance-stats.html
    awscli2
  ];

  # From head -c4 /dev/urandom | od -A none -t x4
  networking.hostId = "e96d8098";

  services.cloud-init = {
    enable = true;
    network.enable = true;
    btrfs.enable = false;
    ext4.enable = true;
    xfs.enable = true;
  };

  networking.useNetworkd = lib.mkForce true;
  networking.nameservers = ["169.254.169.253"]; # The dns for the entire vpc
  services.resolved.fallbackDns = [];
  networking.dhcpcd.enable = lib.mkForce true;
  systemd.network.config.networkConfig.UseDomains = true;

  networking.proxy = {
    httpsProxy = "http://squid.proxy.data.internal:3128";
    noProxy = "169.254.169.254,127.0.0.1,localhost,amazonaws.com,169.254.170.2"; # TODO can we generate the list of all ip addresses in the CIDR 169.254.0.0/16 and list it here or will it be too much?
  };

} 
