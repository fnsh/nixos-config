{ ... }:
{
  imports = [
    # ./kernel.nix
    ./disko.nix
  ];

  config = {
    boot.kernelParams = [ "console=ttyS0,115200n8" ];

    boot.initrd.availableKernelModules = [
      "ehci_pci"
      "ahci"
      "usb_storage"
      "usbhid"
      "sd_mod"
    ];

    # Retain interface names from driver
    services.udev.extraRules = ''
      SUBSYSTEM=="net", ACTION=="add", DRIVERS=="mlxsw_spectrum*", NAME="sw$attr{phys_port_name}"
    '';
  };
}
