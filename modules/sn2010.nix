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

        MLXSW_CORE = yes;
        MLXSW_CORE_HWMON = yes;
        MLXSW_CORE_THERMAL = yes;

        MLXSW_I2C = yes;
        MLXSW_PCI = yes;
        # MLXSW_SPECTRUM = yes; What?

        I2C_MLXCPLD = yes;
        MLX_PLATFORM = yes;
        MLXREG_HOTPLUG = yes;
        MLXREG_IO = yes;
        MLX_WDT = yes;
        MLXREG_LC = yes;
        # I2C_MUX_MLXCPLD = yes;
        SENSORS_MLXREG_FAN = yes;
        LEDS_MLXREG = yes;
        LEDS_MLXCPLD = yes;


        NET_IPIP=module;
        NET_IPGRE_DEMUX=module;
        NET_IPGRE=module;
        IPV6_GRE=module;
        IP_MROUTE_MULTIPLE_TABLES=yes;
        IP_MULTIPLE_TABLES=yes;
        IPV6_MULTIPLE_TABLES=yes;
        BRIDGE=module;
        VLAN_8021Q=module;
        BRIDGE_VLAN_FILTERING=yes;
        BRIDGE_IGMP_SNOOPING=yes;
        NET_SWITCHDEV=yes;
        MLXSW_MINIMAL=yes;
        MLXSW_SPECTRUM=module;
        MLXSW_SPECTRUM_DCB=yes;
        NET_SCH_PRIO=module;
        NET_SCH_RED=module;
        NET_SCH_INGRESS=module;
        NET_CLS=yes;
        NET_CLS_ACT=yes;
        NET_CLS_MATCHALL=module;
        NET_ACT_GACT=module;
        NET_ACT_MIRRED=module;
        NET_ACT_SAMPLE=module;
        NET_ACT_VLAN=module;
        NET_L3_MASTER_DEV=yes;
        NET_VRF=module;
       
        NET_DEVLINK = yes;
        I2C = yes;
        I2C_BOARDINFO = yes;
        I2C_CHARDEV = module;
        I2C_MUX = module;
        I2C_MUX_REG = module;
        REGMAP = yes;
        REGMAP_I2C = yes;
        SYSFS = yes;
        DMI_SYSFS = yes;
        GPIO_SYSFS = yes;
        WATCHDOG_SYSFS = yes;
        IIO_SYSFS_TRIGGER = module;
        NVMEM_SYSFS = yes;
        NVME_HWMON = yes;
        THERMAL = yes;
        THERMAL_HWMON = yes;
        THERMAL_DEFAULT_GOV_STEP_WISE = yes;
        THERMAL_GOV_STEP_WISE = yes;
        PMBUS = module;
        SENSORS_PMBUS = module;
        HWMON = yes;
        SENSORS_JC42 = module;
        SENSORS_LM75 = module;
        SENSORS_TMP102 = module;
        SENSORS_TMP421 = module;
        SENSORS_STTS751 = module;
        SENSORS_EMC1403 = module;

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
