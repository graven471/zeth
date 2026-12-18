// IEEE 802 MAC address
// IEEE-Administered organizational identifiers: OUI and CID
// The IEEE Registration Authority (IEEE RA) assigns globally unique identifiers to
// organizations. Two types of identifier– the 24-bit Organizationally Unique
// Identifier (OUI) and the 24-bit Company ID (CID)– are related to each other in
// that they come from the same 24-bit space but fall in different subspaces, as
// distinguished by a particular bit known as the X bit, as shown in Table 1. The
// X bit location is shown in Figure 1. Each assigned OUI and CID and is unique
// with respect to all assigned OUIs and CIDs
// X bit            identifier
// 0                   OUI
// 1                   CID
// The least and second least significant bits of Octet 0 are designated the M bit and X bit,
// respectively. In the OUI, both the M and X bit have the value 0.
// in short first half (OUI) identifies the manufacturer/vendor
// second half assigned by the manufacturer to distinguish the specific interface.

const std = @import("std");

pub const Mac = struct {
    bytes: [6]u8,

    const Self = @This();

    pub inline fn from_bytes(bytes: [6]u8) Self {
        return .{ .bytes = bytes };
    }

    pub fn parse(str: []const u8) error{InvalidMac}!Self {
        // format is AA:BB:CC:DD:EE:FF
        if (str.len < 17)
            return error.InvalidMac;

        if (str[2] != ':' or str[5] != ':' or str[8] != ':' or str[11] != ':' or str[14] != ':')
            return error.InvalidMac;

        var it = std.mem.splitScalar(u8, str, ':');

        var bytes: [6]u8 = undefined;

        for (&bytes) |*byte| {
            const octet = it.next() orelse return error.InvalidMac;
            byte.* = std.fmt.parseInt(u8, octet, 16) catch return error.InvalidMac;
        }

        if (it.next() != null) return error.InvalidMac;

        return .{ .bytes = bytes };
    }

    pub inline fn to_bytes(self: *const Self) [6]u8 {
        return self.bytes;
    }

    pub inline fn to_string(self: *const Self) [17]u8 {
        var buf: [17]u8 = undefined;
        _ = std.mem.print(&buf, "{X:0>2}:{X:0>2}:{X:0>2}:{X:0>2}:{X:0>2}:{X:0>2}", .{ self.bytes[0], self.bytes[1], self.bytes[2], self.bytes[3], self.bytes[4], self.bytes[5] }) catch unreachable;
        return buf;
    }

    pub inline fn is_locally_administered(self: *const Self) bool {
        return (self.bytes[0] & 0x02) != 0;
    }

    pub inline fn is_unicast(self: *const Self) bool {
        return (self.bytes[0] & 0x01) == 0;
    }

    pub inline fn is_multicast(self: *const Self) bool {
        return !self.is_unicast();
    }

    pub fn format(self: Self, writer: *std.Io.Writer) std.Io.Writer.Error!void {
        for (self.bytes, 0..) |byte, i| {
            if (i != 0) try writer.writeByte(':');
            try writer.print("{X:0>2}", .{byte});
        }
    }
};
