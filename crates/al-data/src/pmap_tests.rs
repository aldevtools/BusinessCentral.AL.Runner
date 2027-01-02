use super::PMap;
use std::collections::BTreeMap;
use std::ops::Bound::{self, Excluded, Included, Unbounded};

struct Rng(u64);
impl Rng {
    fn next(&mut self) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0
    }
    fn below(&mut self, n: u64) -> u64 {
        self.next() % n
    }
}

fn bound(r: &mut Rng, space: u64) -> Bound<u64> {
    match r.below(3) {
        0 => Unbounded,
        1 => Included(r.below(space + 4)),
        _ => Excluded(r.below(space + 4)),
    }
}

fn same(p: &PMap<u64, u64>, m: &BTreeMap<u64, u64>) {
    assert_eq!(p.len(), m.len());
    assert_eq!(p.is_empty(), m.is_empty());
    assert!(p.iter().eq(m.iter()));
    assert!(p.iter().rev().eq(m.iter().rev()));
    assert!(p.keys().eq(m.keys()));
    assert!(p.values().eq(m.values()));
}

fn check_ranges(p: &PMap<u64, u64>, m: &BTreeMap<u64, u64>, r: &mut Rng, space: u64) {
    for _ in 0..6 {
        let (lo, hi) = (bound(r, space), bound(r, space));
        // BTreeMap panics on a start after the end, or on equal excluded bounds; the map must stay quiet.
        let bad = match (lo, hi) {
            (Included(a) | Excluded(a), Included(b) | Excluded(b)) => {
                a > b || (a == b && matches!((lo, hi), (Excluded(_), Excluded(_))))
            }
            _ => false,
        };
        if bad {
            assert_eq!(p.range((lo, hi)).count(), 0);
            continue;
        }
        assert!(p.range((lo, hi)).eq(m.range((lo, hi))), "{lo:?} {hi:?}");
        assert!(p.range((lo, hi)).rev().eq(m.range((lo, hi)).rev()), "rev {lo:?} {hi:?}");
        // Both ends at once.
        let mut a = p.range((lo, hi));
        let mut b = m.range((lo, hi));
        loop {
            let (x, y) = if r.below(2) == 0 {
                (a.next(), b.next())
            } else {
                (a.next_back(), b.next_back())
            };
            assert_eq!(x, y);
            if x.is_none() {
                break;
            }
        }
    }
}

#[test]
fn random_operations_match_btreemap() {
    for seed in 1..=40u64 {
        let mut r = Rng(seed.wrapping_mul(0x9E3779B97F4A7C15) | 1);
        // Small key spaces force splits, merges and empty chunks; large ones give many chunks.
        let space = [8, 70, 400, 5000][(seed % 4) as usize];
        let mut p: PMap<u64, u64> = PMap::new();
        let mut m = BTreeMap::new();
        let mut forks: Vec<(PMap<u64, u64>, BTreeMap<u64, u64>)> = vec![];
        for step in 0..3000u64 {
            let k = r.below(space);
            match r.below(10) {
                0..=4 => assert_eq!(p.insert(k, step), m.insert(k, step)),
                5..=7 => assert_eq!(p.remove(&k), m.remove(&k)),
                8 => {
                    if let (Some(a), Some(b)) = (p.get_mut(&k), m.get_mut(&k)) {
                        *a += 1;
                        *b += 1;
                    }
                    assert_eq!(p.get(&k), m.get(&k));
                    assert_eq!(p.contains_key(&k), m.contains_key(&k));
                }
                _ => {
                    // Fork, then change the fork or the original; the other side must not move.
                    let f = p.clone();
                    assert!(p.ptr_eq(&f));
                    forks.push((f, m.clone()));
                    if forks.len() > 6 {
                        forks.remove(0);
                    }
                }
            }
            if step % 97 == 0 {
                same(&p, &m);
                check_ranges(&p, &m, &mut r, space);
                for (fp, fm) in &mut forks {
                    same(fp, fm);
                    // Mutate the fork.
                    let k = r.below(space);
                    assert_eq!(fp.insert(k, 7), fm.insert(k, 7));
                    let k = r.below(space);
                    assert_eq!(fp.remove(&k), fm.remove(&k));
                    same(fp, fm);
                }
                same(&p, &m);
            }
        }
        same(&p, &m);
    }
}

