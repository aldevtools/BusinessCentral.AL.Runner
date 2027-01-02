//! A persistent ordered map: cloning is O(1) and shares everything; a write copies only the pieces it changes.
//!
//! Layout: a sorted spine of `Arc`-shared chunks, each a sorted vector of at most [`MAX`] entries. A clone shares the
//! spine; the first write on either side copies the spine (one pointer per chunk) and the one chunk it touches.
//! Written for the shared test-data snapshot in `memory.rs` (tests fork from a baseline and change a few rows).
//!
//! The map keeps the assumption marks its order rests on ([`PMap::order_marks`]): those made while an entry was compared
//! with its neighbors. When no two neighbors rest on a mark, no two entries do.

use al_builtins::assumptions::{HitBits, add_hit_bits, with_marks_apart};
use std::ops::Bound;
use std::ops::RangeBounds;
use std::sync::Arc;

/// Most entries in one chunk. A chunk is copied whole on the first write after a fork.
const MAX: usize = 64;
/// A chunk smaller than this is merged into a neighbor when the two fit in one chunk.
const MIN: usize = 16;
/// Entries per chunk when a map is built from a sorted run (room left for later inserts).
const FILL: usize = 48;

/// Entries are shared too, so copying a chunk on the first write after a fork bumps counters and copies no rows.
type Chunk<K, V> = Vec<Arc<(K, V)>>;

/// Entries of a map, borrowed (`PMap::changes_since`).
type Entries<'a, K, V> = Vec<&'a (K, V)>;

pub struct PMap<K, V> {
    spine: Arc<Vec<Arc<Chunk<K, V>>>>,
    len: usize,
    /// Boxed, and `None` without a mark: a `MemStore` holds many maps and is passed by value, and the bit set in each of
    /// them made the stack frames of every record method that much larger.
    marks: Option<Box<HitBits>>,
}

impl<K, V> Clone for PMap<K, V> {
    fn clone(&self) -> Self {
        PMap {
            spine: self.spine.clone(),
            len: self.len,
            marks: self.marks.clone(),
        }
    }
}

impl<K, V> Default for PMap<K, V> {
    fn default() -> Self {
        PMap {
            spine: Arc::new(Vec::new()),
            len: 0,
            marks: None,
        }
    }
}

fn boxed(marks: HitBits) -> Option<Box<HitBits>> {
    (marks != HitBits::EMPTY).then(|| Box::new(marks))
}

impl<K, V> PMap<K, V> {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn len(&self) -> usize {
        self.len
    }

    pub fn is_empty(&self) -> bool {
        self.len == 0
    }

    /// The assumption marks the order of the entries rests on. They stay when an entry is removed, until the map is empty.
    pub fn order_marks(&self) -> HitBits {
        self.marks.as_deref().copied().unwrap_or(HitBits::EMPTY)
    }

    /// Whether the two maps share their storage (a clone nobody has written to since).
    pub fn ptr_eq(&self, other: &Self) -> bool {
        Arc::ptr_eq(&self.spine, &other.spine)
    }

    pub fn iter(&self) -> Iter<'_, K, V> {
        Iter {
            spine: &self.spine,
            front: (0, 0),
            back: (self.spine.len(), 0),
        }
    }

    pub fn keys(&self) -> impl DoubleEndedIterator<Item = &K> {
        self.iter().map(|(k, _)| k)
    }

    pub fn values(&self) -> impl DoubleEndedIterator<Item = &V> {
        self.iter().map(|(_, v)| v)
    }
}

/// What differs between two lists of shared parts: both without the parts they have in common at the start and the end.
fn unshared<'a, T>(a: &'a [Arc<T>], b: &'a [Arc<T>]) -> (&'a [Arc<T>], &'a [Arc<T>]) {
    let front = a.iter().zip(b).take_while(|(x, y)| Arc::ptr_eq(x, y)).count();
    let (a, b) = (&a[front..], &b[front..]);
    let shared = |(x, y): &(&Arc<T>, &Arc<T>)| Arc::ptr_eq(x, y);
    let back = a.iter().rev().zip(b.iter().rev()).take_while(shared).count();
    (&a[..a.len() - back], &b[..b.len() - back])
}

/// The parts of `a` that are none of the parts of `b`.
fn not_in<'a, T>(a: &[&'a Arc<T>], b: &[&'a Arc<T>]) -> Vec<&'a Arc<T>> {
    let there: std::collections::HashSet<*const T> = b.iter().map(|p| Arc::as_ptr(p)).collect();
    a.iter().copied().filter(|p| !there.contains(&Arc::as_ptr(p))).collect()
}

impl<K, V> PMap<K, V> {
    /// The entries of `old` that this map does not share, and the entries of this map that `old` does not share. An entry
    /// that was written again with the same value is in both. It compares pointers only, and reads no part both maps
    /// share but the list of chunks: after a few writes to a clone it costs a few chunks, not the map.
    pub fn changes_since<'a>(&'a self, old: &'a Self) -> (Entries<'a, K, V>, Entries<'a, K, V>) {
        if self.ptr_eq(old) {
            return (Vec::new(), Vec::new());
        }
        let (gone, new) = unshared(&old.spine, &self.spine);
        let (gone, new): (Vec<_>, Vec<_>) = (gone.iter().collect(), new.iter().collect());
        let entries = |chunks: Vec<&'a Arc<Chunk<K, V>>>| chunks.into_iter().flat_map(|c| c.iter()).collect::<Vec<_>>();
        let (gone, new) = (entries(not_in(&gone, &new)), entries(not_in(&new, &gone)));
        let plain = |parts: Vec<&'a Arc<(K, V)>>| parts.into_iter().map(|e| &**e).collect();
        (plain(not_in(&gone, &new)), plain(not_in(&new, &gone)))
    }
}

