{ ... }: {
  flake.nixosModules.ryzen-undervolt = { config, ... }: {
    hardware.cpu.amd.ryzen-smu.enable = true;

    systemd.services.ryzen-undervolt = {
      description = "Set 5800X3D Curve Optimizer to -30";
      wantedBy = [ "multi-user.target" ];
      after = [ "systemd-modules-load.service" ];
      serviceConfig.Type = "oneshot";
      script = builtins.readFile ./undervolt.sh;
    };

    # Reapply after suspend
    powerManagement.resumeCommands = ''
      ${config.systemd.package}/bin/systemctl restart ryzen-undervolt.service
    '';
  };
}