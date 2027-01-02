//! A temporary record going from a Variant into a Variant (`V := W` where `W` is a Variant variable, parameter, global,
//! array element, procedure result or a ternary of them; al-runner issue 8070). The owner of that one move:
//! `exec/compile.rs` registers a [`VariantCopySite`] for an assignment whose right-hand side is one of the forms in
//! [`VariantSource`] (`Op::StoreLocal` names a local's site by its place, `Op::StoreVariantCopy` every other), and
//! [`Session::store_variant_copy`] decides for a record. A `try` call yields a Boolean, never a Variant.
//!
//! The rule, by what put the temporary record into the Variant and what takes it (cells: the neighbor app
//! tests/neighbors/variant-temp-record-moves). The new holder always has filters, key, sort order, marks and position of its own.
//!
//! | from | taken by | table | cells |
//! |---|---|---|---|
//! | the object's own `Rec`, or `xRec` outside a page ([`OwnRecord`]), also through a `var` parameter bound to `Rec` | `V := Rec` | the same; not "assigned" | S13-S15, S17, S18, S21, S22 |
//! | any other record variable, a record result | `V := X` | a new empty one; the Variant is "assigned" | S01-S08, S11, S12, S16, E01, corpus:"PW Record Misc Probe"/TempRecord_AssignedToVariantVariable |
//! | record variable | Variant parameter (procedure, event), Variant result | the same; not "assigned" | F02, F06, E08-E12, corpus:"PW Record Misc Probe"/TempRecord_PassedToVariantParameter_ByValue |
//! | record result ([`is_record_result`]) | by-value Variant parameter of a procedure ([`Session::hand_records`]) | a new empty one; not "assigned" | S07, S08, S19, IfaceParam_*, TernaryResults_Param_Filled; moves on: Proc_/Iface_/Tern_Assign |
//! | "assigned" Variant | Variant result used directly ([`Session::returned`]) | a new empty one | S09, S10 |
//! | "assigned" Variant in a named return value | Variant result used directly | the same | NamedVar_GetTable_*, NamedFromVariant_GetTable_Filled |
//! | Variant, not "assigned" | `:=`, by-value parameter (procedure, event), result, array by value, CopyArray | the same | A01-A14, F01, F07, and every H, M, S, P, R cell |
//! | "assigned" Variant | the same transfers | a new empty one; the target is "assigned" | A10, E01-E07, E13, E14, F03-F05, F08-F10 |
//! | any Variant | `var` parameter and its hand-back ([`Session::handed_back`]) | the same content | E03, H04, M02 |
//!
//! [`Session::out_of_variant`] is a Variant taken by value, [`Session::taken_from_record_variable`] keeps a `var` Record parameter bound to an
//! "assigned" Variant a record variable, `Interp::write_as` stores an assigned record ([`mark_assigned`]). "Assigned" is a mark
//! at the record's handle of its table (`TempId::set_variant_content`), so it lives and moves with the Variant's content.
//! Anything that is not a temporary record keeps the plain store.
//!
//! Not measured ([`OwnRecord::Unmeasured`]): `Rec` of a page extension, `xRec` of a page, `xRec` handed on by `var`, a `var` Record parameter of an
//! event subscriber, a report extension, an XmlPort trigger, a ternary with an own record. V then gets a table of its own, and
//! the rows of a Variant that takes V are refused ([`RowsUnmeasured`]).
//!
//! The cells C1-C7 and C9 of corpus:"LT VFV Tests" (codeunit 96471; [`Session::pinned_move`]) pin the third row for their shapes.
//! Every other shape rests on assumption `variant-move-keeps-table`: the new record's handle of the table is flagged
//! (`TempId::flag_rows`, `TempId::flag_inserts_with`), and a use of the rows through it notes the assumption
//! (`Session::store_for`, [`note_insert`]). The move alone notes nothing. Once such a use wrote a row, every later use of the
//! table notes it, through whichever record and in a later test too (`TempId::use_rows`).
//!
//! `V := Rec` of an own record is flagged by the answer (`TempId::share_own`): the table knows which holder wrote, and a use
//! notes the assumption only when its answer may show a row of another holder. A Find that finds nothing and an Insert of a new
//! key have the same answer with a table each, as in Microsoft's codeunit "Period Form Lines Mgt.".

