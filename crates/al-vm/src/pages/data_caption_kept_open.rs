//! Two Worksheet opens where BC runs the DataCaptionExpression once at the open, after OnOpenPage and before the Trap's first
//! read or the handler (corpus:"DKO Tests"/N_Logged_Trap_Empty, corpus:"DKO Tests"/N_Logged_Trap_OneRow, corpus:"DKO Tests"/O_Logged_Modal_Empty, corpus:"DKO Tests"/O_Logged_Modal_OneRow), and main keeps its own open,
//! which does not run it. The same file pins that the test's reads after the open equal those of the same page without the
//! expression (corpus:"DKO Tests"/N_Pure_Trap_Empty, corpus:"DKO Tests"/N_Pure_Trap_OneRow, corpus:"DKO Tests"/N_Plain_Trap_Empty, corpus:"DKO Tests"/N_Plain_Trap_OneRow shape N, corpus:"DKO Tests"/O_Pure_Modal_Empty, corpus:"DKO Tests"/O_Pure_Modal_OneRow, corpus:"DKO Tests"/O_Plain_Modal_Empty, corpus:"DKO Tests"/O_Plain_Modal_OneRow shape O), on pages whose only trigger is OnOpenPage (corpus:page:"DKO Nav Pure", corpus:page:"DKO Lines Pure"). Each shape
//! is required here by equality:
//! - `TrappedVariableRun`: a Page variable's procedures, then `Run()`, into a TestPage Trap (corpus:"DKO Tests"/N_Pure_Trap_Empty); its expression is a page procedure that returns StrSubstNo of a label with one `%1` and a
//!   Text field of Rec when that field is not empty, else ''.
//! - `ModalVariableAfterView`: a Page variable's procedure, then `SetTableView` of a fresh temporary record whose only filter is
//!   `SetRange("Entry No.", 1)` on its one-field primary key, and `RunModal()` as a statement, for a ModalPageHandler
//!   (al-language/pages/properties/DataCaptionKeptOpen.al:659-666, `KeptModalCalls`); its expression returns, through a codeunit variable of the page, a Text variable of that
//!   codeunit, which states no property (al-language/pages/properties/DataCaptionKeptOpen.al:73-95).
//!
//! Both pages are temporary Worksheets with InsertAllowed = false (`kept_page` lists every page fact). Neither expression can
//! raise an error or write anything, so skipping its run at the open changes only the caption; a TestPage's Caption() on such
//! a page refuses (`refuse_kept_open_caption`), and CurrPage.Caption keeps main's page caption alone (corpus:"LT P82 CurrPage"/Caption_ReadAndAssign)
//! except on the assumption cells below (`refuse_assumed_open_curr_page_caption`). Every other page keeps the refusal of
//! `data_caption_open_neighbor`.
//!
//! Wider cells run through two assumption entries (`kept_cell`, every fact by equality):
//! - `data-caption-kept-open-triggers` (corpus PR 1471, DataCaptionKeptOpenTriggers.al): the same two runs on pages whose own
//!   triggers are OnInit + OnOpenPage, OnOpenPage + OnClosePage, all three (0 or 1 row at the open) or OnInit + OnClosePage
//!   (no row), with exactly the properties of the pinned pages (`KeptProperties::Base`).
//! - `data-caption-kept-open-wide` (corpus branch al-runtime-rs-staging-caption-kept-wide, DataCaptionKeptOpenWide.al): the
//!   trapped run on a page with OnInit + OnOpenPage, DeleteAllowed and ModifyAllowed = false, SaveValues = true and
//!   AdditionalSearchTerms (`KeptProperties::Search`), 0 to 10 rows; the modal run handed three one-value filters on non-key
//!   fields (`KeptView::ThreeNonKey`) on a page with all three triggers, RefreshOnActivate = true and a SourceTableView that
//!   only sorts by another key (`KeptProperties::Refreshing`), whose codeunit states Permissions only, one row at the open.
//!
//! Entry points: `data_caption_open_kept` (by `data_caption_at_handled_open`, before the neighbor refusal),
//! `refuse_kept_open_caption` (by `test_page_caption`), `refuse_assumed_open_curr_page_caption` (by the CurrPage.Caption read).

