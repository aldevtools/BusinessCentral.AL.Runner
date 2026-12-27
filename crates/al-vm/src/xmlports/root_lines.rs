//! The root table element with `MaxOccurs = Once` and `MinOccurs = Zero` of an export that has a linked line table element
//! below it (`shape::zero_once_root_with_lines`): the two export ports of a partner EDI app (al-runner issue 6924), measured by
//! corpus PR 2069 (`XpRootTableOnceZeroExport.al`, ROZL_*) and corpus PR 2076 (`XpRootLineShapes.al`, ROZM_*), assumption
//! `xmlport-root-once-zero-lines`.
//!
//! The root holds leaf text elements and one line table element, linked to the root with LinkFields, that holds leaf text
//! elements. What the cells measure, and the gate reads:
//! - Declarations: any mix of MinOccurs = Once and MaxOccurs = Once on each root text element, of MinOccurs = Once and MaxOccurs =
//!   Unbounded on the line, and of MinOccurs = Once and MaxOccurs = Once on each line text element gives the text of the port with
//!   none (ROZM_RootDecLineBare .. ROZM_LineTextMinMax). MinOccurs = Zero is not measured.
//! - Triggers: the root and the line each have an OnAfterGetRecord or none (ROZM_Dec*NoLineTrigger, *NoRootTrigger, *NoTriggers).
//!   What a trigger does to the port is measured as two steps: it assigns text elements of the root or of the line
//!   (ROZM_RootSetsLineText, _LineSetsRootText, _BothSetRootText, _BothSetLineText: which value is written where), and it reads
//!   fields of the record of its own table element. The rest of the body is AL code that does not reach the port ([`Body`]: local
//!   variables, branches, loops, builtins on them, a lookup of another record, calls of a codeunit or of a procedure of a local
//!   variable), so it is no shape of the port. Corpus PR 2361 (XpRt*.al, equal on BC 27.5, 28.5, 29.0 and in UTF-16 and UTF-8)
//!   measures what such a body does to the export: an assignment skipped on a row keeps the variable's value (the text repeats),
//!   `Codeunit.Run`, a procedure call, `Validate` of a local record and `NumberSequence` run for real in the caller's transaction,
//!   `Commit` makes the caller's pending insert durable, an error ends the export with false, or raises it when the result is not
//!   used, and the rows written before it stay; `currXMLport.Skip`, `Break` and `Quit` in the body shape the document (corpus PR
//!   2541, XpRtSteps.al; `xp_run_lines_trigger`).
//!   The root's may be one call of a procedure of the port with such a body (ROZM_RootProcedure).
//! - Port members: OnInitXmlPort and OnPreXmlPort, each one assignment of a constant to a root text element, or in OnPreXmlPort
//!   one `SetRange` of a key field of the root record with a constant (ROZM_InitSetsSender, _PreSetsSender, _PreFiltersHead); a request
//!   page with UseRequestPage = false (ROZM_RequestPageDefined). Nothing else: no OnPostXmlPort. The `SetRange` of OnPreXmlPort has no
//!   effect on a passed filter of the form `pre_filter_measured` names (ROZM_PreFiltersHead, ROZM_PreFiltersHead_*).
//! - The line: UseTemporary = true, or a SourceTableView (`measured_view`; ROZM_RozTempLine, ROZM_RozViewLine, corpus PR
//!   2541, XpRtForms.al).
//! - The run: the static and the instance form, with and without a record, any number of heads (ROZM_Existing_*, ROZL_*); in
//!   UTF-16 only the first head is written for every head count 0 .. 5, 12 and 40 (XpRtShapes.al:35-:131). The record passed
//!   is of the head or of the line table: a filter of the line record does not select a head and is ANDed with the link
//!   (XpRtFilters.al:33), two LinkFields pairs both count (:75, :109), the key and direction of the passed record order the heads
//!   or the lines (:143, :173), the line's view filters or sorts (:203, :225). Zero to three filters on the passed record give
//!   what AL's filters select (XpRtForms.al, corpus PR 2541).
//!
//! Only the shapes of ROZL_* and corpus PR 2361 run with no Encoding = UTF8: the ports with all declarations or none, a trigger in
//! the root and one in the line that each assign text elements of their own table element only, whatever they assign on a row
//! (`pinned_for_utf16`), and no other member. Every other shape was measured with Encoding = UTF8 only. The number of text elements
//! and which of them a trigger assigns are no shapes.

use super::*;
use al_builtins::builtin_id::ids;
use al_builtins::stream_borrowed::{Route, write_routed};
use ir::{Arg, BinOp, Expr, Place, Stmt};

/// Whose text element an assignment sets.
#[derive(Clone, Copy, PartialEq)]
enum Owner {
    Root,
    Line,
}

