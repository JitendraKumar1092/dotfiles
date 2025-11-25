{ config, lib, pkgs, ... } :
let
  mySuperStupidPasswdHashed = "$6$SCMbhhof$227ZIsJWgaZmuZX3gwWUTv4E5VrPaVKmZ/97cbU6yclJdn7To3F0ngRAcvmYX5mPOunW8bU6v16vqvxkqjivK.";
in

{
  users.users.paul = {
    createHome = true;
    isNormalUser = true;
    hashedPassword = mySuperStupidPasswdHashed;
    extraGroups = [ "wheel" ];
    shell = pkgs.bashInteractive;
    openssh.authorizedKeys.keyFiles =
      let
        ghKey =
            pkgs.fetchurl {
              url = https://github.com/paulvictor.keys;
              sha256 = "sha256-gMs9btUyKZeY6Gu5VnrQi7cnCreoR+okxraciUb7u7M=";
            };
      in
        [ ghKey ];
  };

  environment.etc."fuse.conf" = {
    text = ''
      user_allow_other
    '';
  };

  services.openssh.authorizedKeysCommand =
    with pkgs;
    let
      script =
        writeShellScript
          "getMyKey"
          "${curl}/bin/curl -L https://github.com/paulvictor.keys";
    in lib.mkDefault (toString script); # Google cloud images may want to override this

}
