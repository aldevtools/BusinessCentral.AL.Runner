//! A copy of a RecordRef (al-runner issue 6924).
//!
//! `V := RecRef` gives a Variant that holds a RecordRef (corpus:"LT VRR Tests"/Variant_RecordRef_ThenRecord), and the RecordRef
//! taken back out shares the record buffer with the original while both are open: a field written through one is read through
//! the other (corpus:"LT CX Variants"/RecordToRecordRef_Implicit).
//!
//! Every copy of an open RecordRef is a RecordRef of its own on that buffer, so when one copy leaves the buffer (Close, Open
//! again) the others still hold it open, positioned as they were. Pinned by recordref-fieldref/recordref/
//! corpus:"RecordRef In Variant Close" for `V := RecRef` (corpus:"RecordRef In Variant Close"/Variant_OriginalClosed_VariantItself, corpus:"RecordRef In Variant Close"/Variant_OriginalClosed_TakenOutRecordRef, corpus:"RecordRef In Variant Close"/Variant_OriginalClosed_TakenOutBeforeClose, corpus:"RecordRef In Variant Close"/Variant_TakenOutClosed_VariantAndOriginal, Format of the Variant not empty, IsRecordRef, the row taken back
//! out), `R := V` then `R.Close()` (corpus:"RecordRef In Variant Close"/Variant_TakenOutClosed_VariantAndOriginal), the original opened again (corpus:"RecordRef In Variant Close"/Variant_OriginalOpenedAgain_TakenOutRecordRef, corpus:"RecordRef In Variant Close"/Variant_OriginalCleared_TakenOutRecordRef), a Variant by value and by var (corpus:"RecordRef In Variant Close"/VariantByValue_OriginalClosed_Callee, corpus:"RecordRef In Variant Close"/VariantByValue_CalleeClosesTakenOut_Caller, corpus:"RecordRef In Variant Close"/VariantByVar_OriginalClosed_Callee, corpus:"RecordRef In Variant Close"/VariantByVar_CalleeClosesTakenOut_Caller, corpus:"RecordRef In Variant Close"/RecordRefArgument_VariantParameter_Close), a
//! RecordRef handed to a Variant parameter (corpus:"RecordRef In Variant Close"/RecordRefArgument_VariantParameter_Close), `RR2 := RR` with a Close of either side (corpus:"RecordRef In Variant Close"/RecordRefAssign_OriginalClosed_Copy, corpus:"RecordRef In Variant Close"/RecordRefAssign_CopyClosed_Original, corpus:"RecordRef In Variant Close"/RecordRefAssign_OriginalMoves_Copy), a move of either side
//! seen by the other (corpus:"RecordRef In Variant Close"/RecordRefAssign_OriginalMoves_Copy) and a RecordRef parameter by value that the callee closes (corpus:"RecordRef In Variant Close"/RecordRefByValue_CalleeCloses_Caller, corpus:"RecordRef In Variant Close"/CloseByValue).

use al_builtins::assumptions::{self, Assumption};
use al_builtins::library_kind::LibraryKind;
use al_builtins::native::Signal;
use al_builtins::value::{LibraryValue, RecordState, RtType, Value};
use std::cell::RefCell;
use std::rc::{Rc, Weak};

type Lib = Rc<RefCell<LibraryValue>>;
type WeakLib = Weak<RefCell<LibraryValue>>;

/// "Microsoft.Dynamics.Nav.Runtime.NavVariant variable not initialized." (NotInitialized): `RecordRef.SetTable` and
/// `RecordRef.GetTable` of a Variant that holds nothing (corpus:"LT WC Set Table Variant"/WC_SetTable_EmptyVariant;
/// corpus:"RRF GetTable Variant Kinds"/GetTable_UnassignedVariant_AssertError, corpus:"RRF GetTable Variant Kinds"/GetTable_UnassignedVariant_TryFunction).
pub(crate) fn variant_not_initialized() -> Signal {
    crate::transactions::al_error_code(
        "Microsoft.Dynamics.Nav.Runtime.NavVariant variable not initialized.",
        "NotInitialized",
    )
}

