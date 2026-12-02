//! Where a record variable stood when it called `Record.Consistent` on a mark (`ConsistentMark::site`, `lift_site`,
//! `again_site`): its frame, the frame below, how the variable belongs to that frame and its row. `preview_args.rs` reads
//! it to tell apart the variable relations the cells of corpus PR 1709 (errors/ConsistentGuardedRunPreviewArgs.al at
//! 9f6ebb6c3) measure: one local variable of the step procedure `GRV Steps.DoSteps` (Doc_Order_AgainLifted :2206), two
//! of its locals (Doc_Order_AgainLiftedTwoVars :2461), and the globals of two `GRV W Holder` instances that are its
//! locals (Doc_Order_AgainLiftedTwoHolders :2476).
//!
//! Entry points: `Session::set_site` (by `Session::set_consistent`); `Setters::of` (by `preview_args.rs`);
//! `Session::note_method_after_consistent` and `note_write_after_consistent` (a record method, a buffer write).

use super::BufferWrite;
use crate::Session;
use crate::records::Rec;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{DirtyBase, ReadBy, RecordState, RowOrigin, RtType, Value};
use std::cell::RefCell;
use std::rc::Weak;

/// One frame: its instance's address (the frame keeps the instance alive while it runs), its object and routine.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
struct FrameKey {
    instance: usize,
    object: usize,
    routine: usize,
}

/// How the variable belongs to the frame that called `Consistent`.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum SiteVar {
    /// A declared local: a codeunit procedure that is not a trigger, of a codeunit without a `TableNo` Rec, declares a local
    /// Record of the table and no parameter of it, its codeunit no global of it, and no array of it is among them (`WA`,
    /// `WB` of `GRV Steps.DoSteps`, :698-:814).
    Local,
    /// The one global Record of the table of a codeunit instance whose procedure, not a trigger, declares no local or
    /// parameter of the table, of a codeunit without a `TableNo` Rec and no array of the table, the instance a declared
    /// local of the frame below: that routine declares a local of the codeunit and no parameter of it, its object no
    /// global of it (`W` of `GRV W Holder`, :838-:852, the instances `HA`, `HB` of `DoSteps`).
    HolderGlobal,
    /// Any other variable.
    Other,
}

/// The variable's row as it called `Consistent`.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum SiteRow {
    /// The state of a declared variable that ran no record method but `Consistent` (every cell's variable before it
    /// marks): the view a declared variable has (`declared_view`), a database variable without a ChangeCompany call, no
    /// filter, no field written, no row read or written (`no_row_io`), no other record's fields.
    Fresh,
    /// That view, and the variable ran `Init`, then `Insert`, and no record method since but `Consistent`, with field
    /// assignments between them and none after (steps `iwa1`, `iwb2`, `GRV Steps.InsertW` :815-:821): the row origin of
    /// its own Insert, the buffer as the Insert left it.
    Inserted,
    Other,
}

/// Where a variable called `Consistent` on a mark.
#[derive(Clone, Debug)]
pub(crate) struct SetSite {
    /// `Session::frames` length: the frame is at index `depth - 1`.
    depth: usize,
    frame: Option<FrameKey>,
    /// The frame's object is a codeunit (the instances the purchase entries' evidence has: `GRV GL Post`, ConsistentGuardedRunPreviewArgs.al :1075).
    in_codeunit: bool,
    below: Option<FrameKey>,
    var: SiteVar,
    row: SiteRow,
    /// The record methods the variable ran before this `Consistent` (`MethodTrail::calls`).
    calls: u32,
    /// The peer variable `Session::set_consistent` named was alive: the setter of the last mark of the table a running
    /// guarded run saw lifted, or the setter of the mark this call marked again.
    peer_alive: bool,
}