use crate::var_option::Store;
use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::native::Signal;
use al_builtins::value::{RecordState, RowUse, RtType, TempId, Value, VariantContent};
use al_data::{AccessContext, Store as _, TableDef};
use al_ir as ir;
use std::cell::RefCell;
use std::rc::Rc;

/// A record variable that is the running object's own `Rec` or `xRec`, or a `var` parameter bound to it: what `V := Rec` does.
#[derive(Debug, Clone, Copy, PartialEq)]
pub(crate) enum OwnRecord {
    /// V shares the table of `Rec`.
    Shares,
    /// No cell measured it: V gets a table of its own as of any record variable, and a move on from V is refused at its rows.
    Unmeasured,
}

/// What an argument goes into a by-value Variant parameter as ([`record_params`]).
#[derive(Debug, Clone, Copy, PartialEq)]
pub(crate) enum RecordArg {
    /// A `var` Record parameter of the calling routine.
    Parameter,
    /// The result of a procedure that returns a Record.
    Result,
}

/// The right-hand side of an assignment, as far as it may be a Variant (`Convert(Variant, x)` is lowered for a Variant
/// source too, so the form of `x` is what tells).
#[derive(Debug, Clone, PartialEq)]
pub(crate) enum VariantSource {
    /// A by-value Variant parameter of the running routine.
    ByValueParam,
    /// A `var` Variant parameter of the running routine.
    VarParam,
    /// A Variant local that is no parameter (a declared local or the named return value): its index.
    Local(usize),
    /// A `var` Record parameter: no Variant, but it may be bound to an object's own `Rec` ([`OwnRecord`]).
    RecordParam(usize),
    /// A procedure call: a Variant source when the callee returns a Variant. `on_variable`: called on a global
    /// variable (`L.Proc()` with `L` a global codeunit variable).
    Call {
        object: usize,
        routine: usize,
        on_variable: bool,
    },
    /// A global (also a protected one of the base object in an extension, cells B01-B08 and B10 of the neighbor app) or an
    /// array element: a Variant source when its declared type is Variant. The lowering refuses a Variant of another extension.
    Place(ir::Place),
    /// `c ? a : b` with an arm of these forms (`None`: the arm has another form): a Variant source when one arm is, whichever
    /// arm is taken. A record variable of the other arm gives its own table (cells T01-T04 of the neighbor app).
    Ternary(Box<[Option<VariantSource>; 2]>),
    /// A call through an interface (its targets): a Variant source when the method returns a Variant.
    Interface(Vec<(usize, usize)>),
}

/// One assignment of a possible Variant: the place assigned and the form of the right-hand side.
#[derive(Debug, Clone)]
pub(crate) struct VariantCopySite {
    pub place: ir::Place,
    pub source: VariantSource,
    /// A local target: the index of its place in `Chunk::places`, which its `Op::StoreLocal` names. `u32::MAX` for a target
    /// that is no local (`Op::StoreVariantCopy` names the site).
    pub at: u32,
}

/// The form of `inner`, the operand of `Convert(Variant, inner)` on the right of an assignment, when it may be a Variant;
/// `None` for every other form (main's store).
pub(crate) fn source_of(inner: &ir::Expr, locals: &[RtType], params: usize, by_var: &[bool]) -> Option<VariantSource> {
    match inner {
        ir::Expr::Load(ir::Place::Local(j)) if matches!(locals.get(*j), Some(RtType::Variant)) => {
            Some(if *j < params {
                if by_var.get(*j).copied().unwrap_or(false) {
                    VariantSource::VarParam
                } else {
                    VariantSource::ByValueParam
                }
            } else {
                VariantSource::Local(*j)
            })
        }
        ir::Expr::Load(ir::Place::Local(j)) if is_var_record_parameter(*j, params, by_var, locals.get(*j)) => {
            Some(VariantSource::RecordParam(*j))
        }
        ir::Expr::Load(
            p @ (ir::Place::Global(_) | ir::Place::BaseGlobal(_) | ir::Place::RecGlobal(..) | ir::Place::Index(..)),
        ) => Some(VariantSource::Place(p.clone())),
        ir::Expr::Call {
            object,
            routine,
            instance,
            try_call: false,
            ..
        } => Some(VariantSource::Call {
            object: *object,
            routine: *routine,
            on_variable: matches!(instance.as_deref(), Some(ir::Expr::Load(ir::Place::Global(_)))),
        }),
        ir::Expr::Ternary(_, a, b) => {
            // An arm that is no Variant is converted into the ternary's type.
            let arm = |e: &ir::Expr| match e {
                ir::Expr::Convert(RtType::Variant, x) => source_of(x, locals, params, by_var),
                x => source_of(x, locals, params, by_var),
            };
            let arms = [arm(a), arm(b)];
            (arms.iter().any(Option::is_some)).then(|| VariantSource::Ternary(Box::new(arms)))
        }
        ir::Expr::InterfaceCall { targets, .. } => Some(VariantSource::Interface(targets.clone())),
        _ => None,
    }
}