/// What the `RecordRef.GetTable` that runs was given (refs.rs `ref_op`).
#[derive(Default)]
pub(crate) struct VariantRefs {
    /// The `RecordRef.GetTable` that runs was given a Variant (refs.rs `ref_op`).
    pub(crate) get_table: bool,
    /// The `Page.Run` that starts was given its record as a variable of type Variant (`unopened_refs.rs`
    /// `page_run_names_variant`), read once by the static run (`pages/pageops.rs`).
    pub(crate) page_run_record: bool,
    /// Live typed RecordRef handles copied by assignment or by an event argument, with how the pair was made.
    typed_aliases: Vec<(WeakLib, WeakLib, PairMade)>,
    /// RecordRef handles a Variant holds (`variant_copy`): a RecordRef assigned from one makes no typed alias.
    variant_held: Vec<WeakLib>,
    /// RecordRef handles that a call bound to a `var` Variant parameter (`note_bound_to_var`).
    bound_to_var: Vec<WeakLib>,
    /// RecordRef handles the write-back of a `var` parameter handed back (`note_handed_back`): a GetTable on a buffer one of
    /// them holds runs through an assumption (`install_get_table_buffer`).
    handed_back: Vec<HandedBack>,
    /// The record a `FilterPageBuilder` control holds while its `[FilterPageHandler]` runs (filterpage.rs): the
    /// builder's two holds on it are no other RecordRef, since the control takes what the handler's RecordRef ends on.
    filter_page_record: Option<Weak<RefCell<RecordState>>>,
    /// The RecordRef that handler was given: `:=` into it writes this handle (`assign_to_handed`).
    filter_page_handed: Option<WeakLib>,
    /// The records a `[FilterPageHandler]` left the caller's RecordRef of `AddRecordRef` on, and each record that took its state
    /// from one (`note_filter_page_left`). The mark stands on the record: every handle on it finds it.
    filter_page_moved: Vec<Weak<RefCell<RecordState>>>,
    /// The RecordRefs a `[FilterPageHandler]` left not open. `:=` and a Variant share such a handle (`own_copy`).
    filter_page_closed: Vec<WeakLib>,
}

/// A RecordRef handle the write-back of a `var` RecordRef parameter handed back (`VariantRefs::note_handed_back`).
struct HandedBack {
    handle: WeakLib,
    /// Its last write-back went into a `var` parameter of the caller: the `var` chain still runs.
    into_var_parameter: bool,
    /// The handles main's write-back copies left in the outer frames of the `var` chain, outermost first (`MainLeft`).
    main_left: Vec<MainLeft>,
}

impl HandedBack {
    /// Whether this is the entry of `handle`.
    fn is(&self, handle: &Lib) -> bool {
        self.handle.as_ptr() == Rc::as_ptr(handle)
    }
}

/// A handle main's write-back copy of a `var` RecordRef parameter left behind: main gave the frame at call level `level` a
/// copy, and the frames below it that shared the old handle kept it, on `buffer`. Head hands the one handle back instead
/// (`hands_back_handle`), so it counts main's left handles only where it keeps main's answer (`VariantRefs::main_holders`).
struct MainLeft {
    level: usize,
    buffer: Weak<RefCell<RecordState>>,
}

/// What main's left handles `left` of RecordRef `handle` become when the frame at call level `level` takes `handle` back
/// from a call it made. `copied`: main gave the frame a copy (the write-back of a `var` RecordRef parameter), not the
/// callee's handle itself (a `var` subscriber's write-back to its publisher, `VariantRefs::note_passed_back`).
fn take_back(left: &mut Vec<MainLeft>, handle: &Lib, level: usize, copied: bool) {
    match left.iter().position(|l| level < l.level) {
        // The frame held a left handle (the frames from the one before up to this level held it): the frames below keep
        // it, and the frames above have returned. A frame that held a copy of its own ends the left handle.
        Some(i) => {
            left.truncate(i + 1);
            if i > 0 && left[i - 1].level == level {
                left.pop();
            } else {
                left[i].level = level;
            }
        }
        // The frame held the callee's handle: main's copy leaves it to the frames below, unless the frame already held a
        // copy of its own (no frame below shares it).
        None if copied && left.last().map(|l| l.level) != Some(level) => left.push(MainLeft {
            level,
            buffer: match &*handle.borrow() {
                LibraryValue::RecordRef(rec) => Rc::downgrade(rec),
                _ => Weak::new(),
            },
        }),
        None => {}
    }
}

/// How a typed alias pair was made (`VariantRefs::copy_typed_alias`).
#[derive(Clone, Copy, PartialEq)]
pub(crate) enum PairMade {
    /// `Alias := Ref` (corpus:"REC RecordRefGetTable Tests"/GetTableUpdatesAnAssignedAliasOfTheSameTable), and main's write-back copy.
    Assignment,
    /// A subscriber's by-value RecordRef parameter (corpus:"REC RecordRefGetTable Tests"/GetTableInByValueSubscriberChangesPublisherRow).
    EventArgument,
}

