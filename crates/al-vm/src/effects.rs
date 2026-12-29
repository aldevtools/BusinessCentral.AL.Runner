//! Whether running a routine can leave something behind that AL code reads later (al-runner issue 5870).
//!
//! A page open runs the CaptionClass expressions of its source table with an empty record a number of times BC does not
//! give stably (8 per Card OpenEdit on one BC 29 container in issue 5870; 240, 480 and 492 calls for one Card open in the
//! corpus, corpus:"LT QD CaptionClass Areas"/QfSummarize). The number can only matter when a run leaves a
//! trace: a write to a variable that outlives the call, a database write, a dialog, an error. [`Engine::lasting_effect`]
//! answers that from the code alone, before anything runs.
//!
//! The answer is conservative: "no effect" only when every statement the call can reach is known to leave nothing
//! behind. Anything else (an unknown builtin, a .NET call, an interface call, a write to a SingleInstance codeunit, a
//! subscriber that does any of these) is an effect, and its description says which.
//!
//! What dies with the call: the routine's locals, and the variables of the instance it runs on when that instance is
//! *transient*: the empty record of the page open, a record or codeunit held in a local or in a variable of a
//! transient instance, and a fresh instance of a codeunit an event subscriber runs on.

use crate::Engine;
use al_builtins::builtin_id::ids;
use al_builtins::record_op::RecordOp;
use al_builtins::value::RtType;
use al_ir::{Arg, Expr, ObjKind, Place, SetElem, Stmt};
use std::collections::HashSet;

mod open_risk;

/// The builtins without a receiver that read their arguments and the clock or the session settings, and write only a
/// `var` argument (which the call site checks like any other write).
const PLAIN_SYSTEM: &[&str] = &[
    "Abs",
    "ArrayLen",
    "AutoFormatWriterGuard",
    "CalcDate",
    "Clear",
    "ClosingDate",
    "CreateDateTime",
    "CurrentDateTime",
    "Date",
    "DaTi",
    "DMY",
    "DT",
    "DWY",
    "Evaluate",
    "EvaluateBounded",
    "EvaluateDateVariable",
    "EvaluateEnumField",
    "EvaluateEnumVariable",
    "EvaluateMemberlessVarOption",
    "EvaluateMemberlessVarOptionElement",
    "EvaluateOptionField",
    "EvaluateVariableOption",
    "Format",
    "FormatAutoFormatField",
    "FormatDecimalField",
    "FormatOptionColumn",
    "FormatVariant",
    "GlobalLanguage",
    "GuiAllowed",
    "IsNull",
    "IsNullGuid",
    "IsServiceTier",
    "NormalDate",
    "Power",
    "Round",
    "RoundDateTime",
    "TextConstText",
    "Time",
    "Today",
    "TranslatedText",
    "WindowsLanguage",
];

/// Record methods that read the database or change only the record variable they are called on.
const PLAIN_RECORD: &[&str] = &[
    "Ascending",
    "CalcFields",
    "CalcSums",
    "CopyFilter",
    "CopyFilters",
    "Count",
    "CountApprox",
    "CurrentCompany",
    "CurrentKey",
    "CurrFieldNo",
    "FieldActive",
    "FieldCaption",
    "FieldName",
    "FieldNo",
    "FilterGroup",
    "Find",
    "FindFirst",
    "FindLast",
    "FindSet",
    "Get",
    "GetAscending",
    "GetBySystemId",
    "GetFilter",
    "GetFilters",
    "GetPosition",
    "GetRangeMax",
    "GetRangeMin",
    "GetView",
    "HasFilter",
    "Init",
    "IsEmpty",
    "IsTemporary",
    "Next",
    "ReadPermission",
    "RecordId",
    "Reset",
    "SetAscending",
    "SetAutoCalcFields",
    "SetCurrentKey",
    "SetFilter",
    "SetLoadFields",
    "SetRange",
    "SetRecFilter",
    "TableCaption",
    "TableName",
    "WritePermission",
];

/// Whether `id` is a builtin from the lists above, or a method of Text, Label or TextConst (they work on values).
fn plain_builtin(id: al_builtins::builtin_id::BuiltinId) -> bool {
    let id = id.written_base();
    let name = id.name();
    let (class, _) = name.split_once('.').unwrap_or(("", name));
    let method = id.method();
    match class {
        "System" => PLAIN_SYSTEM.contains(&method),
        "Record" => PLAIN_RECORD.contains(&method),
        "Text" | "Label" | "TextConst" => true,
        // The session's user, a value (corpus:table:"CCF Row"/CueCc in CueCc; captions at corpus:"CCF State Free Tests"/StateFree_FieldCaption_SetupRow_KindStreet, corpus:"CCF State Free Tests"/StateFree_Card_OpenEdit_SetupRow_KindStreet).
        "Database" => method == "UserSecurityId",
        _ => false,
    }
}

