//! The identity of a temporary record's private table (ADR-010) and what the runtime notes on it.
//!
//! Entry point: [`TempId`], reached as `al_builtins::value::TempId`. The rows live in the session (al-vm); the marks a
//! handle carries are owned by al-vm `variant_copy.rs`.

use crate::assumptions::{Assumption, assume};
use crate::value::{RecordState, Value};
use std::cell::{Cell, RefCell};
use std::rc::Rc;

/// The identity of the private table of a temporary record. Records that share the table (a record
/// state clone, `Copy(x, true)`) hold clones of one `TempId`; when the last is dropped the id goes onto
/// the session's release queue and the session frees the table, as `DotNetObject` hands its handle back
/// (`Drop` never reaches into the session).
/// The marks belong to the one handle, not to the table; a clone keeps them. So does the company the record's FlowFields read
/// their source tables in ([`TempId::source_company`]).
#[derive(Clone)]
pub struct TempId(Rc<TempToken>, HandleMarks, Option<Rc<str>>);

impl RecordState {
    /// `Clear` or `ClearAll` of a temporary record whose FlowFields read another company: they and `CurrentCompany()` are
    /// the session company's again (assumption temp-record-flowfield-company). A record without a source company keeps its
    /// company: that of a TableType = Temporary table never has one, and is not measured.
    pub fn clear_temporary_company(&mut self) {
        self.duplicate_temporary_company();
        if let Some(id) = &mut self.temp_id
            && id.source_company().is_some()
        {
            assume(Assumption::TempRecordFlowfieldCompany);
            id.set_source_company(None);
        }
    }

    /// The copy `RecordRef.Duplicate` makes: as [`Self::temporary_copy_company`] when the record's FlowFields read another
    /// company, else unchanged (not measured).
    pub fn duplicate_temporary_company(&mut self) {
        if self.temp_id.as_ref().is_some_and(|id| id.source_company().is_some()) {
            self.temporary_copy_company();
        }
    }

    /// The copy `RecordRef.GetTable` makes of a temporary record: its `CurrentCompany()` is the session company, and its
    /// FlowFields keep the source company (assumption temp-record-flowfield-company).
    pub fn temporary_copy_company(&mut self) {
        if self.temporary && self.company.take().is_some() {
            assume(Assumption::TempRecordFlowfieldCompany);
        }
    }
}

/// What al-vm `variant_copy.rs`, the owner of these marks, notes at one handle of a temporary table.
#[derive(Clone, Copy, Default)]
struct HandleMarks {
    /// The record's reads and writes of the rows rest on an assumption (al-vm `Session::store_for` notes it).
    rows: bool,
    /// The record's reads and writes of the rows are refused (al-vm `Session::store_for`): what they hold is not measured.
    refused: bool,
    content: VariantContent,
    /// The holder of the table this handle belongs to ([`TempId::share_own`]): 0 the record, another number a Variant.
    holder: u32,
}

/// A table that `V := Rec` of an object's own record left with several holders, V on an assumption (al-vm `variant_copy.rs`):
/// whether an answer rests on it depends on who wrote the rows.
#[derive(Default)]
struct OwnShare {
    /// The Variants that took the table.
    variants: Cell<u32>,
    /// The store's change counter at the last use of the rows, and the holder that used them. A counter that went on by the
    /// next use tells that this holder wrote.
    last_use: Cell<Option<(u64, u32)>>,
    writers: Cell<Writers>,
}

/// The holders of an [`OwnShare`] that wrote to the table.
#[derive(Clone, Copy, Default, PartialEq)]
enum Writers {
    #[default]
    Nobody,
    One(u32),
    Several,
}

impl OwnShare {
    fn wrote(&self, holder: u32) {
        self.writers.set(match self.writers.get() {
            Writers::Nobody => Writers::One(holder),
            Writers::One(w) if w == holder => Writers::One(w),
            _ => Writers::Several,
        });
    }
}