/// The value a copy of the RecordRef `h` holds: for an open one, a RecordRef of its own on the same buffer. A RecordRef that is
/// not open is handed on as it is: Format of a Variant holding one ends the test with an uncatchable CLR exception on BC
/// (the file header of corpus:"RecordRef In Variant Close"), so nothing pins another answer.
pub(crate) fn own_copy(h: &Lib) -> Value {
    let copy = match &*h.borrow() {
        LibraryValue::RecordRef(rec) => Rc::new(RefCell::new(LibraryValue::RecordRef(rec.clone()))),
        _ => h.clone(),
    };
    Value::Library(LibraryKind::RecordRef, copy)
}

impl crate::Session {
    /// What `:=` of RecordRef `h` stores at `p`, a Variant or a RecordRef: a RecordRef of its own on the same buffer, or
    /// the handle a running `[FilterPageHandler]` was given (`VariantRefs::assign_to_handed`).
    pub(crate) fn recordref_assigned(&mut self, h: &Lib, p: &al_ir::Place, f: &mut crate::Frame) -> Value {
        self.variant_refs.filter_page_left_read(h);
        if matches!(self.place_type(p, f), al_builtins::value::RtType::Variant) {
            return self.variant_refs.variant_copy(h);
        }
        if self.variant_refs.filter_page_handler_runs()
            && let Ok(Value::Library(_, slot)) = self.read(p, f)
            && let Some(handed) = self.variant_refs.assign_to_handed(h, &slot)
        {
            return handed;
        }
        self.variant_refs.copy_typed_alias(h, PairMade::Assignment)
    }
}

/// RecordRef `h` goes into a Variant or a parameter: its record is a measured Blob source no longer
/// (`blob_transfer::recordref_aliased`). A RecordRef assignment keeps it.
fn handed_on(h: &Lib) {
    if let LibraryValue::RecordRef(rec) = &*h.borrow() {
        crate::blob_transfer::recordref_aliased(rec);
    }
}

/// Whether a RecordRef handed to a parameter of type `ty` goes through `VariantRefs::param_value`: by value to a RecordRef or
/// Variant parameter, or bound to a `var` Variant parameter. A `var` RecordRef parameter keeps the caller's handle as it is.
pub(crate) fn takes_param(ty: &RtType, by_var: bool) -> bool {
    match ty {
        RtType::Variant => true,
        RtType::Library(LibraryKind::RecordRef) => !by_var,
        _ => false,
    }
}

/// Whether a parameter of type `ty` is a `var RecordRef` one: it keeps the caller's handle (`takes_param`), and its write-back
/// is `Store::CallBack { var_recordref: true }` (`hands_back_handle`).
pub(crate) fn var_recordref_param(ty: &RtType, by_var: bool) -> bool {
    by_var && matches!(ty, RtType::Library(LibraryKind::RecordRef))
}

/// Whether store `how` of a RecordRef into a RecordRef place hands the handle over as it is: the write-back of a parameter the
/// callee declares `var RecordRef` (`var_recordref_param`). Every other write-back (a `var` Variant parameter) keeps main's
/// copy (`copy_typed_alias`). The parameter got the caller's handle, so the write-back gives the caller the callee's variable
/// itself, never a copy: a copy would make a typed alias pair of one variable, and the callee's handle would stay a second
/// holder of the buffer in every outer frame of a `var` chain (al-runner issue 8991; ASSUMED
/// var-recordref-writeback-same-handle until its probe is pinned).
pub(crate) fn hands_back_handle(how: crate::var_option::Store) -> bool {
    matches!(
        how,
        crate::var_option::Store::CallBack {
            var_recordref: true,
            ..
        }
    )
}

/// Whether RecordRef `handle` is open on buffer `current`.
fn holds_buffer(handle: &Lib, current: &crate::records::Rec) -> bool {
    matches!(&*handle.borrow(), LibraryValue::RecordRef(rec) if Rc::ptr_eq(rec, current))
}