impl SetSite {
    /// Whether `lift` stands in the routine of the same codeunit instance as `self`, at any depth: a posting codeunit's
    /// procedure that marks its global entry record in one call and lifts it in a later one reached by a shorter call chain
    /// (`GRV GL Post.FinishPosting` of holder B, marked from step `blf` and lifted from step `bl`, one frame less;
    /// ConsistentGuardedRunPreviewArgs.al :1037-:1349). A table or page routine is not such an instance: the evidence
    /// has codeunit instances only, so those frames keep main's refusal.
    pub(super) fn same_routine_of_instance(&self, lift: &SetSite) -> bool {
        self.in_codeunit && self.frame.is_some() && self.frame == lift.frame
    }
}

/// How the variables of a run's marks relate, as the cells measure them.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum Setters {
    /// One local of the step procedure, fresh (the one-variable cells: steps `fwa,twa,fwa,twa`, `fwa,twa,fwa`).
    One,
    /// Two fresh locals of one running step procedure (steps `fwa,twa,fwb,twb`, `fwa,twa,fwb`).
    TwoLocals,
    /// Two locals of one running step procedure, each on the row it inserted (steps `iwa1,iwb2,fwa,twa,fwb,twb`).
    TwoLocalsTwoRows,
    /// The globals of two instances of one codeunit, each instance a local of one running step procedure (steps
    /// `hfa,hta,hfb,htb`, `hfa,hta,hfb`, `hfa,hfb,hta,htb`).
    TwoHolders,
}

impl Setters {
    /// The relation of the variable that called `Consistent` at `a` and the one at `b` (`same`: one variable), for a guarded
    /// run whose caller is at `Session::frames` index `caller_frame - 1`; `None` for any other relation. The step procedure
    /// runs at index `caller_frame + 1` (OnRun, then `DoSteps`), a holder's routine at `caller_frame + 2`.
    pub(super) fn of(a: &SetSite, b: &SetSite, same: bool, caller_frame: usize) -> Option<Setters> {
        let steps = caller_frame + 2;
        let one_frame = a.frame.is_some() && a.frame == b.frame && a.below == b.below && a.depth == b.depth;
        let local = |s: &SetSite| s.var == SiteVar::Local && s.depth == steps;
        // A variable's first mark in the cells is its first `Consistent`: after no method (Fresh) or after Init and Insert.
        let first = |s: &SetSite| match s.row {
            SiteRow::Fresh => s.calls == 0,
            SiteRow::Inserted => s.calls == 2,
            SiteRow::Other => false,
        };
        // One variable marks again right after its lift (`fwa,twa,fwa`); two variables each mark first.
        let second = if same { b.calls == a.calls + 2 } else { first(b) };
        if !(first(a) && second) {
            return None;
        }
        let fresh = a.row == SiteRow::Fresh && b.row == SiteRow::Fresh;
        match (same, a.var) {
            (true, SiteVar::Local) => (one_frame && local(a) && fresh).then_some(Setters::One),
            (false, SiteVar::Local) if one_frame && local(a) && local(b) && b.peer_alive => match (a.row, b.row) {
                (SiteRow::Fresh, SiteRow::Fresh) => Some(Setters::TwoLocals),
                (SiteRow::Inserted, SiteRow::Inserted) => Some(Setters::TwoLocalsTwoRows),
                _ => None,
            },
            (false, SiteVar::HolderGlobal) => {
                let (fa, fb) = (a.frame?, b.frame?);
                let holders = b.var == SiteVar::HolderGlobal
                    && a.depth == steps + 1
                    && b.depth == a.depth
                    && (fa.object, fa.routine) == (fb.object, fb.routine)
                    && fa.instance != fb.instance
                    && a.below.is_some()
                    && a.below == b.below
                    && b.peer_alive;
                (holders && fresh).then_some(Setters::TwoHolders)
            }
            _ => None,
        }
    }