/// Whether root `top` is a measured port (the module header).
pub(super) fn measured(schema: &Schema, top: usize) -> bool {
    let kids = schema.children(top);
    let (lines, texts): (Vec<usize>, Vec<usize>) = kids
        .iter()
        .partition(|&&k| schema.node(k).kind == ir::XmlNodeKind::Table);
    let [line] = lines[..] else {
        return false;
    };
    // Every text element of the root comes before the line (nodes are numbered in schema order); an element after it is not measured.
    if texts.is_empty()
        || !texts
            .iter()
            .all(|&k| k < line && text_element(schema, k, &[None, Some(false)]))
    {
        return false;
    }
    let Some(members) = Members::of(schema, top, line) else {
        return false;
    };
    let kids = schema.children(line);
    let line_texts = !kids.is_empty() && kids.iter().all(|&k| text_element(schema, k, &[None, Some(false)]));
    if !line_element(schema, top, line) || !line_texts {
        return false;
    }
    let extras = members.extras || schema.xp().request_page || schema.node(line).use_temporary;
    let declared = declaration(schema, &texts, line, &kids);
    request_page_measured(schema)
        && (schema.xp().xml_utf8 || (!extras && declared.is_some() && members.pinned_for_utf16()))
}

/// How an export of a measured root-with-lines port is started.
pub(super) enum RunForm<'a> {
    /// The static `Xmlport.Export(Id, OutStream, Record)`.
    StaticRecord(&'a Value),
    /// The static `Xmlport.Export(Id, OutStream)`.
    StaticNoRecord,
    /// `Port.Export()` after `SetDestination` and an optional `SetTableView`.
    Instance,
}

/// Refuses an export of a UTF-16 port with the measured root that runs in a form no cell measures. Measured in UTF-16 (corpus PR
/// 2361, XpRtShapes.al:35-:131 head sets, XpRtFilters.al:33-:247): the static call with a record of the head table or of the line
/// table, unfiltered or filtered in filter group 0 (one to three filters, XpRtForms.al, corpus PR 2541) and in any key and
/// direction, and the instance form with and without
/// SetTableView. The static call without a record is measured with Encoding = UTF8 only (ROZM_Existing_NoRecordArgument).
pub(super) fn refuse_unmeasured_run_form(schema: &Schema, form: RunForm) -> Result<(), Signal> {
    let top = schema.xp().nodes.iter().position(|n| n.parent.is_none());
    if schema.xp().xml_utf8 || !top.is_some_and(|t| shape::zero_once_root_with_lines(schema, t)) {
        return Ok(());
    }
    let measured = match form {
        RunForm::Instance => true,
        RunForm::StaticNoRecord => false,
        RunForm::StaticRecord(Value::Record(r)) => {
            let r = r.borrow();
            let tables = schema
                .xp()
                .nodes
                .iter()
                .filter(|n| n.kind == ir::XmlNodeKind::Table)
                .map(|n| n.table);
            !r.temporary
                && !r.marked_only
                && r.filter_group == 0
                && r.filters.iter().all(|f| f.group == 0)
                && tables.into_iter().any(|t| t == Some(r.table as usize))
        }
        RunForm::StaticRecord(_) => false,
    };
    if measured {
        return Ok(());
    }
    unsupported(
        "XmlPort export of a UTF-16 root with MaxOccurs = Once and a linked line element other than the instance form or the static Export with a plain record of the head or the line table (not pinned)",
    )
}

/// Whether the declarations are the all of the cells (`Some(true)`) or none (`Some(false)`); `None` for a mix.
fn declaration(schema: &Schema, texts: &[usize], line: usize, line_texts: &[usize]) -> Option<bool> {
    let once = |k: &usize| schema.node(*k).min_once && schema.node(*k).max_unbounded == Some(false);
    let bare = |k: &usize| !schema.node(*k).min_once && schema.node(*k).max_unbounded.is_none();
    let l = schema.node(line);
    if line_texts.iter().all(bare) && texts.iter().all(once) && l.min_once && l.max_unbounded == Some(true) {
        Some(true)
    } else if line_texts.iter().all(bare) && texts.iter().all(bare) && !l.min_once && l.max_unbounded.is_none() {
        Some(false)
    } else {
        None
    }
}

/// A leaf text element: without triggers and MinOccurs = Zero, MaxOccurs one of `max` (as `XmlNode::max_unbounded`).
fn text_element(schema: &Schema, k: usize, max: &[Option<bool>]) -> bool {
    let m = schema.node(k);
    m.kind == ir::XmlNodeKind::Text
        && m.triggers.is_empty()
        && !m.min_zero
        && max.contains(&m.max_unbounded)
        && !m.unbound
        && !m.big_text
        && schema.children(k).is_empty()
}

/// The linked line element: no MinOccurs = Zero, MaxOccurs unset or Unbounded, only OnAfterGetRecord, a real table or a
/// temporary one or one with a filtering view (not both).
fn line_element(schema: &Schema, top: usize, line: usize) -> bool {
    let n = schema.node(line);
    let view = n.source_view.as_deref().map(crate::views::view_clauses);
    !n.min_zero
        && matches!(n.max_unbounded, None | Some(true))
        && n.parent == Some(top)
        && n.link_node == Some(top)
        && !n.link_fields.is_empty()
        && !(n.use_temporary && view.is_some())
        && view.is_none_or(measured_view)
        && n.calc_fields.is_empty()
        && n.triggers.iter().all(|(name, _)| name == "onaftergetrecord")
}

