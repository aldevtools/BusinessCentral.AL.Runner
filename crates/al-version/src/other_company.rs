//! What a sweep of "My Company", the other company of the corpus CI database (W1), found per version (al-runner issue 12177,
//! assumption `other-company-empty-tables`; al-vm `companies/corpus_other_company.rs` serves it): which per-company normal
//! tables were there to be looked at, and which of them held rows. 27.5, 28.5 and 29.0 each have their own answer, out of
//! 1,375, 1,392 and 1,404 tables. Another version, also another minor, takes the sweep of the nearest measured one
//! (ADR-046 amendment 13).
//!
//! Source of the lists: open corpus PR 3181, codeunit "LT OC Company Table Tests". The tables with rows are the list its
//! sweep asserts. The tables looked at are the per-company normal tables that the five Microsoft apps of the measured builds
//! declare; the test below compares their number with the number the sweep counted. Every corpus bump sweeps them again.
//!
//! Entry point: `other_company_tables`.

use crate::Target;
use crate::inherit::{Key, Resolved, Span, resolve};

/// What the sweep of one version found.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct OtherCompanyTables {
    /// The tables with rows.
    with_rows: &'static [u32],
    /// The tables of [`SINGLE`] and [`RANGES`] that the database of this version does not have.
    not_there: &'static [u32],
}

impl OtherCompanyTables {
    /// Whether the sweep looked at table `id`. A table of another country, or one a later minor adds, is `false`.
    pub fn looked_at(&self, id: u32) -> bool {
        let in_a_sweep = SINGLE.contains(&id) || RANGES.chunks(2).any(|r| (r[0]..=r[1]).contains(&id));
        in_a_sweep && !self.not_there.contains(&id)
    }

    /// Whether the sweep looked at table `id` and found no row.
    pub fn found_empty(&self, id: u32) -> bool {
        self.looked_at(id) && !self.with_rows.contains(&id)
    }
}

/// What the sweep of the target's version found. A version without a sweep of its own takes the one of the nearest
/// measured version, which the caller marks (`al_builtins::assumptions::inherited_in`). `None` for no target.
pub fn other_company_tables(target: Option<&Target>) -> Option<Resolved<OtherCompanyTables>> {
    const TABLE: &[(Span, OtherCompanyTables)] = &[
        (
            Span::minor(27, 5),
            OtherCompanyTables {
                with_rows: &[
                    77, 471, 472, 1222, 1223, 1224, 1225, 1227, 1237, 1505, 1990, 3712, 3900, 3901, 3903, 3905, 9701,
                ],
                not_there: &[
                    57, 444, 1008, 5140, 5310, 5610, 5817, 5819, 6316, 6317, 6840, 6841, 6845, 7013, 7121, 7122, 7160,
                    7507, 8360, 8361, 8362, 8363, 8364, 8371, 8372, 8373, 8374, 8375, 8390, 8391, 8395,
                ],
            },
        ),
        (
            Span::minor(28, 5),
            OtherCompanyTables {
                with_rows: &[
                    61, 77, 308, 309, 471, 472, 1222, 1223, 1224, 1225, 1227, 1237, 1505, 1990, 3712, 3900, 3901, 3903,
                    3905, 9701, 130452, 130454,
                ],
                not_there: &[
                    57, 290, 444, 1008, 5140, 6418, 6840, 6841, 6845, 8371, 8372, 8373, 8374, 8375,
                ],
            },
        ),
        (
            Span::minor(29, 0),
            OtherCompanyTables {
                with_rows: &[
                    61, 77, 244, 245, 308, 309, 471, 472, 1222, 1223, 1224, 1225, 1227, 1237, 1505, 1990, 3712, 3900,
                    3901, 3903, 3905, 9701, 130452, 130454, 99000765,
                ],
                not_there: &[290, 6418],
            },
        ),
    ];
    Some(resolve(TABLE, Key::of(target?, 0)))
}

/// The tables one of the three sweeps looked at whose neighbor ids none of them has. With [`RANGES`]: 1,406 tables.
const SINGLE: &[u32] = &[
    21, 27, 54, 57, 77, 138, 140, 152, 156, 160, 167, 189, 197, 264, 390, 450, 474, 477, 532, 570, 572, 589, 710, 737,
    760, 777, 780, 806, 823, 832, 852, 856, 869, 880, 983, 1034, 1060, 1140, 1150, 1170, 1173, 1200, 1249, 1265, 1275,
    1280, 1284, 1299, 1302, 1304, 1306, 1315, 1328, 1366, 1431, 1458, 1470, 1550, 1606, 1612, 1615, 1620, 1626, 1650,
    1750, 1804, 1806, 1900, 2004, 2114, 2119, 2121, 2224, 2509, 2587, 2673, 2711, 3712, 3905, 4151, 4690, 5113, 5140,
    5196, 5310, 5320, 5370, 5380, 5384, 5387, 5395, 5430, 5433, 5447, 5466, 5468, 5475, 5477, 5480, 5488, 5499, 5502,
    5520, 5525, 5555, 5557, 5777, 5790, 5830, 5832, 5888, 5890, 5950, 5952, 6060, 6303, 6310, 6312, 6314, 6418, 6502,
    6515, 6529, 6550, 6635, 6670, 6700, 6702, 6706, 6721, 6845, 7004, 7006, 7008, 7030, 7116, 7118, 7132, 7134, 7136,
    7156, 7190, 7200, 7202, 7351, 7360, 7389, 7710, 7880, 8383, 8395, 8450, 8510, 8650, 8703, 8906, 8909, 8930, 9008,
    9042, 9063, 9070, 9144, 9160, 9171, 9175, 9177, 9197, 9452, 9454, 9510, 9600, 9657, 9701, 9994, 130131, 130454,
    132508, 132525, 132616, 134684, 135536, 137121, 99000805, 99000832, 99000846, 99000866, 99000875, 99000880,
];

