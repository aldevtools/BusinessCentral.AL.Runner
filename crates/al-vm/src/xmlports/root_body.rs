//! The OnAfterGetRecord bodies the root table element with `MaxOccurs = Once` and `MinOccurs = Zero` of an export serves
//! (`shape::zero_once_table_root`): a body made only of the operations corpus PR 2016 measured on that root
//! (`XpRootTableOnceZeroRows.al` at commit dec8e0f24, assumption `xmlport-root-once-zero-rows`). Any other statement, call or
//! operation (Reset, a key field assigned, Rename, SetFilter or SetRange on a key field, Init, TransferFields, Validate, a
//! procedure that touches a record) keeps main's refusal of the root: what the read ahead after such a body gives is not measured
//! (al-runner issue 10438 asks for the cells). Modify and Delete are served only when the table has no OnModify / OnDelete
//! trigger with a body and no subscriber to OnBefore/After Modify/Delete Event: those get the record by var and are not measured.
//!
//! The measured operations, on the root record (`Party`) unless said otherwise:
//! - an assignment to a field in no key of the table, without Modify (ROR_Write_NameAssignedNoModify :673) and the same followed by
//!   Modify (ROR_Write_ModifyNonKeyField :691);
//! - Get, then an assignment to a field in no key and Modify, or Delete, on another variable of the same table
//!   (ROR_Write_OtherVariableModifiesSecondRow :709, ROR_Write_OtherVariableDeletesSecondRow :741);
//! - Delete of the current row (ROR_Write_DeleteCurrentRow :723); Get of another row (ROR_Write_GetThirdRow :755); Next
//!   (ROR_Write_NextInBody :765);
//! - SetRange of a field in no key with one value (ROR_Write_SetRangeExcludesSecondRow :775);
//! - SetCurrentKey of a field in no key, and Ascending(false) (ROR_Write_SetCurrentKeyDescending :789);
//! - Skip, Break and Quit of the port, under an `if` or alone (ROR_Skip_FirstRow :494, ROR_Break_FirstRow :548,
//!   ROR_Quit_FirstRow :602), and `case` and `if` on the values of those cells;
//! - a call of a procedure that is no event publisher, touches no record and calls no builtin, only variables of text, number, date, option and enum
//!   types (the log codeunit of the cells: ROR_LoggingTrigger_ZeroToThreeRows :464, `Log.Add`, `Log.GetMode()`,
//!   `Log.GetStopKey()`), and the assignment of a constant or of such values to a variable.

use super::*;
use al_builtins::builtin_id::ids;
use ir::{Arg, BinOp, Expr, Place, Stmt};

/// A callee is followed this deep; a deeper call is not measured.
const CALL_DEPTH: usize = 3;

/// Whether the OnAfterGetRecord of root node `top` (none is a body without statements) is made of measured operations only.
pub(super) fn measured(schema: &Schema, top: usize) -> bool {
    let node = schema.node(top);
    let Some(r) = node.trigger("onaftergetrecord") else {
        return true;
    };
    let (Some(party), Some(table)) = (node.slot, node.table) else {
        return false;
    };
    let program = &schema.engine.program;
    let cx = Cx {
        program,
        routine: &program.objects[schema.object].routines[r],
        object: schema.object,
        party: Some((party, table as u32)),
        depth: 0,
        events: &schema.engine.events,
    };
    cx.stmts(cx.routine.body.stmts())
}

#[derive(Clone, Copy)]
struct Cx<'a> {
    program: &'a ir::Program,
    routine: &'a ir::Routine,
    object: usize,
    /// The global slot of the root record and the object index of its table; `None` in a callee, which touches no record.
    party: Option<(usize, u32)>,
    depth: usize,
    events: &'a crate::events::Registry,
}