/// A method of List or Dictionary that reads the collection and changes nothing.
fn collection_read(id: al_builtins::builtin_id::BuiltinId) -> bool {
    let id = id.written_base();
    matches!(id.name().split_once('.'), Some(("List", _)) | Some(("Dictionary", _)))
        && matches!(id.method(), "Count" | "Get" | "Contains" | "ContainsKey" | "IndexOf")
}

struct Walk<'a> {
    engine: &'a Engine,
    /// (object, routine, instance) already entered: a call back into one of them adds nothing new.
    seen: HashSet<(usize, usize, Inst)>,
    /// The first write to a variable of a SingleInstance codeunit, which is kept (see [`Effect::Kept`]).
    kept: Option<String>,
    /// The walk of [`Engine::caption_open_risk`]: what can raise an error counts too, and only locals may be written
    /// (`open_risk.rs`). False for [`Engine::lasting_effect`], whose walk it leaves as it is.
    strict: bool,
    /// What the caller lets through besides the plain builtins.
    lets: Lets,
    /// The routines on the current call path, kept by the strict walk only (a call back into one of them is a recursion).
    path: Vec<(usize, usize)>,
    /// The routine the walk starts from (the CaptionClass expression's own routine).
    top: (usize, usize),
    /// How many `if` branches of `top` the walk is in whose condition reads only fields of Rec and constants
    /// ([`Walk::reads_rec_and_constants_only`]); counted by the walk of [`Engine::lasting_effect`] only, and 0 again in every
    /// routine it enters.
    rec_guarded: usize,
    /// The first Record write the walk let through because a run of it is checked (`record_write_checked_at_run_time`), as
    /// `calls Record.<Method>`.
    checked_write: Option<String>,
    /// The first dialog (`dialog_checked_at_run_time`) the walk let through, as `calls <Dialog.Method>`.
    dialog: Option<String>,
}

/// What a walk lets through besides the plain builtins.
#[derive(Clone, Copy, PartialEq, Eq, Hash, Debug)]
pub(crate) enum Lets {
    /// Nothing: the CaptionClass walks.
    Nothing,
    /// The reads of a List or a Dictionary (`Count`, `Get`, ...), whichever variable holds the collection
    /// (`Engine::walk_reading_collections`).
    CollectionReads,
    /// `Insert()` and `DeleteAll()` of a temporary record the code holds in a variable: the rows die with the variable. A
    /// subscriber of such a write is not read. For the triggers of a page, whose own variables do not count.
    TemporaryWrites,
}

/// The instance code runs on, for what its writes to the instance's variables do.
#[derive(Clone, Copy, PartialEq, Eq, Hash)]
enum Inst {
    /// Dies with the call: the empty record of the page open, a record or codeunit held in a local or in a variable of a
    /// transient instance, a fresh instance of a subscriber codeunit.
    Transient,
    /// The session's one instance of a SingleInstance codeunit, or a record or codeunit held in its variables.
    Single,
    /// Any other instance that outlives the call (a bound subscriber, an instance an expression gave).
    Lasting,
}

/// What a run of a CaptionClass expression on the empty record can leave behind ([`Engine::lasting_effect`]).
#[derive(Clone, Debug, PartialEq, Eq)]
pub(crate) enum Effect {
    /// Only writes to variables of SingleInstance codeunits (the description names the first). Refusing such page opens
    /// costs baseline cases: the corpus counts the runs in a SingleInstance log (record/captions/
    /// corpus:"LT QD CaptionClass Areas"/SF_Count_CardOpenViewFiveTimes and 32 more cases of codeunit 86504), and Base
    /// Application's Sales Line CaptionClass Mgmt keeps the document header in one. Kept, not pinned (al-runner issue 5870).
    Kept(String),
    /// Anything else that outlives the call: refused.
    Refused(String),
}

/// What the walk of [`Engine::lasting_effect`] found for one routine.
#[derive(Clone, Debug, Default)]
pub(crate) struct Walked {
    effect: Option<Effect>,
    checked_write: Option<String>,
    dialog: Option<String>,
}

impl Walked {
    /// What the routine leaves behind that AL code may read later (`None`: nothing).
    pub(crate) fn effect(&self) -> Option<&Effect> {
        self.effect.as_ref()
    }

    /// The first Record write let through because a run of it is checked, when the routine leaves nothing refused behind.
    pub(crate) fn checked_write(&self) -> Option<&str> {
        match self.effect {
            Some(Effect::Refused(_)) => None,
            _ => self.checked_write.as_deref(),
        }
    }

    /// The first dialog the walk let through because a run of it is checked.
    pub(crate) fn dialog(&self) -> Option<&str> {
        self.dialog.as_deref()
    }
}