use super::page_run_close::PageRunCall;
use super::pinned_shape::PLAIN_PROPERTIES;
use super::*;
use crate::ui::UiKind;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::ids;
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageMethod;
use al_builtins::value::RtType;
use al_ir::{Arg, Const, Expr, Place, Stmt};

/// The run of a pinned test.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum KeptRun {
    /// A Page variable's `Run()` after only calls of the page's own procedures, caught by a TestPage Trap
    /// (corpus:"DKO Tests"/N_Pure_Trap_Empty).
    TrappedVariableRun,
    /// A Page variable's `SetTableView` of the view, then its `RunModal()`, answered by a ModalPageHandler
    /// (corpus:"DKO Tests"/LinesPure).
    ModalVariableAfterView(KeptView),
}

/// The view a modal run hands with `SetTableView`: a temporary record with fresh fields, on its primary key in ascending
/// order, without marks, in filter group 0, with these filters (`kept_view`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum KeptView {
    /// `SetRange("Entry No.", 1)` on the only field of the primary key, alone (corpus:"DKO Tests"/LinesPure, its table corpus:table:"DKO Entry").
    EntryNoOne,
    /// Three one-value `SetRange` filters on distinct fields outside the primary key: an Enum, a Code and an Integer field
    /// (DataCaptionKeptOpenWide.al, Prom_Pure_Modal).
    ThreeNonKey,
}

/// The calls of the pinned modal run (corpus:"DKO Tests"/LinesPure), noted on the page at each call; `kept_run` reads them
/// only when `SetTableView` and `RunModal` were the page variable's only calls, so each was made once.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(crate) struct KeptModalCalls {
    /// The view `SetTableView` handed, when it is one of `KeptView`.
    view: Option<KeptView>,
    /// `RunModal()` ran as a statement, its result not used (corpus:"DKO Tests"/LinesPure).
    statement: bool,
}

/// The cell a kept open was in, noted on the page (`PageState::data_caption_open_kept`) until its next open.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum KeptOpen {
    /// A cell of corpus:"DKO Tests".
    Pinned,
    /// A cell of this assumption entry.
    Assumed(Assumption),
}

/// The expression of a pinned page (corpus:page:"DKO Nav Pure"/GetCaptionText, corpus:page:"DKO Lines Pure" with corpus:"DKO Mgt"/GetCaption).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum KeptExpression {
    /// `Proc()`, a procedure of the page whose body is `if Rec.F <> '' then exit(StrSubstNo(Lbl, Rec.F)); exit('');`.
    PageProcedureLabel,
    /// `Cu.Proc()`, a codeunit variable of the page, whose procedure's body is `exit(V);` with V a Text variable of the codeunit.
    CodeunitTextVariable(KeptCodeunit),
}

/// The properties of the expression's codeunit.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum KeptCodeunit {
    /// None (corpus:"DKO Mgt", DataCaptionKeptOpenTriggers.al:83-105): no SingleInstance.
    Plain,
    /// `Permissions` alone (DataCaptionKeptOpenWide.al, codeunit DKW Mgt).
    Permissions,
}

/// The page's own triggers, as a set (DataCaptionKeptOpenTriggers.al:10-12).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum KeptTriggers {
    Open,
    InitOpen,
    OpenClose,
    InitOpenClose,
    InitClose,
}