/// A use of the rows of a temporary table, as far as it decides whether the answer shows who holds the table.
#[derive(Clone, Copy, PartialEq)]
pub enum RowUse {
    /// Any answer may show it.
    Any,
    /// A read that finds one row or none, or an Insert: only a row found, or a key that exists, shows it
    /// ([`TempId::rows_of_others`]).
    ByAnswer,
}

/// How a temporary record came into the Variant that holds it, as far as it decides which table the next Variant gets (al-vm
/// `variant_copy.rs`).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum VariantContent {
    /// Not "assigned", a move keeps the table: that of a record variable, or the one a by-value Variant parameter got for a
    /// record result. Also every record no Variant holds.
    #[default]
    Shared,
    /// By an assignment of a record variable the probes measured.
    Assigned,
    /// By an assignment of a record from a source no probe measured.
    Unmeasured,
}

/// What al-vm `variant_copy.rs` notes at a temporary table whose rows may rest on an assumption. The tables of the "assigned"
/// Variants that were moved into each other while empty share one.
#[derive(Default)]
struct AssumedRows {
    /// An Insert shows whether these Variants have a table each, a read of the empty tables does not.
    by_insert: Cell<bool>,
    /// A write on the assumption has run: from here on every use of the rows rests on it, through whichever record.
    written: Cell<bool>,
}

struct TempToken {
    id: u64,
    assumed: Rc<AssumedRows>,
    /// The store's change counter at the last use of the rows through a flagged handle. A counter that went on by the next use
    /// of the rows tells that this one wrote ([`TempId::use_rows`]).
    flagged_use: Cell<Option<u64>>,
    own: OwnShare,
    release: Rc<RefCell<Vec<u64>>>,
    /// The table was made for a record handed by value (al-vm `record_by_value`): the record it was copied from. The copy's Blob
    /// fields may still share their buffers with that record and its rows.
    by_value_of: Option<std::rc::Weak<RefCell<RecordState>>>,
    /// The primary key of the row the table's last Insert stored while a Blob of the record was empty: a row that may share a
    /// record's Blob buffer once the record moves on (al-vm `temp_blob_share.rs`). Where to look first, never more: the row is
    /// looked up, and the other rows are still searched while holders stay unaccounted for.
    empty_blob_insert_key: RefCell<Option<Vec<Value>>>,
    /// The record state whose Insert noted [`TempToken::empty_blob_insert_key`]; dropped when `RecordRef.SetTable` writes into a
    /// record of the table (al-vm `temp_blob_share.rs`, `measured_open`).
    empty_blob_inserter: RefCell<Option<std::rc::Weak<RefCell<RecordState>>>>,
    /// The records that got the table as the target of `Record.Copy(x, true)`, each with the record it copied (al-vm
    /// `clear_shared_codeunit.rs` counts them apart from the table's other sharers).
    copy_targets: RefCell<Vec<CopyShare>>,
}

/// A live `target.Copy(source, true)` of a temporary table: the target, and the source while it lives.
pub type CopyPair = (Rc<RefCell<RecordState>>, Option<Rc<RefCell<RecordState>>>);

/// What [`TempId::image_parts`] reads of a temporary table's token.
pub struct TempTokenParts {
    pub id: u64,
    /// The table was made for a record handed by value ([`TempId::is_by_value_copy`]).
    pub by_value_copy: bool,
    /// [`TempId::with_empty_blob_insert_key`].
    pub empty_blob_insert_key: Option<Vec<Value>>,
    /// [`TempId::empty_blob_inserter`].
    pub empty_blob_inserter: Option<Rc<RefCell<RecordState>>>,
    /// The live copy targets that still hold the table ([`TempId::copy_targets`]), as records.
    pub copy_targets: Vec<CopyPair>,
}

/// One `target.Copy(source, true)` of a temporary table ([`TempId::note_copy_target`]).
struct CopyShare {
    target: std::rc::Weak<RefCell<RecordState>>,
    source: std::rc::Weak<RefCell<RecordState>>,
}

impl Drop for TempToken {
    fn drop(&mut self) {
        self.release.borrow_mut().push(self.id);
    }
}

impl TempId {
    pub fn new(id: u64, release: Rc<RefCell<Vec<u64>>>) -> TempId {
        TempId::of(id, release, None)
    }