impl Engine {
    /// What a run of routine `routine` of object `object` on a transient instance (the empty record of a page open) can
    /// leave behind that AL code may read later; `None` when it leaves nothing. Worked out once per routine.
    pub(crate) fn lasting_effect(&self, object: usize, routine: usize) -> Option<Effect> {
        self.walked(object, routine, Lets::Nothing).effect
    }

    /// The one collection-reading walk of the routine: effect, checked write and dialog from the same walk, so a read of a
    /// collection before a dialog hides none of them (`delete_all_media.rs` `on_delete_measured`).
    pub(crate) fn walk_reading_collections(&self, object: usize, routine: usize) -> Walked {
        self.walked(object, routine, Lets::CollectionReads)
    }

    /// The first Record write of the routine that [`Engine::lasting_effect`] let through because a run of it is checked
    /// (`calls Record.<Method>`), when the routine leaves nothing refused behind.
    pub(crate) fn caption_checked_write(&self, object: usize, routine: usize) -> Option<String> {
        let walked = self.walked(object, routine, Lets::Nothing);
        match walked.effect {
            Some(Effect::Refused(_)) => None,
            _ => walked.checked_write,
        }
    }

    /// Whether a run of the routine leaves nothing behind that AL code may read later: no lasting effect, no Record write and
    /// no dialog that a run would have to be checked for.
    pub(crate) fn leaves_nothing(&self, object: usize, routine: usize, lets: Lets) -> bool {
        let walked = self.walked(object, routine, lets);
        walked.effect.is_none() && walked.checked_write.is_none() && walked.dialog.is_none()
    }

    fn walked(&self, object: usize, routine: usize, lets: Lets) -> Walked {
        if let Some(known) = self
            .lasting_effects
            .lock()
            .expect("lasting effects lock")
            .get(&(object, routine, lets))
        {
            return known.clone();
        }
        let mut w = Walk {
            engine: self,
            seen: HashSet::new(),
            kept: None,
            strict: false,
            lets,
            path: Vec::new(),
            top: self.caption_expression_body(object, routine),
            rec_guarded: 0,
            checked_write: None,
            dialog: None,
        };
        let effect = match w.routine(object, routine, Inst::Transient) {
            Err(why) => Some(Effect::Refused(why)),
            Ok(()) => w.kept.take().map(Effect::Kept),
        };
        let found = Walked {
            effect,
            checked_write: w.checked_write,
            dialog: w.dialog,
        };
        self.lasting_effects
            .lock()
            .expect("lasting effects lock")
            .insert((object, routine, lets), found.clone());
        found
    }
}

impl Engine {
    /// The routine that runs the code of the CaptionClass expression whose synthetic routine (one per field section, al-sema
    /// `pages.rs` `field_expression_routines`, body `exit(<expression>)`) is `routine` of `object`: the procedure of the same
    /// object the expression calls on the same record when the expression is that call alone (`CaptionClass = NotTakenCc()`,
    /// corpus:table:"CCF Row", corpus:table:"CCF Row"/NotTakenCc), else the synthetic routine itself.
    pub(crate) fn caption_expression_body(&self, object: usize, routine: usize) -> (usize, usize) {
        let Some(r) = self.program.objects.get(object).and_then(|o| o.routines.get(routine)) else {
            return (object, routine);
        };
        let stmts: Vec<&Stmt> = r.body.stmts().iter().filter(|s| !matches!(s, Stmt::Pos(_))).collect();
        match stmts.as_slice() {
            [
                Stmt::Exit(Some(Expr::Call {
                    object: o,
                    routine: r,
                    instance: None,
                    ..
                })),
            ] if *o == object => (*o, *r),
            _ => (object, routine),
        }
    }
}

type Found = Result<(), String>;