    /// Whether `lift`, where the variable that set the mark at `set` called `Consistent(true)`, is a lift the cells
    /// measure: a local lifts in the frame that set it (`twa`), a holder's global in another routine of the same
    /// instance called by the same frame (`hta`), each on the row it set the mark with and as the variable's next record
    /// method after the set (no step between the two touches the variable).
    pub(super) fn lifted_there(self, set: &SetSite, lift: &SetSite) -> bool {
        let (Some(fs), Some(fl)) = (set.frame, lift.frame) else {
            return false;
        };
        let around = lift.var == set.var
            && lift.depth == set.depth
            && lift.below == set.below
            && lift.row == set.row
            && lift.calls == set.calls + 1;
        match self {
            Setters::One | Setters::TwoLocals | Setters::TwoLocalsTwoRows => around && fl == fs,
            Setters::TwoHolders => around && (fl.instance, fl.object) == (fs.instance, fs.object),
        }
    }
}

/// What a variable that set, released or marked again a mark did after its `Consistent`: a record method with this
/// argument count, or a write of its buffer (`BufferWrite`). The kinds the purchase entries read (`preview_args.rs`); every
/// other method and write is `Other`.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum MarkerUse {
    Init,
    Insert,
    /// `Insert(true)`.
    InsertRunTrigger,
    IsTemporary,
    RecordId,
    TestField,
    CopyLinks,
    FieldAssign,
    RecordAssign,
    Other,
}

impl MarkerUse {
    fn of_method(method: RecordOp, args: &[Value]) -> MarkerUse {
        use RecordOp as R;
        match (method, args.len()) {
            (R::Init, 0) => MarkerUse::Init,
            (R::Insert, 0) => MarkerUse::Insert,
            // `Insert(true)`: the Microsoft tests' G/L Entry insert; `Insert(false)` is no cell.
            (R::Insert, 1) if matches!(args, [Value::Boolean(true)]) => MarkerUse::InsertRunTrigger,
            (R::IsTemporary, 0) => MarkerUse::IsTemporary,
            (R::RecordId, 0) => MarkerUse::RecordId,
            (R::TestField, 1) => MarkerUse::TestField,
            (R::CopyLinks, 1) => MarkerUse::CopyLinks,
            _ => MarkerUse::Other,
        }
    }

    fn of_write(write: BufferWrite) -> MarkerUse {
        match write {
            BufferWrite::FieldAssign => MarkerUse::FieldAssign,
            BufferWrite::RecordAssign => MarkerUse::RecordAssign,
            BufferWrite::Other => MarkerUse::Other,
        }
    }
}

/// The set of [`MarkerUse`] kinds a guarded run saw (`GuardedBody::marker_uses`, `RunStart::marker_uses`).
#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub(crate) struct MarkerUses(u16);

impl MarkerUses {
    /// No variable that marked ran a record method or had its buffer written after its `Consistent`.
    pub(crate) const NONE: MarkerUses = MarkerUses(0);

    pub(crate) const fn of(uses: &[MarkerUse]) -> MarkerUses {
        let mut bits = 0;
        let mut i = 0;
        while i < uses.len() {
            bits |= 1 << uses[i] as u16;
            i += 1;
        }
        MarkerUses(bits)
    }

    fn with(self, use_: MarkerUse) -> MarkerUses {
        MarkerUses(self.0 | 1 << use_ as u16)
    }
}

impl Session {
    /// A record method `method` of `rec` ended inside a guarded run (`guarded_body_record_op`). When it is not `Consistent`
    /// it is noted (`note_marker_used`): no cell runs a record method on a variable after its `Consistent` (the steps that
    /// touch a marking variable after it marks are `Consistent` calls, `GRV Steps.DoSteps` :704-:812 and `GRV W Holder`
    /// :838-:852). Before its first mark the window checks above read it. On a variable that never marked it is a use
    /// `other_vars.rs` judges.
    pub(crate) fn note_method_after_consistent(&mut self, method: RecordOp, rec: &Rec, args: &[Value]) {
        if method == RecordOp::Consistent {
            return;
        }
        if !self.note_marker_used(rec, MarkerUse::of_method(method, args)) {
            self.note_other_method(method, rec, args);
        }
    }