    fn of(id: u64, release: Rc<RefCell<Vec<u64>>>, by_value_of: Option<std::rc::Weak<RefCell<RecordState>>>) -> TempId {
        let token = TempToken {
            id,
            assumed: Rc::default(),
            flagged_use: Cell::new(None),
            own: OwnShare::default(),
            release,
            by_value_of,
            empty_blob_insert_key: RefCell::new(None),
            empty_blob_inserter: RefCell::new(None),
            copy_targets: Default::default(),
        };
        TempId(Rc::new(token), HandleMarks::default(), None)
    }

    /// The company the FlowFields of the record read their source tables in; none: the session's. Apart from the record's own
    /// `CurrentCompany()`: whoever takes the table over (`Copy(x, true)`, `SetTable(x, true)`, `GetTable`) takes the value it
    /// has then, and a later `ChangeCompany` of either record leaves the other (al-vm `companies.rs` is the owner of the rule).
    pub fn source_company(&self) -> Option<Rc<str>> {
        self.2.clone()
    }

    pub fn set_source_company(&mut self, company: Option<&str>) {
        self.2 = company.map(Rc::from);
    }

    /// The table of a temporary record's copy handed by value; `source` is the record it was copied from.
    pub fn new_by_value_copy(id: u64, release: Rc<RefCell<Vec<u64>>>, source: &Rc<RefCell<RecordState>>) -> TempId {
        TempId::of(id, release, Some(Rc::downgrade(source)))
    }

    pub fn id(&self) -> u64 {
        self.0.id
    }

    /// How many record states share the table (`Copy(x, true)`, a record state clone), this one included.
    pub fn sharers(&self) -> usize {
        Rc::strong_count(&self.0)
    }

    /// Flags this handle: its record reads and writes the rows on an assumption (al-vm `variant_copy.rs`).
    pub fn flag_rows(&mut self) {
        self.1.rows = true;
    }

    /// Notes that an Insert into this new table or into `source`'s shows that each has rows of its own, on an assumption.
    pub fn flag_inserts_with(&mut self, source: &TempId) {
        source.0.assumed.by_insert.set(true);
        if let Some(token) = Rc::get_mut(&mut self.0) {
            token.assumed = source.0.assumed.clone();
        }
    }

    /// Takes over what `from` notes on an assumption, for this new handle that stands for the same record.
    pub fn keep_marks_of(&mut self, from: &TempId) {
        if from.rows_flagged() {
            self.flag_rows();
        }
        if from.0.assumed.by_insert.get() {
            self.flag_inserts_with(from);
        }
    }

    /// An Insert into the table: whether it rests on what [`TempId::flag_inserts_with`] noted.
    pub fn insert_is_assumed(&self) -> bool {
        let assumed = &self.0.assumed;
        assumed.written.set(assumed.written.get() || assumed.by_insert.get());
        assumed.by_insert.get()
    }

    /// Whether a use of the rows is refused ([`TempId::rows_refused`]), or [`TempId::use_rows`] has something to answer or to note.
    pub fn rows_watched(&self) -> bool {
        self.rows_refused()
            || self.rows_flagged()
            || self.0.flagged_use.get().is_some()
            || self.0.own.variants.get() > 0
    }

    /// A use of the rows through this handle while the table's store counts `changes`: whether it rests on an assumption. Of a
    /// use [`RowUse::ByAnswer`], the caller also asks [`TempId::rows_of_others`] once it has the answer.
    pub fn use_rows(&self, changes: u64, how: RowUse) -> bool {
        let TempToken {
            assumed,
            flagged_use,
            own,
            ..
        } = &*self.0;
        if flagged_use.take().is_some_and(|at| at != changes) {
            assumed.written.set(true);
        }
        if let Some((_, holder)) = own.last_use.take().filter(|(at, _)| *at != changes) {
            own.wrote(holder);
        }
        if own.variants.get() > 0 {
            own.last_use.set(Some((changes, self.1.holder)));
        }
        let shows_others = how == RowUse::Any && self.rows_of_others();
        if self.1.rows || shows_others {
            flagged_use.set(Some(changes));
        }
        self.rows_flagged() || shows_others
    }