/// The source of a measured cell.
#[derive(Clone, Copy, PartialEq)]
enum Source {
    /// A procedure of a codeunit that declares no Subtype, with no parameters and no attributes, called on a global codeunit
    /// variable of the running codeunit, whose returned record and table nobody else holds (`Source.BuildTemp()` returns its
    /// own local temporary record).
    Call,
    ByValueParam,
    VarParam,
    /// A declared local Variant (no parameter, no named return value).
    Local,
}

/// The target of a measured cell: a declared local Variant (no parameter, no named return value), or a global Variant of
/// the running codeunit.
#[derive(Clone, Copy, PartialEq)]
enum Target {
    Local,
    Global,
}

/// What the target held before the move.
#[derive(Clone, Copy, PartialEq)]
enum Held {
    Nothing,
    Integer,
}

/// The record's filters: none in any filter group, or one `SetRange(F, A)` of an Integer in group 0 (`Tmp.SetRange(Id, 2)`).
#[derive(Clone, Copy, PartialEq)]
enum Filters {
    None,
    OneValueRange,
}

/// Whether a move of these facts is a cell of corpus:"LT VFV Tests" (codeunit 96471):
/// C1 corpus:"LT VFV Tests"/C1_ResultIntoLocalVariant, C2 corpus:"LT VFV Tests"/C2_ByValueParameterIntoLocalVariant, C3 corpus:"LT VFV Tests"/C3_VarParameterIntoLocalVariant, C4 corpus:"LT VFV Tests"/C4_LocalVariantIntoLocalVariant, C5 corpus:"LT VFV Tests"/C5_ResultIntoGlobalVariant, C6 corpus:"LT VFV Tests"/C6_WriteThroughEitherSide, C7 corpus:"LT VFV Tests"/C7_FilteredTemporaryRecord, C9 corpus:"LT VFV Tests"/C9_TargetAlreadyHoldsAValue. Every cell keeps the rows and the temporary state, and the copy holds the same
/// table as its source.
fn is_cell(cell: (Source, Target, Held, Filters)) -> bool {
    use self::{Filters as F, Held as H, Source as S, Target as T};
    matches!(
        cell,
        // C1_ResultIntoLocalVariant (and the reporter's ReturnValueStoredInVariantVariable and ...ThroughEvent).
        (S::Call, T::Local, H::Nothing, F::None)
            // C2_ByValueParameterIntoLocalVariant (and the reporter's VariantParameterCopiedToVariantVariable).
            | (S::ByValueParam, T::Local, H::Nothing, F::None)
            // C3_VarParameterIntoLocalVariant.
            | (S::VarParam, T::Local, H::Nothing, F::None)
            // C4_LocalVariantIntoLocalVariant; C6_WriteThroughEitherSide: a row inserted through either holder shows
            // through the other.
            | (S::Local, T::Local, H::Nothing, F::None)
            // C5_ResultIntoGlobalVariant.
            | (S::Call, T::Global, H::Nothing, F::None)
            // C7_FilteredTemporaryRecord: the filter travels.
            | (S::Call, T::Local, H::Nothing, F::OneValueRange)
            // C9_TargetAlreadyHoldsAValue: the Integer is replaced.
            | (S::Call, T::Local, H::Integer, F::None)
    )
}

impl Session {
    /// The record of a site's assignment: `site.place := v`.
    #[cold]
    pub(crate) fn store_variant_copy(&mut self, site: &VariantCopySite, v: Value, f: &mut Frame) -> Result<(), Signal> {
        let how = match &v {
            Value::Record(rc)
                if rc.borrow().temporary && matches!(self.place_type(&site.place, f), RtType::Variant) =>
            {
                if self.is_variant_source(&site.source, f) {
                    // Whether the record state and its table have no other holder than `v`.
                    let lone = Rc::strong_count(rc) == 1 && sole_holder(&rc.borrow());
                    let shared = content(&rc.borrow()) == VariantContent::Shared;
                    Store::Move {
                        pinned: shared && self.pinned_move(site, lone, &rc.borrow(), f),
                    }
                } else {
                    self.own_record_source(&site.source, f)
                        .map_or(Store::Assign, Store::AssignOwn)
                }
            }
            _ => Store::Assign,
        };
        self.write_as(&site.place, v, f, how)
    }