impl Cx<'_> {
    fn stmts(&self, stmts: &[Stmt]) -> bool {
        stmts.iter().all(|s| self.stmt(s))
    }

    fn stmt(&self, s: &Stmt) -> bool {
        match s {
            Stmt::Pos(_) => true,
            Stmt::Assign(place, e) => self.assign(place, e),
            Stmt::Expr(e) => self.statement_call(e),
            Stmt::If(c, a, b) => self.pure(c) && self.stmts(a) && self.stmts(b),
            Stmt::Case {
                scrutinee,
                branches,
                otherwise,
            } => {
                self.pure(scrutinee)
                    && branches.iter().all(|(set, body)| {
                        set.iter().all(|m| matches!(m, ir::SetElem::One(e) if self.pure(e))) && self.stmts(body)
                    })
                    && self.stmts(otherwise)
            }
            Stmt::Exit(None) => true,
            Stmt::Exit(Some(e)) => self.pure(e),
            _ => false,
        }
    }

    fn assign(&self, place: &Place, e: &Expr) -> bool {
        match place {
            Place::Global(i) => self.scalar_global(*i) && self.pure(e),
            Place::Local(i) => self.scalar_local(*i) && self.pure(e),
            // A field in no key, of the root record or of another variable of its table.
            Place::Field(base, pos) => self.non_key_field(base, *pos) && self.pure(e),
            _ => false,
        }
    }

    /// A statement that is a call: a measured record operation, a flow request of the port, or a record-free procedure.
    fn statement_call(&self, e: &Expr) -> bool {
        match e {
            Expr::Call { .. } => self.pure(e),
            Expr::Builtin {
                id,
                receiver: Some(receiver),
                args,
                ..
            } => self.builtin(*id, receiver, args),
            _ => false,
        }
    }

    fn builtin(&self, id: al_builtins::builtin_id::BuiltinId, receiver: &Arg, args: &[Arg]) -> bool {
        let Some((party, table)) = self.party else {
            return false;
        };
        if matches!(id, ids::XMLPORT_SKIP_1 | ids::XMLPORT_BREAK_1 | ids::XMLPORT_QUIT_1) {
            return args.is_empty() && matches!(receiver, Arg::Value(Expr::ThisInstance));
        }
        let (Arg::Ref(place) | Arg::Value(Expr::Load(place))) = receiver else {
            return false;
        };
        let on_party = matches!(place, Place::Global(g) if *g == party);
        let on_same_table = on_party || self.local_of_table(place, table);
        let consts = |n: usize| args.len() == n && args.iter().all(|a| matches!(a, Arg::Value(Expr::Const(_))));
        let non_key = |a: &Arg| matches!(a, Arg::Value(Expr::Const(ir::Const::FieldPos(p))) if self.in_no_key(table, *p as usize));
        // The overload the lowering picked by how the value is written (al-sema `setrange_written`) is the call the cell measures.
        match id.written_base() {
            ids::RECORD_MODIFY_1 => on_same_table && args.is_empty() && self.no_write_hooks(table, "modify"),
            ids::RECORD_DELETE_1 => on_same_table && args.is_empty() && self.no_write_hooks(table, "delete"),
            ids::RECORD_GET_1 => on_same_table && self.single_key(table) && consts(1),
            ids::RECORD_NEXT_1 => on_party && args.is_empty(),
            ids::RECORD_SETRANGE_1 => on_party && consts(2) && non_key(&args[0]),
            ids::RECORD_SETCURRENTKEY_1 => on_party && consts(1) && non_key(&args[0]),
            ids::RECORD_ASCENDING_1 => on_party && matches!(args, [Arg::Value(Expr::Const(ir::Const::Boolean(false)))]),
            _ => false,
        }
    }

    /// A value without a record operation: constants, variables of plain types, fields read from the root record or another
    /// variable of its table, operators, and calls of procedures that touch no record.
    fn pure(&self, e: &Expr) -> bool {
        match e {
            Expr::Const(c) => !matches!(c, ir::Const::FieldPos(_)),
            Expr::Convert(_, inner) => self.pure(inner),
            Expr::Unary(_, inner) => self.pure(inner),
            Expr::Binary(op, a, b) => !matches!(op, BinOp::Xor) && self.pure(a) && self.pure(b),
            Expr::Load(Place::Global(i)) => self.scalar_global(*i),
            Expr::Load(Place::Local(i)) => self.scalar_local(*i),
            Expr::Load(Place::Field(base, _)) => self.record_place(base),
            Expr::Call {
                object,
                routine,
                instance,
                args,
                try_call: false,
            } => {
                let instance_ok = match instance.as_deref() {
                    None => true,
                    Some(Expr::Load(Place::Global(i))) => self.object_global_is_codeunit(*i),
                    Some(_) => false,
                };
                instance_ok
                    && self.depth < CALL_DEPTH
                    && args.iter().all(|a| matches!(a, Arg::Value(v) if self.pure(v)))
                    && self.callee_ok(*object, *routine)
            }
            _ => false,
        }
    }

    /// The procedure runs statements of the same kind as the body does, but with no record at all.
    fn callee_ok(&self, object: usize, routine: usize) -> bool {
        let Some(r) = self.program.objects.get(object).and_then(|o| o.routines.get(routine)) else {
            return false;
        };
        let cx = Cx {
            program: self.program,
            routine: r,
            object,
            party: None,
            depth: self.depth + 1,
            events: self.events,
        };
        // A publisher has no body but runs its subscribers on the call (dispatch publish()): they may touch any record.
        let publisher = self.events.publishers.contains_key(&(object, routine));
        !publisher && !r.is_trigger && cx.stmts(r.body.stmts())
    }

    fn scalar_global(&self, i: usize) -> bool {
        self.program.objects[self.object]
            .globals
            .get(i)
            .is_some_and(|s| scalar(&s.ty))
    }

    fn scalar_local(&self, i: usize) -> bool {
        self.routine.locals.get(i).is_some_and(|s| scalar(&s.ty))
    }

    fn object_global_is_codeunit(&self, i: usize) -> bool {
        self.program.objects[self.object]
            .globals
            .get(i)
            .is_some_and(|s| matches!(s.ty, al_builtins::value::RtType::Codeunit(_)))
    }

    /// The root record, or a local record variable of its table.
    fn record_place(&self, place: &Place) -> bool {
        let Some((party, table)) = self.party else {
            return false;
        };
        matches!(place, Place::Global(g) if *g == party) || self.local_of_table(place, table)
    }

    fn local_of_table(&self, place: &Place, table: u32) -> bool {
        matches!(place, Place::Local(l) if self.routine.locals.get(*l).is_some_and(
            |s| matches!(s.ty, al_builtins::value::RtType::Record(t, false) if t == table)))
    }

    fn non_key_field(&self, base: &Place, pos: usize) -> bool {
        self.party
            .is_some_and(|(_, table)| self.record_place(base) && self.in_no_key(table, pos))
    }

    /// Field `pos` of table `table` is in none of its keys.
    fn in_no_key(&self, table: u32, pos: usize) -> bool {
        self.program.objects[table as usize]
            .table
            .as_ref()
            .is_some_and(|t| pos < t.fields.len() && t.keys.iter().all(|k| !k.contains(&pos)))
    }

    /// Table `table` has no OnModify / OnDelete trigger with a body (`op` is `modify` or `delete`) and no subscriber to
    /// OnBefore/After<op>Event: they receive the record by var, and the cells do not measure what they leave in it
    /// (al-runner issue 10438). The trigger and the events of the other write are not asked, nor are table-extension triggers:
    /// Modify() and Delete() without arguments run no trigger (the cells ROR_Write_ModifyNonKeyField :691 and
    /// ROR_Write_DeleteCurrentRow :723 call them so).
    fn no_write_hooks(&self, table: u32, op: &str) -> bool {
        let trigger = format!("on{op}");
        let no_trigger = self.program.objects[table as usize].routines.iter().all(|r| {
            !(r.is_trigger && r.field.is_none() && r.name.eq_ignore_ascii_case(&trigger) && !r.body.stmts().is_empty())
        });
        no_trigger
            && ["onbefore", "onafter"]
                .iter()
                .all(|w| !self.events.is_subscribed(table as usize, &format!("{w}{op}event")))
    }

    /// The table has one primary key field, so a `Get` with one value reads one row.
    fn single_key(&self, table: u32) -> bool {
        self.program.objects[table as usize]
            .table
            .as_ref()
            .is_some_and(|t| t.keys.first().is_some_and(|k| k.len() == 1))
    }
}

fn scalar(ty: &al_builtins::value::RtType) -> bool {
    use al_builtins::value::RtType as T;
    matches!(
        ty,
        T::Boolean
            | T::Integer
            | T::BigInteger
            | T::Decimal
            | T::Byte
            | T::Char
            | T::Text(_)
            | T::Code(_)
            | T::Date
            | T::Time
            | T::DateTime
            | T::Duration
            | T::Guid
            | T::Option(_)
            | T::Enum(_)
    )
}
