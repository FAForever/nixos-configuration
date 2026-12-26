# The two FAF vSwitches use a /24 link and route the enclosing /16.
{ id, interface, prefix }:
let
  vlan = "vlan${toString id}";
in {
  networking.vlans.${vlan} = { inherit id interface; };
  networking.interfaces.${vlan} = {
    useDHCP = false;
    mtu = 1400;
    ipv4.addresses = [ { address = "${prefix}.1.2"; prefixLength = 24; } ];
    ipv4.routes = [ {
      address = "${prefix}.0.0";
      prefixLength = 16;
      via = "${prefix}.1.1";
    } ];
  };
}
