{
  description = "FAForever NixOS hosts";

  inputs = {
    self.submodules = true;
    srvos.url = "github:nix-community/srvos";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable-small";
  };

  outputs = { self, nixpkgs, srvos }:
    let
      host = name: machine: nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          srvos.nixosModules.server
          ./common/configuration.nix
          ./secrets/users.nix
          (./machines + "/${machine}/configuration.nix")
          (./secrets + "/${name}.nix")
        ];
      };
    in {
      nixosConfigurations = {
        fafprod3 = host "fafprod3" "prod3";
        faftest2 = host "faftest2" "test2";
        test1 = host "faftest1" "test1";
      };
    };
}