/// The line's SourceTableView: a filter alone, or a sorting with its order, with or without a filter (XpRtFilters.al:203-:225,
/// XpRtForms.al `Source_*` cells of corpus PR 2541: filters on one and two fields, the primary key and `Qty`, both orders). An
/// order without a sorting and a sorting without an order are not measured.
fn measured_view(c: crate::views::ViewClauses) -> bool {
    matches!((c.filters, c.sorting, c.order), (true, false, false) | (_, true, true))
}

/// The routines of the port and what they do.
struct Members {
    /// The root and the line have an OnAfterGetRecord, and the owners of the text elements each assigns.
    root_trigger: bool,
    line_trigger: bool,
    root: Vec<Owner>,
    line: Vec<Owner>,
    /// Any routine beyond the OnAfterGetRecord of each table element.
    extras: bool,
}

impl Members {
    /// The routines of the port when each is one of the measured ones and none else exists.
    fn of(schema: &Schema, top: usize, line: usize) -> Option<Members> {
        let routines = &schema.engine.program.objects[schema.object].routines;
        let named = |name: &str| {
            routines
                .iter()
                .position(|r| r.is_trigger && r.name.eq_ignore_ascii_case(name))
        };
        let mut used = Vec::new();
        let (mut root, mut proc) = (Vec::new(), None);
        if let Some(r) = schema.node(top).trigger("onaftergetrecord") {
            used.push(r);
            (root, proc) = Self::root_body(schema, top, line, r)?;
        }
        used.extend(proc);
        let mut lines = Vec::new();
        if let Some(r) = schema.node(line).trigger("onaftergetrecord") {
            used.push(r);
            lines = Self::assignments(schema, top, line, r, Owner::Line)?;
        }
        let mut extras = proc.is_some();
        for (name, filter_ok) in [("OnInitXmlPort", false), ("OnPreXmlPort", true)] {
            if let Some(r) = named(name) {
                extras = true;
                used.push(r);
                Self::port_trigger(schema, top, r, filter_ok)?;
            }
        }
        used.sort_unstable();
        used.dedup();
        (used.len() == routines.len()).then_some(Members {
            root_trigger: schema.node(top).trigger("onaftergetrecord").is_some(),
            line_trigger: schema.node(line).trigger("onaftergetrecord").is_some(),
            root,
            line: lines,
            extras,
        })
    }

    /// The UTF-16 ports of ROZL_* and of XpRtShapes.al (corpus PR 2361, `XP RT U16 L*`, `Root*`; every cell is equal in UTF-8):
    /// the root and the line each have a trigger, and each assigns text elements of its own table element only, whether it
    /// assigns on every run, on some or on none (XpRtShapes.al:278 .. :938). A trigger that sets a text element of the other
    /// table element is measured with Encoding = UTF8 only.
    fn pinned_for_utf16(&self) -> bool {
        let own = |owners: &[Owner], o: Owner| owners.iter().all(|&x| x == o);
        self.root_trigger && self.line_trigger && own(&self.root, Owner::Root) && own(&self.line, Owner::Line)
    }

    /// The root's OnAfterGetRecord `r`: assignments, or one call of a procedure of the port that holds them.
    fn root_body(schema: &Schema, top: usize, line: usize, r: usize) -> Option<(Vec<Owner>, Option<usize>)> {
        let program = &schema.engine.program;
        let stmts = Self::stmts(&program.objects[schema.object].routines[r]);
        if let [
            Stmt::Expr(Expr::Call {
                object,
                routine,
                instance: None,
                args,
                try_call: false,
            }),
        ] = stmts[..]
        {
            let callee = program.objects[schema.object].routines.get(*routine)?;
            let measured = *object == schema.object && args.is_empty() && !callee.is_trigger && callee.params == 0;
            return measured
                .then(|| Self::assignments(schema, top, line, *routine, Owner::Root))
                .flatten()
                .map(|owners| (owners, Some(*routine)));
        }
        Self::assignments(schema, top, line, r, Owner::Root).map(|owners| (owners, None))
    }

    fn stmts(routine: &ir::Routine) -> Vec<&Stmt> {
        routine
            .body
            .stmts()
            .iter()
            .filter(|s| !matches!(s, Stmt::Pos(_)))
            .collect()
    }

    /// The owner of each text element that routine `r` of `from`'s table element assigns, when its body reaches the port only by
    /// the measured steps ([`Body`]).
    fn assignments(schema: &Schema, top: usize, line: usize, r: usize, from: Owner) -> Option<Vec<Owner>> {
        let routine = &schema.engine.program.objects[schema.object].routines[r];
        let own = schema.node(if from == Owner::Root { top } else { line }).slot?;
        let mut body = Body {
            schema,
            top,
            line,
            own,
            from,
            owners: Vec::new(),
        };
        body.stmts(routine.body.stmts()).then_some(body.owners)
    }

