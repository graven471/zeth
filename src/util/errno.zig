const std = @import("std");

pub inline fn check(ret: usize) std.posix.UnexpectedError!usize {
    switch (std.os.linux.errno(ret)) {
        .SUCCESS => {
            @branchHint(.likely);
            return ret;
        },
        else => |err| return std.posix.unexpectedErrno(err),
    }
}