impl KeptTriggers {
    /// The set of `triggers` (lower-case names), when it is one of the measured sets.
    fn of(triggers: &[(String, usize)]) -> Option<Self> {
        let mut names: Vec<&str> = triggers.iter().map(|(n, _)| n.as_str()).collect();
        names.sort_unstable();
        match names.as_slice() {
            ["onopenpage"] => Some(Self::Open),
            ["oninit", "onopenpage"] => Some(Self::InitOpen),
            ["onclosepage", "onopenpage"] => Some(Self::OpenClose),
            ["onclosepage", "oninit", "onopenpage"] => Some(Self::InitOpenClose),
            ["onclosepage", "oninit"] => Some(Self::InitClose),
            _ => None,
        }
    }
}

/// The page's properties next to `PLAIN_PROPERTIES`, each value compared (`kept_properties`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum KeptProperties {
    /// DataCaptionExpression, SourceTableTemporary = true and InsertAllowed = false (DataCaptionKeptOpenTriggers.al:135-141).
    Base,
    /// Base, DeleteAllowed = false, ModifyAllowed = false, SaveValues = true and AdditionalSearchTerms
    /// (DataCaptionKeptOpenWide.al, page DKW Nav Pure).
    Search,
    /// Base, RefreshOnActivate = true and a SourceTableView that is one SORTING by a key other than the primary key
    /// (DataCaptionKeptOpenWide.al, page DKW Prom Pure).
    Refreshing,
}

impl Session {
    /// Whether page `st`, opened by AL code with `bind`'s handler bound (or caught by a Trap, `bind` empty), is in one of the
    /// cells of the module doc: then main's open stands and a caption read will refuse.
    pub(super) fn data_caption_open_kept(&mut self, st: &St, bind: Option<UiKind>) -> Result<bool, Signal> {
        let Some(run) = Self::kept_run(st, bind) else {
            return Ok(false);
        };
        let Some(expression) = self.kept_expression(st) else {
            return Ok(false);
        };
        let Some(cell) = self.kept_cell(st, run, expression)? else {
            return Ok(false);
        };
        if let KeptOpen::Assumed(a) = cell {
            assume(a);
        }
        st.borrow_mut().data_caption_open_kept = Some(cell);
        Ok(true)
    }

