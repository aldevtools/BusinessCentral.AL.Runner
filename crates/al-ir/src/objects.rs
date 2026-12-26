//! The objects of a program as a list of slots (ADR-054 decision 3).
//!
//! A slot holds a finished object, or nothing yet and a source that makes the object the first time the slot is read.
//! Reading goes through one accessor (`Index`, [`Objects::get`], [`Objects::iter`]); the first read of an empty slot
//! asks the source and keeps the answer (`OnceLock`, so test codeunits on several threads that touch the same object
//! make it once and see the same object). A slot's content does not depend on when it is made, so the order of the
//! reads is not observable.
//!
//! An object is shared (`Arc`): a copy of the list, and a later compile that takes an object of an earlier one (ADR-063,
//! a kept compile), share it instead of copying it. A change through `&mut` copies only the object it changes, and only
//! while another list shares it.
//!
//! [`Objects::iter`] reads every slot. A pass over all objects that only needs what an object's head holds must not
//! use it on a lazy list: [`Objects::made`] counts the objects a source made, so a test can fail when a start-up pass
//! makes every object.
//!
//! A search by id (the extension objects of an object, the table of an id) reads [`Objects::extensions`] or
//! [`Objects::table`], not a walk over the objects or their heads: such searches run on field and record reads.

use crate::{ObjKind, Object, ObjectHead};
use serde::{Deserialize, Deserializer, Serialize, Serializer};
use std::collections::HashMap;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::{Arc, OnceLock};

/// Makes the object of a slot that was left empty. Called at most once per slot of an [`Objects`] list.
pub trait ObjectSource: Send + Sync {
    /// The object of slot `i`. A source that cannot make it (a damaged cache block whose start check passed) panics:
    /// an internal error of the test that touched it (ADR-054 owner decision 2).
    fn object(&self, i: usize) -> Object;

    /// [`ObjectSource::object`] as a shared object. A source that already holds the object shared gives it without a
    /// copy.
    fn shared(&self, i: usize) -> Arc<Object> {
        Arc::new(self.object(i))
    }
}

/// The objects of a program, in program order.
#[derive(Default)]
pub struct Objects {
    /// Behind a pointer: an object is about 1.5 KB, and a list over a compile cache has about ten thousand slots, most
    /// never made. Shared: see the module comment.
    slots: Vec<OnceLock<Arc<Object>>>,
    /// Makes the objects of the empty slots.
    source: Option<Arc<dyn ObjectSource>>,
    /// How many objects the source made.
    made: Arc<AtomicUsize>,
    /// The heads of the objects, given with a lazy list or computed from the objects on first read. Every change of
    /// the list through `&mut self` drops them, so they never describe objects that changed.
    heads: OnceLock<Arc<[ObjectHead]>>,
    /// The lookups by id over the heads, built from them on first use and dropped with them.
    by_id: OnceLock<ById>,
}

/// What the heads answer by id without a walk over all of them. Every list of positions is ascending.
#[derive(Default, Clone)]
struct ById {
    /// The extension objects of the object of this kind and id.
    extensions: HashMap<(ObjKind, Option<u32>), Vec<usize>>,
    /// The first compiled table object with this id that has its table.
    tables: HashMap<u32, usize>,
}

impl Objects {
    pub fn new() -> Objects {
        Objects::default()
    }

    /// A list whose slot `i` holds `finished[i]` when that is given, and otherwise is made by `source` on first read.
    pub fn lazy(finished: Vec<Option<Object>>, source: Arc<dyn ObjectSource>) -> Objects {
        let slots = finished
            .into_iter()
            .map(|o| {
                let slot = OnceLock::new();
                if let Some(o) = o {
                    let _ = slot.set(Arc::new(o));
                }
                slot
            })
            .collect();
        Objects {
            slots,
            source: Some(source),
            made: Default::default(),
            heads: OnceLock::new(),
            by_id: OnceLock::new(),
        }
    }