#[test]
fn collect_keeps_the_last_of_equal_keys() {
    let p: PMap<u64, u64> = [(3, 1), (1, 2), (3, 3), (2, 4), (1, 5)].into_iter().collect();
    assert_eq!(p.len(), 3);
    assert!(p.iter().map(|(k, v)| (*k, *v)).eq([(1, 5), (2, 4), (3, 3)]));
    let big: PMap<u64, u64> = (0..1000u64).rev().map(|k| (k, k)).collect();
    assert!(big.keys().copied().eq(0..1000));
    assert!(big.iter().rev().map(|(k, _)| *k).eq((0..1000).rev()));
}

#[test]
fn boundary_keys_and_empty_map() {
    let mut p: PMap<u64, u64> = PMap::new();
    assert_eq!(p.get(&0), None);
    assert_eq!(p.remove(&0), None);
    assert_eq!(p.range(..).count(), 0);
    assert_eq!(p.iter().next_back(), None);
    for k in [0, u64::MAX, 1, u64::MAX - 1] {
        p.insert(k, k);
    }
    assert_eq!(p.range(..=0).count(), 1);
    assert_eq!(p.range(u64::MAX..).count(), 1);
    assert_eq!(p.range((Excluded(0), Excluded(u64::MAX))).count(), 2);
    assert_eq!(p.iter().next_back(), Some((&u64::MAX, &u64::MAX)));
}

/// A key that ignores case, as a key of two spellings does: the map holds the key last written, with the value.
#[test]
fn an_insert_over_an_equal_key_takes_its_spelling() {
    #[derive(Clone, Debug)]
    struct Folded(&'static str);
    impl PartialEq for Folded {
        fn eq(&self, other: &Self) -> bool {
            self.cmp(other).is_eq()
        }
    }
    impl Eq for Folded {}
    impl PartialOrd for Folded {
        fn partial_cmp(&self, other: &Self) -> Option<std::cmp::Ordering> {
            Some(self.cmp(other))
        }
    }
    impl Ord for Folded {
        fn cmp(&self, other: &Self) -> std::cmp::Ordering {
            self.0.to_lowercase().cmp(&other.0.to_lowercase())
        }
    }
    let mut p: PMap<Folded, u64> = PMap::default();
    p.insert(Folded("a"), 1);
    assert_eq!(p.insert(Folded("A"), 2), Some(1));
    assert_eq!(p.iter().map(|(k, v)| (k.0, *v)).collect::<Vec<_>>(), [("A", 2)]);
}

#[test]
fn the_changes_since_a_clone_are_the_entries_written_and_removed() {
    let keys = |part: Vec<&(u64, u64)>| part.into_iter().map(|e| e.0).collect::<Vec<_>>();
    let old: PMap<u64, u64> = (0..1000u64).map(|k| (k, k)).collect();
    let mut new = old.clone();
    assert!(new.changes_since(&old).0.is_empty() && new.changes_since(&old).1.is_empty());
    new.insert(2000, 1);
    new.insert(3, 7);
    new.remove(&500);
    let (gone, put) = new.changes_since(&old);
    assert_eq!((keys(gone), keys(put)), (vec![3, 500], vec![3, 2000]));
    // Chunks that merge and split carry their entries over.
    (100..400).for_each(|k| _ = new.remove(&k));
    (5000..5200).for_each(|k| _ = new.insert(k, k));
    let (gone, put) = new.changes_since(&old);
    assert_eq!((gone.len(), put.len()), (302, 202));
    let empty = PMap::default();
    let (gone, put) = old.changes_since(&empty);
    assert_eq!((gone.len(), put.len()), (0, 1000));
}

#[test]
fn a_clone_shares_until_either_side_writes() {
    let mut a: PMap<u64, u64> = (0..500u64).map(|k| (k, k)).collect();
    let b = a.clone();
    assert!(a.ptr_eq(&b));
    a.insert(1000, 1);
    assert!(!a.ptr_eq(&b));
    assert_eq!(b.len(), 500);
    assert_eq!(a.len(), 501);
}
