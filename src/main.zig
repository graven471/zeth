const std = @import("std");

const e1000 = @import("e1000");

pub fn main(init: std.process.Init) !void {
    _ = init;
    try e1000.init();
}
