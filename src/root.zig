const std = @import("std");
const vfio = @import("vfio");
const linux = std.os.linux;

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

// PCI address format is: DDDD:BB:DD.F
const BDF_LEN: comptime_int = 12;

const VFIO_CONTAINER_PATH = "/dev/vfio/vfio";

const PCI_DEVICE_PATH_PREFIX = "/sys/bus/pci/devices/";
const IOMMU_GROUP_PATH_SUFFIX = "/iommu_group";

const IOMMU_GROUP_PATH_LEN = PCI_DEVICE_PATH_PREFIX.len +
    BDF_LEN + IOMMU_GROUP_PATH_SUFFIX.len;

const VFIO_GROUP_PATH_CAPACITY = 64;

pub inline fn check_errno(ret: usize) std.posix.UnexpectedError!usize {
    switch (linux.errno(ret)) {
        .SUCCESS => {
            @branchHint(.likely);
            return ret;
        },
        else => |err| return std.posix.unexpectedErrno(err),
    }
}

pub inline fn get_group_path(bdf: *const [BDF_LEN:0]u8, comptime buf_len: usize) VfioError![]u8 {
    var path: [IOMMU_GROUP_PATH_LEN:0]u8 = undefined;

    @memcpy(path[0..PCI_DEVICE_PATH_PREFIX.len], PCI_DEVICE_PATH_PREFIX);
    @memcpy(path[PCI_DEVICE_PATH_PREFIX.len..][0..BDF_LEN], bdf);
    @memcpy(path[PCI_DEVICE_PATH_PREFIX.len + BDF_LEN .. path.len], IOMMU_GROUP_PATH_SUFFIX);
    path[path.len] = 0;

    var group_buf: [buf_len:0]u8 = undefined;

    const group_buf_len = try check_errno(linux.readlink(@as([*:0]const u8, &path), &group_buf, group_buf.len));

    if (group_buf_len == group_buf.len)
        return VfioError.GroupPathTooLong;

    // readlink does not adds null terminator on output buffer
    group_buf[group_buf_len] = 0;

    return group_buf[0..group_buf_len];
}