    /// OnInitXmlPort or OnPreXmlPort `r` (`filter_ok`): one assignment of a constant text to a text element of the root, or one
    /// `SetRange` of a key field of the root record with a constant.
    fn port_trigger(schema: &Schema, top: usize, r: usize, filter_ok: bool) -> Option<()> {
        let program = &schema.engine.program;
        let stmts = Self::stmts(&program.objects[schema.object].routines[r]);
        let root = schema.node(top);
        match stmts[..] {
            [Stmt::Assign(Place::Global(g), e)] if matches!(unconverted(e), Expr::Const(ir::Const::Text(_))) => {
                has_text_slot(schema, top, *g).then_some(())
            }
            [
                Stmt::Expr(Expr::Builtin {
                    id,
                    receiver: Some(receiver),
                    args,
                    ..
                }),
            ] if filter_ok
                && id.written_base() == ids::RECORD_SETRANGE_1
                && matches!(&**receiver, Arg::Ref(Place::Global(g)) | Arg::Value(Expr::Load(Place::Global(g))) if Some(*g) == root.slot) =>
            {
                let table = program.objects[root.table?].table.as_ref()?;
                match args.as_slice() {
                    [
                        Arg::Value(Expr::Const(ir::Const::FieldPos(p))),
                        Arg::Value(Expr::Const(_)),
                    ] => table.keys.first()?.contains(&(*p as usize)).then_some(()),
                    _ => None,
                }
            }
            _ => None,
        }
    }
}

/// A trigger body that reaches the port only by the two measured steps: an assignment to a text element of the root or of the line
/// (`owners`, in the order of the body), and a read of a field of the record of the trigger's own table element (global `own`).
/// Everything else it holds works on local variables and constants: assignments, `if`, `case`, loops, `exit`, calls of a procedure
/// of a local variable of another object, and builtins whose receiver and arguments are such values (ROZL_*: `Format` of a field; the report of al-runner issue 6924: `CurrentDateTime`,
/// `Format` with a picture, `Clear` and `GetBySystemId` of a local record). Not measured, the body keeps main's refusal: any other
/// use of a global of the port (a text element read, a record of the port passed, filtered or written, a field of the other table
/// element's record, `Validate` of the port's own record), any other use of the port itself (`currXMLport`) than `Skip`, `Break`
/// and `Quit` (corpus PR 2541, XpRtSteps.al `*_Skip`, `*_Break`, `*_Quit`), a call of a routine of the port or of an interface,
/// `asserterror`.
struct Body<'a> {
    schema: &'a Schema,
    top: usize,
    line: usize,
    own: usize,
    /// Whose trigger the body is.
    from: Owner,
    owners: Vec<Owner>,
}

impl Body<'_> {
    fn stmts(&mut self, body: &[Stmt]) -> bool {
        body.iter().all(|s| self.stmt(s))
    }

    fn stmt(&mut self, s: &Stmt) -> bool {
        match s {
            Stmt::Pos(_) | Stmt::Exit(None) | Stmt::Break | Stmt::Continue => true,
            Stmt::Assign(Place::Global(g), e) => {
                let owner = [(self.top, Owner::Root), (self.line, Owner::Line)]
                    .into_iter()
                    .find_map(|(node, o)| has_text_slot(self.schema, node, *g).then_some(o));
                self.owners.extend(owner);
                owner.is_some() && self.expr(e)
            }
            // The line trigger assigns a constant to a field of the line record (XpRtShapes.al:2344 `Line.Qty := 99`, UTF-16 and UTF-8
            // twin: no text element is set, the elements stay empty); a field of the root record is not measured.
            Stmt::Assign(Place::Field(base, _), e) if matches!(**base, Place::Global(g) if g == self.own) => {
                self.from == Owner::Line && matches!(unconverted(e), Expr::Const(_))
            }
            Stmt::Assign(p, e) => self.local(p) && self.expr(e),
            Stmt::Expr(e) => self.expr(e),
            Stmt::If(c, a, b) => self.expr(c) && self.stmts(a) && self.stmts(b),
            Stmt::While(c, b) | Stmt::Repeat(b, c) => self.expr(c) && self.stmts(b),
            Stmt::For {
                var,
                from,
                to,
                down: _,
                body,
            } => self.local(var) && self.expr(from) && self.expr(to) && self.stmts(body),
            Stmt::Foreach { var, collection, body } => self.local(var) && self.expr(collection) && self.stmts(body),
            Stmt::Case {
                scrutinee,
                branches,
                otherwise,
            } => {
                self.expr(scrutinee)
                    && branches
                        .iter()
                        .all(|(set, body)| set.iter().all(|m| self.set_elem(m)) && self.stmts(body))
                    && self.stmts(otherwise)
            }
            Stmt::Exit(Some(_)) | Stmt::AssertError(_) | Stmt::Assume(_) | Stmt::TddMark(_) => false,
        }
    }

    fn set_elem(&mut self, m: &ir::SetElem) -> bool {
        match m {
            ir::SetElem::One(e) => self.expr(e),
            ir::SetElem::Range(a, b) => [a, b].into_iter().flatten().all(|e| self.expr(e)),
        }
    }

    /// A local variable, an element of one or a field of one.
    fn local(&mut self, p: &Place) -> bool {
        match p {
            Place::Local(_) => true,
            Place::Index(base, at) => self.local(base) && at.iter().all(|e| self.expr(e)),
            Place::Field(base, _) => self.local(base),
            Place::Global(_) | Place::BaseGlobal(_) | Place::ExtGlobal(..) | Place::RecGlobal(..) => false,
        }
    }

    fn expr(&mut self, e: &Expr) -> bool {
        match e {
            Expr::Const(_) => true,
            Expr::Load(Place::Field(base, _)) if matches!(**base, Place::Global(g) if g == self.own) => true,
            Expr::Load(p) => self.local(p),
            Expr::Unary(_, a) | Expr::Convert(_, a) => self.expr(a),
            Expr::Binary(_, a, b) => self.expr(a) && self.expr(b),
            Expr::Ternary(a, b, c) => self.expr(a) && self.expr(b) && self.expr(c),
            Expr::In(a, set) => self.expr(a) && set.iter().all(|m| self.set_elem(m)),
            Expr::Builtin {
                id,
                receiver: Some(recv),
                args,
                ..
            } if matches!(**recv, Arg::Value(Expr::ThisInstance)) => {
                matches!(*id, ids::XMLPORT_SKIP_1 | ids::XMLPORT_BREAK_1 | ids::XMLPORT_QUIT_1) && args.is_empty()
            }
            Expr::Builtin { receiver, args, .. } => {
                receiver.as_deref().is_none_or(|a| self.arg(a)) && args.iter().all(|a| self.arg(a))
            }
            // A procedure of a codeunit or record held in a local variable (XpRtCalls.al:496 `Helper.Touch()`, ProcRoot and ProcLine in
            // both encodings); it runs for real in the caller's transaction. A call of the port's own routines is not measured.
            Expr::Call {
                object,
                instance: Some(instance),
                args,
                try_call: false,
                ..
            } => *object != self.schema.object && self.expr(instance) && args.iter().all(|a| self.arg(a)),
            _ => false,
        }
    }

    fn arg(&mut self, a: &Arg) -> bool {
        match a {
            Arg::Value(e) => self.expr(e),
            Arg::Ref(p) => self.local(p),
        }
    }
}