    /// Whether `place` of the running routine is the object's own `Rec` or `xRec`, or a `var` Record parameter bound to it;
    /// `None` for every other record variable.
    fn own_record(&self, place: &ir::Place, f: &Frame) -> Option<OwnRecord> {
        use ir::ObjKind as K;
        let o = &self.engine.program.objects[f.object];
        match place {
            // No cell binds a parameter of an event subscriber to an own record.
            ir::Place::Local(_) if self.call_stack.last().is_some_and(|c| c.subscriber) => Some(OwnRecord::Unmeasured),
            ir::Place::Local(j) => f.own_records.iter().find(|(i, _)| i == j).map(|(_, own)| *own),
            ir::Place::Global(g) if [o.rec_slot, o.xrec_slot].contains(&Some(*g)) => Some(match o.kind {
                // The page's `xRec` and `Rec` have one table on Business Central and two here (cells T11): main's answer.
                K::Page if o.xrec_slot == Some(*g) => OwnRecord::Unmeasured,
                K::Table | K::TableExtension | K::Page | K::Codeunit => OwnRecord::Shares,
                _ => OwnRecord::Unmeasured,
            }),
            ir::Place::Global(_) if o.kind == K::XmlPort => {
                (o.routines[f.routine].is_trigger).then_some(OwnRecord::Unmeasured)
            }
            ir::Place::Global(_) | ir::Place::BaseGlobal(_) => {
                (o.kind == K::ReportExtension).then_some(OwnRecord::Unmeasured)
            }
            _ => None,
        }
    }

    /// [`Session::own_record`] of the source of an assignment. No cell has a ternary with an own record in an arm.
    fn own_record_source(&self, source: &VariantSource, f: &Frame) -> Option<OwnRecord> {
        match source {
            VariantSource::Place(p) => self.own_record(p, f),
            VariantSource::RecordParam(j) => self.own_record(&ir::Place::Local(*j), f),
            VariantSource::Ternary(arms) => (arms.iter().flatten())
                .any(|a| self.own_record_source(a, f).is_some())
                .then_some(OwnRecord::Unmeasured),
            _ => None,
        }
    }

    /// The `var` arguments of a call that are an own record holding a temporary record, by argument index, for the callee's
    /// `Frame::own_records`. No cell hands `xRec` on by `var`.
    pub(crate) fn own_record_args(&self, args: &[ir::Arg], values: &[Value], f: &Frame) -> Vec<(usize, OwnRecord)> {
        let xrec = self.engine.program.objects[f.object].xrec_slot;
        (args.iter().zip(values).enumerate())
            .filter_map(|(i, (a, v))| match (a, v) {
                (ir::Arg::Ref(p), Value::Record(rc)) if rc.borrow().temporary => {
                    let own = self.own_record(p, f)?;
                    let is_xrec = matches!(p, ir::Place::Global(g) if xrec == Some(*g));
                    Some((i, if is_xrec { OwnRecord::Unmeasured } else { own }))
                }
                _ => None,
            })
            .collect()
    }

    /// The rule: the record the target of a by-value transfer gets of the temporary record `rc` a Variant holds. Over the same
    /// table, its handle flagged when `flag`; of an "assigned" Variant, over a new empty table, and the target is "assigned"
    /// too. Of a content no cell measured, an assignment (`flag`) gives a table of its own whose rows are refused.
    pub(crate) fn out_of_variant(&mut self, rc: &Rc<RefCell<RecordState>>, flag: bool) -> Value {
        let from = content(&rc.borrow());
        match from {
            VariantContent::Assigned => self.over_empty_table(rc, VariantContent::Assigned),
            VariantContent::Unmeasured if flag => {
                let copy = self.record_into_variant(rc);
                note_at(&copy, |t| {
                    t.set_variant_content(VariantContent::Unmeasured);
                    t.refuse_rows();
                });
                copy
            }
            VariantContent::Shared | VariantContent::Unmeasured => self.moved_record(&rc.borrow(), flag),
        }
    }

