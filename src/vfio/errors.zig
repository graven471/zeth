const std = @import("std");

pub const VfioError = error{
    // PCI device discovery
    InvalidBdf,
    DeviceNotFound,
    IommuGroupNotFound,
    InvalidGroupId,
    DeviceNotBoundToVfio,

    // VFIO initialization
    ContainerOpenFailed,
    GroupOpenFailed,
    GroupPathTooLong,
    DeviceOpenFailed,
    ApiVersionMismatch,
    UnsupportedIommuType,
    GroupNotViable,
    GroupAttachFailed,
    IommuSetupFailed,

    // Device regions and MMIO
    DeviceInfoFailed,
    RegionInfoFailed,
    InvalidBarIndex,
    BarNotImplemented,
    BarNotMappable,
    BarMappingFailed,
    InvalidOffset,
    UnalignedAccess,
    OutOfBounds,

    // DMA
    DmaMappingFailed,
    DmaUnmappingFailed,
    InvalidIova,
    InvalidAlignment,
    InvalidMappingSize,

    // Interrupts
    IrqInfoFailed,
    InvalidIrqIndex,
    EventFdCreationFailed,
    IrqSetupFailed,

    // Device management
    ResetNotSupported,
    DeviceResetFailed,

    // System resources
    PermissionDenied,
    OutOfMemory,
    PathTooLong,
    IoctlFailed,
} || std.posix.UnexpectedError || std.mem.PrintError;
