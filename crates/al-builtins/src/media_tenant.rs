//! The Tenant Media rows of the session: which media has a row, and which id a holder still names without one.
//!
//! One owner for the question "is this media in Tenant Media". Every read goes through `TenantMedia`, whose fields are
//! private, so a read cannot miss the mark of a row that left with a clearing Modify (`asked`).
//!
//! Entry points: `TenantMedia`, `TenantMediaImage`.

use crate::assumptions::{Assumption, assume};
use crate::media::{Id, MediaObject};
use std::cell::{Ref, RefCell, RefMut};
use std::collections::{HashMap, HashSet};

/// The content of `TenantMedia`, copied out for what is no read of AL code: the state lines, the login image, the
/// install-left check and Rust tests.
#[derive(Debug, Default, Clone)]
pub struct TenantMediaImage {
    pub rows: HashMap<Id, MediaObject>,
    pub removed: HashSet<Id>,
    pub clear_released: HashSet<Id>,
}

#[derive(Debug, Default)]
pub struct TenantMedia {
    /// One row per media object, by id.
    rows: RefCell<HashMap<Id, MediaObject>>,
    /// Media a Modify or Delete of one holder removed from Tenant Media while a row of another table, or another field,
    /// still holds the id (streams/media/TestMediaPngImport.al:441-674 QE_Media_*): that holder has no value any more.
    removed: RefCell<HashSet<Id>>,
    /// Media that left Tenant Media with the Modify that cleared the Media field holding them (corpus PR 2085
    /// FieldRefValueMediaZeroGuid.al:458 Media_Stored_Imported_ZeroKinds, assumption `media-text-guid-and-tenant-media`). The
    /// Modify and the cleared field are pinned (corpus:"LT StT Media"/MediaClearFieldAndTwoFields) and read nothing of it;
    /// a read that asks whether such a media is still there marks the assumption (`asked`).
    clear_released: RefCell<HashSet<Id>>,
}

impl TenantMedia {
    /// A read asks whether media `id` (`None`: every media) is in Tenant Media. The answer for a media a clearing Modify
    /// removed is the assumption's, so the read marks it. The only mark of `clear_released`.
    fn asked(&self, id: Option<Id>) {
        let cleared = self.clear_released.borrow();
        if id.map_or(!cleared.is_empty(), |id| cleared.contains(&id)) {
            assume(Assumption::MediaTextGuidAndTenantMedia);
        }
    }

    /// The Tenant Media row of `id`.
    pub fn row(&self, id: Id) -> Option<Ref<'_, MediaObject>> {
        self.asked(Some(id));
        Ref::filter_map(self.rows.borrow(), |rows| rows.get(&id)).ok()
    }

    /// The Tenant Media row of `id`, to change it in place.
    pub fn row_mut(&self, id: Id) -> Option<RefMut<'_, MediaObject>> {
        self.asked(Some(id));
        RefMut::filter_map(self.rows.borrow_mut(), |rows| rows.get_mut(&id)).ok()
    }

    /// Whether `id` has a Tenant Media row.
    pub fn holds(&self, id: Id) -> bool {
        self.row(id).is_some()
    }

    /// Every Tenant Media row.
    pub fn rows(&self) -> Ref<'_, HashMap<Id, MediaObject>> {
        self.asked(None);
        self.rows.borrow()
    }

    /// Whether a holder names `id` while its row is gone (`removed`).
    pub fn row_gone(&self, id: Id) -> bool {
        self.asked(Some(id));
        self.removed.borrow().contains(&id)
    }

    /// A Delete of the Tenant Media row of `id` by AL code: the row, when there was one. Its answer tells whether the row
    /// was there, so it is a read.
    pub fn delete_row(&self, id: Id) -> Option<MediaObject> {
        self.asked(Some(id));
        self.release(id)
    }

    /// A new row.
    pub fn put(&self, id: Id, object: MediaObject) {
        self.rows.borrow_mut().insert(id, object);
    }

    /// The write of a holder removes the row of `id`; a holder that still names the id has no value (`removed`).
    pub fn release(&self, id: Id) -> Option<MediaObject> {
        let object = self.rows.borrow_mut().remove(&id)?;
        self.removed.borrow_mut().insert(id);
        Some(object)
    }

    /// The Modify that cleared the Media field holding `id` released it: the reads of its row mark the assumption from here on.
    pub fn cleared_by_modify(&self, id: Id) {
        if !self.rows.borrow().contains_key(&id) {
            self.clear_released.borrow_mut().insert(id);
        }
    }

    /// A rollback takes the row of `id` with the import that made it.
    pub fn roll_back_import(&self, id: Id) {
        self.rows.borrow_mut().remove(&id);
    }

    /// A field was set to `id`: whether no row holds it, and then the field names it without a value (`removed`).
    pub fn named_without_row(&self, id: Id) -> bool {
        let without = !self.holds(id);
        if without {
            self.removed.borrow_mut().insert(id);
        }
        without
    }

    /// A rollback brings the rows of `back` back, with a value again.
    pub fn restore(&self, back: Vec<(Id, MediaObject)>) {
        for (id, _) in &back {
            self.removed.borrow_mut().remove(id);
            self.clear_released.borrow_mut().remove(id);
        }
        self.rows.borrow_mut().extend(back);
    }

    /// The content, for what is no read of AL code (`TenantMediaImage`).
    pub fn image(&self) -> TenantMediaImage {
        TenantMediaImage {
            rows: self.rows.borrow().clone(),
            removed: self.removed.borrow().clone(),
            clear_released: self.clear_released.borrow().clone(),
        }
    }

    /// The content of `image` into these cells.
    pub fn set_image(&self, image: &TenantMediaImage) {
        self.rows.borrow_mut().clone_from(&image.rows);
        self.removed.borrow_mut().clone_from(&image.removed);
        self.clear_released.borrow_mut().clone_from(&image.clear_released);
    }
}
