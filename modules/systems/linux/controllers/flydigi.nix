# Flydigi controller udev rules + Windows Space Station VM helper - Linux system module
{ lib, pkgs, ... }@args:

lib.my.mkSystemModuleV2 args {
  namespace = "linux";
  description = "Flydigi controller udev rules and Space Station Windows VM helper";

  extraOptions = {
    vendorIds = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "37d7" ];
      description = "USB Vendor IDs for Flydigi controllers";
    };

    usbPassthrough = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            vendorId = lib.mkOption {
              type = lib.types.str;
              description = "Hex USB Vendor ID (without 0x prefix)";
            };
            productId = lib.mkOption {
              type = lib.types.str;
              description = "Hex USB Product ID (without 0x prefix)";
            };
          };
        }
      );
      default = [
        {
          vendorId = "37d7";
          productId = "2501"; # Flydigi APEX5 Wireless
        }
        {
          vendorId = "37d7";
          productId = "6001"; # Flydigi CD2 dock
        }
      ];
      description = "USB devices passed through to the Flydigi Space Station Windows VM";
    };
  };

  module =
    cfg:
    let
      qemuUsbArgs = lib.concatStringsSep " " (
        map (d: "-device usb-host,vendorid=0x${d.vendorId},productid=0x${d.productId}") cfg.usbPassthrough
      );

      composeFile = pkgs.writeText "flydigi-windows-compose.yml" ''
        services:
          windows:
            image: dockurr/windows
            container_name: windows
            environment:
              VERSION: "11"
              RAM_SIZE: "4G"
              CPU_CORES: "4"
              ARGUMENTS: "${qemuUsbArgs}"
            devices:
              - /dev/kvm
              - /dev/net/tun
            device_cgroup_rules:
              - "c 189:* rwm"
            cap_add:
              - NET_ADMIN
            dns:
              - 1.1.1.1
              - 8.8.8.8
            ports:
              - 8006:8006
              - 3389:3389/tcp
            volumes:
              - ./windows-data:/storage
              - ./shared:/shared
              - /dev/bus/usb:/dev/bus/usb
            stop_grace_period: 2m
      '';

      flydigiVm = pkgs.writeShellApplication {
        name = "flydigi-vm";
        text = ''
          set -euo pipefail
          vm_dir="''${FLYDIGI_VM_DIR:-$HOME/vms/windows}"
          mkdir -p "$vm_dir/shared"
          install -m 0644 "${composeFile}" "$vm_dir/docker-compose.yml"
          cd "$vm_dir"

          cmd="''${1:-up}"
          shift || true

          case "$cmd" in
            up)
              docker compose up -d "$@"
              echo "Flydigi Windows VM running: http://localhost:8006"
              printf 'Shared folder (%s): %s/shared\n' '\\host.lan\Data' "$vm_dir"
              ;;
            down|stop|restart|ps)
              docker compose "$cmd" "$@"
              ;;
            logs)
              docker compose logs -f "$@"
              ;;
            *)
              echo "Usage: flydigi-vm [up|down|stop|restart|logs|ps]" >&2
              exit 1
              ;;
          esac
        '';
      };
    in
    {
      # Must run before 73-seat-late.rules so TAG+="uaccess" actually applies the user ACL
      # (services.udev.extraRules writes to 99-local.rules, which is too late for uaccess).
      services.udev.packages = [
        (pkgs.writeTextDir "etc/udev/rules.d/70-flydigi.rules" (
          lib.concatStringsSep "\n" (
            map (vid: ''
              # Flydigi controllers (WebUSB + WebHID)
              SUBSYSTEM=="usb", ATTR{idVendor}=="${vid}", TAG+="uaccess", MODE="0660"
              SUBSYSTEM=="hidraw", KERNEL=="hidraw*", ATTRS{idVendor}=="${vid}", TAG+="uaccess", MODE="0660"
            '') cfg.vendorIds
          )
        ))
      ];

      environment.systemPackages = [ flydigiVm ];
    };
}