    /// The record `rc` over a new empty table, for a Variant whose content becomes `content`. That the table is empty shows only
    /// when the source's table has been written to, or one of the two is written to later ([`Session::flag_difference`]).
    fn over_empty_table(&mut self, rc: &Rc<RefCell<RecordState>>, content: VariantContent) -> Value {
        let mut table = self.new_by_value_temp_id(rc);
        table.set_variant_content(content);
        self.flag_difference(rc, &mut table);
        let mut taken = self.unmeasured_variable_copy(&rc.borrow(), al_builtins::marks::Transfer::VariantBox);
        taken.temp_id = Some(table);
        Value::Record(Rc::new(RefCell::new(taken)))
    }

    /// `V := Rec` of the object's own record `rc`: V shares its table.
    pub(crate) fn own_into_variant(&mut self, rc: &Rc<RefCell<RecordState>>) -> Value {
        let mut taken = self.unmeasured_variable_copy(&rc.borrow(), al_builtins::marks::Transfer::VariantBox);
        if let Some(t) = &mut taken.temp_id {
            t.set_variant_content(VariantContent::Shared);
            t.share_own(self.store_changes(rc) > 0);
        }
        Value::Record(Rc::new(RefCell::new(taken)))
    }

    /// Flags what shows whether the new, empty table of the handle `t` is that of `rc`: its rows when the table of `rc` was written
    /// to, else the Inserts through both.
    fn flag_difference(&mut self, rc: &Rc<RefCell<RecordState>>, t: &mut TempId) {
        let written = self.store_changes(rc) > 0;
        if let Some(source) = &rc.borrow().temp_id {
            if written || source.rows_flagged() {
                t.flag_rows();
            } else {
                t.flag_inserts_with(source);
            }
        }
    }

    /// The store of `v`, the final value of a `var` Variant parameter, into the caller's place `p` when it is a move of a
    /// temporary record into a Variant; `None` for every other value. A record whose table nobody else holds and nobody wrote
    /// to keeps the plain store: an empty table of its own is the same there, and no assumption.
    pub(crate) fn handed_back(&mut self, p: &ir::Place, v: &Value, f: &Frame) -> Option<Store> {
        let Value::Record(rc) = v else { return None };
        if !rc.borrow().temporary
            || content(&rc.borrow()) == VariantContent::Unmeasured
            || !matches!(self.place_type(p, f), RtType::Variant)
        {
            return None;
        }
        let untouched = sole_holder(&rc.borrow()) && self.store_changes(rc) == 0;
        (!untouched).then_some(Store::MoveBack)
    }

    /// Whether `source` is a Variant: always for a Variant local or parameter; the callee's return type, the global's or
    /// element's declared type, one arm of a ternary.
    fn is_variant_source(&self, source: &VariantSource, f: &Frame) -> bool {
        let returns_variant =
            |(o, r): (usize, usize)| matches!(self.engine.program.objects[o].routines[r].ret, Some(RtType::Variant));
        match source {
            VariantSource::ByValueParam | VariantSource::VarParam | VariantSource::Local(_) => true,
            VariantSource::RecordParam(_) => false,
            VariantSource::Call { object, routine, .. } => returns_variant((*object, *routine)),
            VariantSource::Place(p) => matches!(self.place_type(p, f), RtType::Variant),
            VariantSource::Ternary(arms) => arms.iter().flatten().any(|a| self.is_variant_source(a, f)),
            // Every target has the interface's signature; a default-body entry names no routine of its codeunit.
            VariantSource::Interface(targets) => targets
                .iter()
                .find(|(o, r)| *r < self.engine.program.objects[*o].routines.len())
                .is_some_and(|t| returns_variant(*t)),
        }
    }