impl<K: Ord, V> PMap<K, V> {
    /// The index of the chunk that holds `k` or would hold it.
    fn chunk_of(&self, k: &K) -> usize {
        self.spine.partition_point(|c| c[0].0 <= *k).saturating_sub(1)
    }

    pub fn get(&self, k: &K) -> Option<&V> {
        let c = self.spine.get(self.chunk_of(k))?;
        c.binary_search_by(|e| e.0.cmp(k)).ok().map(|i| &c[i].1)
    }

    pub fn get_key_value(&self, k: &K) -> Option<(&K, &V)> {
        let c = self.spine.get(self.chunk_of(k))?;
        c.binary_search_by(|e| e.0.cmp(k)).ok().map(|i| (&c[i].0, &c[i].1))
    }

    pub fn contains_key(&self, k: &K) -> bool {
        self.get(k).is_some()
    }

    /// The position of the first entry at or after the bound, normalized (see [`Iter`]).
    fn lower(&self, b: Bound<&K>) -> (usize, usize) {
        match b {
            Bound::Unbounded => (0, 0),
            Bound::Included(k) => self.position(k, true),
            Bound::Excluded(k) => self.position(k, false),
        }
    }

    /// The position just past the last entry the bound allows.
    fn upper(&self, b: Bound<&K>) -> (usize, usize) {
        match b {
            Bound::Unbounded => (self.spine.len(), 0),
            Bound::Included(k) => self.position(k, false),
            Bound::Excluded(k) => self.position(k, true),
        }
    }

    /// The first entry with key >= `k` (`ge`) or key > `k`.
    fn position(&self, k: &K, ge: bool) -> (usize, usize) {
        if self.spine.is_empty() {
            return (0, 0);
        }
        let ci = self.chunk_of(k);
        let c = &self.spine[ci];
        let i = if ge {
            c.partition_point(|e| e.0 < *k)
        } else {
            c.partition_point(|e| e.0 <= *k)
        };
        if i == c.len() { (ci + 1, 0) } else { (ci, i) }
    }

    pub fn range<R: RangeBounds<K>>(&self, r: R) -> Iter<'_, K, V> {
        let front = self.lower(r.start_bound());
        let back = self.upper(r.end_bound());
        // An empty or reversed range yields nothing (std's BTreeMap panics here).
        if front >= back {
            return Iter {
                spine: &self.spine,
                front: (0, 0),
                back: (0, 0),
            };
        }
        Iter {
            spine: &self.spine,
            front,
            back,
        }
    }
}

impl<K: Ord + Clone, V: Clone> PMap<K, V> {
    pub fn get_mut(&mut self, k: &K) -> Option<&mut V> {
        let ci = self.chunk_of(k);
        let i = self.spine.get(ci)?.binary_search_by(|e| e.0.cmp(k)).ok()?;
        let spine = Arc::make_mut(&mut self.spine);
        Some(&mut Arc::make_mut(&mut Arc::make_mut(&mut spine[ci])[i]).1)
    }

    /// Sets `k` to `v`; returns the value it replaced. An equal key is replaced too: two spellings of a key are equal,
    /// and the key and its row must agree.
    pub fn insert(&mut self, k: K, v: V) -> Option<V> {
        if self.spine.is_empty() {
            Arc::make_mut(&mut self.spine).push(Arc::new(vec![Arc::new((k, v))]));
            self.len = 1;
            return None;
        }
        // The search meets both neighbors of the place it finds.
        let ((ci, found), marks) = with_marks_apart(|| {
            let ci = self.chunk_of(&k);
            (ci, self.spine[ci].binary_search_by(|e| e.0.cmp(&k)))
        });
        if marks != HitBits::EMPTY {
            self.marks = boxed(self.order_marks() | marks);
        }
        add_hit_bits(marks);
        let spine = Arc::make_mut(&mut self.spine);
        let chunk = Arc::make_mut(&mut spine[ci]);
        match found {
            Ok(i) => {
                let entry = Arc::make_mut(&mut chunk[i]);
                entry.0 = k;
                Some(std::mem::replace(&mut entry.1, v))
            }
            Err(i) => {
                chunk.insert(i, Arc::new((k, v)));
                self.len += 1;
                if chunk.len() > MAX {
                    let right = chunk.split_off(chunk.len() / 2);
                    spine.insert(ci + 1, Arc::new(right));
                }
                None
            }
        }
    }

