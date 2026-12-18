const VfioError = @import("../vfio/mod.zig").Error;

pub const Error = error{
    UnsupportedDevice,
    InvalidBar,
    ResetTimeout,
    EepromTimeout,
    InvalidMacAddress,
} || VfioError;
