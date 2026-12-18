const std = @import("std");
const zeth = @import("zeth");

pub fn main(_: std.process.Init) !void {
    const bdf = try zeth.pci.Bdf.parse("0000:00:03.0");
    var vdev = try zeth.vfio.Device.open(bdf);
    defer vdev.close();

    var nic = try zeth.e1000.Device.init(&vdev);
    defer nic.deinit();

    const status = nic.status();
    const mac = nic.mac_address();

    std.debug.print(
        \\STATUS:
        \\  fd:          {d}
        \\  lu:          {d}
        \\  function_id: {d}
        \\  tx_off:      {d}
        \\  tbi_mode:    {d}
        \\  speed:       {s}
        \\  asdv:        {d}
        \\  pci66:       {d}
        \\  bus64:       {d}
        \\  pcix_mode:   {d}
        \\  pci1x_spd:   {d}
        \\
    , .{
        status.fd,
        status.lu,
        status.function_id,
        status.tx_off,
        status.tbi_mode,
        @tagName(@as(zeth.e1000.Speed, @fromBackingInt(@intCast(status.speed)))),
        status.asdv,
        status.pci66,
        status.bus64,
        status.pcix_mode,
        status.pci1x_spd,
    });

    std.debug.print(
        "MAC Address: {X:0>2}:{X:0>2}:{X:0>2}:{X:0>2}:{X:0>2}:{X:0>2}\n",
        .{ mac[0], mac[1], mac[2], mac[3], mac[4], mac[5] },
    );
}