impl VariantRefs {
    /// Holds what a new session holds (`install_left.rs`). Every field is named: a new one does not compile here until
    /// it is decided.
    pub(crate) fn as_new(&self) -> bool {
        let VariantRefs {
            get_table,
            page_run_record,
            typed_aliases,
            variant_held,
            bound_to_var,
            handed_back,
            filter_page_record,
            filter_page_handed,
            filter_page_moved,
            filter_page_closed,
        } = self;
        !get_table
            && !page_run_record
            && typed_aliases.is_empty()
            && variant_held.is_empty()
            && bound_to_var.is_empty()
            && handed_back.is_empty()
            && filter_page_record.is_none()
            && filter_page_handed.is_none()
            && filter_page_moved.is_empty()
            && filter_page_closed.is_empty()
    }

    /// Holds what a new session holds as far as code can tell: no `GetTable` runs, every Variant-held handle is gone and
    /// every typed alias pair has a half that is gone. Each reader upgrades the handles and passes over a gone one (a pair
    /// only when both halves live: `has_typed_alias`), and each note drops them first (`note_variant_held`,
    /// `copy_typed_alias`), so such lists answer as empty ones. What a session image of the login requires (issue 8211).
    pub(crate) fn holds_no_live_handle(&self) -> bool {
        let VariantRefs {
            get_table,
            page_run_record,
            typed_aliases,
            variant_held,
            bound_to_var,
            handed_back,
            filter_page_record,
            filter_page_handed,
            filter_page_moved,
            filter_page_closed,
        } = self;
        !get_table
            && !page_run_record
            && filter_page_record.is_none()
            && filter_page_handed.is_none()
            && typed_aliases
                .iter()
                .all(|(a, b, _)| a.strong_count() == 0 || b.strong_count() == 0)
            && variant_held.iter().all(|h| h.strong_count() == 0)
            && bound_to_var.iter().all(|h| h.strong_count() == 0)
            && handed_back.iter().all(|e| e.handle.strong_count() == 0)
            && filter_page_moved.iter().all(|r| r.strong_count() == 0)
            && filter_page_closed.iter().all(|h| h.strong_count() == 0)
    }

    /// The value a parameter of type `ty` gets for RecordRef `handle` (`takes_param`). By value: a RecordRef of its own on
    /// the same buffer, so the callee's Close leaves the caller's open; a subscriber's RecordRef parameter is a typed alias.
    /// Bound to a `var` Variant: the Variant holds the caller's handle, noted as Variant-held, so a RecordRef assigned from
    /// it is no typed alias.
    pub(crate) fn param_value(&mut self, handle: Lib, ty: &RtType, by_var: bool, is_subscriber: bool) -> Value {
        handed_on(&handle);
        self.filter_page_left_read(&handle);
        match ty {
            RtType::Variant if by_var => {
                self.note_variant_held(&handle);
                Value::Library(LibraryKind::RecordRef, handle)
            }
            RtType::Variant => self.variant_copy(&handle),
            _ if is_subscriber => self.copy_typed_alias(&handle, PairMade::EventArgument),
            _ => own_copy(&handle),
        }
    }

    /// The copy of RecordRef `source` that a Variant gets (`own_copy`); its handle is noted as held by a Variant.
    pub(crate) fn variant_copy(&mut self, source: &Lib) -> Value {
        handed_on(source);
        let copy = own_copy(source);
        if let Value::Library(_, handle) = &copy {
            self.note_variant_held(handle);
        }
        copy
    }

    /// Notes `handle` as handed back by the write-back of a `var` RecordRef parameter (`hands_back_handle`) to the frame at
    /// call level `level`. `into_var_parameter`: the place it went to is a `var` parameter of the caller, where main's copy
    /// left the old handle to the frames below (`take_back`); any other place ends the `var` chain and main's left handles.
    pub(crate) fn note_handed_back(&mut self, handle: &Lib, into_var_parameter: bool, level: usize) {
        let mut main_left = self.take_entry(handle).map(|e| e.main_left).unwrap_or_default();
        if into_var_parameter {
            take_back(&mut main_left, handle, level, true);
        } else {
            main_left.clear();
        }
        self.handed_back.push(HandedBack {
            handle: Rc::downgrade(handle),
            into_var_parameter,
            main_left,
        });
    }

    /// The publisher's frame at call level `level` takes RecordRef `handle` back from a `var` subscriber: main passed the
    /// subscriber's handle itself, no copy (`take_back`).
    pub(crate) fn note_passed_back(&mut self, handle: &Lib, level: usize) {
        if let Some(e) = self.handed_back.iter_mut().find(|e| e.is(handle)) {
            take_back(&mut e.main_left, handle, level, false);
        }
    }

