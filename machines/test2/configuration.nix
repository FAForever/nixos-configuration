{ config, lib, pkgs, ... }:

{
  imports =
    [
      ./hardware-configuration.nix
    ];

  # Use GRUB2 as the boot loader.
  # We don't use systemd-boot because GRUB2 has a NixOS module for dual EFI partitions
  boot.loader.systemd-boot.enable = false;

  networking.firewall.enable = lib.mkForce false;

  #virtualisation.docker.enable = lib.mkForce false;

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

  # Preserve the defaults of the installed generation across the upgrade.
  system.stateVersion = "26.05";
  users.users.root.hashedPassword = "!";
  services.openssh.settings.PermitRootLogin = "prohibit-password";
}
