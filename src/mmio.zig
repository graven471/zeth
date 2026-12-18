const std = @import("std");

pub const Mmio = struct {
    base: []align(std.heap.page_size_min) volatile u8,

    const Self = @This();

    inline fn read(self: *const Self, offset: usize, comptime T: type) *volatile T {
        comptime {
            if (T != u8 and T != u16 and T != u32 and T != u64)
                @compileError("Invalid MMIO access width");
        }

        std.debug.assert(offset <= self.base.len);
        std.debug.assert(@sizeOf(T) <= self.base.len - offset);
        std.debug.assert(offset % @alignOf(T) == 0);

        return @ptrCast(@alignCast(self.base.ptr + offset));
    }

    pub inline fn read_64(self: *Self, offset: usize) u64 {
        const reg = read(self, offset, u64);
        return reg.*;
    }

    pub inline fn write_64(self: *Self, offset: usize, value: u64) void {
        const reg = read(self, offset, u64);
        reg.* = value;
    }

    pub inline fn read_32(self: *const Self, offset: usize) u32 {
        const reg = read(self, offset, u32);
        return reg.*;
    }

    pub inline fn write_32(self: *Self, offset: usize, value: u32) void {
        const reg = read(self, offset, u32);
        reg.* = value;
    }

    pub inline fn read_16(self: *Self, offset: usize) u16 {
        const reg = read(self, offset, u16);
        return reg.*;
    }

    pub inline fn write_16(self: *Self, offset: usize, value: u16) void {
        const reg = read(self, offset, u16);
        reg.* = value;
    }
};
