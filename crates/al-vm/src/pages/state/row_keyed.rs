//! What the test client keeps per row of a list, found by the row's primary key (`PageState::agr_rows`, `row_vars`,
//! `row_prop_vars`, `row_exprs`, `fn_rows`, `tree_levels`). Entry point: `RowKeyed`.
//!
//! Two keys name one row when their values compare equal one by one (`same_key`, `ops::compare`). A list notes one entry per
//! row it reads, so a search that compared a key with every entry made a read of n rows cost n² comparisons: the step up of
//! First over the 739,000 days above a part's rows held (Base App's "Work Center Load Lines") did not end in an hour
//! (al-runner issue 10339). Entries are therefore also found through a hash of their key. Only a key whose values are each of
//! the kind the first hashed key had there, and of a kind that compares equal exactly when its contents are equal (`hash_part`),
//! is hashed; every other key is kept apart and compared with each lookup, and a lookup by such a key compares with every
//! entry, as before. So the index finds exactly the entry the search over every entry found. Internal (ADR-009): nothing AL
//! code can see changes.

use al_builtins::value::Value;
use std::collections::HashMap;
use std::hash::{Hash, Hasher};
use std::mem::Discriminant;

/// Whether two row keys name one row: as many values, each equal to the other's by `ops::compare`.
pub fn same_key(a: &[Value], b: &[Value]) -> bool {
    #[cfg(test)]
    COMPARED.with(|c| c.set(c.get() + 1));
    a.len() == b.len()
        && a.iter()
            .zip(b)
            .all(|(a, b)| al_builtins::ops::compare(a, b).is_ok_and(|o| o.is_eq()))
}

#[cfg(test)]
thread_local! {
    /// The pairs of keys `same_key` compared on this thread.
    static COMPARED: std::cell::Cell<usize> = const { std::cell::Cell::new(0) };
}

/// The pairs of keys `same_key` compared on this thread so far.
#[cfg(test)]
pub(super) fn compared() -> usize {
    COMPARED.with(std::cell::Cell::get)
}

/// A value per row key, in the order the rows were first noted. A key that names the row of an entry (`same_key`) finds that
/// entry; of several it finds the one noted first.
pub struct RowKeyed<T> {
    entries: Vec<(Vec<Value>, T)>,
    /// The kinds of the values of the first hashed key: only a key of these kinds is hashed.
    shape: Option<Vec<Discriminant<Value>>>,
    /// The entries whose key is hashed, by that hash, in the order they were noted.
    hashed: HashMap<u64, Vec<usize>>,
    /// The entries whose key is not hashed, in the order they were noted.
    apart: Vec<usize>,
}

impl<T> Default for RowKeyed<T> {
    fn default() -> Self {
        RowKeyed {
            entries: Vec::new(),
            shape: None,
            hashed: HashMap::new(),
            apart: Vec::new(),
        }
    }
}

/// Feeds `v` to `h` when two values of its kind compare equal (`ops::compare`) exactly when what is fed is equal; `false`
/// for every other kind. A Text or Code with a marker or a lone surrogate half compares otherwise, so it is not hashed; an
/// Option and an Enum compare by their ordinal alone, a Decimal by its value whatever its scale.
fn hash_part(v: &Value, h: &mut impl Hasher) -> bool {
    match v {
        Value::Boolean(b) => b.hash(h),
        Value::Integer(n) | Value::Option(n, _) | Value::Enum(_, n) => n.hash(h),
        Value::BigInteger(n) | Value::Time(n) | Value::DateTime(n) | Value::Duration(n) => n.hash(h),
        Value::Decimal(d) => d.normalize().hash(h),
        Value::Date(d, closing) => (d, closing).hash(h),
        Value::Guid(g) => g.hash(h),
        Value::Code(t) | Value::Text(t) if !t.has_marker() && !t.has_lone() => t.as_str().hash(h),
        _ => return false,
    }
    true
}

impl<T> RowKeyed<T> {
    /// The hash of `key` when it has `shape` and each of its values hashes.
    fn hash_of(key: &[Value], shape: &[Discriminant<Value>]) -> Option<u64> {
        if key.len() != shape.len() || key.iter().zip(shape).any(|(v, k)| std::mem::discriminant(v) != *k) {
            return None;
        }
        let mut h = std::collections::hash_map::DefaultHasher::new();
        key.iter().all(|v| hash_part(v, &mut h)).then(|| h.finish())
    }

    /// The first entry noted whose key names the row `key` names. Two keys of one shape that compare equal hash alike, so an
    /// entry that matches a hashed key is in its bucket or apart.
    fn find(&self, key: &[Value]) -> Option<usize> {
        let matches = |i: &usize| same_key(&self.entries[*i].0, key);
        match self.shape.as_deref().and_then(|shape| Self::hash_of(key, shape)) {
            Some(h) => {
                let hashed = self.hashed.get(&h).and_then(|b| b.iter().find(|i| matches(i)));
                let apart = self.apart.iter().find(|i| matches(i));
                hashed.into_iter().chain(apart).min().copied()
            }
            None => (0..self.entries.len()).find(matches),
        }
    }

    pub fn contains(&self, key: &[Value]) -> bool {
        self.find(key).is_some()
    }

    pub fn get(&self, key: &[Value]) -> Option<&T> {
        self.find(key).map(|i| &self.entries[i].1)
    }

    pub fn get_mut(&mut self, key: &[Value]) -> Option<&mut T> {
        self.find(key).map(|i| &mut self.entries[i].1)
    }

