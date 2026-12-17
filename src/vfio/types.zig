const c = @import("c");

pub const RegionIndex = enum(u32) {
    bar0 = c.VFIO_PCI_BAR0_REGION_INDEX,
    bar1 = c.VFIO_PCI_BAR1_REGION_INDEX,
    bar2 = c.VFIO_PCI_BAR2_REGION_INDEX,
    bar3 = c.VFIO_PCI_BAR3_REGION_INDEX,
    bar4 = c.VFIO_PCI_BAR4_REGION_INDEX,
    bar5 = c.VFIO_PCI_BAR5_REGION_INDEX,
    rom = c.VFIO_PCI_ROM_REGION_INDEX,
    config = c.VFIO_PCI_CONFIG_REGION_INDEX,
    vga = c.VFIO_PCI_VGA_REGION_INDEX,
    _,
};

pub const IrqIndex = enum(u32) {
    intx = c.VFIO_PCI_INTX_IRQ_INDEX,
    msi = c.VFIO_PCI_MSI_IRQ_INDEX,
    msix = c.VFIO_PCI_MSIX_IRQ_INDEX,
    err = c.VFIO_PCI_ERR_IRQ_INDEX,
    req = c.VFIO_PCI_REQ_IRQ_INDEX,
    _,
};