impl Walk<'_> {
    fn name(&self, object: usize) -> &str {
        &self.engine.program.objects[object].name
    }

    fn single_instance(&self, object: usize) -> bool {
        self.engine.program.objects[object].kind == ObjKind::Codeunit
            && self.engine.object_facts[object].single_instance
    }

    fn routine(&mut self, object: usize, routine: usize, inst: Inst) -> Found {
        if !self.strict {
            return self.enter(object, routine, inst);
        }
        self.strict_enter((object, routine))?;
        let found = self.enter(object, routine, inst);
        self.path.pop();
        found
    }

    fn enter(&mut self, object: usize, routine: usize, inst: Inst) -> Found {
        if !self.seen.insert((object, routine, inst)) {
            return Ok(());
        }
        let Some(r) = self
            .engine
            .program
            .objects
            .get(object)
            .and_then(|o| o.routines.get(routine))
        else {
            return Err(format!(
                "calls a routine of {} the runtime has no code for",
                self.name(object)
            ));
        };
        let at = (object, routine);
        let outer_guarded = std::mem::take(&mut self.rec_guarded);
        let found = self.stmts(r.body.stmts(), at, inst);
        self.rec_guarded = outer_guarded;
        found?;
        // An event publisher also runs its subscribers, each on its own instance: the session's one instance of a
        // SingleInstance codeunit, the bound one of a manual subscriber, else a fresh one.
        if let Some(p) = self.engine.events.publishers.get(&at) {
            if let Some(subs) = self.engine.events.subscribers_at(p.object, &p.event) {
                for s in subs.clone() {
                    let on = if self.single_instance(s.object) {
                        Inst::Single
                    } else if s.manual {
                        Inst::Lasting
                    } else {
                        Inst::Transient
                    };
                    self.routine(s.object, s.routine, on)?;
                }
            }
        }
        Ok(())
    }

    /// A write to `place` dies with the call: a local, or a variable of a transient instance; a variable of a SingleInstance
    /// codeunit is noted as kept.
    fn place(&mut self, place: &Place, at: (usize, usize), inst: Inst) -> Found {
        if self.strict {
            return self.strict_place(place, at);
        }
        match place {
            Place::Local(_) => Ok(()),
            Place::Global(slot) => {
                let o = &self.engine.program.objects[at.0];
                let var = o.globals.get(*slot).map_or("?", |s| s.name.as_str());
                let what = format!("writes the variable {var} of {}, which outlives the call", o.name);
                match inst {
                    Inst::Transient => Ok(()),
                    Inst::Single => {
                        self.kept.get_or_insert(what);
                        Ok(())
                    }
                    Inst::Lasting => Err(what),
                }
            }
            Place::BaseGlobal(_) => Err(format!(
                "writes a variable of the page or report {} extends",
                self.name(at.0)
            )),
            Place::ExtGlobal(..) => Err(format!(
                "writes a variable of another extension of the page {} extends",
                self.name(at.0)
            )),
            Place::Index(inner, ix) => {
                for e in ix {
                    self.expr(e, at, inst)?;
                }
                self.place(inner, at, inst)
            }
            // A variable of a record's table or table extension instance lives as long as the record variable.
            Place::Field(inner, _) | Place::RecGlobal(inner, ..) => self.place(inner, at, inst),
        }
    }

    /// The instance `e` evaluates to, for a call on it, in code that runs on `inst`.
    fn instance_of(&self, e: &Expr, inst: Inst) -> Inst {
        let mut p = match e {
            Expr::Load(p) => p,
            _ => return Inst::Lasting,
        };
        loop {
            match p {
                Place::Local(_) => return Inst::Transient,
                Place::Global(_) => return inst,
                Place::BaseGlobal(_) | Place::ExtGlobal(..) => return Inst::Lasting,
                Place::Index(inner, _) | Place::Field(inner, _) | Place::RecGlobal(inner, ..) => p = inner,
            }
        }
    }

    /// Whether condition `e` of code in object `object` reads only fields of the implicit Rec and constants (the guard
    /// `Id = 777` of corpus:table:"CCF Row"/NotTakenCc): what a page trigger writes elsewhere cannot change it.
    fn reads_rec_and_constants_only(&self, e: &Expr, object: usize) -> bool {
        match e {
            Expr::Const(_) => true,
            Expr::Load(Place::Field(base, _)) => self.engine.program.objects[object]
                .rec_slot
                .is_some_and(|slot| **base == Place::Global(slot)),
            Expr::Unary(_, a) | Expr::Convert(_, a) => self.reads_rec_and_constants_only(a, object),
            Expr::Binary(_, a, b) => {
                self.reads_rec_and_constants_only(a, object) && self.reads_rec_and_constants_only(b, object)
            }
            _ => false,
        }
    }

    fn args(&mut self, args: &[Arg], at: (usize, usize), inst: Inst) -> Found {
        for a in args {
            match a {
                Arg::Value(e) => self.expr(e, at, inst)?,
                Arg::Ref(p) => self.place(p, at, inst)?,
            }
        }
        Ok(())
    }

    fn stmts(&mut self, body: &[Stmt], at: (usize, usize), inst: Inst) -> Found {
        for s in body {
            self.stmt(s, at, inst)?;
        }
        Ok(())
    }

    fn stmt(&mut self, s: &Stmt, at: (usize, usize), inst: Inst) -> Found {
        if self.strict {
            self.strict_stmt(s, at)?;
        }
        match s {
            Stmt::Assign(p, e) => {
                self.place(p, at, inst)?;
                self.expr(e, at, inst)
            }
            Stmt::Expr(e) => self.expr(e, at, inst),
            Stmt::If(c, a, b) => {
                self.expr(c, at, inst)?;
                let guarded = !self.strict && at == self.top && self.reads_rec_and_constants_only(c, at.0);
                self.rec_guarded += usize::from(guarded);
                let found = self.stmts(a, at, inst).and_then(|()| self.stmts(b, at, inst));
                self.rec_guarded -= usize::from(guarded);
                found
            }
            Stmt::While(c, b) | Stmt::Repeat(b, c) => {
                self.expr(c, at, inst)?;
                self.stmts(b, at, inst)
            }
            Stmt::For {
                var,
                from,
                to,
                down: _,
                body,
            } => {
                self.place(var, at, inst)?;
                self.expr(from, at, inst)?;
                self.expr(to, at, inst)?;
                self.stmts(body, at, inst)
            }
            Stmt::Foreach { var, collection, body } => {
                self.place(var, at, inst)?;
                self.expr(collection, at, inst)?;
                self.stmts(body, at, inst)
            }
            Stmt::Case {
                scrutinee,
                branches,
                otherwise,
            } => {
                self.expr(scrutinee, at, inst)?;
                for (set, body) in branches {
                    self.set(set, at, inst)?;
                    self.stmts(body, at, inst)?;
                }
                self.stmts(otherwise, at, inst)
            }
            Stmt::Exit(e) => e.as_ref().map_or(Ok(()), |e| self.expr(e, at, inst)),
            Stmt::AssertError(b) => self.stmts(b, at, inst),
            Stmt::Break | Stmt::Continue | Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_) => Ok(()),
        }
    }

    fn set(&mut self, set: &[SetElem], at: (usize, usize), inst: Inst) -> Found {
        for e in set {
            match e {
                SetElem::One(e) => self.expr(e, at, inst)?,
                SetElem::Range(a, b) => {
                    for e in a.iter().chain(b.iter()) {
                        self.expr(e, at, inst)?;
                    }
                }
            }
        }
        Ok(())
    }

    fn expr(&mut self, e: &Expr, at: (usize, usize), inst: Inst) -> Found {
        if self.strict && self.strict_expr(e, at, inst)? {
            return Ok(());
        }
        match e {
            // Code the runtime refuses or fails when it runs: the run ends there, with every number of runs.
            Expr::Const(_)
            | Expr::Load(_)
            | Expr::BaseInstance
            | Expr::ThisInstance
            | Expr::Refused(_)
            | Expr::Fail { .. }
            | Expr::ControlAddInCall { .. } => Ok(()),
            Expr::Unary(_, a)
            | Expr::Convert(_, a)
            | Expr::FieldOf(a, _)
            | Expr::DotNetCoerce(_, a)
            | Expr::DotNetOperand(a, _)
            | Expr::TddFit { inner: a, .. }
            | Expr::FitOrRefuse { inner: a, .. }
            | Expr::VarSectionValue(a)
            | Expr::CompoundFieldValue(a) => self.expr(a, at, inst),
            Expr::Binary(_, a, b) | Expr::CharAt(a, b) => {
                self.expr(a, at, inst)?;
                self.expr(b, at, inst)
            }
            Expr::IndexOf(a, _, idx) => {
                self.expr(a, at, inst)?;
                idx.iter().try_for_each(|x| self.expr(x, at, inst))
            }
            Expr::In(a, set) => {
                self.expr(a, at, inst)?;
                self.set(set, at, inst)
            }
            Expr::Ternary(c, a, b) => {
                self.expr(c, at, inst)?;
                self.expr(a, at, inst)?;
                self.expr(b, at, inst)
            }
            Expr::Call {
                object,
                routine,
                instance,
                args,
                try_call: _,
            } => {
                self.args(args, at, inst)?;
                let callee = match instance {
                    None => inst,
                    Some(i) => {
                        self.expr(i, at, inst)?;
                        if self.single_instance(*object) {
                            Inst::Single
                        } else {
                            self.instance_of(i, inst)
                        }
                    }
                };
                self.routine(*object, *routine, callee)
            }
            Expr::InterfaceCall {
                receiver,
                targets,
                args,
            } => {
                self.expr(receiver, at, inst)?;
                self.args(args, at, inst)?;
                let _ = targets;
                Err("calls a procedure through an interface".into())
            }
            Expr::InterfaceTest { value, .. } | Expr::EnumImpl { value, .. } => self.expr(value, at, inst),
            Expr::Control { page, .. } => self.expr(page, at, inst),
            Expr::QueryColumn { query, .. } => self.expr(query, at, inst),
            // `[RunOnClient]` bookkeeping calls nothing (al_ir `DotNetOp::ClientNull`, `ClientAssign`).
            Expr::DotNet {
                op: al_ir::DotNetOp::ClientNull | al_ir::DotNetOp::ClientAssign | al_ir::DotNetOp::MockParamAssign,
                receiver,
                args,
                ..
            } => {
                if let Some(r) = receiver {
                    self.expr(r, at, inst)?;
                }
                self.args(args, at, inst)
            }
            Expr::DotNet { .. } => Err("calls a .NET member".into()),
            Expr::Builtin {
                id,
                receiver,
                args,
                ret_used: _,
            } => {
                if dialog_checked_at_run_time(*id) {
                    self.dialog
                        .get_or_insert_with(|| format!("calls {}", id.name().split('#').next().unwrap_or(id.name())));
                }
                if !plain_builtin(*id)
                    && !self.on_confined_collection(*id, receiver.as_deref(), at)
                    && !(self.lets == Lets::CollectionReads && collection_read(*id))
                    && !(self.lets == Lets::TemporaryWrites && self.temporary_write(*id, receiver.as_deref(), at))
                    && !self.as_integer_in_table_or_codeunit(*id, at)
                    && !get_table_on_local(*id, receiver.as_deref())
                    && !dialog_checked_at_run_time(*id)
                {
                    let what = format!("calls {}", id.name().split('#').next().unwrap_or(id.name()));
                    if !(self.rec_guarded > 0 && at == self.top && record_write_checked_at_run_time(*id)) {
                        return Err(what);
                    }
                    self.checked_write.get_or_insert(what);
                }
                if let Some(r) = receiver {
                    self.args(std::slice::from_ref(r), at, inst)?;
                }
                self.args(args, at, inst)
            }
            Expr::TddStub { args, .. } => {
                for a in args {
                    self.expr(a, at, inst)?;
                }
                Ok(())
            }
        }
    }
}