    /// Whether the move is a cell of the probe ([`is_cell`]), each fact required by equality. The move runs in a test
    /// codeunit, in a `[Test]` method or a procedure with no attributes (C1, C4-C7, C9 in `[Test]` methods; C2 and C3 in
    /// local procedures), no trigger. `lone`: the record state and its table have no holder but the value moved.
    fn pinned_move(&self, site: &VariantCopySite, lone: bool, rec: &RecordState, f: &Frame) -> bool {
        let running = &self.engine.program.objects[f.object];
        let r = &running.routines[f.routine];
        let attributes = match r.attributes.as_slice() {
            [] => true,
            [a] => a.name.eq_ignore_ascii_case("Test") && a.args.is_empty(),
            _ => false,
        };
        let routine = running.kind == ir::ObjKind::Codeunit
            && self
                .declared_subtype(f.object)
                .is_some_and(|s| s.eq_ignore_ascii_case("Test"))
            && !r.is_trigger
            && attributes;
        let declared_local = |i: usize| i >= r.params && r.ret_local != Some(i);
        let source = match site.source {
            VariantSource::ByValueParam => Some(Source::ByValueParam),
            VariantSource::VarParam => Some(Source::VarParam),
            VariantSource::Local(j) if declared_local(j) => Some(Source::Local),
            VariantSource::Call {
                object,
                routine,
                on_variable: true,
            } => {
                let callee = &self.engine.program.objects[object];
                let c = &callee.routines[routine];
                (lone
                    && callee.kind == ir::ObjKind::Codeunit
                    && self.declared_subtype(object).is_none()
                    && c.params == 0
                    && c.attributes.is_empty()
                    && !c.is_trigger)
                    .then_some(Source::Call)
            }
            _ => None,
        };
        let (target, held) = match site.place {
            ir::Place::Local(i) if declared_local(i) => (Target::Local, held(&f.locals[i])),
            ir::Place::Global(g) => (Target::Global, held(&f.instance.borrow().globals[g])),
            _ => return false,
        };
        let (Some(source), Some(held), Some(filters)) = (source, held, filters(rec)) else {
            return false;
        };
        routine && is_cell((source, target, held, filters)) && self.record_measured(rec)
    }

    /// The record: of a normal table declared temporary, with the view a new variable has (`declared_view`; the probe's
    /// records are new local variables that only assigned fields, inserted and, in C7, set one range).
    fn record_measured(&self, rec: &RecordState) -> bool {
        crate::records::declared_view(rec) && !self.engine.object_facts[rec.table as usize].temporary()
    }
}

/// What a target Variant holds, among the values a cell measured.
fn held(v: &Value) -> Option<Held> {
    match v {
        Value::Null => Some(Held::Nothing),
        Value::Integer(_) => Some(Held::Integer),
        _ => None,
    }
}

/// The record's filters, among the shapes a cell measured.
fn filters(rec: &RecordState) -> Option<Filters> {
    match rec.filters.as_slice() {
        [] => Some(Filters::None),
        [one]
            if one.group == 0
                && matches!(&one.expr, FilterExpr::Range(Some(Value::Integer(a)), Some(Value::Integer(b))) if a == b) =>
        {
            Some(Filters::OneValueRange)
        }
        _ => None,
    }
}

/// A read of the rows of, or a write to, a temporary table whose rows are refused (`Session::store_for`). It carries nothing, so
/// the store's result stays one register on the common path; `?` makes it the refusal.
#[derive(Debug)]
pub(crate) struct RowsUnmeasured;

impl From<RowsUnmeasured> for Signal {
    #[cold]
    fn from(_: RowsUnmeasured) -> Signal {
        Signal::unsupported(
            "a temporary record a Variant got from another Variant: whether its table holds the source's rows on real Business Central is not measured (not pinned; al-runner issue 8070)",
        )
    }
}

/// Whether `rec` is the only record over its temporary table.
fn sole_holder(rec: &RecordState) -> bool {
    rec.temp_id.as_ref().is_some_and(|t| t.sharers() == 1)
}

/// The use `how` of the rows through the handle `t` while its store counts `changes`: refused, or noted when it rests on the
/// assumption.
pub(crate) fn note_use(t: &TempId, changes: u64, how: RowUse) -> Result<(), RowsUnmeasured> {
    if t.rows_refused() {
        return Err(RowsUnmeasured);
    }
    if t.use_rows(changes, how) {
        assume(Assumption::VariantMoveKeepsTable);
    }
    Ok(())
}

/// A use [`RowUse::ByAnswer`] of the rows of `rec` met a row. Noted when that row may be another holder's
/// ([`Session::own_into_variant`]).
pub(crate) fn note_row_shown(rec: &Rc<RefCell<RecordState>>) {
    if rec.borrow().temp_id.as_ref().is_some_and(|t| t.rows_of_others()) {
        assume(Assumption::VariantMoveKeepsTable);
    }
}

