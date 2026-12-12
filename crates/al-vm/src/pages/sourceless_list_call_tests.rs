//! `SourcelessListFacts::measured`: the two cells of corpus PR 2024, and every fact of each changed to a value the probe did
//! not run.

use super::*;
use al_builtins::builtin_id::ids;

fn mismatch() -> SourcelessListFacts {
    SourcelessListFacts {
        editable: Some(NoSourceListEditable::Unset),
        call: StaticRunCall {
            args: StaticRunArgs {
                page: PageArg::Integer,
                record: RecordArg::RecordVariable,
                field: false,
            },
            method: RunMethod::RunModal,
            result_used: true,
            id_zero: false,
            record: HandedRecord::PlainDatabase,
            install: false,
        },
        close: CloseOrigin::NotOpened,
    }
}

fn readonly() -> SourcelessListFacts {
    let mut f = mismatch();
    f.editable = Some(NoSourceListEditable::False);
    f.call.args.record = RecordArg::Absent;
    f.call.record = HandedRecord::None;
    f.close = CloseOrigin::InvokedOk;
    f
}

fn with(mut f: SourcelessListFacts, change: impl FnOnce(&mut SourcelessListFacts)) -> Option<MeasuredCell> {
    change(&mut f);
    f.measured()
}

#[test]
fn the_record_cells_of_the_probe() {
    let cell = Some(MeasuredCell::RecordTableMismatch);
    assert_eq!(mismatch().measured(), cell);
    assert_eq!(
        with(mismatch(), |f| f.editable = Some(NoSourceListEditable::False)),
        cell
    );
    assert_eq!(with(mismatch(), |f| f.call.result_used = false), cell);
    assert_eq!(with(mismatch(), |f| f.call.method = RunMethod::Run), cell);
}

#[test]
fn a_record_call_the_probe_did_not_run_is_no_cell() {
    assert_eq!(with(mismatch(), |f| f.editable = None), None);
    assert_eq!(with(mismatch(), |f| f.call.args.page = PageArg::Other), None);
    assert_eq!(with(mismatch(), |f| f.call.args.record = RecordArg::Other), None);
    assert_eq!(with(mismatch(), |f| f.call.args.field = true), None);
    assert_eq!(with(mismatch(), |f| f.call.id_zero = true), None);
    assert_eq!(with(mismatch(), |f| f.call.record = HandedRecord::Other), None);
    assert_eq!(with(mismatch(), |f| f.call.install = true), None);
    assert_eq!(with(mismatch(), |f| f.close = CloseOrigin::Other), None);
}

#[test]
fn the_read_only_cells_of_the_probe() {
    let cell = Some(MeasuredCell::ReadonlyRunModal);
    assert_eq!(readonly().measured(), cell);
    assert_eq!(with(readonly(), |f| f.close = CloseOrigin::InvokedCancel), cell);
}

#[test]
fn a_read_only_call_the_probe_did_not_run_is_no_cell() {
    assert_eq!(
        with(readonly(), |f| f.editable = Some(NoSourceListEditable::Unset)),
        None
    );
    assert_eq!(with(readonly(), |f| f.editable = None), None);
    assert_eq!(with(readonly(), |f| f.call.args.page = PageArg::Other), None);
    assert_eq!(
        with(readonly(), |f| f.call.args.record = RecordArg::RecordVariable),
        None
    );
    assert_eq!(with(readonly(), |f| f.call.args.record = RecordArg::Other), None);
    assert_eq!(with(readonly(), |f| f.call.args.field = true), None);
    assert_eq!(with(readonly(), |f| f.call.method = RunMethod::Run), None);
    assert_eq!(with(readonly(), |f| f.call.result_used = false), None);
    assert_eq!(with(readonly(), |f| f.call.id_zero = true), None);
    assert_eq!(with(readonly(), |f| f.call.record = HandedRecord::PlainDatabase), None);
    assert_eq!(with(readonly(), |f| f.call.record = HandedRecord::Other), None);
    assert_eq!(with(readonly(), |f| f.call.install = true), None);
    assert_eq!(with(readonly(), |f| f.close = CloseOrigin::Other), None);
    assert_eq!(with(readonly(), |f| f.close = CloseOrigin::NotOpened), None);
}

#[test]
fn the_declared_arguments_of_a_call_site() {
    let locals = [RtType::Integer, RtType::Record(7, false), RtType::Variant];
    let declared = |p: &ir::Place| match p {
        ir::Place::Local(i) => locals.get(*i),
        _ => None,
    };
    // Routine 0 of object 0 returns an Integer, routine 1 a Text, routine 2 nothing.
    let rets = [Some(RtType::Integer), Some(RtType::Text(None)), None];
    let returns = |o: usize, r: usize| {
        if o == 0 {
            rets.get(r).and_then(Option::as_ref)
        } else {
            None
        }
    };
    let call = |object, routine, instance: Option<Box<ir::Expr>>, try_call| {
        ir::Arg::Value(ir::Expr::Call {
            object,
            routine,
            instance,
            args: vec![],
            try_call,
        })
    };
    let load = |i| ir::Arg::Value(ir::Expr::Load(ir::Place::Local(i)));
    let id = ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(50)));
    let name = ir::Arg::Value(ir::Expr::Const(ir::Const::Text("N.P".into())));
    let of = |args: &[ir::Arg]| {
        StaticRunArgs::of_site(ids::PAGE_RUNMODAL_3, args, declared, returns).map(|a| (a.page, a.record, a.field))
    };
    assert_eq!(
        of(std::slice::from_ref(&id)),
        Some((PageArg::Integer, RecordArg::Absent, false))
    );
    assert_eq!(
        of(&[load(0), load(1)]),
        Some((PageArg::Integer, RecordArg::RecordVariable, false))
    );
    assert_eq!(
        of(&[id.clone(), ir::Arg::Ref(ir::Place::Local(1))]),
        Some((PageArg::Integer, RecordArg::RecordVariable, false))
    );
    // A procedure of the routine's object that returns an Integer is a page id; anything else is another expression.
    let integer_id = Some((PageArg::Integer, RecordArg::Absent, false));
    let other_id = Some((PageArg::Other, RecordArg::Absent, false));
    assert_eq!(of(&[call(0, 0, None, false)]), integer_id);
    assert_eq!(of(&[call(0, 1, None, false)]), other_id);
    assert_eq!(of(&[call(0, 2, None, false)]), other_id);
    assert_eq!(of(&[call(1, 0, None, false)]), other_id);
    assert_eq!(of(&[call(0, 0, None, true)]), other_id);
    assert_eq!(
        of(&[call(0, 0, Some(Box::new(ir::Expr::Load(ir::Place::Local(0)))), false)]),
        other_id
    );
    assert_eq!(of(&[name, load(2)]), Some((PageArg::Other, RecordArg::Other, false)));
    assert_eq!(
        of(&[load(2), ir::Arg::Ref(ir::Place::Global(0)), id.clone()]),
        Some((PageArg::Other, RecordArg::Other, true))
    );
    assert_eq!(StaticRunArgs::of_site(ids::PAGE_RUN_1, &[id], declared, returns), None);
}