/// `RecordRef.GetTable` on a RecordRef local of the routine: it writes only that local, which dies with the call
/// (corpus:table:"CCF Row"/RefCopyCc, corpus:tableextension:"CCF Addr Ext"/GetAddress2CaptionClass, `RecRef.GetTable(Rec)` in RefCopyCc and in a table extension's
/// expression; the Card and part captions at corpus:"CCF State Free Tests"/StateFree_Card_OpenEdit_SetupRow_KindStreet, corpus:"CCF State Free Tests"/StateFree_Host_PartAndCuePart_Captions; al-runner issue 7467).
fn get_table_on_local(id: al_builtins::builtin_id::BuiltinId, receiver: Option<&Arg>) -> bool {
    id.name() == "RecordRef.GetTable#1" && receiver.and_then(local_slot).is_some()
}

/// Message, Confirm and Error with a text: whether a run raises one is a fact of the run, so the walk lets them through
/// (corpus:table:"CCF Row"/NotTakenCc, not taken with the empty record, corpus:"CCF State Free Tests"/StateFree_Card_OpenEdit_SetupRow_KindStreet, corpus:"CCF State Free Tests"/StateFree_Card_OpenView_NoSetupRow_KindPostal, corpus:"CCF State Free Tests"/StateFree_Card_OpenNew_SetupRow; al-runner issue
/// 7391). On a page whose empty-record runs have no pinned number, each of them refuses when any CaptionClass run of the page
/// raises it (`pages::CaptionDialogs::Refused`, set by `Session::run_caption_empty_unpinned` and kept for the page's later row
/// runs by `Session::fill_field_captions_with_row`).
fn dialog_checked_at_run_time(id: al_builtins::builtin_id::BuiltinId) -> bool {
    let name = id.name();
    // Error with a text (not with an ErrorInfo, which can be collected instead of raised).
    matches!(
        name,
        "Dialog.Message#1"
            | "Dialog.Confirm#1"
            | "Dialog.Error#2"
            | "Dialog.ErrorComputed#1"
            | "Dialog.ErrorConstant#1"
            | "Dialog.ErrorGlobalText#1"
            | "Dialog.ErrorGlobalTextPinned#1"
            | "Dialog.ErrorNotLiteral#1"
    )
}