    /// Removes and returns the entry of `handle`, and the entries of handles that are gone.
    fn take_entry(&mut self, handle: &Lib) -> Option<HandedBack> {
        self.handed_back.retain(|e| e.handle.strong_count() > 0);
        let i = self.handed_back.iter().position(|e| e.is(handle))?;
        Some(self.handed_back.swap_remove(i))
    }

    /// Main's count of the holders of buffer `current`: head's, and the handles main's write-back copies left on it
    /// (`MainLeft`), which main's pinned check counted.
    fn main_holders(&self, current: &crate::records::Rec) -> usize {
        let left = self
            .handed_back
            .iter()
            .filter(|e| e.handle.strong_count() > 0)
            .flat_map(|e| &e.main_left)
            .filter(|l| l.buffer.as_ptr() == Rc::as_ptr(current))
            .count();
        Rc::strong_count(current) + left
    }

    /// Whether the last write-back that handed `handle` back went into a `var` parameter of the caller: the `var` chain still
    /// runs, and its outer frames hold the handle too. Handed back into any other place, the handle reads as main's
    /// write-back copy did.
    fn in_var_chain(&self, handle: &Lib) -> bool {
        self.handed_back.iter().any(|e| e.into_var_parameter && e.is(handle))
    }

    /// The live handles the write-back of a `var` parameter handed back that hold buffer `current`, each with whether it went
    /// into a `var` parameter of the caller (`note_handed_back`).
    fn handed_back_holders<'a>(&'a self, current: &'a crate::records::Rec) -> impl Iterator<Item = (Lib, bool)> + 'a {
        self.handed_back
            .iter()
            .filter_map(|e| Some((e.handle.upgrade()?, e.into_var_parameter)))
            .filter(|(h, _)| holds_buffer(h, current))
    }

    /// Notes `handle`, the RecordRef of a RecordRef place that a call binds to a `var` Variant parameter
    /// (`AuxSite::IntoVarVariant`). BC does not compile that call (AL0133, corpus PR 2757, must-not-compile 6216), the checker lets
    /// it through: `Page.Run` of it refuses once it is not open (`unopened_refs.rs`). A Variant shares the handle of a RecordRef
    /// that is not open (`own_copy`), so the note holds for every Variant that has it.
    pub(crate) fn note_bound_to_var(&mut self, handle: &Lib) {
        if !self.bound_to_var(handle) {
            self.bound_to_var.retain(|h| h.strong_count() > 0);
            self.bound_to_var.push(Rc::downgrade(handle));
        }
    }

    /// Whether a call bound the RecordRef `handle` to a `var` Variant parameter (`note_bound_to_var`).
    pub(crate) fn bound_to_var(&self, handle: &Lib) -> bool {
        self.bound_to_var.iter().any(|h| h.as_ptr() == Rc::as_ptr(handle))
    }

    /// Notes `handle` as held by a Variant: a Variant's copy, or a RecordRef bound to a `var` Variant parameter.
    pub(crate) fn note_variant_held(&mut self, handle: &Lib) {
        self.variant_held.retain(|h| h.strong_count() > 0);
        self.variant_held.push(Rc::downgrade(handle));
    }

    /// The copy of RecordRef `source` that a RecordRef variable or a RecordRef parameter of a subscriber gets. The pair is
    /// kept as a typed alias (an assigned RecordRef, a by-value event argument: corpus:"REC RecordRefGetTable Tests"/GetTableInByValueSubscriberChangesPublisherRow,
    /// corpus:"REC RecordRefGetTable Tests"/GetTableUpdatesAnAssignedAliasOfTheSameTable) only when `source` is not a handle a Variant holds; a RecordRef assigned from a Variant was not measured.
    pub(crate) fn copy_typed_alias(&mut self, source: &Lib, made: PairMade) -> Value {
        if self
            .variant_held
            .iter()
            .any(|h| h.upgrade().is_some_and(|h| Rc::ptr_eq(&h, source)))
        {
            return own_copy(source);
        }
        let copy = own_copy(source);
        if let Value::Library(_, handle) = &copy
            && !Rc::ptr_eq(source, handle)
        {
            self.typed_aliases
                .retain(|(a, b, _)| a.strong_count() > 0 && b.strong_count() > 0);
            self.typed_aliases
                .push((Rc::downgrade(source), Rc::downgrade(handle), made));
        }
        copy
    }