/// Whether global `g` is the variable of a text element directly below table element `node`.
fn has_text_slot(schema: &Schema, node: usize, g: usize) -> bool {
    schema
        .children(node)
        .iter()
        .any(|&k| schema.node(k).kind == ir::XmlNodeKind::Text && schema.node(k).slot == Some(g))
}

/// The value reads a field of the record: every measured assignment does, a constant alone is not measured.
fn reads_field(e: &Expr) -> bool {
    match e {
        Expr::Convert(_, inner) => reads_field(inner),
        Expr::Binary(_, a, b) => reads_field(a) || reads_field(b),
        Expr::Load(Place::Field(..)) => true,
        Expr::Builtin { args, .. } => args.iter().any(|a| matches!(a, Arg::Value(v) if reads_field(v))),
        _ => false,
    }
}

/// `e` without the conversions the lowering wraps around a value.
fn unconverted(e: &Expr) -> &Expr {
    match e {
        Expr::Convert(_, inner) => unconverted(inner),
        _ => e,
    }
}

/// An assigned value: constants and fields of the record in `slot` joined with `+` (the root's, ROZL_*/ROZM_*: `Document."No."`,
/// `'root ' + Document."No."`), or, for the line (`formatted`), `Format` of such a field (`Format(Line."Line No.") + '/' +
/// Format(Line.Qty)`).
fn value(e: &Expr, slot: usize, formatted: bool) -> bool {
    match e {
        Expr::Convert(_, inner) => value(inner, slot, formatted),
        Expr::Binary(BinOp::Add, a, b) => value(a, slot, formatted) && value(b, slot, formatted),
        Expr::Const(ir::Const::Text(_)) => true,
        Expr::Load(Place::Field(base, _)) => !formatted && matches!(**base, Place::Global(g) if g == slot),
        Expr::Builtin {
            id,
            receiver: None,
            args,
            ..
        } if *id == ids::SYSTEM_FORMAT_1 => {
            formatted
                && matches!(
                    args.as_slice(),
                    [Arg::Value(Expr::Load(Place::Field(base, _)))] if matches!(**base, Place::Global(g) if g == slot)
                )
        }
        _ => false,
    }
}

/// The measured request page needs UseRequestPage = false (ROZM_RequestPageDefined); a port with none declares nothing about it.
fn request_page_measured(schema: &Schema) -> bool {
    !schema.xp().request_page
        || schema.engine.program.objects[schema.object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("UseRequestPage") && v.trim().eq_ignore_ascii_case("false"))
}

/// The passed filter set of ROZM_PreFilters*: one filter in filter group 0 or 2 that is one text or code value (SetRange(F, X),
/// SetRecFilter) on a Code or Text field (ROZM_PreFiltersHead: "No." = H1, H2, NONE; ROZM_PreFiltersHead_NameA, _NameB: Name = A, B;
/// ROZM_PreFiltersHead_FilterGroupTwo: "No." = H1 in FilterGroup(2)). Two filters, a filter of another form, group or field type
/// are not measured.
fn pre_filter_measured(passed: &[al_builtins::filter::FieldFilter]) -> bool {
    use al_builtins::filter::FilterExpr;
    let one_value = |v: &Value| matches!(v, Value::Text(_) | Value::Code(_));
    let [f] = passed else {
        return false;
    };
    (f.group == 0 || f.group == 2)
        && match &f.expr {
            FilterExpr::Eq(v) => one_value(v),
            FilterExpr::Range(Some(a), Some(b)) => one_value(a) && a.identical(b),
            _ => false,
        }
}