/// The Record writes of AL code (Insert, Modify, Delete, Rename, ModifyAll, DeleteAll) that the walk of
/// [`Engine::lasting_effect`] lets through when they sit in the expression's own routine inside an `if` whose condition reads
/// only fields of Rec and constants, as the dialogs of corpus:table:"CCF Row"/NotTakenCc do
/// (`if Id = 777 then`; al-runner issue 7391): a write no run takes leaves nothing, so the number of runs has no reader. Such a
/// write refuses when a run of the expression on a page whose empty-record runs have no pinned number executes it
/// (`Session::caption_write_refusal`). Any other write, and every write in the strict walk of the DataCaptionExpression open,
/// is refused from the code as on main.
fn record_write_checked_at_run_time(id: al_builtins::builtin_id::BuiltinId) -> bool {
    matches!(
        id.name(),
        "Record.Insert#1"
            | "Record.Insert#2"
            | "Record.Insert#3"
            | "Record.Modify#1"
            | "Record.Delete#1"
            | "Record.Rename#1"
            | "Record.ModifyAll#1"
            | "Record.DeleteAll#1"
    )
}

/// The local slot `arg` names, when it is a plain local (a receiver written as a place or as a load).
fn local_slot(arg: &Arg) -> Option<usize> {
    match arg {
        Arg::Ref(Place::Local(n)) | Arg::Value(Expr::Load(Place::Local(n))) => Some(*n),
        _ => None,
    }
}