    /// How the typed alias pair was made whose copy `receiver` is (corpus:"REC RecordRefGetTable Tests"/GetTableUpdatesAnAssignedAliasOfTheSameTable measures GetTable on the
    /// copy, not on the source), when both handles still share `current`.
    fn typed_alias(&self, receiver: &Lib, current: &crate::records::Rec) -> Option<PairMade> {
        self.typed_aliases.iter().find_map(|(a, b, made)| {
            let (a, b) = (a.upgrade()?, b.upgrade()?);
            (Rc::ptr_eq(receiver, &b) && holds_buffer(&a, current) && holds_buffer(&b, current)).then_some(*made)
        })
    }

    /// The buffer GetTable with a Record of the same table writes for receiver `lib`, the copy of a live typed pair made
    /// `made` on `current` (`install_get_table_buffer`): `None` for a buffer of its own.
    fn typed_pair_buffer(
        &self,
        lib: &Lib,
        current: &crate::records::Rec,
        made: PairMade,
        copy: &RecordState,
    ) -> Result<Option<crate::records::Rec>, Signal> {
        let holders: Vec<(Lib, bool)> = self.handed_back_holders(current).collect();
        // No probe cell measures an event-argument pair after a hand-back, so it keeps main's answer, which main's
        // write-back copy decided. The receiver handed back into a by-value place: the copy replaced its handle, the pair
        // was gone, and it got a buffer of its own.
        if made == PairMade::EventArgument
            && holders
                .iter()
                .any(|(h, into_var_parameter)| !into_var_parameter && Rc::ptr_eq(h, lib))
        {
            return Ok(None);
        }
        // An assigned pair a handed-back handle holds is what the probe cells measure (AliasGetTableInVarCalleeAfterInnerVarCall,
        // OriginalHandedBackThenAliasGetTable, VarEventGetTableAssignedAlias): head's holders. Every other pair keeps main's
        // answer: main's pinned check, on main's holders.
        let measured = made == PairMade::Assignment && !holders.is_empty();
        let pinned = {
            let buffer = current.borrow();
            let plain = |r: &RecordState| r.filters.is_empty() && r.key == 0 && r.adhoc.is_none();
            let count = if measured {
                Rc::strong_count(current)
            } else {
                self.main_holders(current)
            };
            plain(copy) && plain(&buffer) && count == 2
        };
        if !pinned {
            return Err(Signal::Unsupported(
                "GetTable on a RecordRef that shares its row with another handle, outside the pinned shape (two handles, unfiltered, primary key, same table, not temporary) (not pinned)".into(),
            ));
        }
        if !holders.is_empty() {
            // Measured, or an event-argument pair main passed with the same two holders: what the handles read after the
            // GetTable follows the hand-back.
            assumptions::assume(Assumption::VarRecordrefWritebackSameHandle);
        }
        Ok(Some(current.clone()))
    }

    /// Notes the record a `FilterPageBuilder` hands to its handler and the RecordRef it hands it in, or with `None` that the
    /// handler returned.
    pub(crate) fn note_filter_page_record(&mut self, record: Option<&crate::records::Rec>, handed: Option<&Lib>) {
        self.filter_page_record = record.map(Rc::downgrade);
        self.filter_page_handed = handed.map(Rc::downgrade);
    }

    /// A `[FilterPageHandler]` left RecordRef `h` on another record or not open: only the assumption
    /// `filter-page-handler-record-ref` gives that, so each later read of it carries the mark, also through another handle and
    /// in a later test (`filter_page_left_read`).
    pub(crate) fn note_filter_page_left(&mut self, h: &Lib) {
        self.end_filter_page_left(h);
        match &*h.borrow() {
            LibraryValue::RecordRef(r) => self.filter_page_moved.push(Rc::downgrade(r)),
            _ => self.filter_page_closed.push(Rc::downgrade(h)),
        }
    }

    /// RecordRef `h` has a state of its own: what a handler left in it is gone.
    fn end_filter_page_left(&mut self, h: &Lib) {
        self.filter_page_closed
            .retain(|l| l.strong_count() > 0 && l.as_ptr() != Rc::as_ptr(h));
        self.filter_page_moved.retain(|r| r.strong_count() > 0);
        if let LibraryValue::RecordRef(on) = &*h.borrow() {
            self.filter_page_moved.retain(|r| r.as_ptr() != Rc::as_ptr(on));
        }
    }