    /// AL code writes a field of `rec`'s buffer or the buffer whole: `:=` into a field (also compound, a `var` argument's
    /// write-back and `Evaluate`), `:=` of a record, and `RecordRef.SetTable` (where `FieldRef.Value` and `FieldRef.Validate`
    /// reach the variable). On a variable that set, released or marked again a mark it is noted as a record method is
    /// (`note_marker_used`): no cell writes such a variable after its `Consistent` (`GRV Steps.DoSteps` :704-:812,
    /// `GRV W Holder` :838-:852). On any other variable it is a use `other_vars.rs` judges.
    #[inline]
    pub(crate) fn note_write_after_consistent(&mut self, rec: &Rec, write: BufferWrite) {
        if !self.tx.guarded_bodies.is_empty() && !self.note_marker_used(rec, MarkerUse::of_write(write)) {
            self.note_other_write(rec, write);
        }
    }

    /// When `rec` set, released or marked again a mark of the open transaction or one a running guarded run saw lifted,
    /// every running guarded run notes `use_` (`GuardedBody::marker_uses`) and who made it (`note_use_frames`), and this
    /// answers true.
    fn note_marker_used(&mut self, rec: &Rec, use_: MarkerUse) -> bool {
        let at = std::rc::Rc::as_ptr(rec);
        // A mark's `Weak` keeps the variable's allocation, so its address names no other variable.
        let marked_by =
            |m: &super::ConsistentMark| [&m.by, &m.released_by, &m.again_by].iter().any(|w| w.as_ptr() == at);
        let marker = self.tx.open.inconsistent.iter().any(marked_by)
            || self.tx.guarded_bodies.iter().any(|b| b.lifted.iter().any(marked_by));
        if marker {
            for body in &mut self.tx.guarded_bodies {
                body.marker_uses = body.marker_uses.with(use_);
            }
            self.note_use_frames();
        }
        marker
    }

    /// Where `rec` calls `Consistent` now; `peer` the variable whose liveness `SetSite::peer_alive` keeps.
    pub(super) fn set_site(&self, rec: &Rec, peer: Option<&Weak<RefCell<RecordState>>>) -> SetSite {
        let depth = self.frames.len();
        let key = |i: usize| {
            let call = self.call_stack.get(i)?;
            let object = *self.frames.get(i)?;
            Some(FrameKey {
                instance: call.instance as usize,
                object,
                routine: call.routine,
            })
        };
        let aligned = self.call_stack.len() == depth;
        let frame = depth.checked_sub(1).filter(|_| aligned).and_then(key);
        let below = depth.checked_sub(2).filter(|_| aligned).and_then(key);
        let r = rec.borrow();
        let var = self.site_var(r.table, frame, below);
        let row = site_row(&r);
        let in_codeunit = frame.is_some_and(|f| self.engine.program.objects[f.object].kind == al_ir::ObjKind::Codeunit);
        SetSite {
            depth,
            frame,
            in_codeunit,
            below,
            var,
            row,
            calls: r.methods.calls,
            peer_alive: peer.is_some_and(|p| p.upgrade().is_some()),
        }
    }