    /// [`Objects::lazy`] with the heads of the objects given, so that reading them makes no object. `heads[i]` must be
    /// the head of the object slot `i` holds or makes.
    pub fn lazy_with_heads(
        finished: Vec<Option<Object>>,
        source: Arc<dyn ObjectSource>,
        heads: Arc<[ObjectHead]>,
    ) -> Objects {
        let list = Objects::lazy(finished, source);
        assert_eq!(heads.len(), list.len(), "one head per object");
        let _ = list.heads.set(heads);
        list
    }

    /// The head of every object (ADR-054 decision 2), in order. A pass over all objects that reads only what a head
    /// holds reads these: on a list given its heads it makes no object; otherwise the heads are computed from the
    /// objects once, and kept until the list changes.
    pub fn heads(&self) -> &[ObjectHead] {
        self.heads.get_or_init(|| self.iter().map(ObjectHead::of).collect())
    }

    fn by_id(&self) -> &ById {
        self.by_id.get_or_init(|| {
            let mut by_id = ById::default();
            for (i, head) in self.heads().iter().enumerate() {
                if let Some(base) = head.kind.extended() {
                    by_id.extensions.entry((base, head.extends_id)).or_default().push(i);
                }
                if let (false, ObjKind::Table, Some(id), Some(_)) = (head.uncompiled, head.kind, head.id, &head.table) {
                    by_id.tables.entry(id).or_insert(i);
                }
            }
            by_id
        })
    }

    /// The positions of the extension objects of the object of kind `base` with id `id`, in program order. Reads heads
    /// only.
    pub fn extensions(&self, base: ObjKind, id: Option<u32>) -> &[usize] {
        self.by_id().extensions.get(&(base, id)).map_or(&[], Vec::as_slice)
    }

    /// The position of the first compiled table object with id `id` that has its table. Reads heads only.
    pub fn table(&self, id: u32) -> Option<usize> {
        self.by_id().tables.get(&id).copied()
    }

    /// Whether an enumextension of the program extends the enum at index `i`. Reads heads only.
    pub fn enum_extended(&self, i: usize) -> bool {
        !self.extensions(ObjKind::Enum, self.heads()[i].id).is_empty()
    }

    /// Drops what was worked out from the objects: called by every change of the list.
    fn changed(&mut self) {
        self.heads = OnceLock::new();
        self.by_id = OnceLock::new();
    }

    /// The heads of the list, shared.
    pub fn heads_shared(&self) -> Arc<[ObjectHead]> {
        self.heads();
        self.heads.get().expect("computed above").clone()
    }

    pub fn len(&self) -> usize {
        self.slots.len()
    }

    pub fn is_empty(&self) -> bool {
        self.slots.is_empty()
    }

    /// The object of slot `i`, made now if it is not yet.
    #[inline]
    pub fn get(&self, i: usize) -> Option<&Object> {
        self.get_shared(i).map(|o| &**o)
    }

    /// The object of slot `i` as it is shared, made now if it is not yet: for another list that takes the object as it
    /// is (ADR-063, a kept compile).
    #[inline]
    pub fn get_shared(&self, i: usize) -> Option<&Arc<Object>> {
        let slot = self.slots.get(i)?;
        Some(slot.get_or_init(|| {
            let source = self.source.as_ref().expect("an empty slot has a source");
            self.made.fetch_add(1, Ordering::Relaxed);
            source.shared(i)
        }))
    }

    /// The object of slot `i` for change, made now if it is not yet. Copied first when another list shares it.
    pub fn get_mut(&mut self, i: usize) -> Option<&mut Object> {
        self.get(i)?;
        self.changed();
        self.slots[i].get_mut().map(Arc::make_mut)
    }

    /// Whether slot `i` holds its object (finished from the start, or made by an earlier read).
    pub fn is_made(&self, i: usize) -> bool {
        self.slots.get(i).is_some_and(|s| s.get().is_some())
    }

    /// How many objects the source made so far (0 for a list of finished objects).
    pub fn made(&self) -> usize {
        self.made.load(Ordering::Relaxed)
    }

