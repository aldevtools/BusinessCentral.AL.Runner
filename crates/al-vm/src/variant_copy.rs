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
//! | record variable | `V := Rec` | a new empty one; the Variant is "assigned" | E01, corpus:"PW Record Misc Probe"/TempRecord_AssignedToVariantVariable |
//! | record variable | Variant parameter (procedure, event), Variant result | the same; not "assigned" | F02, F06, E08-E12, corpus:"PW Record Misc Probe"/TempRecord_PassedToVariantParameter_ByValue |
//! | Variant, not "assigned" | `:=`, by-value parameter (procedure, event), result, array by value, CopyArray | the same | A01-A14, F01, F07, and every H, M, S, P, R cell |
//! | "assigned" Variant | the same transfers | a new empty one; the target is "assigned" | A10, E01-E07, E13, E14, F03-F05, F08-F10 |
//! | any Variant | `var` parameter and its hand-back ([`Session::handed_back`]) | the same content | E03, H04, M02 |
//!
//! [`Session::out_of_variant`] is rows three and four, [`from_record_variable`] makes row two hold for a `var` Record parameter
//! bound to an "assigned" Variant, `Interp::write_as` stores row one ([`mark_assigned`]). "Assigned" is a mark at the record's
//! handle of its table (`TempId::set_assigned`), so it lives and moves with the Variant's content. Anything that is not a
//! temporary record keeps the plain store.
//!
//! The cells C1-C7 and C9 of corpus:"LT VFV Tests" (codeunit 96471; [`Session::pinned_move`]) pin the third row for their shapes.
//! Every other shape rests on assumption `variant-move-keeps-table`: the new record's handle of the table is flagged
//! (`TempId::flag_rows`, `TempId::flag_inserts_with`), and a use of the rows through it notes the assumption
//! (`Session::store_for`, [`note_insert`]). The move alone notes nothing. Once such a use wrote a row, every later use of the
//! table notes it, through whichever record and in a later test too (`TempId::use_rows`).