impl Walk<'_> {
    /// `Enum.AsInteger` in a procedure of the table itself reads a value and leaves nothing behind: a Card and a List over a
    /// table whose CaptionClass expression calls it open as any other (corpus:"HC CaptionClass Plain Tests"/CardControlCaptions_PlainExpressions_KindResource
    /// CardControlCaptions_PlainExpressions_KindResource, corpus:"HC CaptionClass Plain Tests"/ListControlCaptions_PlainExpressions_KindResource, corpus:"HC CaptionClass Plain Tests"/CountCard_AsIntegerExpression_RunsAtOpen
    /// CountCard_AsIntegerExpression_RunsAtOpen; BC 27.5, 28.5 and 29.0; al-runner issue 7379). So does the call inside a
    /// procedure of a codeunit the expression calls (corpus:"CCF Helper"/KindNumber, called by
    /// HelperCc at corpus:table:"CCF Row"/HelperCc; the Card, List and part captions at corpus:"CCF State Free Tests"/StateFree_Card_OpenEdit_SetupRow_KindStreet, corpus:"CCF State Free Tests"/StateFree_List_OpenView_SetupRow_KindStreet, corpus:"CCF State Free Tests"/StateFree_Host_PartAndCuePart_Captions).
    fn as_integer_in_table_or_codeunit(&self, id: al_builtins::builtin_id::BuiltinId, at: (usize, usize)) -> bool {
        let name = id.name();
        name.split('#').next() == Some("Enum.AsInteger")
            && self
                .engine
                .program
                .objects
                .get(at.0)
                .is_some_and(|o| matches!(o.kind, ObjKind::Table | ObjKind::Codeunit))
    }

    /// `Insert()` or `DeleteAll()` (without a RunTrigger) of a temporary record held in a local or in a variable of the
    /// object.
    fn temporary_write(
        &self,
        id: al_builtins::builtin_id::BuiltinId,
        receiver: Option<&Arg>,
        at: (usize, usize),
    ) -> bool {
        let o = &self.engine.program.objects[at.0];
        let slot = match receiver {
            Some(Arg::Ref(Place::Local(n))) => o.routines.get(at.1).and_then(|r| r.locals.get(*n)),
            Some(Arg::Ref(Place::Global(n))) => o.globals.get(*n),
            _ => None,
        };
        [ids::RECORD_INSERT_1, ids::RECORD_DELETEALL_1].contains(&id)
            && matches!(slot.map(|s| &s.ty), Some(RtType::Record(_, true)))
    }

    /// A method of List or Dictionary called on a collection the routine `at` made itself and never shares: what it writes dies
    /// with the call (al-runner issue 6987: a CaptionClass expression that fills a local `List of [Text]` and hands it by `var`
    /// to an integration event no subscriber listens to). A List and a Dictionary are references, so a collection the routine
    /// takes from outside may be another variable's: see [`Walk::confined_local`].
    fn on_confined_collection(
        &self,
        id: al_builtins::builtin_id::BuiltinId,
        receiver: Option<&Arg>,
        at: (usize, usize),
    ) -> bool {
        let class = id.name().split_once('.').map_or("", |(c, _)| c);
        matches!(class, "List" | "Dictionary")
            && receiver
                .and_then(local_slot)
                .is_some_and(|slot| self.confined_local(at, slot))
    }

    /// Whether local `slot` of routine `at` only ever holds the collection the routine itself made: it is not a parameter, it is
    /// never assigned (nor a loop variable), and it is handed by `var` only as the receiver of a List or Dictionary method or to an
    /// event publisher no subscriber listens to (whose body is empty, so nothing can put another collection into it).
    fn confined_local(&self, at: (usize, usize), slot: usize) -> bool {
        let Some(r) = self.engine.program.objects.get(at.0).and_then(|o| o.routines.get(at.1)) else {
            return false;
        };
        if slot < r.params {
            return false;
        }
        let is_slot = |p: &Place| matches!(p, Place::Local(n) if *n == slot);
        if !stmts_keep_local(r.body.stmts(), &is_slot) {
            return false;
        }
        let by_var = |args: &[Arg]| args.iter().any(|a| matches!(a, Arg::Ref(p) if is_slot(p)));
        let mut confined = true;
        al_ir::types::for_each_expr_post(r.body.stmts(), &mut |e| match e {
            Expr::Call {
                object, routine, args, ..
            } if by_var(args) && !self.engine.events.silent_publisher(*object, *routine) => {
                confined = false;
            }
            Expr::Builtin { args, .. } | Expr::InterfaceCall { args, .. } | Expr::DotNet { args, .. }
                if by_var(args) =>
            {
                confined = false;
            }
            _ => {}
        });
        confined
    }
}