    /// RecordRef `h` is read, assigned or handed on: the mark when it is what a `[FilterPageHandler]` left. Returns whether.
    pub(crate) fn filter_page_left_read(&self, h: &Lib) -> bool {
        if let LibraryValue::RecordRef(r) = &*h.borrow() {
            return self.filter_page_moved_read(r);
        }
        let left = self.filter_page_closed.iter().any(|l| l.as_ptr() == Rc::as_ptr(h));
        if left {
            assumptions::assume(Assumption::FilterPageHandlerRecordRef);
        }
        left
    }

    /// `filter_page_left_read` for a RecordRef, FieldRef or KeyRef on `rec`.
    pub(crate) fn filter_page_moved_read(&self, rec: &crate::records::Rec) -> bool {
        let left = self.filter_page_moved.iter().any(|r| r.as_ptr() == Rc::as_ptr(rec));
        if left {
            assumptions::assume(Assumption::FilterPageHandlerRecordRef);
        }
        left
    }

    /// `method` of RecordRef `lib` answered `result`. `Open`, `Close` and `GetTable` gave `lib` a state of its own. `Copy` and
    /// `GetTable` gave it the state of their argument, `Duplicate` gave `result` the state of `lib`: with the mark when that was
    /// what a handler left (`of_argument`, `of_receiver`).
    pub(crate) fn filter_page_left_after(
        &mut self,
        method: &str,
        lib: &Lib,
        result: &Value,
        of_receiver: bool,
        of_argument: bool,
    ) {
        match (method, result) {
            ("Copy" | "GetTable", _) if of_argument => self.note_filter_page_left(lib),
            ("Open" | "Close" | "GetTable", _) => self.end_filter_page_left(lib),
            ("Duplicate", Value::Library(_, copy)) if of_receiver => self.note_filter_page_left(copy),
            _ => {}
        }
    }

    /// Whether a `[FilterPageHandler]` runs.
    pub(crate) fn filter_page_handler_runs(&self) -> bool {
        self.filter_page_handed.is_some()
    }

    /// `slot := source` while `slot` holds the RecordRef a `[FilterPageHandler]` was given: the handle stays and takes what
    /// the assignment gives, so the caller's RecordRef of `AddRecordRef` shows it while the handler still runs (assumption
    /// `filter-page-handler-record-ref`: B_Assign_Set9, B_Assign_Untouched, B_AssignThenSet7_Untouched,
    /// B_AssignChild_Untouched). `None` for every other RecordRef.
    pub(crate) fn assign_to_handed(&mut self, source: &Lib, slot: &Lib) -> Option<Value> {
        if self.filter_page_handed.as_ref()?.as_ptr() != Rc::as_ptr(slot) {
            return None;
        }
        let Value::Library(kind, copy) = self.copy_typed_alias(source, PairMade::Assignment) else {
            return None;
        };
        if !Rc::ptr_eq(&copy, slot) {
            assumptions::assume(Assumption::FilterPageHandlerRecordRef);
            let value = std::mem::replace(&mut *copy.borrow_mut(), LibraryValue::Empty);
            *slot.borrow_mut() = value;
            for (_, b, _) in &mut self.typed_aliases {
                if b.as_ptr() == Rc::as_ptr(&copy) {
                    *b = Rc::downgrade(slot);
                }
            }
        }
        Some(Value::Library(kind, slot.clone()))
    }