    /// Every object, in order; makes the objects not yet made.
    pub fn iter(&self) -> Iter<'_> {
        Iter {
            objects: self,
            front: 0,
            back: self.slots.len(),
        }
    }

    /// Every object for change; makes the objects not yet made.
    pub fn iter_mut(&mut self) -> impl DoubleEndedIterator<Item = &mut Object> + ExactSizeIterator {
        self.make_all();
        self.changed();
        self.slots
            .iter_mut()
            .map(|s| Arc::make_mut(s.get_mut().expect("made above")))
    }

    /// Makes every object not yet made.
    pub fn make_all(&self) {
        for i in 0..self.slots.len() {
            self.get(i);
        }
    }

    pub fn push(&mut self, object: Object) {
        self.changed();
        let slot = OnceLock::new();
        let _ = slot.set(Arc::new(object));
        self.slots.push(slot);
    }

    pub fn reserve(&mut self, n: usize) {
        self.slots.reserve(n);
    }

    pub fn clear(&mut self) {
        self.changed();
        self.slots.clear();
    }

    /// The objects as a plain list; makes the objects not yet made.
    pub fn into_vec(self) -> Vec<Object> {
        self.make_all();
        self.slots
            .into_iter()
            .map(|s| Arc::unwrap_or_clone(s.into_inner().expect("made above")))
            .collect()
    }
}

impl From<Vec<Object>> for Objects {
    fn from(objects: Vec<Object>) -> Objects {
        let mut list = Objects::new();
        list.slots.reserve(objects.len());
        for o in objects {
            list.push(o);
        }
        list
    }
}

impl FromIterator<Object> for Objects {
    fn from_iter<I: IntoIterator<Item = Object>>(iter: I) -> Objects {
        Objects::from(iter.into_iter().collect::<Vec<_>>())
    }
}

impl Extend<Object> for Objects {
    fn extend<I: IntoIterator<Item = Object>>(&mut self, iter: I) {
        for o in iter {
            self.push(o);
        }
    }
}

impl std::ops::Index<usize> for Objects {
    type Output = Object;
    #[inline]
    fn index(&self, i: usize) -> &Object {
        match self.get(i) {
            Some(o) => o,
            None => panic!("object index {i} out of range for a program of {} objects", self.len()),
        }
    }
}

impl std::ops::IndexMut<usize> for Objects {
    fn index_mut(&mut self, i: usize) -> &mut Object {
        let n = self.len();
        match self.get_mut(i) {
            Some(o) => o,
            None => panic!("object index {i} out of range for a program of {n} objects"),
        }
    }
}

/// The objects of a list in order, made as they are reached.
#[derive(Clone)]
pub struct Iter<'a> {
    objects: &'a Objects,
    front: usize,
    back: usize,
}

impl<'a> Iterator for Iter<'a> {
    type Item = &'a Object;
    fn next(&mut self) -> Option<&'a Object> {
        if self.front >= self.back {
            return None;
        }
        self.front += 1;
        self.objects.get(self.front - 1)
    }
    fn size_hint(&self) -> (usize, Option<usize>) {
        let n = self.back - self.front;
        (n, Some(n))
    }
    fn nth(&mut self, n: usize) -> Option<&'a Object> {
        self.front = self.front.saturating_add(n).min(self.back);
        self.next()
    }
}

impl DoubleEndedIterator for Iter<'_> {
    fn next_back(&mut self) -> Option<Self::Item> {
        if self.front >= self.back {
            return None;
        }
        self.back -= 1;
        self.objects.get(self.back)
    }
}

impl ExactSizeIterator for Iter<'_> {}

impl<'a> IntoIterator for &'a Objects {
    type Item = &'a Object;
    type IntoIter = Iter<'a>;
    fn into_iter(self) -> Iter<'a> {
        self.iter()
    }
}

impl<'a> IntoIterator for &'a mut Objects {
    type Item = &'a mut Object;
    type IntoIter = Box<dyn DoubleEndedIterator<Item = &'a mut Object> + 'a>;
    fn into_iter(self) -> Self::IntoIter {
        Box::new(self.iter_mut())
    }
}

