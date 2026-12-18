const Mmio = @import("../mmio.zig").Mmio;
const vfio = @import("../vfio/mod.zig");
const Register = @import("registers.zig").Register;
const DeviceError = @import("errors.zig").Error;
const Mac = @import("../net/mac.zig").Mac;

// Ethernet controller is considered non-functional until the software driver successfully loads and
// sets up the hardware.
// Several values in the Device Control Register (CTRL) need to be set upon power up or after an
// Ethernet controller reset for normal operation.

pub const Speed = enum(u2) {
    mbps_10 = 0b00,
    mbps_100 = 0b01,
    mbps_1000 = 0b10,
    _,
};

/// refer to table 13.5. Status Register Bit Description for more info
pub const Status = packed struct(u32) {
    fd: u1, // 0
    lu: u1, // 1
    function_id: u2, // 3:2
    tx_off: u1, // 4
    tbi_mode: u1, // 5
    speed: u2, // 7:6
    asdv: u2, // 9:8
    reserved: u1, // 10
    pci66: u1, // 11
    bus64: u1, // 12
    pcix_mode: u1, // 13
    pci1x_spd: u2, // 15:14
    reserved1: u16, // 31:16
};

pub const Device = struct {
    mmio: Mmio,
    vfio_device: *vfio.Device,

    const Self = @This();

    pub inline fn init(vdev: *vfio.Device) DeviceError!Self {
        // e1000 maps its device registers into bar0
        const base = try vdev.map_region(vfio.RegionIndex.bar0);
        return .{ .mmio = .{ .base = base }, .vfio_device = vdev };
    }

    pub inline fn read_reg(self: *const Self, comptime reg: Register) u32 {
        if (comptime reg.access() == .W)
            @compileError("Cannot read write-only register: " ++ @tagName(reg));

        return self.mmio.read_32(@backingInt(reg));
    }

    pub inline fn write_reg(self: *Self, comptime reg: Register, value: u32) void {
        if (comptime reg.access() == .R)
            @compileError("Cannot write read-only register: " ++ @tagName(reg));

        self.mmio.write_32(@backingInt(reg), value);
    }

    pub inline fn status(self: *const Self) Status {
        return @bitCast(self.read_reg(Register.STATUS));
    }

    // (todo): abstract this into Mac and add validations
    pub inline fn mac(self: *const Self) Mac {
        // Contains the lower 32-bit of the 48-bit Ethernet address.
        const lo: u32 = self.read_reg(Register.RAL);
        // Contains the upper 16 bits of the 48-bit Ethernet address.
        const hi: u16 = @truncate(self.read_reg(Register.RAH));

        return Mac.from_bytes([6]u8{ @truncate(lo), @truncate(lo >> 8), @truncate(lo >> 16), @truncate(lo >> 24), @truncate(hi), @truncate(hi >> 8) });
    }

    pub fn deinit(self: *Self) void {
        self.vfio_device.unmap_region(self.mmio.base);
    }
};