    /// The cell of the open, `None` for every other open.
    fn kept_cell(&mut self, st: &St, run: KeptRun, expression: KeptExpression) -> Result<Option<KeptOpen>, Signal> {
        use KeptCodeunit::{Permissions, Plain};
        use KeptProperties::{Base, Refreshing, Search};
        use KeptRun::{ModalVariableAfterView as Modal, TrappedVariableRun as Trapped};
        use KeptTriggers::{InitClose, InitOpen, InitOpenClose, OpenClose};
        let pinned = matches!(
            (run, expression),
            (Trapped, KeptExpression::PageProcedureLabel)
                | (Modal(KeptView::EntryNoOne), KeptExpression::CodeunitTextVariable(Plain))
        );
        if pinned && self.kept_page(st) {
            return Ok(Some(KeptOpen::Pinned));
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let Some(page) = engine.program.objects[object].page.as_ref() else {
            return Ok(None);
        };
        let Some(triggers) = KeptTriggers::of(&page.triggers) else {
            return Ok(None);
        };
        let Some(properties) = self.kept_properties(st) else {
            return Ok(None);
        };
        if !self.kept_page_shared(st, |k| !PLAIN_PROPERTIES.contains(&k)) {
            return Ok(None);
        }
        let rows = self.view_row_count(st)?;
        // DataCaptionKeptOpenTriggers.al: the sets with OnOpenPage with an empty view and one row, OnInit + OnClosePage empty.
        let triggers_measured = match triggers {
            InitOpen | OpenClose | InitOpenClose => matches!(rows, 0 | 1),
            InitClose => rows == 0,
            KeptTriggers::Open => false,
        };
        let cell = match (run, expression, properties) {
            (Trapped, KeptExpression::PageProcedureLabel, Base)
            | (Modal(KeptView::EntryNoOne), KeptExpression::CodeunitTextVariable(Plain), Base)
                if triggers_measured =>
            {
                Assumption::DataCaptionKeptOpenTriggers
            }
            // DataCaptionKeptOpenWide.al Nav_Pure_Rows0 to Nav_Pure_Rows10.
            (Trapped, KeptExpression::PageProcedureLabel, Search)
                if triggers == InitOpen && (0..=10).contains(&rows) =>
            {
                Assumption::DataCaptionKeptOpenWide
            }
            // DataCaptionKeptOpenWide.al Prom_Pure_Modal: the subscriber inserts one row.
            (Modal(KeptView::ThreeNonKey), KeptExpression::CodeunitTextVariable(Permissions), Refreshing)
                if triggers == InitOpenClose && rows == 1 =>
            {
                Assumption::DataCaptionKeptOpenWide
            }
            _ => return Ok(None),
        };
        Ok(Some(KeptOpen::Assumed(cell)))
    }

    /// The page's properties next to `PLAIN_PROPERTIES`, when they are one of `KeptProperties`, every value compared.
    fn kept_properties(&self, st: &St) -> Option<KeptProperties> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let mut rest: std::collections::BTreeMap<String, String> = engine.program.objects[object]
            .properties
            .iter()
            .map(|(k, v)| (k.to_ascii_lowercase(), v.trim().to_ascii_lowercase()))
            .filter(|(k, _)| !PLAIN_PROPERTIES.contains(&k.as_str()))
            .collect();
        let mut take = |k: &str| rest.remove(k);
        let base = take("datacaptionexpression").is_some()
            && take("sourcetabletemporary").as_deref() == Some("true")
            && take("insertallowed").as_deref() == Some("false");
        if !base {
            return None;
        }
        let keys: Vec<&str> = rest.keys().map(String::as_str).collect();
        let value = |k: &str| rest.get(k).map(String::as_str);
        match keys.as_slice() {
            [] => Some(KeptProperties::Base),
            ["additionalsearchterms", "deleteallowed", "modifyallowed", "savevalues"]
                if value("deleteallowed") == Some("false")
                    && value("modifyallowed") == Some("false")
                    && value("savevalues") == Some("true") =>
            {
                Some(KeptProperties::Search)
            }
            ["refreshonactivate", "sourcetableview"] if value("refreshonactivate") == Some("true") => {
                let view = crate::views::property_view(rest.get("sourcetableview")?);
                let t = self.table(&self.page_rec(st)).ok()?;
                let key = crate::views::sorting_only_key(&t, &view)?;
                (key >= 1).then_some(KeptProperties::Refreshing)
            }
            _ => None,
        }
    }

    /// AL code calls `SetTableView(r)` on page variable `st`: which of `KeptView` `r` is, if any, is noted.
    pub(super) fn note_kept_view(&mut self, st: &St, r: &Rec) {
        let view = self.kept_view(r);
        st.borrow_mut().data_caption_kept_modal.view = view;
    }

    /// AL code calls `RunModal()` on page variable `st`: whether its result is used is noted.
    pub(super) fn note_kept_run_modal(&self, st: &St) {
        st.borrow_mut().data_caption_kept_modal.statement = !self.ret_used;
    }

