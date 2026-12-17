const std = @import("std");

// PCI address format is: DDDD:BB:DD.F
pub const BDF_LEN: comptime_int = 12;

pub const Bdf = struct {
    address: [BDF_LEN:0]u8,

    const Self = @This();

    pub fn parse(address: *const [BDF_LEN:0]u8) error{invalidBdf}!Self {
        if (address[4] != ':' or address[7] != ':' or address[10] != '.')
            return error.invalidBdf;

        if (address[8] > '1' or address[11] > '7')
            return error.invalidBdf;

        inline for (.{ 0, 1, 2, 3, 5, 6, 8, 9, 11 }) |i| {
            if (!std.ascii.isHex(address[i]))
                return error.invalidBdf;
        }

        return .{
            .address = address.*,
        };
    }
};