    pub fn remove(&mut self, k: &K) -> Option<V> {
        let ci = self.chunk_of(k);
        let i = self.spine.get(ci)?.binary_search_by(|e| e.0.cmp(k)).ok()?;
        let spine = Arc::make_mut(&mut self.spine);
        let chunk = Arc::make_mut(&mut spine[ci]);
        let (_, v) = Arc::try_unwrap(chunk.remove(i)).unwrap_or_else(|a| (*a).clone());
        self.len -= 1;
        if self.len == 0 {
            self.marks = None;
        }
        let n = chunk.len();
        if n == 0 {
            spine.remove(ci);
        } else if n < MIN {
            // Merge into the smaller neighbor when the two fit in one chunk.
            let left = (ci > 0).then(|| spine[ci - 1].len());
            let right = spine.get(ci + 1).map(|c| c.len());
            let into_left = match (left, right) {
                (Some(l), Some(r)) => (l <= r && l + n <= MAX)
                    .then_some(true)
                    .or((r + n <= MAX).then_some(false)),
                (Some(l), None) => (l + n <= MAX).then_some(true),
                (None, Some(r)) => (r + n <= MAX).then_some(false),
                (None, None) => None,
            };
            match into_left {
                Some(true) => {
                    let c = spine.remove(ci);
                    let c = Arc::try_unwrap(c).unwrap_or_else(|a| (*a).clone());
                    Arc::make_mut(&mut spine[ci - 1]).extend(c);
                }
                Some(false) => {
                    let c = spine.remove(ci);
                    let c = Arc::try_unwrap(c).unwrap_or_else(|a| (*a).clone());
                    let next = Arc::make_mut(&mut spine[ci]);
                    next.splice(0..0, c);
                }
                None => {}
            }
        }
        Some(v)
    }
}

impl<K: Ord + Clone, V: Clone> FromIterator<(K, V)> for PMap<K, V> {
    /// Later entries win over earlier ones with an equal key.
    fn from_iter<I: IntoIterator<Item = (K, V)>>(it: I) -> Self {
        let mut all: Vec<(K, V)> = it.into_iter().collect();
        // The caller reads no order here: the marks are the map's alone.
        let (sorted, marks) = with_marks_apart(|| {
            all.sort_by(|a, b| a.0.cmp(&b.0));
            let mut sorted: Vec<(K, V)> = Vec::with_capacity(all.len());
            for e in all {
                match sorted.last_mut() {
                    Some(last) if last.0 == e.0 => *last = e,
                    _ => sorted.push(e),
                }
            }
            sorted
        });
        let len = sorted.len();
        let mut spine = Vec::with_capacity(len / FILL + 1);
        let mut rest = sorted.into_iter();
        loop {
            let chunk: Chunk<K, V> = rest.by_ref().take(FILL).map(Arc::new).collect();
            if chunk.is_empty() {
                break;
            }
            spine.push(Arc::new(chunk));
        }
        PMap {
            spine: Arc::new(spine),
            len,
            marks: boxed(marks),
        }
    }
}

/// Walks entries from both ends. A position is (chunk, index in chunk); `front` is the next entry going up and
/// `back` is just past the next entry going down. Positions are normalized: an index is always below its chunk's
/// length, and the end is (number of chunks, 0), so two positions are equal exactly when they are the same place.
pub struct Iter<'a, K, V> {
    spine: &'a [Arc<Chunk<K, V>>],
    front: (usize, usize),
    back: (usize, usize),
}

impl<K, V> Clone for Iter<'_, K, V> {
    fn clone(&self) -> Self {
        Iter {
            spine: self.spine,
            front: self.front,
            back: self.back,
        }
    }
}

impl<'a, K, V> Iterator for Iter<'a, K, V> {
    type Item = (&'a K, &'a V);

    fn next(&mut self) -> Option<Self::Item> {
        if self.front >= self.back {
            return None;
        }
        let (ci, i) = self.front;
        let chunk = &self.spine[ci];
        let e = &chunk[i];
        self.front = if i + 1 == chunk.len() { (ci + 1, 0) } else { (ci, i + 1) };
        Some((&e.0, &e.1))
    }

    fn size_hint(&self) -> (usize, Option<usize>) {
        if self.front >= self.back {
            return (0, Some(0));
        }
        (1, None)
    }
}

impl<'a, K, V> DoubleEndedIterator for Iter<'a, K, V> {
    fn next_back(&mut self) -> Option<Self::Item> {
        if self.front >= self.back {
            return None;
        }
        let (mut ci, mut i) = self.back;
        if i == 0 {
            ci -= 1;
            i = self.spine[ci].len();
        }
        i -= 1;
        self.back = (ci, i);
        let e = &self.spine[ci][i];
        Some((&e.0, &e.1))
    }
}

#[cfg(test)]
#[path = "pmap_tests.rs"]
mod tests;