/// The errors of a measured root-with-lines trigger whose answer is measured, by the builtin call that raised them.
#[derive(Clone, Copy, PartialEq)]
enum TriggerError {
    /// `Error(Text, ..)`: "Could not process node <element>. The following error occurred: <text>" (XpRtCalls.al:240,
    /// corpus PR 2541, XpRtSteps.al `*_Error`).
    Raised,
    /// A failed `Record.Get`: the platform's own text and `DB:RecordNotFound`, neither wrapped (corpus PR 2541, XpRtSteps.al
    /// `*_GetFail`; the code: corpus PR 2564, XpRtEmpty.al `*_Get`).
    NotFound,
    /// `Page.Run` of a page, or `Report.Run` of a report with a request page, that no handler takes: the platform's "Unhandled UI"
    /// text, wrapped as that of `Error` is (corpus PR 2541, XpRtSteps.al `*_PageRun`, `*_ReportRequest`).
    Unhandled,
}

impl TriggerError {
    fn of(e: &al_builtins::native::AlError) -> Option<TriggerError> {
        let call = e.raised_by.call?;
        match e.code.as_str() {
            "Dialog"
                if matches!(
                    call,
                    ids::DIALOG_ERROR_2
                        | ids::DIALOG_ERRORCOMPUTED_1
                        | ids::DIALOG_ERRORCONSTANT_1
                        | ids::DIALOG_ERRORGLOBALTEXT_1
                        | ids::DIALOG_ERRORGLOBALTEXTPINNED_1
                        | ids::DIALOG_ERRORNOTLITERAL_1
                ) =>
            {
                Some(TriggerError::Raised)
            }
            "DB:RecordNotFound" if call == ids::RECORD_GET_1 => Some(TriggerError::NotFound),
            "MissingUIHandler" if matches!(call, ids::PAGE_RUN_4 | ids::REPORT_RUN_3) => Some(TriggerError::Unhandled),
            _ => None,
        }
    }
}

impl Session {
    /// Runs OnAfterGetRecord `run` of table element `node`. In a measured root-with-lines port the trigger runs as AL code in the
    /// caller's transaction (corpus PR 2361, assumption `xmlport-root-once-zero-lines`): a call of a codeunit, a procedure, a
    /// Validate, a NumberSequence and a Commit run for real (XpRtCalls.al:144-:368, XpRtSeq.al:44-:128, XpRtCommit.al:35-:79). An
    /// error that leaves the trigger ends the export; which text it has depends on the statement that raised it
    /// ([`TriggerError`]). The rows written before it stay (corpus PR 2541, XpRtSteps.al `*_InsertError`, `*_CommitError`).
    /// Not measured and refused: an error of another statement, and an element whose XmlName is not its name.
    pub(super) fn xp_run_lines_trigger(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        run: impl FnOnce(&mut Self) -> Result<(), Signal>,
    ) -> Result<(), Signal> {
        let top = schema.node(node).parent.unwrap_or(node);
        let once_zero = |t: usize| schema.node(t).min_zero && schema.node(t).max_unbounded == Some(false);
        if !(once_zero(top) && shape::zero_once_root_with_lines(schema, top)) {
            return run(self);
        }
        match run(self) {
            Err(Signal::Error(mut e)) => {
                let n = schema.node(node);
                let Some(kind) = TriggerError::of(&e).filter(|_| n.name == n.xml_name) else {
                    return unsupported(
                        "XmlPort export of a root with MaxOccurs = Once and a linked line element whose OnAfterGetRecord ends with an error other than of Error(Text), Record.Get, Page.Run or Report.Run, or of an element with an XmlName (not pinned)",
                    );
                };
                if matches!(kind, TriggerError::Raised | TriggerError::Unhandled) {
                    // An empty text (`Error('')`, also from a variable or a format) is named by the platform's exception text
                    // (XpRtEmpty.al), in both triggers, whether the result is used or not.
                    if kind == TriggerError::Raised && e.message.is_empty() {
                        e.message = "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown.".into();
                    }
                    e.message = format!(
                        "Could not process node {}. The following error occurred: {}",
                        n.xml_name, e.message
                    );
                    // GetLastErrorCode names the export as the raiser (corpus XpRtEmpty.al): `XmlPortNodeProcess:Dialog` and
                    // `XmlPortNodeProcess:MissingUIHandler`, the result of the call used or not.
                    e.code = format!("XmlPortNodeProcess:{}", e.code);
                }
                inst.borrow_mut().xp_text.push((XP_NODE_FAILED, String::new()));
                Err(Signal::Error(e))
            }
            other => other,
        }
    }

