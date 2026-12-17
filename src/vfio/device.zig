const std = @import("std");
const linux = std.os.linux;
const c = @import("c");
const errors = @import("errors.zig");
const PciAddress = @import("../pci/mod.zig");

const VFIO_CONTAINER_PATH = "/dev/vfio/vfio";

const PCI_DEVICE_PATH_PREFIX = "/sys/bus/pci/devices/";
const IOMMU_GROUP_PATH_SUFFIX = "/iommu_group";

const IOMMU_GROUP_PATH_LEN = PCI_DEVICE_PATH_PREFIX.len +
    PciAddress.BDF_LEN + IOMMU_GROUP_PATH_SUFFIX.len;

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

inline fn get_group_path(bdf: *const PciAddress.Bdf, comptime buf_len: usize) errors.VfioError![]u8 {
    var path: [IOMMU_GROUP_PATH_LEN:0]u8 = undefined;

    @memcpy(path[0..PCI_DEVICE_PATH_PREFIX.len], PCI_DEVICE_PATH_PREFIX);
    @memcpy(path[PCI_DEVICE_PATH_PREFIX.len..][0..PciAddress.BDF_LEN], bdf.address[0..]);
    @memcpy(path[PCI_DEVICE_PATH_PREFIX.len + PciAddress.BDF_LEN .. path.len], IOMMU_GROUP_PATH_SUFFIX);
    path[path.len] = 0;

    var group_buf: [buf_len:0]u8 = undefined;

    const group_buf_len = try check_errno(linux.readlink(@as([*:0]const u8, &path), &group_buf, group_buf.len));

    if (group_buf_len == group_buf.len)
        return errors.VfioError.GroupPathTooLong;

    // readlink does not adds null terminator on output buffer
    group_buf[group_buf_len] = 0;

    return group_buf[0..group_buf_len];
}

pub const VfioDevice = struct {
    bdf: PciAddress.Bdf,
    vfio_path: [VFIO_GROUP_PATH_CAPACITY]u8,
    container: linux.fd_t,
    group: linux.fd_t,
    device: linux.fd_t,

    const Self = @This();

    pub fn open(bdf: PciAddress.Bdf) errors.VfioError!Self {
        // open a new container
        const container: linux.fd_t = @intCast(try check_errno(linux.open(VFIO_CONTAINER_PATH, .{ .ACCMODE = .RDWR, .CLOEXEC = true }, 0)));
        errdefer _ = linux.close(container);

        const version = try check_errno(linux.ioctl(@intCast(container), c.VFIO_GET_API_VERSION, 0));

        if (version != c.VFIO_API_VERSION)
            return errors.VfioError.ApiVersionMismatch;

        // doesn't support the IOMMU driver we want
        if (try check_errno(linux.ioctl(@intCast(container), c.VFIO_CHECK_EXTENSION, c.VFIO_TYPE1_IOMMU)) == 0)
            return errors.VfioError.UnsupportedIommuType;

        const group_name = try get_group_path(&bdf, VFIO_GROUP_PATH_CAPACITY);
        // given: "../../../../kernel/iommu_groups/<group_id>" this return "<group_id>"
        const group_id = std.fs.path.basename(group_name);

        var vfio_buf: [VFIO_GROUP_PATH_CAPACITY]u8 = undefined;
        const vfio_path = try std.mem.printSentinel(&vfio_buf, "/dev/vfio/{s}", .{group_id}, 0);

        const group: linux.fd_t = @intCast(try check_errno(linux.open(vfio_path.ptr, .{ .ACCMODE = .RDWR, .CLOEXEC = true }, 0)));
        errdefer _ = linux.close(group);

        var group_status = c.vfio_group_status{ .argsz = @sizeOf(c.vfio_group_status), .flags = 0 };

        _ = try check_errno(linux.ioctl(@intCast(group), c.VFIO_GROUP_GET_STATUS, @intFromPtr(&group_status)));

        if (group_status.flags & c.VFIO_GROUP_FLAGS_VIABLE == 0)
            return errors.VfioError.GroupNotViable;

        // add the group to the container
        _ = try check_errno(linux.ioctl(@intCast(group), c.VFIO_GROUP_SET_CONTAINER, @intFromPtr(&container)));

        // enable the IOMMU model we want
        _ = try check_errno(linux.ioctl(@intCast(container), c.VFIO_SET_IOMMU, c.VFIO_TYPE1_IOMMU));

        // fetch the actual device fd, now we have container, group and device
        const device: linux.fd_t = @intCast(try check_errno(linux.ioctl(@intCast(group), c.VFIO_GROUP_GET_DEVICE_FD, @intFromPtr(&bdf.address))));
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

    pub fn get_device_info(self: *const Self) errors.VfioError!c.struct_vfio_device_info {
        var vfio_device_info = c.vfio_device_info{ .argsz = @sizeOf(c.vfio_device_info), .cap_offset = 0, .flags = 0, .num_irqs = 0, .num_regions = 0, .pad = 0 };

        _ = try check_errno(linux.ioctl(self.device, c.VFIO_DEVICE_GET_INFO, @intFromPtr(&vfio_device_info)));

        return vfio_device_info;
    }

    pub fn get_iommu_info(self: *const Self) errors.VfioError!c.struct_vfio_iommu_type1_info {
        var vfio_iommu_info = c.vfio_iommu_type1_info{ .argsz = @sizeOf(c.vfio_iommu_type1_info), .cap_offset = 0, .flags = 0, .iova_pgsizes = 0, .pad = 0 };

        _ = try check_errno(linux.ioctl(self.container, c.VFIO_IOMMU_GET_INFO, @intFromPtr(&vfio_iommu_info)));

        return vfio_iommu_info;
    }

    // PCI regions / BARs
    pub fn get_region_info(self: *const Self, index: u32) errors.VfioError!c.struct_vfio_region_info {
        var vfio_region_info = c.vfio_region_info{ .argsz = @sizeOf(c.vfio_region_info), .index = @intCast(index), .cap_offset = 0, .flags = 0, .offset = 0, .size = 0 };

        _ = try check_errno(linux.ioctl(self.device, c.VFIO_DEVICE_GET_REGION_INFO, @intFromPtr(&vfio_region_info)));

        return vfio_region_info;
    }

    pub fn map_region(self: *const Self, index: u32) errors.VfioError![]align(std.heap.page_size_min) volatile u8 {
        const region = try self.get_region_info(index);

        if (region.flags & c.VFIO_REGION_INFO_FLAG_MMAP == 0)
            return errors.VfioError.BarNotMappable;

        const ptr = try check_errno(linux.mmap(null, @intCast(region.size), .{ .READ = (region.flags & c.VFIO_REGION_INFO_FLAG_READ) != 0, .WRITE = (region.flags & c.VFIO_REGION_INFO_FLAG_WRITE) != 0 }, .{ .TYPE = .SHARED }, self.device, @intCast(region.offset)));

        const base: [*]align(std.heap.page_size_min) volatile u8 = @ptrFromInt(ptr);
        return base[0..@intCast(region.size)];
    }

    pub fn unmap_region(_: *Self, region: []align(std.heap.page_size_min) volatile u8) void {
        _ = linux.munmap(@volatileCast(region.ptr), region.len);
    }

    pub fn close(self: *Self) void {
        _ = linux.close(self.container);
        _ = linux.close(self.group);
        _ = linux.close(self.device);
    }
};