    /// GetTable on the copy of a typed alias pair (an assigned RecordRef or a by-value subscriber argument) with a Record of the
    /// same table replaces the row both handles share, in the pinned shape only (recordref-fieldref/recordref/
    /// corpus:"REC RecordRefGetTable Tests"/GetTableInByValueSubscriberChangesPublisherRow, corpus:"REC RecordRefGetTable Tests"/GetTableUpdatesAnAssignedAliasOfTheSameTable): the Record is not temporary, unfiltered and in its primary key, and the
    /// shared buffer is not temporary, unfiltered, in its primary key and held by exactly the two handles of the pair. With a
    /// Record and a buffer of that table, both not temporary, another filter, key or number of handles refuses. `record_source`:
    /// the argument was a Record, not a Variant. Every other GetTable gives the receiver a buffer of its own (main's path).
    ///
    /// A handle the write-back of a `var` parameter handed back (`hands_back_handle`) runs through the assumption
    /// var-recordref-writeback-same-handle (al-runner issue 8991, measured on local BC 27.5, 28.5 and 29.0 by the probe
    /// RecordRefVarWriteBack.al, corpus pull request 1726): the rule above on the copy of a live assigned pair whose buffer
    /// such a handle holds; every other pair keeps main's answer, main's pinned check on main's holders (`typed_pair_buffer`,
    /// `main_holders`); as the receiver
    /// inside the `var` chain (`in_var_chain`), held by no other handle, a buffer of its own (the only handle reads the new
    /// row, as the caller of the `var` chain does on BC: VarChainEventGetTableFilteredSeenByCaller); as the receiver inside the
    /// chain, with more holders of the buffer (an assigned alias of the source, a FieldRef), it refuses: BC gives the other
    /// RecordRef the new row (VarChainEventGetTableAssignedAliasOfCaller), a buffer of its own would not. Any other receiver
    /// keeps main's path.
    pub(crate) fn install_get_table_buffer(
        &self,
        lib: &Lib,
        copy: RecordState,
        record_source: bool,
    ) -> Result<(), Signal> {
        let shared = match &*lib.borrow() {
            LibraryValue::RecordRef(current)
                if record_source && !copy.temporary && {
                    let buffer = current.borrow();
                    !buffer.temporary && buffer.table == copy.table
                } =>
            {
                if let Some(made) = self.typed_alias(lib, current) {
                    self.typed_pair_buffer(lib, current, made, &copy)?
                } else if self.in_var_chain(lib) {
                    let of_builder = self
                        .filter_page_record
                        .as_ref()
                        .is_some_and(|r| r.as_ptr() == Rc::as_ptr(current));
                    if of_builder && Rc::strong_count(current) <= 3 {
                        // The handler's own hold and the builder's two (assumption `filter-page-handler-record-ref`).
                    } else if Rc::strong_count(current) >= 2 {
                        return Err(Signal::Unsupported(
                            "GetTable on a RecordRef a var parameter handed back, while another handle shares its row (not pinned)".into(),
                        ));
                    }
                    if !of_builder {
                        assumptions::assume(Assumption::VarRecordrefWritebackSameHandle);
                    }
                    None
                } else {
                    None
                }
            }
            _ => None,
        };
        if let Some(current) = shared {
            *current.borrow_mut() = copy;
        } else {
            *lib.borrow_mut() = LibraryValue::RecordRef(Rc::new(RefCell::new(copy)));
        }
        Ok(())
    }
}

impl crate::Session {
    /// A RecordRef (held by a Variant) handed by value to a Record parameter of table `table`: of the same table, the Record
    /// `ops::record_ref_into_record` makes (corpus:"LT AR Record Probes"/VariantRecordRef_PassedToRecordParameter).
    /// Of another table it raises ObjectDefinitionChanged, naming the first field of the ref's table: pinned for that field a Code
    /// where the parameter's table has an Integer (corpus:"LT AR Record Probes" SG_VariantRecordRef_OtherTable_AssignAndParameter `param`, corpus bump PR
    /// 738); other pairs of types and a ref not open raise an unpinned error.
    pub(crate) fn record_ref_into_record_param(&mut self, h: &Lib, table: u32) -> Result<Value, Signal> {
        let other = match &*h.borrow() {
            LibraryValue::RecordRef(rec) if rec.borrow().table == table => {
                return al_builtins::ops::record_ref_into_record(&rec.borrow());
            }
            LibraryValue::RecordRef(rec) => rec.borrow().table,
            l if al_builtins::recordref_closed::not_open(l) => {
                return Err(Signal::Error(Box::new(al_builtins::native::unpinned_error())));
            }
            _ => {
                return Err(Signal::Unsupported(
                    "a RecordRef value that is no record into a Record parameter".into(),
                ));
            }
        };
        let first = |t: u32| {
            self.engine.program.objects[t as usize]
                .table
                .as_ref()
                .and_then(|s| s.fields.first())
                .map(|f| (f.name.clone(), f.ty.clone()))
        };
        if let (Some((_, RtType::Integer)), Some((name, RtType::Code(_)))) = (first(table), first(other)) {
            return Err(Signal::Error(Box::new(al_builtins::native::AlError {
                message: format!(
                    "The definition of the {name} field has changed; old type: Integer, new type: Code. Start your activity again."
                ),
                code: "ObjectDefinitionChanged".into(),
                call_stack: String::new(),
                ..Default::default()
            })));
        }
        Err(Signal::Error(Box::new(al_builtins::native::unpinned_error())))
    }
}