use crate::var_option::Store;
use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::native::Signal;
use al_builtins::value::{RecordState, RtType, Value};
use al_ir as ir;
use std::cell::RefCell;
use std::rc::Rc;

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
        ir::Expr::Load(
            p @ (ir::Place::Global(_)
            | ir::Place::BaseGlobal(_)
            | ir::Place::RecGlobal(..)
            | ir::Place::Index(..)),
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
            Value::Record(rc) if rc.borrow().temporary && self.variant_into_variant(site, f) => {
                // Whether the record state and its table have no other holder than `v`.
                let lone = Rc::strong_count(rc) == 1 && sole_holder(&rc.borrow());
                let pinned = !assigned(&rc.borrow()) && self.pinned_move(site, lone, &rc.borrow(), f);
                Store::Move { pinned }
            }
            _ => Store::Assign,
        };
        self.write_as(&site.place, v, f, how)
    }

    /// The rule: the record the target of a by-value transfer gets of the temporary record `rc` a Variant holds. Over the same
    /// table, its handle flagged when `flag`; of an "assigned" Variant, over a new empty table, and the target is "assigned"
    /// too. That the new table is empty shows only when the source's table has been written to, or one of the two is written
    /// to later: the first flags the rows of the new record, the second the Inserts through both.
    pub(crate) fn out_of_variant(&mut self, rc: &Rc<RefCell<RecordState>>, flag: bool) -> Value {
        if !assigned(&rc.borrow()) {
            return moved(&rc.borrow(), flag);
        }
        let mut table = self.new_by_value_temp_id(rc);
        table.set_assigned(true);
        let written = self.store_changes(rc) > 0;
        if let Some(source) = &rc.borrow().temp_id {
            if written || source.rows_flagged() {
                table.flag_rows();
            } else {
                table.flag_inserts_with(source);
            }
        }
        let mut taken = rc.borrow().copy_as_unmeasured_variable();
        taken.temp_id = Some(table);
        Value::Record(Rc::new(RefCell::new(taken)))
    }

    /// The store of `v`, the final value of a `var` Variant parameter, into the caller's place `p` when it is a move of a
    /// temporary record into a Variant; `None` for every other value. A record whose table nobody else holds and nobody wrote
    /// to keeps the plain store: an empty table of its own is the same there, and no assumption.
    pub(crate) fn handed_back(&mut self, p: &ir::Place, v: &Value, f: &Frame) -> Option<Store> {
        let Value::Record(rc) = v else { return None };
        if !rc.borrow().temporary || !matches!(self.place_type(p, f), RtType::Variant) {
            return None;
        }
        let untouched = sole_holder(&rc.borrow()) && self.store_changes(rc) == 0;
        (!untouched).then_some(Store::MoveBack)
    }

    /// Whether both sides are Variants: the target's declared type, and the source's.
    fn variant_into_variant(&self, site: &VariantCopySite, f: &Frame) -> bool {
        matches!(self.place_type(&site.place, f), RtType::Variant) && self.is_variant_source(&site.source, f)
    }

    /// Whether `source` is a Variant: always for a Variant local or parameter; the callee's return type, the global's or
    /// element's declared type, both arms of a ternary.
    fn is_variant_source(&self, source: &VariantSource, f: &Frame) -> bool {
        let returns_variant =
            |(o, r): (usize, usize)| matches!(self.engine.program.objects[o].routines[r].ret, Some(RtType::Variant));
        match source {
            VariantSource::ByValueParam | VariantSource::VarParam | VariantSource::Local(_) => true,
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

/// The error of a step that never fails (`Session::store_for`), so that it goes through `?` with the steps around it.
#[derive(Debug)]
pub(crate) enum Never {}

impl From<Never> for Signal {
    fn from(never: Never) -> Signal {
        match never {}
    }
}

/// Whether `rec` is the only record over its temporary table.
fn sole_holder(rec: &RecordState) -> bool {
    rec.temp_id.as_ref().is_some_and(|t| t.sharers() == 1)
}

/// An Insert through `rec`: from here on it shows whether an "assigned" Variant and the target of its move have a table each
/// ([`Session::out_of_variant`]).
pub(crate) fn note_insert(rec: &Rc<RefCell<RecordState>>) {
    if rec.borrow().temp_id.as_ref().is_some_and(|t| t.insert_is_assumed()) {
        assume(Assumption::VariantMoveKeepsTable);
    }
}

/// Whether `rec` is the content of a Variant that was assigned a record variable (the module header's "assigned").
fn assigned(rec: &RecordState) -> bool {
    rec.temp_id.as_ref().is_some_and(|t| t.assigned())
}

/// `copy` is what a Variant holds of `from` after the store `how` over a table of its own: an assignment of a record variable
/// makes it "assigned", any other store leaves it what `from` was.
pub(crate) fn mark_assigned(how: Store, from: &RecordState, copy: &Value) {
    if let Value::Record(c) = copy
        && let Some(t) = &mut c.borrow_mut().temp_id
    {
        t.set_assigned(how == Store::Assign || assigned(from));
    }
}

/// A record of its own over the table of `from`, a copy as a Variant parameter's is (`call_inner`). A write through either
/// holder shows through the other (corpus:"LT VFV Tests"/C6_WriteThroughEitherSide). `flag`: its rows rest on the assumption.
pub(crate) fn moved(from: &RecordState, flag: bool) -> Value {
    let mut taken = from.copy_as_unmeasured_variable();
    if let (true, Some(t)) = (flag, &mut taken.temp_id) {
        t.flag_rows();
    }
    Value::Record(Rc::new(RefCell::new(taken)))
}

/// The value of a record variable that goes into a Variant parameter or a Variant result: the Variant shares the variable's
/// table and is not "assigned", also when the variable is a `var` parameter bound to an "assigned" Variant (cell F06). Every
/// other value stays as it is.
pub(crate) fn from_record_variable(v: Value) -> Value {
    match &v {
        Value::Record(rc) if assigned(&rc.borrow()) => {
            let taken = moved(&rc.borrow(), false);
            if let Value::Record(t) = &taken
                && let Some(t) = &mut t.borrow_mut().temp_id
            {
                t.set_assigned(false);
            }
            taken
        }
        _ => v,
    }
}

/// [`from_record_variable`] for the result `v` of routine `r`, which `locals` ran with: `exit(Rec)` of a `var` Record parameter
/// out of a procedure that returns a Variant. (Any other record variable is never "assigned".)
pub(crate) fn returned(v: Value, locals: &[Value], r: &ir::Routine) -> Value {
    let Value::Record(rc) = &v else { return v };
    if !matches!(r.ret, Some(RtType::Variant)) || !assigned(&rc.borrow()) {
        return v;
    }
    let of_parameter = (0..r.params).any(|i| {
        is_var_record_parameter(i, r.params, &r.by_var, r.locals.get(i).map(|l| &l.ty))
            && matches!(&locals[i], Value::Record(p) if Rc::ptr_eq(p, rc))
    });
    if of_parameter { from_record_variable(v) } else { v }
}

/// Whether local `i` of a routine with `params` parameters is a `var` Record parameter: the one record variable whose record
/// may be the content of a Variant.
fn is_var_record_parameter(i: usize, params: usize, by_var: &[bool], ty: Option<&RtType>) -> bool {
    i < params && by_var.get(i) == Some(&true) && matches!(ty, Some(RtType::Record(..)))
}

/// The by-value arguments of a call that are a `var` Record parameter of the calling routine and go into a Variant parameter,
/// by argument index (`CallSite::record_params`): the static type of the argument, a record variable and not a Variant,
/// decides what the parameter gets ([`from_record_variable`]).
pub(crate) fn record_params(args: &[ir::Arg], locals: &[RtType], params: usize, by_var: &[bool]) -> Box<[u16]> {
    let is_one = |a: &ir::Arg| {
        let ir::Arg::Value(e) = a else { return false };
        let e = match e {
            ir::Expr::Convert(RtType::Variant, inner) => inner,
            e => e,
        };
        matches!(e, ir::Expr::Load(ir::Place::Local(j)) if is_var_record_parameter(*j, params, by_var, locals.get(*j)))
    };
    (args.iter().enumerate())
        .filter(|(_, a)| is_one(a))
        .filter_map(|(i, _)| u16::try_from(i).ok())
        .collect()
}

/// [`from_record_variable`] for the arguments [`record_params`] names.
pub(crate) fn hand_records(params: &[u16], values: &mut [Value]) {
    for &i in params {
        let v = &mut values[usize::from(i)];
        *v = from_record_variable(std::mem::replace(v, Value::Null));
    }
}
