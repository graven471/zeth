/// Byte offsets from the MMIO base. Table tags denote entry zero.
pub const Register = enum(u32) {
    /// General, Device Control, R/W
    CTRL = 0x00000,
    /// General, Device Status, R
    STATUS = 0x00008,
    /// General, EEPROM/Flash Control/Data, R/W
    EECD = 0x00010,
    /// General, EEPROM Read (except 82544GC/EI), R/W
    EERD = 0x00014,
    /// General, Extended Device Control, R/W
    CTRL_EXT = 0x00018,
    /// General, Flash Access (82541xx and 82547GI/EI only), R/W
    FLA = 0x0001C,
    /// General, MDI Control, R/W
    MDIC = 0x00020,
    /// General, Flow Control Address Low, R/W
    FCAL = 0x00028,
    /// General, Flow Control Address High, R/W
    FCAH = 0x0002C,
    /// General, Flow Control Type, R/W
    FCT = 0x00030,
    /// General, VLAN EtherType, R/W
    VET = 0x00038,
    /// General, Flow Control Transmit Timer Value, R/W
    FCTTV = 0x00170,
    /// General, Transmit Configuration Word (except 82540EP/EM, 82541xx and 82547GI/EI), R/W
    TXCW = 0x00178,
    /// General, Receive Configuration Word (except 82540EP/EM, 82541xx and 82547GI/EI), R
    RXCW = 0x00180,
    /// General, LED Control (except 82544GC/EI), R/W
    LEDCTL = 0x00E00,

    /// DMA, Packet Buffer Allocation, R/W
    PBA = 0x01000,

    /// Interrupt, Interrupt Cause Read, R
    ICR = 0x000C0,
    /// Interrupt, Interrupt Throttling (except 82544GC/EI), R/W
    ITR = 0x000C4,
    /// Interrupt, Interrupt Cause Set, W
    ICS = 0x000C8,
    /// Interrupt, Interrupt Mask Set/Read, R/W
    IMS = 0x000D0,
    /// Interrupt, Interrupt Mask Clear, W
    IMC = 0x000D8,

    /// Receive, Receive Control, R/W
    RCTL = 0x00100,
    /// Receive, Flow Control Receive Threshold Low, R/W
    FCRTL = 0x02160,
    /// Receive, Flow Control Receive Threshold High, R/W
    FCRTH = 0x02168,
    /// Receive, Receive Descriptor Base Low, R/W
    RDBAL = 0x02800,
    /// Receive, Receive Descriptor Base High, R/W
    RDBAH = 0x02804,
    /// Receive, Receive Descriptor Length, R/W
    RDLEN = 0x02808,
    /// Receive, Receive Descriptor Head, R/W
    RDH = 0x02810,
    /// Receive, Receive Descriptor Tail, R/W
    RDT = 0x02818,
    /// Receive, Receive Delay Timer, R/W
    RDTR = 0x02820,
    /// Receive, Receive Interrupt Absolute Delay Timer (except 82544GC/EI), R/W
    RADV = 0x0282C,
    /// Receive, Receive Small Packet Detect Interrupt (except 82544GC/EI), R/W
    RSRPD = 0x02C00,

    /// Transmit, Transmit Control, R/W
    TCTL = 0x00400,
    /// Transmit, Transmit IPG, R/W
    TIPG = 0x00410,
    /// Transmit, Adaptive IFS Throttle (AIT), R/W
    AIFS = 0x00458,
    /// Transmit, Transmit Descriptor Base Low, R/W
    TDBAL = 0x03800,
    /// Transmit, Transmit Descriptor Base High, R/W
    TDBAH = 0x03804,
    /// Transmit, Transmit Descriptor Length, R/W
    TDLEN = 0x03808,
    /// Transmit, Transmit Descriptor Head, R/W
    TDH = 0x03810,
    /// Transmit, Transmit Descriptor Tail, R/W
    TDT = 0x03818,
    /// Transmit, Transmit Interrupt Delay Value, R/W
    TIDV = 0x03820,

    /// TX DMA, TX DMA Control (82544GC/EI only), R/W
    TXDMAC = 0x03000,
    /// TX DMA, Transmit Descriptor Control, R/W
    TXDCTL = 0x03828,
    /// TX DMA, Transmit Absolute Interrupt Delay Timer (except 82544GC/EI), R/W
    TADV = 0x0382C,
    /// TX DMA, TCP Segmentation Pad and Threshold, R/W
    TSPMT = 0x03830,

    /// RX DMA, Receive Descriptor Control, R/W
    RXDCTL = 0x02828,
    /// RX DMA, Receive Checksum Control, R/W
    RXCSUM = 0x05000,

    /// Receive, Multicast Table Array (0..127, stride 4), R/W
    MTA = 0x05200,
    /// Receive, Receive Address Low (0..15, stride 8), R/W
    RAL = 0x05400,
    /// Receive, Receive Address High (0..15, stride 8), R/W
    RAH = 0x05404,
    /// Receive, VLAN Filter Table Array (0..127, stride 4, except 82541ER), R/W
    VFTA = 0x05600,

    /// Wakeup, Wakeup Control, R/W
    WUC = 0x05800,
    /// Wakeup, Wakeup Filter Control, R/W
    WUFC = 0x05808,
    /// Wakeup, Wakeup Status, R
    WUS = 0x05810,
    /// Wakeup, IP Address Valid, R/W
    IPAV = 0x05838,
    /// Wakeup, IPv4 Address Table (IPAT on 82544GC/EI, through 0x05858), R/W
    IP4AT = 0x05840,
    /// Wakeup, IPv6 Address Table (through 0x0588C) (except 82544GC/EI), R/W
    IP6AT = 0x05880,
    /// Wakeup, Wakeup Packet Length, R/W
    WUPL = 0x05900,
    /// Wakeup, Wakeup Packet Memory (through 0x05A7C), R/W
    WUPM = 0x05A00,
    /// Wakeup, Flexible Filter Length Table (through 0x05F18), R/W
    FFLT = 0x05F00,
    /// Wakeup, Flexible Filter Mask Table (through 0x093F8), R/W
    FFMT = 0x09000,
    /// Wakeup, Flexible Filter Value Table (through 0x09BF8), R/W
    FFVT = 0x09800,

    /// Statistics, CRC Error Count, R
    CRCERRS = 0x04000,
    /// Statistics, Alignment Error Count, R
    ALGNERRC = 0x04004,
    /// Statistics, Symbol Error Count, R
    SYMERRS = 0x04008,
    /// Statistics, RX Error Count, R
    RXERRC = 0x0400C,
    /// Statistics, Missed Packets Count, R
    MPC = 0x04010,
    /// Statistics, Single Collision Count, R
    SCC = 0x04014,
    /// Statistics, Excessive Collisions Count, R
    ECOL = 0x04018,
    /// Statistics, Multiple Collision Count, R
    MCC = 0x0401C,
    /// Statistics, Late Collisions Count, R
    LATECOL = 0x04020,
    /// Statistics, Collision Count, R
    COLC = 0x04028,
    /// Statistics, Defer Count, R
    DC = 0x04030,
    /// Statistics, Transmit Without Carrier Sense, R
    TNCRS = 0x04034,
    /// Statistics, Sequence Error Count, R
    SEC = 0x04038,
    /// Statistics, Carrier Extension Error Count, R
    CEXTERR = 0x0403C,
    /// Statistics, Receive Length Error Count, R
    RLEC = 0x04040,
    /// Statistics, XON Received Count, R
    XONRXC = 0x04048,
    /// Statistics, XON Transmitted Count, R
    XONTXC = 0x0404C,
    /// Statistics, XOFF Received Count, R
    XOFFRXC = 0x04050,

    const Self = @This();
    pub const Access = enum { R, W, RW };

    pub fn access(comptime self: Self) Access {
        return switch (self) {
            .STATUS,
            .RXCW,
            .ICR,
            .WUS,
            .CRCERRS,
            .ALGNERRC,
            .SYMERRS,
            .RXERRC,
            .MPC,
            .SCC,
            .ECOL,
            .MCC,
            .LATECOL,
            .COLC,
            .DC,
            .TNCRS,
            .SEC,
            .CEXTERR,
            .RLEC,
            .XONRXC,
            .XONTXC,
            .XOFFRXC,
            => .R,
            .ICS, .IMC => .W,
            .CTRL,
            .EECD,
            .EERD,
            .CTRL_EXT,
            .FLA,
            .MDIC,
            .FCAL,
            .FCAH,
            .FCT,
            .VET,
            .FCTTV,
            .TXCW,
            .LEDCTL,
            .PBA,
            .ITR,
            .IMS,
            .RCTL,
            .FCRTL,
            .FCRTH,
            .RDBAL,
            .RDBAH,
            .RDLEN,
            .RDH,
            .RDT,
            .RDTR,
            .RADV,
            .RSRPD,
            .TCTL,
            .TIPG,
            .AIFS,
            .TDBAL,
            .TDBAH,
            .TDLEN,
            .TDH,
            .TDT,
            .TIDV,
            .TXDMAC,
            .TXDCTL,
            .TADV,
            .TSPMT,
            .RXDCTL,
            .RXCSUM,
            .MTA,
            .RAL,
            .RAH,
            .VFTA,
            .WUC,
            .WUFC,
            .IPAV,
            .IP4AT,
            .IP6AT,
            .WUPL,
            .WUPM,
            .FFLT,
            .FFMT,
            .FFVT,
            => .RW,
        };
    }
};