/// An Insert through `rec`: from here on it shows whether an "assigned" Variant and the target of its move have a table each
/// ([`Session::out_of_variant`]).
pub(crate) fn note_insert(rec: &Rc<RefCell<RecordState>>) {
    if rec.borrow().temp_id.as_ref().is_some_and(|t| t.insert_is_assumed()) {
        assume(Assumption::VariantMoveKeepsTable);
    }
}

/// How `rec` came into the Variant that holds it (`Shared` for a record no Variant holds).
fn content(rec: &RecordState) -> VariantContent {
    rec.temp_id
        .as_ref()
        .map_or(VariantContent::Shared, |t| t.variant_content())
}

/// Notes something at the handle `v`, a temporary record, has of its table.
fn note_at(v: &Value, note: impl FnOnce(&mut TempId)) {
    if let Value::Record(c) = v
        && let Some(t) = &mut c.borrow_mut().temp_id
    {
        note(t);
    }
}

/// `copy` is what a Variant holds of `from` after the store `how` over a table of its own: an assignment of a record variable
/// makes it "assigned" (one no cell measured: unmeasured), any other store leaves it what `from` was, its marks included.
pub(crate) fn mark_assigned(how: Store, from: &RecordState, copy: &Value) {
    note_at(copy, |t| {
        t.set_variant_content(match how {
            Store::Assign => VariantContent::Assigned,
            Store::AssignOwn(_) => VariantContent::Unmeasured,
            _ => content(from),
        });
        if let Some(source) = &from.temp_id {
            if source.rows_refused() {
                t.refuse_rows();
            }
            if !how.is_plain() {
                t.keep_marks_of(source);
            }
        }
    });
}

impl Session {
    /// A record of its own over the table of `from`, a copy as a Variant parameter's is (`call_inner`). A write through either
    /// holder shows through the other (corpus:"LT VFV Tests"/C6_WriteThroughEitherSide). `flag`: its rows rest on the assumption.
    pub(crate) fn moved_record(&self, from: &RecordState, flag: bool) -> Value {
        let mut taken = self.unmeasured_variable_copy(from, al_builtins::marks::Transfer::VariantBox);
        if let (true, Some(t)) = (flag, &mut taken.temp_id) {
            t.flag_rows();
        }
        Value::Record(Rc::new(RefCell::new(taken)))
    }

    /// The value of a record variable that goes into a Variant parameter or a Variant result: the Variant shares the variable's
    /// table and is not "assigned", also when the variable is a `var` parameter bound to an "assigned" Variant (cell F06). Every
    /// other value stays as it is.
    pub(crate) fn taken_from_record_variable(&self, v: Value) -> Value {
        match &v {
            Value::Record(rc) if content(&rc.borrow()) == VariantContent::Assigned => {
                let taken = self.moved_record(&rc.borrow(), false);
                note_at(&taken, |t| t.set_variant_content(VariantContent::Shared));
                taken
            }
            _ => v,
        }
    }

    /// The row of `rec`'s table with primary key `pk`, for `Get` and `Find('=')`: a read of one row shows who holds the table
    /// only when it finds one.
    pub(crate) fn one_row(
        &mut self,
        rec: &Rc<RefCell<RecordState>>,
        cx: &AccessContext,
        t: &TableDef,
        pk: &[Value],
    ) -> Result<Option<Vec<Value>>, Signal> {
        let row = self
            .store_used(rec, RowUse::ByAnswer)?
            .get(cx, t, pk)
            .map_err(|e| Signal::unsupported(format!("{e}")))?;
        if row.is_some() {
            note_row_shown(rec);
        }
        Ok(row)
    }

    /// The result `v` of routine `r`, which `locals` ran with, when it is an "assigned" Variant: a caller that uses it directly
    /// gets an empty table, as an assignment does. `exit(Rec)` of a `var` Record parameter hands on a record variable
    /// ([`taken_from_record_variable`]). A named return value keeps its table (cells NamedVar_*).
    pub(crate) fn returned(&mut self, v: Value, locals: &[Value], r: &ir::Routine) -> Value {
        let Value::Record(rc) = &v else { return v };
        if !matches!(r.ret, Some(RtType::Variant)) || content(&rc.borrow()) != VariantContent::Assigned {
            return v;
        }
        let is_local = |i: usize| matches!(locals.get(i), Some(Value::Record(p)) if Rc::ptr_eq(p, rc));
        let of_parameter = (0..r.params)
            .any(|i| is_var_record_parameter(i, r.params, &r.by_var, r.locals.get(i).map(|l| &l.ty)) && is_local(i));
        if of_parameter {
            self.taken_from_record_variable(v)
        } else if r.ret_local.is_some_and(is_local) {
            v
        } else {
            self.out_of_variant(rc, true)
        }
    }