    /// Sets the value of the row `key` names: the entry that row has, else a new entry at the end.
    pub fn insert(&mut self, key: Vec<Value>, value: T) {
        match self.find(&key) {
            Some(i) => self.entries[i].1 = value,
            None => {
                let i = self.entries.len();
                let hash = match &self.shape {
                    Some(shape) => Self::hash_of(&key, shape),
                    None => {
                        let shape: Vec<_> = key.iter().map(std::mem::discriminant).collect();
                        let hash = Self::hash_of(&key, &shape);
                        if hash.is_some() {
                            self.shape = Some(shape);
                        }
                        hash
                    }
                };
                match hash {
                    Some(h) => self.hashed.entry(h).or_default().push(i),
                    None => self.apart.push(i),
                }
                self.entries.push((key, value));
            }
        }
    }

    pub fn is_empty(&self) -> bool {
        self.entries.is_empty()
    }

    pub fn clear(&mut self) {
        *self = Self::default();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A lookup by a key of the noted shape compares it with the entries of its bucket only, not with every entry: 10,000
    /// rows of one shape are all hashed, and finding each compares a few keys (a search over every entry compares 5,000 on
    /// average). Guards the index without timing.
    #[test]
    fn a_lookup_compares_only_the_keys_of_its_bucket() {
        let mut rows = RowKeyed::default();
        for n in 0..10_000 {
            rows.insert(key(n), ());
        }
        assert!(rows.apart.is_empty());
        assert!(rows.hashed.values().all(|b| b.len() <= 2));
        let before = compared();
        assert!((0..10_000).all(|n| rows.contains(&key(n))));
        let compared = compared() - before;
        assert!(compared <= 20_000, "10,000 lookups compared {compared} keys");
    }

    fn key(n: i32) -> Vec<Value> {
        vec![Value::Option(0, Default::default()), Value::Date(n, false)]
    }

    fn text(t: &str) -> Value {
        Value::Text(t.into())
    }

    /// Each lookup answers what a search over every entry by `same_key` answers.
    fn finds_as_a_search_over_every_entry(rows: &RowKeyed<usize>, keys: &[Vec<Value>]) {
        for k in keys {
            let searched = rows.entries.iter().find(|(e, _)| same_key(e, k)).map(|(_, v)| v);
            assert_eq!(rows.get(k), searched, "{k:?}");
        }
    }

    #[test]
    fn a_key_finds_the_entry_its_row_has_whatever_its_shape() {
        let dec = |s: &str| Value::Decimal(s.parse().unwrap());
        let members: std::sync::Arc<[String]> = vec!["A".to_string(), "B".to_string()].into();
        let mut rows = RowKeyed::default();
        let noted = [
            vec![Value::Integer(1), text("X")],
            vec![Value::Option(1, members.clone()), text("X")],
            vec![dec("2.50"), Value::Code("A".into())],
            vec![Value::BigInteger(1), text("X")],
            vec![text("1"), text("X")],
            vec![Value::Integer(2), text("\u{FDD0}a")],
        ];
        for (i, k) in noted.iter().enumerate() {
            rows.insert(k.clone(), i);
        }
        // The first key set the shape (Integer, Text); the Option, the Decimal, the BigInteger and the Text "1" keys of other
        // shapes, and the marked text, are kept apart.
        assert_eq!(rows.hashed.values().map(Vec::len).sum::<usize>(), 1);
        finds_as_a_search_over_every_entry(
            &rows,
            &[
                vec![Value::Integer(1), text("X")],
                vec![Value::Option(1, Default::default()), text("X")],
                vec![Value::Integer(1), text("x")],
                vec![dec("2.5"), Value::Code("A".into())],
                vec![dec("2.500"), text("A")],
                vec![Value::BigInteger(1), text("X")],
                vec![text("1"), text("X")],
                vec![Value::Integer(2), text("\u{FDD0}a")],
                vec![Value::Integer(2), text("\u{FDD0}b")],
                vec![Value::Integer(3)],
            ],
        );
    }

    #[test]
    fn keys_of_one_shape_are_hashed_and_found_by_value() {
        let mut rows = RowKeyed::default();
        let members: std::sync::Arc<[String]> = vec!["Day".to_string()].into();
        for n in 0..50 {
            rows.insert(key(n), n as usize);
        }
        rows.insert(key(7), 70);
        assert_eq!(rows.apart.len(), 0);
        assert_eq!(rows.entries.len(), 50);
        assert_eq!(rows.get(&[Value::Option(0, members), Value::Date(7, false)]), Some(&70));
        assert_eq!(
            rows.get(&[Value::Option(0, Default::default()), Value::Date(7, true)]),
            None
        );
        assert_eq!(rows.get(&[Value::Integer(0), Value::Date(7, false)]), Some(&70));
        rows.clear();
        assert!(rows.is_empty() && rows.shape.is_none() && !rows.contains(&key(7)));
    }

    /// The step up of First over the days above a part's rows held notes every day it reads (al-runner issue 10339: 739,000
    /// days). Noting and finding 300,000 rows takes well under a second; a search that compares the key with every entry
    /// needs minutes. Release only (`cargo test --release -p al-vm -- --ignored`).
    #[test]
    #[ignore]
    fn noting_and_finding_many_rows_is_not_quadratic() {
        let started = std::time::Instant::now();
        let mut rows = RowKeyed::default();
        for n in 0..300_000 {
            if !rows.contains(&key(n)) {
                rows.insert(key(n), ());
            }
        }
        assert!((0..300_000).all(|n| rows.contains(&key(n))));
        let took = started.elapsed();
        assert!(
            took < std::time::Duration::from_secs(5),
            "noting 300,000 rows took {took:?}"
        );
    }
}