impl IntoIterator for Objects {
    type Item = Object;
    type IntoIter = std::vec::IntoIter<Object>;
    fn into_iter(self) -> Self::IntoIter {
        self.into_vec().into_iter()
    }
}

impl Clone for Objects {
    /// A copy shares the source and the objects made so far; slots made later are made in each copy on its own.
    fn clone(&self) -> Objects {
        Objects {
            slots: self.slots.clone(),
            source: self.source.clone(),
            made: Arc::new(AtomicUsize::new(self.made())),
            heads: self.heads.clone(),
            by_id: self.by_id.clone(),
        }
    }
}

impl PartialEq for Objects {
    fn eq(&self, other: &Objects) -> bool {
        self.len() == other.len() && self.iter().zip(other.iter()).all(|(a, b)| a == b)
    }
}

impl std::fmt::Debug for Objects {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_list().entries(self.iter()).finish()
    }
}

impl Serialize for Objects {
    fn serialize<S: Serializer>(&self, s: S) -> Result<S::Ok, S::Error> {
        s.collect_seq(self.iter())
    }
}

impl<'de> Deserialize<'de> for Objects {
    fn deserialize<D: Deserializer<'de>>(d: D) -> Result<Objects, D::Error> {
        Vec::<Object>::deserialize(d).map(Objects::from)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::ObjKind;

    fn object(i: usize) -> Object {
        Object {
            kind: ObjKind::Codeunit,
            id: Some(i as u32),
            name: format!("C{i}"),
            ..Object::default()
        }
    }

    struct Counting(AtomicUsize);
    impl ObjectSource for Counting {
        fn object(&self, i: usize) -> Object {
            self.0.fetch_add(1, Ordering::SeqCst);
            std::thread::sleep(std::time::Duration::from_millis(5));
            object(i)
        }
    }

    #[test]
    fn heads_given_with_a_lazy_list_make_no_object() {
        let heads: Arc<[ObjectHead]> = (0..3).map(|i| ObjectHead::of(&object(i))).collect();
        let list = Objects::lazy_with_heads(vec![None, None, None], Arc::new(Counting(AtomicUsize::new(0))), heads);
        assert_eq!(list.heads()[2].name, "C2");
        assert_eq!(list.made(), 0);
    }

    /// A copy of a list shares its objects; a change copies only the object it changes.
    #[test]
    fn a_copy_shares_the_objects_until_one_is_changed() {
        let list = Objects::from(vec![object(0), object(1)]);
        let mut copy = list.clone();
        assert!(std::ptr::eq(&list[0], &copy[0]) && std::ptr::eq(&list[1], &copy[1]));
        copy[1].name = "Changed".into();
        assert!(std::ptr::eq(&list[0], &copy[0]), "an object not changed stays shared");
        assert_eq!((list[1].name.as_str(), copy[1].name.as_str()), ("C1", "Changed"));
    }

    #[test]
    fn heads_follow_a_change_of_the_list() {
        let mut list = Objects::from(vec![object(0), object(1)]);
        assert_eq!(list.heads()[1].name, "C1");
        list[1].name = "Changed".into();
        assert_eq!(list.heads()[1].name, "Changed");
        list.push(object(2));
        assert_eq!(list.heads().len(), 3);
        for o in &mut list {
            o.id = None;
        }
        assert!(list.heads().iter().all(|h| h.id.is_none()));
    }

