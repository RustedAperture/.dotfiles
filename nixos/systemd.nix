{
  config,
  pkgs,
  ...
}: let
  monitorsXmlContent = builtins.readFile ./monitors.xml;
in {
  systemd = {
    network = {
      enable = true;
      networks = {
        "20-ethernet" = {
          # Matched by MAC because the PCI-path name (enp7s0/enp8s0) shifts when PCIe devices change.
          matchConfig.PermanentMACAddress = "70:85:c2:fd:1a:ae";
          networkConfig = {
            DHCP = "yes";
            IPv6AcceptRA = true;
          };
          linkConfig.RequiredForOnline = "routable";
        };
      };
    };

    tmpfiles.rules = [
      ''
        f+ /run/gdm/.config/monitors.xml - gdm gdm - ${monitorsXmlContent}
      ''
    ];
  };
}
