const std = @import("std");
const zeth = @import("zeth");

pub fn main(_: std.process.Init) !void {
    const bdf = try zeth.pci.Bdf.parse("0000:00:03.0");
    var vdev = try zeth.vfio.Device.open(bdf);
    defer vdev.close();

    var nic = try zeth.e1000.Device.init(&vdev);
    defer nic.deinit();

    const status = nic.read_reg(zeth.e1000.Register.STATUS);
    std.debug.print("status = 0x{x}\n", .{status});
}
