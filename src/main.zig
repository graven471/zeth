const std = @import("std");
const zeth = @import("zeth");

pub fn main(_: std.process.Init) !void {
    const bdf = try zeth.pci.Bdf.parse("0000:00:03.0");
    var vdev = try zeth.vfio.Device.open(bdf);
    defer vdev.close();

    const mmio = try vdev.map_region(zeth.vfio.RegionIndex.bar0);
    defer vdev.unmap_region(mmio);
}