    /// The `KeptView` `r` is, if any: a temporary record with fresh fields, on its primary key in ascending order, without
    /// marks, in filter group 0, with the filters of one of `KeptView` (corpus:"DKO Tests"/LinesPure, its table corpus:table:"DKO Entry";
    /// DataCaptionKeptOpenWide.al Prom_Pure_Modal).
    fn kept_view(&mut self, r: &Rec) -> Option<KeptView> {
        let t = self.table(r).ok()?;
        let table = r.borrow().table as usize;
        let fresh = self.initial_fields(table);
        let r = r.borrow();
        let plain = r.temporary
            && r.marks.is_empty()
            && !r.marked_only
            && r.key == 0
            && r.adhoc.is_none()
            && r.ascending
            && r.field_descending == 0
            && r.filter_group == 0
            && Self::same_values(&r.fields, &fresh);
        if !plain {
            return None;
        }
        let one_value =
            |f: &FieldFilter| f.group == 0 && matches!(&f.expr, FilterExpr::Range(Some(a), Some(b)) if a.identical(b));
        let key_is_one = |f: &FieldFilter| {
            f.group == 0
                && t.keys[0].as_slice() == [f.field]
                && matches!(
                    &f.expr,
                    FilterExpr::Range(Some(Value::Integer(1)), Some(Value::Integer(1)))
                )
        };
        match r.filters.as_slice() {
            [f] if key_is_one(f) => Some(KeptView::EntryNoOne),
            [a, b, c] => {
                let fields = [a.field, b.field, c.field];
                let mut kinds: Vec<&str> = Vec::new();
                for f in [a, b, c] {
                    kinds.push(match t.fields.get(f.field)?.ty {
                        RtType::Code(_) => "code",
                        RtType::Enum(_) => "enum",
                        RtType::Integer => "integer",
                        _ => return None,
                    });
                }
                kinds.sort_unstable();
                let measured = [a, b, c]
                    .into_iter()
                    .all(|f| one_value(f) && !t.keys[0].contains(&f.field))
                    && fields[0] != fields[1]
                    && fields[0] != fields[2]
                    && fields[1] != fields[2]
                    && kinds == ["code", "enum", "integer"];
                measured.then_some(KeptView::ThreeNonKey)
            }
            _ => None,
        }
    }

    /// A TestPage's Caption() of open page `st`: refused where its expression's run at the open was skipped
    /// (`data_caption_open_kept`), as that caption shows what the run returns (corpus:"DKO Tests"/N_Pure_Trap_Empty, corpus:"DKO Tests"/N_Pure_Trap_OneRow).
    pub(super) fn refuse_kept_open_caption(&self, st: &St) -> Result<(), Signal> {
        if st.borrow().data_caption_open_kept.is_some() {
            return unsupported(
                "the caption of a Worksheet whose DataCaptionExpression did not run at the open, where BC runs it \
                 (DataCaptionKeptOpen.al:451, :477)",
            );
        }
        Ok(())
    }

    /// A CurrPage.Caption read of open page `st`: the page caption alone on a pinned cell, as on every page with a
    /// DataCaptionExpression (corpus:"LT P82 CurrPage"/Caption_ReadAndAssign, main's answer); refused on a cell of an assumption
    /// entry, where no probe read it after the open.
    pub(super) fn refuse_assumed_open_curr_page_caption(&self, st: &St) -> Result<(), Signal> {
        if let Some(KeptOpen::Assumed(a)) = st.borrow().data_caption_open_kept {
            return unsupported(format!(
                "CurrPage.Caption of a Worksheet whose DataCaptionExpression did not run at the open, where BC runs it, \
                 in a cell of assumption {} no probe read it in",
                a.info().id
            ));
        }
        Ok(())
    }

    /// The run of `st`, when it is one of `KeptRun`, every fact required: open at the top level, not opened by the test.
    fn kept_run(st: &St, bind: Option<UiKind>) -> Option<KeptRun> {
        let s = st.borrow();
        if !s.open || s.host.is_some() || s.opened_by_test || s.lookup {
            return None;
        }
        match bind {
            None if s.caught_by_trap && !s.modal && s.trapped_run == Some(PageRunCall::VariableRunOnly) => {
                Some(KeptRun::TrappedVariableRun)
            }
            Some(UiKind::ModalPage)
                if s.modal
                    && s.modal_run == ModalRun::Variable
                    && s.code_calls.as_slice() == [PageMethod::SetTableView, PageMethod::RunModal]
                    && s.data_caption_kept_modal.statement =>
            {
                s.data_caption_kept_modal.view.map(KeptRun::ModalVariableAfterView)
            }
            _ => None,
        }
    }