/// The other tables, as ranges of ids without a gap: first and last id of each in turn.
const RANGES: &[u32] = &[
    3, 11, 13, 15, 17, 19, 23, 25, 30, 32, 36, 39, 42, 47, 50, 52, 60, 66, 79, 99, 110, 115, 120, 125, 130, 136, 142,
    143, 169, 175, 179, 186, 200, 210, 212, 213, 220, 227, 230, 233, 236, 237, 240, 242, 244, 246, 248, 260, 266, 268,
    270, 330, 332, 337, 339, 341, 343, 357, 359, 371, 373, 376, 379, 384, 386, 388, 402, 405, 410, 424, 426, 444, 454,
    463, 466, 469, 471, 472, 479, 487, 502, 504, 550, 552, 560, 563, 603, 613, 700, 701, 725, 730, 740, 747, 749, 753,
    762, 764, 770, 771, 800, 801, 840, 843, 846, 847, 849, 850, 900, 901, 904, 906, 910, 911, 914, 915, 920, 933, 950,
    962, 980, 981, 1001, 1008, 1012, 1015, 1017, 1022, 1050, 1053, 1100, 1114, 1175, 1176, 1180, 1182, 1205, 1210,
    1213, 1214, 1220, 1238, 1240, 1242, 1251, 1253, 1270, 1271, 1293, 1296, 1309, 1313, 1317, 1319, 1381, 1384, 1500,
    1502, 1504, 1509, 1511, 1516, 1518, 1526, 1530, 1531, 1540, 1542, 1600, 1601, 1637, 1638, 1660, 1662, 1700, 1702,
    1704, 1706, 1797, 1801, 1827, 1831, 1833, 1834, 1877, 1879, 1990, 1994, 1996, 1998, 2000, 2001, 2580, 2585, 2670,
    2671, 3900, 3903, 5050, 5104, 5106, 5111, 5122, 5128, 5135, 5138, 5199, 5226, 5324, 5326, 5328, 5332, 5334, 5339,
    5373, 5374, 5391, 5392, 5400, 5402, 5404, 5407, 5409, 5416, 5495, 5496, 5504, 5505, 5507, 5508, 5530, 5531, 5540,
    5541, 5600, 5601, 5603, 5612, 5615, 5617, 5619, 5626, 5628, 5630, 5633, 5637, 5640, 5647, 5649, 5650, 5700, 5701,
    5714, 5716, 5718, 5722, 5740, 5742, 5744, 5748, 5765, 5773, 5800, 5807, 5809, 5811, 5813, 5817, 5819, 5823, 5840,
    5842, 5845, 5848, 5850, 5857, 5870, 5872, 5874, 5884, 5895, 5896, 5900, 5921, 5927, 5929, 5933, 5936, 5940, 5945,
    5954, 5958, 5964, 5976, 5989, 5998, 6010, 6014, 6025, 6027, 6080, 6084, 6306, 6307, 6316, 6317, 6504, 6509, 6520,
    6521, 6650, 6651, 6660, 6661, 6750, 6757, 6840, 6841, 7000, 7002, 7012, 7018, 7022, 7023, 7110, 7114, 7121, 7122,
    7152, 7154, 7158, 7160, 7300, 7305, 7307, 7313, 7316, 7328, 7331, 7338, 7340, 7347, 7354, 7355, 7380, 7381, 7500,
    7507, 7600, 7604, 7700, 7704, 8360, 8364, 8371, 8375, 8390, 8391, 8400, 8402, 8610, 8627, 8629, 8632, 8886, 8890,
    8900, 8901, 8903, 8904, 8911, 8912, 9045, 9046, 9050, 9061, 9065, 9067, 9088, 9091, 9150, 9155, 9179, 9183, 9185,
    9186, 9500, 9501, 9610, 9612, 9804, 9805, 9987, 9990, 130400, 130406, 130415, 130416, 130444, 130447, 130450,
    130452, 130471, 130472, 132548, 132550, 134686, 134687, 135036, 135040, 135810, 135811, 138700, 138703, 99000750,
    99000754, 99000756, 99000758, 99000760, 99000765, 99000770, 99000786, 99000788, 99000790, 99000799, 99000800,
    99000802, 99000803, 99000829, 99000830, 99000848, 99000855,
];

#[cfg(test)]
mod tests {
    use super::*;
    use crate::BcVersion;

    // The size of each sweep: the tables found empty and those with rows are the tables the probe counted.
    #[test]
    fn each_version_has_as_many_tables_as_its_sweep_looked_at() {
        for (bc, looked_at, with_rows) in [("27.5", 1_375, 17), ("28.5", 1_392, 22), ("29.0", 1_404, 25)] {
            let target = Target::for_bc(BcVersion::parse(bc).expect("a version"));
            let found = other_company_tables(Some(&target)).expect("a version");
            assert!(!found.source.is_inherited(), "{bc}");
            let found = found.value;
            let last = *RANGES.last().expect("ranges");
            let empty = (1..=200_000)
                .chain(99_000_000..=last + 100)
                .filter(|id| found.found_empty(*id));
            assert_eq!(empty.count() + with_rows, looked_at, "{bc}");
            assert_eq!(found.with_rows.len(), with_rows, "{bc}");
        }
    }
}
