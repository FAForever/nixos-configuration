{ config, lib, pkgs, ... }:

{
  imports =
    [
      ./hardware-configuration.nix
      (import ../../common/vswitch.nix {
        id = 4000;
        interface = "eth0";
        prefix = "10.0";
      })
    ];

  # Use GRUB2 as the boot loader.
  # We don't use systemd-boot because GRUB2 has a NixOS module for dual EFI partitions
  boot.loader.systemd-boot.enable = false;

  networking.firewall.enable = lib.mkForce false;

  boot.loader.grub = {
    enable = true;
    efiSupport = true;
    efiInstallAsRemovable = true;
    mirroredBoots = [
      {
       devices = [ "nodev" ];
       path = "/boot1";
      }
      {
       devices = [ "nodev" ];
       path = "/boot2";
      }
    ];
    copyKernels = true;
  };

  networking = {
    hostName = "faftest2";
    hostId = "faf2f4f5";
    usePredictableInterfaceNames = false;
  };

  services.k3s = {
    enable = true;
    extraFlags = let
      external = (builtins.head config.networking.interfaces.eth0.ipv4.addresses).address;
      internal = (builtins.head config.networking.interfaces.vlan4000.ipv4.addresses).address;
    in "--disable traefik --node-ip ${internal} --node-external-ip ${external} --flannel-iface vlan4000 --flannel-backend=vxlan";
  };

  # Preserve the defaults of the installed generation across the upgrade.
  system.stateVersion = "26.05";
  users.users.root.hashedPassword = "!";
  services.openssh.settings.PermitRootLogin = "prohibit-password";
}
