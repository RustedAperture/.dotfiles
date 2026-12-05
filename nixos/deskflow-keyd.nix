{
  config,
  pkgs,
  ...
}: let
  # Must match [log] file in ~/.config/Deskflow/Deskflow.conf, with toFile=true.
  logFile = "${config.users.users.cameron.home}/.local/state/deskflow.log";
  linuxScreen = "nixos";

  # keyd remaps Super+C/V before Deskflow sees them, so the Mac would get
  # Ctrl/Shift+Insert. Pass Super+C/V through while the cursor is on another screen.
  watcher = pkgs.writeShellApplication {
    name = "deskflow-keyd";
    runtimeInputs = [pkgs.coreutils config.services.keyd.package];
    text = ''
      keyd bind reset
      tail -n0 -F ${pkgs.lib.escapeShellArg logFile} 2>/dev/null | while IFS= read -r line; do
        case "$line" in
          *'switch from "${linuxScreen}" to '*) keyd bind 'meta.c=M-c' 'meta.v=M-v' ;;
          *'switch from '*' to "${linuxScreen}" '*) keyd bind reset ;;
        esac
      done
    '';
  };
in {
  # A system service because keyd's socket is root-only. A `keyd` group would open
  # it to users, but keyd then calls setgid, which its sandboxed unit forbids.
  systemd.services.deskflow-keyd = {
    description = "Pause keyd copy/paste remap while Deskflow is on another screen";
    after = ["keyd.service"];
    bindsTo = ["keyd.service"];
    wantedBy = ["keyd.service"];
    serviceConfig = {
      ExecStart = "${watcher}/bin/deskflow-keyd";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