    /// What the stream holds after a trigger ended the export: the elements written before it, each one complete and closed
    /// (the failing line is left out); the declaration alone, without a line end, when the root's own trigger failed
    /// (corpus XpRtEmpty.al, both encodings).
    pub(super) fn xp_write_partial(blob: &al_builtins::stream::BlobRef, rows: &[Elem], utf8: bool) {
        let encoding = if utf8 { "UTF-8" } else { "UTF-16" };
        let mut text = al_builtins::xmlport::serialize_roots(rows, encoding);
        if rows.is_empty() {
            text.truncate(text.len() - "\r\n".len());
        }
        let bytes = if utf8 {
            text.into_bytes()
        } else {
            al_builtins::xmlport::utf16_bom_bytes(&text)
        };
        write_routed(blob, &bytes, Route::Unmeasured);
    }

    /// Whether a trigger of the export on `inst` ended in an error that `xp_export_node_failed` answers.
    pub(super) fn xp_node_failed(inst: &Inst) -> bool {
        inst.borrow().xp_text.iter().any(|(k, _)| *k == XP_NODE_FAILED)
    }

    /// The end of an export of a measured root-with-lines port that a trigger ended with an error (`xp_run_lines_trigger`): the
    /// result of a used call is false and the error is the last error (XpRtCalls.al:240 _Mode3: `Ok := Xmlport.Export(..)`
    /// false, `GetLastErrorText`). A call whose result is not used raises the trigger's error (corpus PR 2541, XpRtSteps.al
    /// `*_Unused`, the "Unhandled UI" ones too; a failed `Get`: corpus PR 2564, XpRtEmpty.al `*_Get_Unused`).
    pub(super) fn xp_export_node_failed(
        &mut self,
        inst: &Inst,
        guarded: bool,
        result: Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        let failed = Self::xp_node_failed(inst);
        inst.borrow_mut().xp_text.retain(|(k, _)| *k != XP_NODE_FAILED);
        if failed {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportRootOnceZeroLines);
        }
        match result {
            Err(Signal::Error(e)) if failed && guarded => {
                self.hold_error(*e)?;
                Ok(Value::Boolean(false))
            }
            other => other,
        }
    }

    /// Runs OnPreXmlPort `r`. In a measured root-with-lines port the filter of the record the export was given wins over a
    /// `SetRange` the trigger sets on the root record: the passed filter is the view, whatever field it is on and whether the
    /// trigger's `SetRange` is on that field (ROZM_PreFiltersHead: `Document.SetRange("No.", 'H3')` with the head H1 passed exports
    /// H1 and H2 as without it; ROZM_PreFiltersHead_NameA: the passed Name = A (H1 and H3) exports H1, _NameB H2, _FilterGroupTwo
    /// the "No." = H1 of FilterGroup(2) H1, _InstanceView the SetTableView of "No." = H1 H1: corpus PR 2076, assumption
    /// `xmlport-root-once-zero-lines`). With no filter passed, or a passed filter set `pre_filter_measured` does not name, the effect
    /// of that `SetRange` is not measured and refuses.
    pub(super) fn xp_run_pre_trigger(&mut self, inst: &Inst, schema: &Schema, r: usize) -> Result<(), Signal> {
        let top = schema.xp().nodes.iter().position(|n| n.parent.is_none());
        let root = top
            .filter(|&t| shape::zero_once_root_with_lines(schema, t))
            .and_then(|t| schema.node(t).slot);
        let Some(slot) = root else {
            return self.xp_run_object_trigger(inst, r);
        };
        let Value::Record(rec) = inst.borrow().globals[slot].clone() else {
            return self.xp_run_object_trigger(inst, r);
        };
        let passed = rec.borrow().filters.clone();
        self.xp_run_object_trigger(inst, r)?;
        let unchanged = {
            let now = rec.borrow();
            now.filters.len() == passed.len() && now.filters.iter().zip(&passed).all(|(a, b)| a.identical(b))
        };
        if !unchanged {
            if !pre_filter_measured(&passed) {
                return unsupported(
                    "OnPreXmlPort filter on the root of a port with lines, with no filter passed or a passed filter other than one text or code value in filter group 0 or 2 (not pinned)",
                );
            }
            rec.borrow_mut().filters = passed;
        }
        Ok(())
    }
}