    /// The page facts both pinned pages share (corpus:page:"DKO Nav Pure", corpus:page:"DKO Lines Pure"): a Worksheet with a source
    /// table and a DataCaptionExpression of its own, SourceTableTemporary = true, InsertAllowed = false, no Editable and no
    /// DelayedInsert, OnOpenPage its only page trigger (corpus:page:"DKO Nav Pure", corpus:page:"DKO Lines Pure"), and `kept_page_shared` for
    /// these properties.
    fn kept_page(&self, st: &St) -> bool {
        const GATED: [&str; 5] = [
            "datacaptionexpression",
            "insertallowed",
            "sourcetabletemporary",
            "editable",
            "delayedinsert",
        ];
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let props = &engine.program.objects[object].properties;
        let prop = |name: &str| {
            props
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case(name))
                .map(|(_, v)| v.trim().to_ascii_lowercase())
        };
        let Some(page) = engine.program.objects[object].page.as_ref() else {
            return false;
        };
        prop("sourcetabletemporary").as_deref() == Some("true")
            && prop("insertallowed").as_deref() == Some("false")
            && prop("editable").is_none()
            && prop("delayedinsert").is_none()
            && matches!(page.triggers.as_slice(), [(n, _)] if n == "onopenpage")
            && self.kept_page_shared(st, |k| GATED.contains(&k))
    }

    /// The page facts every cell requires: a Worksheet with a source table and a DataCaptionExpression of its own; no page
    /// extension sets a property `gated` takes (lower case; an extension's value is the one BC applies,
    /// corpus:"LT U Page Props Tests"/PageExt_PageLevel_Editable_And_DataCaptionExpression) or adds a page trigger, and no subscriber listens to the page's OnOpenPageEvent
    /// (none of the measured pages has either).
    fn kept_page_shared(&self, st: &St, gated: impl Fn(&str) -> bool) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let Some(page) = engine.program.objects[object].page.as_ref() else {
            return false;
        };
        let extensions_keep_page = page.extensions.iter().all(|&e| {
            engine.program.objects[e]
                .properties
                .iter()
                .all(|(k, _)| !gated(&k.to_ascii_lowercase()))
        }) && page.ext_triggers.is_empty();
        engine.object_facts[object].page_type == Some(al_ir::PageType::Worksheet)
            && extensions_keep_page
            && !engine.events.is_subscribed(object, "onopenpageevent")
            && self.has_source(st)
            && self.has_own_data_caption_expression(st)
    }

    /// The form of the page's compiled DataCaptionExpression, when it is one of `KeptExpression`.
    fn kept_expression(&self, st: &St) -> Option<KeptExpression> {
        let engine = self.engine();
        let page = st.borrow().object as usize;
        let object = &engine.program.objects[page];
        let routine = self.data_caption_routine(st)?;
        let expression = plain(object.routines[routine].body.stmts());
        let [
            Stmt::Exit(Some(Expr::Call {
                object: callee,
                routine: r,
                instance,
                args,
                try_call: false,
            })),
        ] = expression.as_slice()
        else {
            return None;
        };
        if !args.is_empty() || !self.kept_callee(*callee, *r) {
            return None;
        }
        let body = plain(engine.program.objects[*callee].routines[*r].body.stmts());
        match instance.as_deref() {
            None if *callee == page => {
                let rec = object.rec_slot?;
                let table = match object.globals.get(rec)?.ty {
                    RtType::Record(t, _) => t as usize,
                    _ => return None,
                };
                label_body(&body, rec, &engine.program.objects.get(table)?.table.as_ref()?.fields)
                    .then_some(KeptExpression::PageProcedureLabel)
            }
            Some(Expr::Load(Place::Global(g))) => {
                if !matches!(object.globals.get(*g)?.ty, RtType::Codeunit(c) if c as usize == *callee) {
                    return None;
                }
                let codeunit = match engine.program.objects[*callee].properties.as_slice() {
                    [] => KeptCodeunit::Plain,
                    [(k, _)] if k.eq_ignore_ascii_case("permissions") => KeptCodeunit::Permissions,
                    _ => return None,
                };
                let [Stmt::Exit(Some(Expr::Load(Place::Global(v))))] = body.as_slice() else {
                    return None;
                };
                matches!(engine.program.objects[*callee].globals.get(*v)?.ty, RtType::Text(None))
                    .then_some(KeptExpression::CodeunitTextVariable(codeunit))
            }
            _ => None,
        }
    }

    /// Routine `r` of object `o` is a procedure without parameters that returns an unbounded Text, that lowering did not block
    /// and that is no event publisher.
    fn kept_callee(&self, o: usize, r: usize) -> bool {
        let engine = self.engine();
        let Some(routine) = engine.program.objects.get(o).and_then(|x| x.routines.get(r)) else {
            return false;
        };
        routine.params == 0
            && !routine.is_trigger
            && routine.ret == Some(RtType::Text(None))
            && engine
                .blocked
                .get(o)
                .and_then(|x| x.get(r))
                .is_some_and(Option::is_none)
            && !engine.events.publishers.contains_key(&(o, r))
    }
}