    /// How a variable of the table with object index `table` belongs to `frame` (`below` the frame under it).
    fn site_var(&self, table: u32, frame: Option<FrameKey>, below: Option<FrameKey>) -> SiteVar {
        let objects = &self.engine.program.objects;
        let Some(f) = frame else {
            return SiteVar::Other;
        };
        let object = &objects[f.object];
        let routine = &object.routines[f.routine];
        let is_table = |s: &al_ir::Slot| matches!(s.ty, RtType::Record(t, _) if t == table);
        let is_array =
            |s: &al_ir::Slot| matches!(&s.ty, RtType::Array(_, e) if matches!(**e, RtType::Record(t, _) if t == table));
        let count = |slots: &[al_ir::Slot], is: &dyn Fn(&al_ir::Slot) -> bool| slots.iter().filter(|s| is(s)).count();
        let (params, locals) = params_and_locals(routine);
        let globals = count(&object.globals, &is_table);
        let arrays = count(&routine.locals, &is_array) + count(&object.globals, &is_array);
        // A codeunit procedure, of a codeunit without a TableNo Rec, as `GRV Steps.DoSteps` and `GRV W Holder.Mark`.
        let procedure = object.kind == al_ir::ObjKind::Codeunit && !routine.is_trigger && object.rec_slot.is_none();
        if !(procedure && arrays == 0) {
            return SiteVar::Other;
        }
        match (count(params, &is_table), count(locals, &is_table), globals) {
            (0, 1.., 0) => SiteVar::Local,
            (0, 0, 1) => {
                let Some(b) = below else {
                    return SiteVar::Other;
                };
                let (below_object, holder) = (&objects[b.object], f.object as u32);
                let below_routine = &below_object.routines[b.routine];
                let is_holder = |s: &al_ir::Slot| s.ty == RtType::Codeunit(holder);
                let (bp, bl) = params_and_locals(below_routine);
                let instance_local = (count(bp, &is_holder), count(&below_object.globals, &is_holder)) == (0, 0)
                    && count(bl, &is_holder) > 0;
                if instance_local {
                    SiteVar::HolderGlobal
                } else {
                    SiteVar::Other
                }
            }
            _ => SiteVar::Other,
        }
    }
}

/// The row of the record `r` as it calls `Consistent` (`SiteRow`).
fn site_row(r: &RecordState) -> SiteRow {
    let unused_view = crate::records::declared_view(r)
        && (
            r.temporary,
            r.change_company_called,
            r.filters.is_empty(),
            r.fields_from_other,
        ) == (false, false, true, false);
    if !unused_view {
        return SiteRow::Other;
    }
    let fresh = r.methods.others_are(&[])
        && (r.touched, r.assigned) == (false, false)
        && matches!(r.is_dirty_base, DirtyBase::Fresh)
        && crate::state_stamp::no_row_io(r);
    if fresh {
        return SiteRow::Fresh;
    }
    // The origin of the variable's own Insert, with no Modify and no read since.
    let own_insert = |o: &RowOrigin| {
        (
            o.own_write,
            o.read_in_write_tx,
            o.lock_only,
            o.own_modified,
            o.from_find,
            o.read_by,
        ) == (true, false, false, false, false, ReadBy::NoRead)
    };
    let inserted = r.methods.others_are(&[RecordOp::Init, RecordOp::Insert])
        && (r.inserted, r.touched, r.assigned) == (true, true, true)
        && matches!(r.is_dirty_base, DirtyBase::Synced)
        && (r.position.is_none(), r.last_modify.is_none(), r.failed_insert.is_none()) == (true, true, true)
        && r.row_origin.as_ref().is_some_and(own_insert);
    if inserted { SiteRow::Inserted } else { SiteRow::Other }
}

/// A routine's parameter slots and its declared locals (`Routine::locals` holds the parameters first).
fn params_and_locals(routine: &al_ir::Routine) -> (&[al_ir::Slot], &[al_ir::Slot]) {
    routine.locals.split_at(routine.params.min(routine.locals.len()))
}

#[cfg(test)]
mod tests {
    use super::{FrameKey, SetSite, SiteRow, SiteVar};

    fn site(in_codeunit: bool) -> SetSite {
        SetSite {
            depth: 3,
            frame: Some(FrameKey {
                instance: 7,
                object: 1,
                routine: 2,
            }),
            in_codeunit,
            below: None,
            var: SiteVar::Other,
            row: SiteRow::Other,
            calls: 0,
            peer_alive: false,
        }
    }

    /// The purchase entries' `EachBySetter` lift is measured on codeunit instances (`GRV GL Post`); a set and a lift in one
    /// routine of a table or page frame are not that shape and keep main's refusal.
    #[test]
    fn the_same_routine_of_instance_is_a_codeunit_instance() {
        assert!(site(true).same_routine_of_instance(&site(true)));
        assert!(!site(false).same_routine_of_instance(&site(false)));
    }
}