    /// `V := Rec` of an object's own record made this new handle, V's, of the table of `Rec`. `written`: the table was
    /// written to before. Until V's handle and that of `Rec` are used, nothing shows that they have one table.
    pub fn share_own(&mut self, written: bool) {
        let own = &self.0.own;
        if written && own.writers.get() == Writers::Nobody {
            own.wrote(self.1.holder);
        }
        own.variants.set(own.variants.get() + 1);
        self.1.holder = own.variants.get();
    }

    /// Whether a row of the table may be there only because another holder shares it ([`TempId::share_own`]). Were the
    /// tables separate, this holder's would have a subset of the rows: an answer without a row is the same.
    pub fn rows_of_others(&self) -> bool {
        match self.0.own.writers.get() {
            Writers::Nobody => false,
            Writers::One(holder) => holder != self.1.holder,
            Writers::Several => true,
        }
    }

    /// Notes at this handle how its record came into the Variant that holds it.
    pub fn set_variant_content(&mut self, content: VariantContent) {
        self.1.content = content;
    }

    /// What [`TempId::set_variant_content`] noted.
    pub fn variant_content(&self) -> VariantContent {
        self.1.content
    }

    /// Refuses the rows for this handle: what its record's table holds is not measured (al-vm `variant_copy.rs`).
    pub fn refuse_rows(&mut self) {
        self.1.refused = true;
    }

    /// Whether [`TempId::refuse_rows`] refused the rows.
    pub fn rows_refused(&self) -> bool {
        self.1.refused
    }

    /// The record state whose Insert [`TempId::note_empty_blob_insert`] last noted, while it lives (al-vm `login_image`
    /// keeps the note).
    pub fn empty_blob_inserter(&self) -> Option<Rc<RefCell<RecordState>>> {
        self.0
            .empty_blob_inserter
            .borrow()
            .as_ref()
            .and_then(std::rc::Weak::upgrade)
    }

    /// Whether the rows rest on an assumption for this handle: [`TempId::flag_rows`] flagged it, or a write that rests on one ran.
    pub fn rows_flagged(&self) -> bool {
        self.1.rows || self.0.assumed.written.get()
    }

    /// Whether the table was made for a record handed by value ([`TempId::new_by_value_copy`]).
    pub fn is_by_value_copy(&self) -> bool {
        self.0.by_value_of.is_some()
    }

    /// The record a by-value copy was made from, while it lives ([`TempId::new_by_value_copy`]).
    pub fn by_value_source(&self) -> Option<Rc<RefCell<RecordState>>> {
        self.0.by_value_of.as_ref().and_then(std::rc::Weak::upgrade)
    }