    /// What the by-value arguments [`record_params`] names are for `callee`, where its parameter is a Variant: a `var` Record
    /// parameter goes in as a record variable ([`taken_from_record_variable`]); a record result ([`is_record_result`]) gives the
    /// parameter an empty table of its own, not "assigned": a move from the parameter keeps that table (probe app cells
    /// Proc_/Iface_/Tern_Assign, _Return and _CopyArray). No cell calls an event or `through_interface` with one: both keep
    /// main's answer.
    pub(crate) fn hand_records(
        &mut self,
        callee: (usize, usize),
        through_interface: bool,
        params: &[(u16, RecordArg)],
        values: &mut [Value],
    ) {
        if params.is_empty() {
            return;
        }
        let engine = self.engine.clone();
        let measured_callee = !through_interface && !engine.events.publishers.contains_key(&callee);
        let r = &engine.program.objects[callee.0].routines[callee.1];
        for &(i, arg) in params {
            let i = usize::from(i);
            if !matches!(r.locals.get(i).map(|l| &l.ty), Some(RtType::Variant)) {
                continue;
            }
            let v = std::mem::replace(&mut values[i], Value::Null);
            values[i] = match (&v, arg) {
                (_, RecordArg::Parameter) => self.taken_from_record_variable(v),
                (Value::Record(rc), RecordArg::Result) if measured_callee && rc.borrow().temporary => {
                    self.over_empty_table(rc, VariantContent::Shared)
                }
                _ => v,
            };
        }
    }
}

/// Whether local `i` of a routine with `params` parameters is a `var` Record parameter: the one record variable whose record
/// may be the content of a Variant.
fn is_var_record_parameter(i: usize, params: usize, by_var: &[bool], ty: Option<&RtType>) -> bool {
    i < params && by_var.get(i) == Some(&true) && matches!(ty, Some(RtType::Record(..)))
}

/// Whether the argument `e` is a record result: what a codeunit's procedure or an interface method returns as a Record, or a
/// ternary of two such (cells S07, S08, S19 and IfaceParam_*, TernaryResults_Param_Filled). A table or page method's result
/// and a ternary with a variable in an arm are not measured.
fn is_record_result(program: &ir::Program, e: &ir::Expr) -> bool {
    let returns_record = |(object, routine): (usize, usize)| {
        let o = &program.objects[object];
        o.kind == ir::ObjKind::Codeunit
            && matches!(o.routines.get(routine).map(|r| &r.ret), Some(Some(RtType::Record(..))))
    };
    match e {
        ir::Expr::Convert(RtType::Variant, inner) => is_record_result(program, inner),
        ir::Expr::Call {
            object,
            routine,
            try_call: false,
            ..
        } => returns_record((*object, *routine)),
        ir::Expr::InterfaceCall { targets, .. } => !targets.is_empty() && targets.iter().all(|&t| returns_record(t)),
        ir::Expr::Ternary(_, a, b) => is_record_result(program, a) && is_record_result(program, b),
        _ => false,
    }
}

/// The by-value arguments of a call that are a `var` Record parameter of the calling routine or a record result
/// ([`is_record_result`]), by argument index (`CallSite::record_params`): the static type of the argument, a record and not a
/// Variant, decides what a Variant parameter gets ([`Session::hand_records`]).
pub(crate) fn record_params(
    program: &ir::Program,
    args: &[ir::Arg],
    locals: &[RtType],
    params: usize,
    by_var: &[bool],
) -> Box<[(u16, RecordArg)]> {
    let kind = |a: &ir::Arg| {
        let ir::Arg::Value(e) = a else { return None };
        let e = match e {
            ir::Expr::Convert(RtType::Variant, inner) => inner,
            e => e,
        };
        match e {
            ir::Expr::Load(ir::Place::Local(j)) if is_var_record_parameter(*j, params, by_var, locals.get(*j)) => {
                Some(RecordArg::Parameter)
            }
            e => is_record_result(program, e).then_some(RecordArg::Result),
        }
    };
    (args.iter().enumerate())
        .filter_map(|(i, a)| Some((u16::try_from(i).ok()?, kind(a)?)))
        .collect()
}
