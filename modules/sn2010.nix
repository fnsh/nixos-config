{ pkgs, lib, ... }:
{
  # Use console
  boot.kernelParams = [ "console=ttyS0,115200n8" ];
  environment.systemPackages = [
    pkgs.mstflint
  ];

  boot.kernelPatches = [
    {
      name = "mlx-config";
      patch = null;

      # https://github.com/Mellanox/hw-mgmt/tree/master#kernel-configuration
      structuredExtraConfig = with lib.kernel; {
        NET_VENDOR_MELLANOX = yes;
        MELLANOX_PLATFORM = yes;
        NET_DEVLINK = yes;
        I2C = yes;
        I2C_BOARDINFO = yes;
        I2C_CHARDEV = module;
        I2C_MUX = module;
        I2C_MUX_REG = module;
        I2C_MUX_MLXCPLD = module;
        REGMAP = yes;
        REGMAP_I2C = yes;
        SYSFS = yes;
        DMI_SYSFS = yes;
        GPIO_SYSFS = yes;
        WATCHDOG_SYSFS = yes;
        IIO_SYSFS_TRIGGER = module;
        NVMEM_SYSFS = yes;
        NVME_HWMON = yes;
        MLXSW_CORE = module;
        MLXSW_CORE_HWMON = yes;
        MLXSW_PCI = module;
        MLXSW_SPECTRUM = module;
        I2C_MLXCPLD = module;
        MLX_PLATFORM = module;
        MLXREG_HOTPLUG = module;
        MLXREG_IO = module;
        MLX_WDT = module;
        MLXREG_LC = module;
        THERMAL = yes;
        THERMAL_HWMON = yes;
        THERMAL_DEFAULT_GOV_STEP_WISE = yes;
        THERMAL_GOV_STEP_WISE = yes;
        PMBUS = module;
        SENSORS_PMBUS = module;
        HWMON = yes;
        SENSORS_MLXREG_FAN = module;
        SENSORS_JC42 = module;
        SENSORS_LM75 = module;
        SENSORS_TMP102 = module;
        SENSORS_TMP421 = module;
        SENSORS_STTS751 = module;
        SENSORS_EMC1403 = module;
        LEDS_MLXREG = module;
        LEDS_TRIGGERS = yes;
        LEDS_TRIGGER_TIMER = module;
        NEW_LEDS = yes;
        LEDS_CLASS = yes;
        EEPROM_AT24 = module;
        GPIOLIB = yes;
        GPIO_GENERIC = module;
        MAX1363 = module;
        SENSORS_TPS53679 = module;
        SENSORS_MP2975 = module;
        SENSORS_MP2888 = module;
        SENSORS_MP2891 = module;
        GPIO_ICH = module;
        LPC_ICH = module;
        CPU_THERMAL = yes;
        X86_PKG_TEMP_THERMAL = module;
        SENSORS_CORETEMP = module;
        INTEL_PCH_THERMAL = module;
        IGB = module;
        IGB_HWMON = yes;
        INOTIFY_USER = yes;
        MFD_CORE = yes;
        MFD_INTEL_LPSS_PCI = yes;
        MFD_INTEL_LPSS = yes;
        SERIAL_8250_DW = yes;
        SERIAL_8250_DETECT_IRQ = yes;
        I2C_SMBUS = module;
        I2C_I801 = module;
        PINCTRL = yes;
        DW_DMAC_PCI = yes;
        TI_ADS1015 = module;
        SENSORS_EMC2305 = module;
        SENSORS_POWR1220 = module;
        PINCTRL_INTEL = yes;
        PINCTRL_CANNONLAKE = module;
        PINCTRL_DENVERTON = module;
        NVSW_SN2201 = module;
        OF = yes;
        I2C_MUX_PCA954x = module;
        I2C_DESIGNWARE_PLATFORM = yes;
        I2C_DESIGNWARE_BAYTRAIL = yes;
        I2C_DESIGNWARE_CORE = yes;
        I2C_DESIGNWARE_PCI = yes;
        GPIO_PCA953X = module;
        SPI_PXA2XX = module;
        THERMAL_NETLINK = yes;
        SENSORS_XDPE152 = module;
        SENSORS_DRIVETEMP = module;
        SENSORS_IIO_HWMON = module;
        SENSORS_LM25066 = module;
        SENSORS_UCD9000 = module;
        SENSORS_UCD9200 = module;
        THERMAL_OF = yes;
        SENSORS_K10TEMP = module;
        SPI_AMD = module;
        PINCTRL_AMD = yes;
        EDAC_AMD64 = module;
        HW_RANDOM_AMD = module;
        AMD_XGBE = module;
        AMD_XGBE_DCB = yes;
        X86_AMD_PLATFORM_DEVICE = yes;
        CPU_SUP_AMD = yes;
        X86_MCE_AMD = yes;
        USB_NET_DRIVERS = module;
        USB_USBNET = module;
        USB_NET_CDCETHER = module;
        HOTPLUG_PCI_PCIE = lib.mkForce no;
        SENSORS_ISL68137 = module;
      };
    }
  ];

  # Retain interface names from driver
  services.udev.extraRules = ''
    SUBSYSTEM=="net", ACTION=="add", DRIVERS=="mlxsw_spectrum*", NAME="sw$attr{phys_port_name}"
  '';
}