    /// The Insert of `inserter` into the table stored a row while a Blob of the record was empty, under the primary key `key`
    /// yields.
    pub fn note_empty_blob_insert<'a>(
        &self,
        inserter: &Rc<RefCell<RecordState>>,
        key: impl Iterator<Item = &'a Value>,
    ) {
        *self.0.empty_blob_inserter.borrow_mut() = Some(Rc::downgrade(inserter));
        let mut slot = self.0.empty_blob_insert_key.borrow_mut();
        let kept = slot.get_or_insert_with(Vec::new);
        kept.clear();
        kept.extend(key.cloned());
    }

    /// Whether `rec` is the record state whose Insert [`TempId::note_empty_blob_insert`] last noted.
    pub fn empty_blob_inserted_by(&self, rec: &Rc<RefCell<RecordState>>) -> bool {
        let inserter = self.0.empty_blob_inserter.borrow();
        inserter
            .as_ref()
            .and_then(std::rc::Weak::upgrade)
            .is_some_and(|r| Rc::ptr_eq(&r, rec))
    }

    /// `RecordRef.SetTable` wrote into a record of the table: no record state counts as the inserter any more.
    pub fn forget_empty_blob_inserter(&self) {
        *self.0.empty_blob_inserter.borrow_mut() = None;
    }

    /// `target.Copy(source, true)` gave `target` the table.
    pub fn note_copy_target(&self, target: &Rc<RefCell<RecordState>>, source: &Rc<RefCell<RecordState>>) {
        self.note_copy_target_of(target, Some(source));
    }

    /// [`TempId::note_copy_target`], also for a share whose source is gone (`None`): a session image (al-vm
    /// `login_image`) notes again on its thaw what [`TempId::image_parts`] read.
    pub fn note_copy_target_of(&self, target: &Rc<RefCell<RecordState>>, source: Option<&Rc<RefCell<RecordState>>>) {
        let mut targets = self.0.copy_targets.borrow_mut();
        targets.retain(|c| c.target.strong_count() > 0 && !std::ptr::eq(c.target.as_ptr(), Rc::as_ptr(target)));
        targets.push(CopyShare {
            target: Rc::downgrade(target),
            source: source.map_or_else(std::rc::Weak::new, Rc::downgrade),
        });
    }

    /// The live records [`TempId::note_copy_target`] noted that still hold this table, by address, each with the address
    /// of the record it copied while that record lives.
    pub fn copy_targets(&self) -> Vec<(usize, Option<usize>)> {
        (self.live_copy_targets().iter())
            .map(|(t, s)| (Rc::as_ptr(t) as usize, s.as_ref().map(|s| Rc::as_ptr(s) as usize)))
            .collect()
    }

    /// Whether `target` got the table by `target.Copy(source, true)` ([`TempId::note_copy_target`]), the source still holds
    /// it, and those two are the only record states that hold it.
    pub fn held_by_one_copy_pair(&self, target: &Rc<RefCell<RecordState>>) -> bool {
        let id = self.0.id;
        self.sharers() == 2
            && self.live_copy_targets().iter().any(|(t, source)| {
                Rc::ptr_eq(t, target)
                    && source.as_ref().is_some_and(|s| {
                        s.try_borrow()
                            .is_ok_and(|s| s.temp_id.as_ref().is_some_and(|t| t.id() == id))
                    })
            })
    }

    /// The live records [`TempId::note_copy_target`] noted that still hold this table, each with the record it copied while
    /// that record lives.
    fn live_copy_targets(&self) -> Vec<CopyPair> {
        let id = self.0.id;
        let holds = |r: &Rc<RefCell<RecordState>>| {
            r.try_borrow()
                .is_ok_and(|r| r.temp_id.as_ref().is_some_and(|t| t.id() == id))
        };
        (self.0.copy_targets.borrow().iter())
            .filter_map(|c| c.target.upgrade().filter(holds).map(|t| (t, c.source.upgrade())))
            .collect()
    }

    /// Everything the token holds, read through one destructure with no `..`, for a session image (al-vm `login_image`):
    /// a field added to the token fails that image's compile here.
    pub fn image_parts(&self) -> TempTokenParts {
        let TempToken {
            id,
            // No image is taken of a record whose rows are watched ([`TempId::rows_watched`]).
            assumed: _,
            flagged_use: _,
            own: _,
            // The session's release queue: the thaw makes the table in the thawn session, with that session's queue.
            release: _,
            by_value_of,
            empty_blob_insert_key,
            empty_blob_inserter,
            copy_targets: _,
        } = &*self.0;
        TempTokenParts {
            id: *id,
            by_value_copy: by_value_of.is_some(),
            empty_blob_insert_key: empty_blob_insert_key.borrow().clone(),
            empty_blob_inserter: empty_blob_inserter.borrow().as_ref().and_then(std::rc::Weak::upgrade),
            copy_targets: self.live_copy_targets(),
        }
    }

    /// `f` of the key [`TempId::note_empty_blob_insert`] last noted.
    pub fn with_empty_blob_insert_key<R>(&self, f: impl FnOnce(Option<&[Value]>) -> R) -> R {
        f(self.0.empty_blob_insert_key.borrow().as_deref())
    }
}

impl std::fmt::Debug for TempId {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "TempId({})", self.0.id)
    }
}