/// A linked table element with an explicit MinOccurs = Once and no MaxOccurs (MaxOccurs = Once is Y9_XmlPort_LinkedOnceOnce_*, not this) on an export port that is a temporary table or has a SourceTableView
/// of the shape of ROZM_NmoTempLine, ROZM_NmoViewLine and ROZM_NmoTempLineTextTrigger, ROZM_NmoViewLineTextTrigger (`nmo_line_measured`; the shape of XpNestedMinOnceExport.al
/// NMO_LinkedMin_Export with that line): marks the assumption. A view that is no filter, both a view and UseTemporary, an explicit
/// MaxOccurs = Unbounded (the cells set no MaxOccurs) and any other port shape are not measured and refuse.
pub(super) fn assume_min_once_line_source(schema: &Schema, node: usize) -> Result<(), Signal> {
    let n = schema.node(node);
    let source = n.use_temporary || n.source_view.is_some();
    let linked_min_once = n.kind == ir::XmlNodeKind::Table
        && n.min_once
        && matches!(n.max_unbounded, None | Some(true))
        && n.link_node.is_some()
        && !n.link_fields.is_empty()
        && schema.xp().direction == ir::XmlDirection::Export;
    // The line of a measured once/zero root is gated by `measured` (ROZM_RozTempLine, ROZM_RozViewLine: MaxOccurs = Unbounded).
    let under_measured_root = n.parent.is_some_and(|p| shape::zero_once_root_with_lines(schema, p));
    if !(linked_min_once && source) || under_measured_root {
        return Ok(());
    }
    if moved_line_measured(schema, node) {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GroupOneFilterFormsOtherVariable);
        return Ok(());
    }
    let view = n.source_view.as_deref().map(crate::views::view_clauses);
    if n.max_unbounded == Some(true)
        || (n.use_temporary && view.is_some())
        || view.is_some_and(|c| !c.filters || c.sorting || c.order)
        || !nmo_line_measured(schema, node)
    {
        return unsupported(
            "XmlPort export of a linked MinOccurs = Once element with UseTemporary or a SourceTableView that is not the measured shape (not pinned)",
        );
    }
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportRootOnceZeroLines);
    Ok(())
}

/// The line of the cells corpus-pr2583:"REC FG1 R10 Moved Row Tests" LinkedView_*: MaxOccurs = Unbounded, one clause in its
/// SourceTableView (a filter, a sorting or an order), field elements without triggers, OnAfterGetRecord as its only trigger, below
/// a table element that stands right below the root text element.
fn moved_line_measured(schema: &Schema, line: usize) -> bool {
    use ir::XmlNodeKind::{Field, Table, Text};
    let n = schema.node(line);
    let one_clause = n
        .source_view
        .as_deref()
        .map(crate::views::view_clauses)
        .is_some_and(|c| u8::from(c.filters) + u8::from(c.sorting) + u8::from(c.order) == 1);
    let fields = schema.children(line).iter().all(|&k| {
        let m = schema.node(k);
        m.kind == Field && m.triggers.is_empty() && !m.min_zero && m.max_unbounded.is_none()
    });
    let below_root_table = n.parent.is_some_and(|p| {
        let head = schema.node(p);
        let root = head.parent.map(|r| schema.node(r));
        head.kind == Table && root.is_some_and(|r| r.kind == Text && r.parent.is_none())
    });
    n.max_unbounded == Some(true)
        && !n.use_temporary
        && one_clause
        && fields
        && below_root_table
        && n.link_node == n.parent
        && n.link_fields.len() == 1
        && n.calc_fields.is_empty()
        && matches!(&n.triggers[..], [(name, _)] if name == "onaftergetrecord")
}

/// The port of ROZM_Nmo*: Root (a text element with the one table element Head) > Head (a field attribute and the line) > the line
/// with a field attribute and either a field element and no routine (ROZM_NmoTempLine, ROZM_NmoViewLine), or a text element set by
/// the line's OnAfterGetRecord, the port's only routine, in one assignment of constants and `Format` of a field of the line
/// (ROZM_NmoTempLineTextTrigger: `Reference := 'trig ' + Format(Line."Line No.")`, ROZM_NmoViewLineTextTrigger).
fn nmo_line_measured(schema: &Schema, line: usize) -> bool {
    use ir::XmlNodeKind::{Field, FieldAttr, Table, Text};
    let kinds =
        |n: usize| -> Vec<ir::XmlNodeKind> { schema.children(n).iter().map(|&k| schema.node(k).kind).collect() };
    let plain = |k: usize| {
        let m = schema.node(k);
        m.triggers.is_empty() && !m.min_zero && m.max_unbounded.is_none()
    };
    let Some(head) = schema.node(line).parent else {
        return false;
    };
    let Some(root) = schema.node(head).parent else {
        return false;
    };
    let frame = schema.node(root).kind == Text
        && schema.children(root) == [head]
        && schema.node(head).kind == Table
        && kinds(head) == [FieldAttr, Table]
        && plain(schema.children(head)[0]);
    let routines = &schema.engine.program.objects[schema.object].routines;
    let kids = schema.children(line);
    let line_node = schema.node(line);
    let body = match (
        kinds(line).as_slice(),
        line_node.trigger("onaftergetrecord"),
        line_node.slot,
    ) {
        ([FieldAttr, Field], None, _) => routines.is_empty(),
        ([FieldAttr, Text], Some(r), Some(slot)) => {
            let text = kids[1];
            let assigns_text = matches!(
                Members::stmts(&routines[r])[..],
                [Stmt::Assign(Place::Global(g), e)]
                    if schema.node(text).slot == Some(*g) && value(e, slot, true) && reads_field(e)
            );
            routines.len() == 1 && line_node.triggers.len() == 1 && text_element(schema, text, &[None]) && assigns_text
        }
        _ => false,
    };
    frame && plain(kids[0]) && (kinds(line) != [FieldAttr, Field] || plain(kids[1])) && body
}