/// No statement of `body` assigns the place `is_slot` names or loops over it.
pub(crate) fn stmts_keep_local(body: &[Stmt], is_slot: &dyn Fn(&Place) -> bool) -> bool {
    every_write(body, &mut |p, _| !is_slot(p))
}

/// Whether `ok` holds for each place `body` writes by a statement, in textual order: with the value of an assignment, with
/// none for a loop variable.
pub(crate) fn every_write(body: &[Stmt], ok: &mut dyn FnMut(&Place, Option<&Expr>) -> bool) -> bool {
    body.iter().all(|s| match s {
        Stmt::Assign(p, value) => ok(p, Some(value)),
        Stmt::For { var, body, .. } | Stmt::Foreach { var, body, .. } => ok(var, None) && every_write(body, ok),
        Stmt::If(_, a, b) => every_write(a, ok) && every_write(b, ok),
        Stmt::While(_, b) | Stmt::Repeat(b, _) | Stmt::AssertError(b) => every_write(b, ok),
        Stmt::Case {
            branches, otherwise, ..
        } => branches.iter().all(|(_, b)| every_write(b, ok)) && every_write(otherwise, ok),
        _ => true,
    })
}

/// Whether an argument or a receiver of a call in `body` hands a place `is_slot` names on by `var`.
pub(crate) fn passes_by_var(body: &[Stmt], is_slot: &dyn Fn(&Place) -> bool) -> bool {
    let by_var = |a: &Arg| matches!(a, Arg::Ref(p) if is_slot(p));
    let mut found = false;
    al_ir::types::for_each_expr_post(body, &mut |e| match e {
        Expr::Call { args, .. } | Expr::InterfaceCall { args, .. } | Expr::DotNet { args, .. } => {
            found |= args.iter().any(by_var);
        }
        Expr::Builtin { receiver, args, .. } => {
            found |= receiver.as_deref().is_some_and(by_var) || args.iter().any(by_var);
        }
        _ => {}
    });
    found
}

/// Whether a call in `body` may change the marks, MarkedOnly or the filters of the record in the place `is_rec` names: a method
/// that writes them or that can run code of the table, a procedure of the table on that record, or a call that gets the record
/// by `var`. A method that only reads (`Rec.Mark()`, `Rec.MarkedOnly()`) does not count.
pub(crate) fn call_may_change_view(body: &[Stmt], is_rec: &dyn Fn(&Place) -> bool) -> bool {
    let mut found = false;
    al_ir::types::for_each_expr_post(body, &mut |e| found |= expr_may_change_view(e, is_rec));
    found
}

/// `call_may_change_view` for the one call `e`, its arguments not walked; false for every other expression.
pub(crate) fn expr_may_change_view(e: &Expr, is_rec: &dyn Fn(&Place) -> bool) -> bool {
    let by_var = |a: &Arg| matches!(a, Arg::Ref(p) if is_rec(p));
    let on_rec = |a: &Arg| by_var(a) || matches!(a, Arg::Value(Expr::Load(p)) if is_rec(p));
    match e {
        Expr::Builtin { id, receiver, args, .. } => {
            if *id == al_builtins::builtin_id::ids::SYSTEM_CLEARALL_1 {
                return true;
            }
            let writes = || match RecordOp::from_name(id.method()) {
                Some(RecordOp::Mark | RecordOp::MarkedOnly) => !args.is_empty(),
                Some(RecordOp::ClearMarks | RecordOp::Validate) | None => true,
                Some(op) => op.writes_filters() || op.writes(),
            };
            receiver.as_deref().is_some_and(on_rec) && writes() || args.iter().any(by_var)
        }
        Expr::Call { instance, args, .. } => {
            matches!(instance.as_deref(), Some(Expr::Load(p)) if is_rec(p)) || args.iter().any(by_var)
        }
        Expr::InterfaceCall { args, .. } | Expr::DotNet { args, .. } => args.iter().any(by_var),
        _ => false,
    }
}

/// Whether a call in `body` may write a global place `is_slot` names: it hands one on by `var`, or it is ClearAll,
/// which resets every global of the object.
pub(crate) fn call_may_write_global(body: &[Stmt], is_slot: &dyn Fn(&Place) -> bool) -> bool {
    calls_clear_all(body) || passes_by_var(body, is_slot)
}

/// Whether `body` calls ClearAll, which resets every global of the object.
pub(crate) fn calls_clear_all(body: &[Stmt]) -> bool {
    let mut found = false;
    al_ir::types::for_each_expr_post(body, &mut |e| {
        found |= matches!(e, Expr::Builtin { id, .. } if *id == al_builtins::builtin_id::ids::SYSTEM_CLEARALL_1);
    });
    found
}