    #[test]
    fn the_lookups_by_id_follow_a_change_of_the_list_and_make_no_object() {
        let table = |id| Object {
            kind: ObjKind::Table,
            id: Some(id),
            table: Some(Default::default()),
            ..object(0)
        };
        let extension = |of| Object {
            kind: ObjKind::TableExtension,
            extends_id: Some(of),
            ..object(1)
        };
        // A shell is not a table, even one that carries a table.
        let shell = |of| Object {
            uncompiled: true,
            ..table(of)
        };
        assert_eq!(Objects::from_iter([shell(5), table(5)]).table(5), Some(1));
        let all = vec![extension(5), table(5), extension(6), extension(5)];
        let heads: Arc<[ObjectHead]> = all.iter().map(ObjectHead::of).collect();
        let source = Arc::new(Counting(AtomicUsize::new(0)));
        let mut list = Objects::lazy_with_heads(all.into_iter().map(Some).collect(), source.clone(), heads);
        let lazy = Objects::lazy_with_heads(vec![None], source, Arc::from([ObjectHead::of(&extension(5))]));
        assert_eq!((lazy.extensions(ObjKind::Table, Some(5)), lazy.made()), (&[0][..], 0));
        assert_eq!(list.extensions(ObjKind::Table, Some(5)), [0, 3]);
        assert_eq!(list.table(5), Some(1));
        assert!(list.extensions(ObjKind::Page, Some(5)).is_empty());
        list[3].extends_id = Some(6);
        assert_eq!(list.extensions(ObjKind::Table, Some(6)), [2, 3]);
        list.push(extension(5));
        assert_eq!(list.extensions(ObjKind::Table, Some(5)), [0, 4]);
    }

    #[test]
    fn a_slot_is_made_on_first_read_and_kept() {
        let source = Arc::new(Counting(AtomicUsize::new(0)));
        let list = Objects::lazy(vec![Some(object(0)), None, None], source.clone());
        assert_eq!(list.len(), 3);
        assert_eq!(list.made(), 0);
        assert!(list.is_made(0) && !list.is_made(1));
        assert_eq!(list[2].name, "C2");
        assert_eq!(list[2].name, "C2");
        assert_eq!(list.made(), 1);
        assert_eq!(source.0.load(Ordering::SeqCst), 1);
        let names: Vec<_> = list.iter().map(|o| o.name.clone()).collect();
        assert_eq!(names, ["C0", "C1", "C2"]);
        assert_eq!(list.made(), 2);
        assert_eq!(list, Objects::from(vec![object(0), object(1), object(2)]));
    }

    /// Test plan item 7: threads that touch the same object make it once and see the same object.
    #[test]
    fn threads_touching_one_slot_make_it_once() {
        let source = Arc::new(Counting(AtomicUsize::new(0)));
        let list = Objects::lazy(vec![None, None], source.clone());
        let seen: Vec<usize> = std::thread::scope(|s| {
            let hs: Vec<_> = (0..8).map(|_| s.spawn(|| &list[1] as *const Object as usize)).collect();
            hs.into_iter().map(|h| h.join().unwrap()).collect()
        });
        assert!(seen.iter().all(|&p| p == seen[0]));
        assert_eq!(source.0.load(Ordering::SeqCst), 1);
        assert_eq!(list.made(), 1);
    }

    #[test]
    fn iterators_and_changes() {
        let source = Arc::new(Counting(AtomicUsize::new(0)));
        let mut list = Objects::lazy(vec![None, Some(object(1)), None], source);
        assert_eq!(
            list.iter().rev().map(|o| o.id).collect::<Vec<_>>(),
            [Some(2), Some(1), Some(0)]
        );
        assert_eq!(list.iter().nth(2).map(|o| o.id), Some(Some(2)));
        list[0].name = "X".into();
        list.push(object(3));
        for o in &mut list {
            o.id = o.id.map(|n| n + 10);
        }
        let back = list.into_vec();
        assert_eq!(back.len(), 4);
        assert_eq!(back[0].name, "X");
        assert_eq!(back[3].id, Some(13));
    }

    #[test]
    fn serializes_as_a_plain_list() {
        let list = Objects::lazy(vec![None, None], Arc::new(Counting(AtomicUsize::new(0))));
        let plain = postcard::to_allocvec(&vec![object(0), object(1)]).unwrap();
        assert_eq!(postcard::to_allocvec(&list).unwrap(), plain);
        let back: Objects = postcard::from_bytes(&plain).unwrap();
        assert_eq!(back, list);
    }
}
