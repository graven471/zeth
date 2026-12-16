const std = @import("std");
const vfio = @import("vfio");

pub fn init() !void {
    const container = vfio.open(@as([*:0]const u8, "/dev/vfio/vfio"), vfio.O_RDWR);

    if (container < 0)
        return error.VfioOpenFailed;

    defer _ = vfio.close(container);

    const version = vfio.ioctl(container, vfio.VFIO_GET_API_VERSION);

    if (version != vfio.VFIO_API_VERSION)
        return error.VfioApiMismatch;

    // whether the VFIO container supports the TYPE 1 IOMMU backend.
    const ret = vfio.ioctl(container, vfio.VFIO_CHECK_EXTENSION, vfio.VFIO_TYPE1_IOMMU);

    if (ret < 0)
        return error.VfioIoctlFailed;

    if (ret == 0)
        return error.VfioIommuNotSupported;

    // e1000 is in group 3
    const group = vfio.open(@as([*:0]const u8, "/dev/vfio/3"), vfio.O_RDWR);
    defer vfio.close(group);

    if (group < 0)
        return error.VfioOpenFailed;

    // test the group is viable and available
    var group_status = vfio.vfio_group_status{ .argsz = @sizeOf(vfio.vfio_group_status), .flags = 0 };

    if (vfio.ioctl(group, vfio.VFIO_GROUP_GET_STATUS, &group_status) < 0)
        return error.VfioGroupStatusFailed;

    if ((group_status.flags & vfio.VFIO_GROUP_FLAGS_VIABLE) == 0)
        return error.VfioGroupNotViable;

    // add the group to the container
    if (vfio.ioctl(group, vfio.VFIO_GROUP_SET_CONTAINER, &container) < 0)
        return error.VfioGroupToContainerFailed;

    // enable the IOMMU model we want
    if (vfio.ioctl(container, vfio.VFIO_SET_IOMMU, vfio.VFIO_TYPE1_IOMMU) < 0)
        return error.VfioSetIOMMUFailed;

    var iommu_info = vfio.vfio_iommu_type1_info{ .argsz = @sizeOf(vfio.vfio_iommu_type1_info), .cap_offset = 0, .flags = 0, .iova_pgsizes = 0, .pad = 0 };

    // get addition IOMMU info
    if (vfio.ioctl(container, vfio.VFIO_IOMMU_GET_INFO, &iommu_info) < 0)
        return error.VfioIOMMUGetInfoFailed;

    // e1000 is 00:03.0
    const device = vfio.ioctl(group, vfio.VFIO_GROUP_GET_DEVICE_FD, @as([*:0]const u8, "0000:00:03.0"));

    if (device < 0)
        return error.VfioGetDeviceFailed;

    var device_info = vfio.struct_vfio_device_info{ .argsz = @sizeOf(vfio.vfio_device_info), .cap_offset = 0, .flags = 0, .num_irqs = 0, .num_regions = 0, .pad = 0 };

    // test and setup device
    if (vfio.ioctl(device, vfio.VFIO_DEVICE_GET_INFO, &device_info) < 0)
        return error.VfioGetDeviceInfoFailed;

    std.debug.print("VFIO API version: {d} iova_pg_sizes: {d}, group_flags: {d}, device_flags: {d} device_num_regions: {}\n", .{ version, iommu_info.iova_pgsizes, group_status.flags, device_info.flags, device_info.num_regions });

    for (0..device_info.num_regions) |i| {
        if (i == vfio.VFIO_PCI_VGA_REGION_INDEX)
            continue;

        var vfio_region_info = vfio.struct_vfio_region_info{ .argsz = @sizeOf(vfio.vfio_region_info), .cap_offset = 0, .flags = 0, .index = @intCast(i), .offset = 0, .size = 0 };

        if (vfio.ioctl(device, vfio.VFIO_DEVICE_GET_REGION_INFO, &vfio_region_info) < 0)
            return error.VfioGetRegionInfoFailed;

        std.debug.print(
            "Region {d}: size=0x{x}, offset=0x{x}, flags=0x{x}\n",
            .{
                vfio_region_info.index,
                vfio_region_info.size,
                vfio_region_info.offset,
                vfio_region_info.flags,
            },
        );
    }
}