/// `body` without its position markers.
fn plain(body: &[Stmt]) -> Vec<&Stmt> {
    body.iter().filter(|s| !matches!(s, Stmt::Pos(_))).collect()
}

/// `body` is `if Rec.F <> '' then exit(StrSubstNo(Lbl, Rec.F)); exit('');`: F one stored Text field of the page's Rec (global
/// `rec`, its table's `fields`), Lbl a label whose text passes `one_placeholder`.
fn label_body(body: &[&Stmt], rec: usize, fields: &[al_ir::Field]) -> bool {
    let [
        Stmt::If(cond, then, otherwise),
        Stmt::Exit(Some(Expr::Const(Const::Text(empty)))),
    ] = body
    else {
        return false;
    };
    let Expr::Binary(al_ir::BinOp::Ne, field, blank) = cond else {
        return false;
    };
    let rec_field = |e: &Expr| match e {
        Expr::Load(Place::Field(inner, f)) if matches!(**inner, Place::Global(g) if g == rec) => Some(*f),
        _ => None,
    };
    let Some(f) = rec_field(field) else {
        return false;
    };
    let text_field = fields
        .get(f)
        .is_some_and(|x| x.stored && matches!(x.ty, RtType::Text(_)));
    let then = plain(then);
    let [
        Stmt::Exit(Some(Expr::Builtin {
            id,
            receiver: None,
            args,
            ..
        })),
    ] = then.as_slice()
    else {
        return false;
    };
    let [Arg::Value(label), Arg::Value(value)] = args.as_slice() else {
        return false;
    };
    empty.is_empty()
        && matches!(&**blank, Expr::Const(Const::Text(t)) if t.is_empty())
        && otherwise.is_empty()
        && text_field
        && *id == ids::TEXT_STRSUBSTNO_1
        && rec_field(value) == Some(f)
        && label_text(label).is_some_and(one_placeholder)
}

/// `text` has one `%1`, not followed by a digit (`%10` is placeholder ten), and no other `%` or `#`.
fn one_placeholder(text: &str) -> bool {
    text.matches('%').count() == 1
        && !text.contains('#')
        && text
            .split_once("%1")
            .is_some_and(|(_, after)| after.chars().next().is_none_or(|c| !c.is_ascii_digit()))
}

/// The text of a label loaded as an expression: the translated-text builtin over constants, the first one the text.
fn label_text(e: &Expr) -> Option<&str> {
    let Expr::Builtin {
        id,
        receiver: None,
        args,
        ..
    } = e
    else {
        return None;
    };
    if *id != ids::SYSTEM_TRANSLATEDTEXT_1
        || !args
            .iter()
            .all(|a| matches!(a, Arg::Value(Expr::Const(Const::Text(_)))))
    {
        return None;
    }
    match args.first() {
        Some(Arg::Value(Expr::Const(Const::Text(t)))) => Some(t),
        _ => None,
    }
}