pub const VfioDevice = struct {
    bdf: *const [BDF_LEN:0]u8,
    vfio_path: [VFIO_GROUP_PATH_CAPACITY]u8,
    container: linux.fd_t,
    group: linux.fd_t,
    device: linux.fd_t,

    const Self = @This();

    pub fn open(bdf: *const [BDF_LEN:0]u8) VfioError!Self {
        // (todo): put this validation code in PCI/bdf.zig
        if (bdf[4] != ':' or bdf[7] != ':' or bdf[10] != '.')
            return VfioError.InvalidBdf;

        if (bdf[8] > '1' or bdf[11] > '7')
            return VfioError.InvalidBdf;

        // every non-delimiter must have hex digit
        inline for (.{ 0, 1, 2, 3, 5, 6, 8, 9, 11 }) |i| {
            if (!std.ascii.isHex(bdf[i]))
                return VfioError.InvalidBdf;
        }

        // open a new container
        const container: linux.fd_t = @intCast(try check_errno(linux.open(VFIO_CONTAINER_PATH, .{ .ACCMODE = .RDWR, .CLOEXEC = true }, 0)));
        errdefer _ = linux.close(container);

        const version = try check_errno(linux.ioctl(@intCast(container), vfio.VFIO_GET_API_VERSION, 0));

        if (version != vfio.VFIO_API_VERSION)
            return VfioError.ApiVersionMismatch;

        // doesn't support the IOMMU driver we want
        if (try check_errno(linux.ioctl(@intCast(container), vfio.VFIO_CHECK_EXTENSION, vfio.VFIO_TYPE1_IOMMU)) == 0)
            return VfioError.UnsupportedIommuType;

        const group_name = try get_group_path(bdf, VFIO_GROUP_PATH_CAPACITY);
        // given: "../../../../kernel/iommu_groups/<group_id>" this return "<group_id>"
        const group_id = std.fs.path.basename(group_name);

        var vfio_buf: [VFIO_GROUP_PATH_CAPACITY]u8 = undefined;
        const vfio_path = try std.mem.printSentinel(&vfio_buf, "/dev/vfio/{s}", .{group_id}, 0);

        const group: linux.fd_t = @intCast(try check_errno(linux.open(vfio_path.ptr, .{ .ACCMODE = .RDWR, .CLOEXEC = true }, 0)));
        errdefer _ = linux.close(group);

        var group_status = vfio.vfio_group_status{ .argsz = @sizeOf(vfio.vfio_group_status), .flags = 0 };

        _ = try check_errno(linux.ioctl(@intCast(group), vfio.VFIO_GROUP_GET_STATUS, @intFromPtr(&group_status)));

        if (group_status.flags & vfio.VFIO_GROUP_FLAGS_VIABLE == 0)
            return VfioError.GroupNotViable;

        // add the group to the container
        _ = try check_errno(linux.ioctl(@intCast(group), vfio.VFIO_GROUP_SET_CONTAINER, @intFromPtr(&container)));

        // enable the IOMMU model we want
        _ = try check_errno(linux.ioctl(@intCast(container), vfio.VFIO_SET_IOMMU, vfio.VFIO_TYPE1_IOMMU));

        // fetch the actual device fd, now we have container, group and device
        const device: linux.fd_t = @intCast(try check_errno(linux.ioctl(@intCast(group), vfio.VFIO_GROUP_GET_DEVICE_FD, @intFromPtr(bdf))));
        errdefer _ = linux.close(device);

        return .{
            .bdf = bdf,
            .vfio_path = vfio_buf,
            .container = container,
            .group = group,
            .device = device,
        };
    }

    // capabilities

    pub fn get_device_info(self: *const Self) VfioError!vfio.struct_vfio_device_info {
        var vfio_device_info = vfio.vfio_device_info{ .argsz = @sizeOf(vfio.vfio_device_info), .cap_offset = 0, .flags = 0, .num_irqs = 0, .num_regions = 0, .pad = 0 };

        _ = try check_errno(linux.ioctl(self.device, vfio.VFIO_DEVICE_GET_INFO, @intFromPtr(&vfio_device_info)));

        return vfio_device_info;
    }

    pub fn get_iommu_info(self: *const Self) VfioError!vfio.struct_vfio_iommu_type1_info {
        var vfio_iommu_info = vfio.vfio_iommu_type1_info{ .argsz = @sizeOf(vfio.vfio_iommu_type1_info), .cap_offset = 0, .flags = 0, .iova_pgsizes = 0, .pad = 0 };

        _ = try check_errno(linux.ioctl(self.container, vfio.VFIO_IOMMU_GET_INFO, @intFromPtr(&vfio_iommu_info)));

        return vfio_iommu_info;
    }

    // PCI regions / BARs
    pub fn get_region_info(self: *const Self, index: u32) VfioError!vfio.struct_vfio_region_info {
        var vfio_region_info = vfio.vfio_region_info{ .argsz = @sizeOf(vfio.vfio_region_info), .index = @intCast(index), .cap_offset = 0, .flags = 0, .offset = 0, .size = 0 };

        _ = try check_errno(linux.ioctl(self.device, vfio.VFIO_DEVICE_GET_REGION_INFO, @intFromPtr(&vfio_region_info)));

        return vfio_region_info;
    }

    // pub fn map_region(self: *const self, index: u32) VfioError![]align(4096) volatile u8;
    // pub fn unmap_region(region: []align(4096) volatile u8) void;

    pub fn close(self: *Self) void {
        _ = linux.close(self.container);
        _ = linux.close(self.group);
        _ = linux.close(self.device);
    }
};

pub fn init() !void {
    var device = try VfioDevice.open("0000:00:03.0");
    defer _ = device.close();
    const device_info = try device.get_device_info();
    const iommu_info = try device.get_iommu_info();
    const bar0 = try device.get_region_info(vfio.VFIO_PCI_BAR0_REGION_INDEX);
    std.debug.print("iommu_info.flags = {d} \n", .{iommu_info.flags});
    std.debug.print("num_irqs = {d}, num_regions = {d}\n", .{ device_info.num_irqs, device_info.num_regions });
    std.debug.print("bar0 info: flags: 0x{x}, size: 0x{x}, offset: 0x{x}\n", .{ bar0.flags, bar0.size, bar0.offset });
}
