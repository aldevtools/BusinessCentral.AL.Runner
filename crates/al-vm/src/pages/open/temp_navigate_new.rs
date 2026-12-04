//! TestPage.OpenNew() of a NavigatePage whose OnOpenPage inserted rows into Rec (al-runner issue 7811): the page shows the
//! row Rec stands on as OpenEdit would, and a SetValue edits it instead of inserting a new one. And the Close error of a
//! Card opened so, whose insert hits the row OnOpenPage inserted (code TestWrapped). Two shapes run it: Microsoft's SMTP
//! Account Wizard (`open_new_wizard_shape`) and a page of the kind the probe measured (`open_new_measured_page`: the page
//! type, which page and table triggers exist and what each does to Rec, the source table). Runs
//! under assumption `open-new-temp-navigate-page-edits-inserted-row` until the corpus bump pins
//! OpenNewTempOnOpenPageRow.al (corpus 4623dffc). Entry points: `open_new_on_onopenpage_row` (by `load_first_row`),
//! `open_new_card_close_code` (by the TestPage Close).

use super::*;
use al_builtins::builtin_id::ids;
use al_ir as ir;

impl Session {
    /// Whether OpenNew of this page opens on the row OnOpenPage inserted, and with which `with_record` (`load_first_row`);
    /// `None`: the OpenNew it had (a new row, OnNewRecord). How it opened: the test's own OpenNew of a top-level page, not
    /// modal, not in lookup mode, no record handed. Then one of two shapes:
    /// - a NavigatePage of the measured kind (`open_new_measured_page`) with Rec on the last row OnOpenPage inserted
    ///   (`rec_on_last_inserted_row`): it opens on that row;
    /// - else `open_new_wizard_shape`: it opens as before.
    pub(super) fn open_new_on_onopenpage_row(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        let opened = {
            let s = st.borrow();
            s.test_opened_new && s.host.is_none() && !s.modal && !s.lookup && s.set_record.is_none()
        };
        if !opened {
            return Ok(None);
        }
        if self.open_new_measured_page(st, al_ir::PageType::NavigatePage)? && self.rec_on_last_inserted_row(st)? {
            return Ok(Some(true));
        }
        Ok(self.open_new_wizard_shape(st)?.then_some(false))
    }

    /// Rec, without filter or marks, stands as stored on the last row of a view of one row (OpenNewTempOnOpenPageRow.al:306,
    /// :363, :485 over a database table) or two rows (:525 NavTempTwo_OpenNew_SetValue_Close shows the second).
    fn rec_on_last_inserted_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        if !rec.borrow().filters.is_empty() || rec.borrow().marked_only {
            return Ok(false);
        }
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        let rows = self.view_rows(&rec, 3)?;
        Ok(Self::same_values(&stored, &rec.borrow().fields)
            && matches!(rows.len(), 1 | 2)
            && rows.last().is_some_and(|last| Self::same_values(last, &stored)))
    }

    /// Whether page `st`, of `page_type`, and its source table are of the kind the probe measured
    /// (`measured_page_code`, `measured_table`); nothing subscribes to the page or the table.
    fn open_new_measured_page(&mut self, st: &St, page_type: al_ir::PageType) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        if engine.object_facts[object].page_type.as_ref() != Some(&page_type) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object as usize;
        Ok(!engine.events.any_subscriber_of(object)
            && !engine.events.any_subscriber_of(table)
            && measured_page_code(&engine.program, object)
            && measured_table(&engine.program, table))
    }

    /// Microsoft's wizard shape (the rule as it was before the probe): every fact is what both shapes that need it have, and all are required.
    /// - the reporter's repro (al-runner issue 7811, page "Probe Setup Guide") and Microsoft's Email - SMTP Connector,
    ///   page "SMTP Account Wizard" (`SMTP Account Auth Tests`, TestAccountNameValidation, TestOAuth2FlowWithoutCustomOAuth
    ///   and the other wizard tests, which pass on BC): PageType NavigatePage, `SourceTableTemporary = true`, no property
    ///   outside the ones both pages declare (Caption, Permissions, `Extensible = false`, `Editable = true`, ApplicationArea,
    ///   UsageCategory), no part, the page's only own trigger OnOpenPage (`Rec.Init(); Rec.Insert();`), no page extension,
    ///   no subscriber of the page;
    /// - the source table: no TableType, no OnInsert, OnModify or OnRename trigger, no table extension, no subscriber. Field
    ///   triggers and OnDelete stay allowed on purpose: Microsoft's table SMTP Account has OnValidate triggers on four fields
    ///   and an OnDelete trigger, and the wizard tests above type into those fields (al-runner PR 7816 review, round 3);
    /// - after OnOpenPage: Rec has no filter and stands, as stored, on the one row of the temporary table, and that row holds
    ///   the values of `Init()` (a blank key and every field's InitValue).
    fn open_new_wizard_shape(&mut self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let page_ok = engine.object_facts[object].page_type == Some(al_ir::PageType::NavigatePage)
            && page.triggers.len() == 1
            && page.triggers[0].0.eq_ignore_ascii_case("onopenpage")
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && !page.controls.iter().any(|c| c.kind == al_ir::ControlKind::Part)
            && engine.program.objects[object].properties.iter().all(|(k, v)| {
                let v = v.trim();
                match k.to_ascii_lowercase().as_str() {
                    "pagetype" | "sourcetable" | "caption" | "permissions" | "applicationarea" | "usagecategory" => {
                        true
                    }
                    "sourcetabletemporary" | "editable" => v.eq_ignore_ascii_case("true"),
                    "extensible" => v.eq_ignore_ascii_case("false"),
                    _ => false,
                }
            })
            && engine.program.objects[object]
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case("SourceTableTemporary"));
        if !page_ok {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if !rec.borrow().temporary || !rec.borrow().filters.is_empty() || rec.borrow().marked_only {
            return Ok(false);
        }
        let t = self.table(&rec)?;
        let table_ok = ["OnInsert", "OnModify", "OnRename"]
            .iter()
            .all(|n| self.table_trigger(&t, n).is_none())
            && engine.program.objects[t.object as usize]
                .table
                .as_ref()
                .is_some_and(|x| x.extensions.is_empty())
            && !engine.events.any_subscriber_of(t.object as usize)
            && !engine.program.objects[t.object as usize]
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case("TableType"));
        if !table_ok {
            return Ok(false);
        }
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        // The system fields (SystemId and the audit fields, ids from 2000000000) are set by the insert.
        let init = self.initial_fields(t.object as usize);
        let user = |v: &[Value]| -> Vec<Value> {
            v.iter()
                .zip(t.fields.iter())
                .filter(|(_, f)| f.id < 2_000_000_000)
                .map(|(v, _)| v.clone())
                .collect()
        };
        Ok(Self::same_values(&stored, &rec.borrow().fields)
            && Self::same_values(&user(&stored), &user(&init))
            && self.view_row_count(st)? == 1)
    }
}

impl Session {
    /// The Close's result of a Card the test opened with OpenNew whose OnOpenPage inserted a row: when the insert of the new row
    /// fails because that row holds the same key, the error keeps its text and gets the code TestWrapped
    /// (OpenNewTempOnOpenPageRow.al:407 CardTemp_OpenNew_SetValue_Close, :446 CardTempLogged_OpenNew_SetValue_Close at corpus
    /// 4623dffc). Only a Card of the measured kind (`open_new_measured_page`) over a temporary source (both Cards of the probe), a
    /// top-level page that is not modal, not in
    /// lookup mode and not run by a handler; every other result stays.
    pub(super) fn open_new_card_close_code(&mut self, st: &St, r: Result<Value, Signal>) -> Result<Value, Signal> {
        let Err(Signal::Error(mut e)) = r else { return r };
        let saved = self
            .pages
            .close_save_error
            .as_ref()
            .is_some_and(|s| s.code == e.code && s.message == e.message);
        let opened = {
            let s = st.borrow();
            s.opened_by_test
                && s.mode == crate::pages::PageMode::New
                && s.host.is_none()
                && s.parts.is_empty()
                && !s.modal
                && !s.lookup
                && s.set_record.is_none()
        };
        if saved
            && opened
            && e.code == "DB:RecordExists"
            && self.ui_state.page_handler_depth == 0
            && self.page_rec(st).borrow().temporary
            && self.open_new_measured_page(st, al_ir::PageType::Card)?
        {
            al_builtins::assumptions::assume(
                al_builtins::assumptions::Assumption::OpenNewTempNavigatePageEditsInsertedRow,
            );
            e.code = "TestWrapped".into();
        }
        Err(Signal::Error(e))
    }
}

/// The page code the probe measured (OpenNewTempOnOpenPageRow.al at corpus 4623dffc, pages 64863 :68, 64864 :89, 64865
/// :140, 64866 :161, 64867 :181, 64868 :217), each fact by equality:
/// - properties PageType, SourceTable and `SourceTableTemporary = true` (64866 has none), no page extension;
/// - every control a field bound to a field of Rec, with `ApplicationArea` its only property and no trigger;
/// - OnOpenPage present, writing only Rec: `Rec.Init()`, a constant into a field of Rec and `Rec.Insert()`, at least one
///   insert (`inserts_rows`);
/// - any of OnNewRecord, OnAfterGetCurrRecord and OnClosePage that only call procedures which change their own variables,
///   with arguments that read (`only_calls`); OnInsertRecord and OnModifyRecord the same, then `exit(true)`;
/// - no other trigger.
fn measured_page_code(program: &ir::Program, object: usize) -> bool {
    let o = &program.objects[object];
    let (Some(page), Some(rec)) = (o.page.as_ref(), o.rec_slot) else {
        return false;
    };
    let properties = o.properties.iter().all(|(k, v)| match k.to_ascii_lowercase().as_str() {
        "pagetype" | "sourcetable" => true,
        "sourcetabletemporary" => v.trim().eq_ignore_ascii_case("true"),
        _ => false,
    });
    let controls = page.controls.iter().all(|c| {
        c.kind == ir::ControlKind::Field
            && matches!(c.binding, ir::Binding::Field(_))
            && c.triggers.is_empty()
            && c.ext_triggers.is_empty()
            && c.props.iter().all(|(k, _)| k.eq_ignore_ascii_case("ApplicationArea"))
    });
    let body = |r: usize| -> Vec<&ir::Stmt> { code(o.routines[r].body.stmts()) };
    let triggers = page.triggers.iter().all(|(name, r)| {
        let b = body(*r);
        match name.to_ascii_lowercase().as_str() {
            "onopenpage" => inserts_rows(&b, rec),
            "onnewrecord" | "onaftergetcurrrecord" | "onclosepage" => only_calls(program, &b),
            "oninsertrecord" | "onmodifyrecord" => match b.split_last() {
                Some((ir::Stmt::Exit(Some(ir::Expr::Const(ir::Const::Boolean(true)))), calls)) => {
                    only_calls(program, calls)
                }
                _ => false,
            },
            _ => false,
        }
    });
    page.extensions.is_empty()
        && page.ext_triggers.is_empty()
        && page.unsupported.is_empty()
        && page.action_areas.is_empty()
        && properties
        && controls
        && triggers
        && page.triggers.iter().any(|(n, _)| n.eq_ignore_ascii_case("OnOpenPage"))
}

/// The probe's tables 64860 "PGON Setting" (:23) and 64861 "PGON Numbered" (:36): `DataClassification` the only property
/// of the table and of each field, no trigger on the table or its fields, no table extension.
fn measured_table(program: &ir::Program, object: usize) -> bool {
    let o = &program.objects[object];
    let Some(table) = o.table.as_ref() else {
        return false;
    };
    let classification =
        |props: &[(String, String)]| props.iter().all(|(k, _)| k.eq_ignore_ascii_case("DataClassification"));
    table.extensions.is_empty()
        && table.unsupported.is_empty()
        && classification(&o.properties)
        && table
            .fields
            .iter()
            .all(|f| f.id >= 2_000_000_000 || classification(&f.properties))
        && !o.routines.iter().any(|r| r.is_trigger)
}

/// The statements of a body without the position marks.
fn code(stmts: &[ir::Stmt]) -> Vec<&ir::Stmt> {
    stmts
        .iter()
        .filter(|s| !matches!(s, ir::Stmt::Pos(_) | ir::Stmt::Assume(_) | ir::Stmt::TddMark(_)))
        .collect()
}

/// Whether `arg` is Rec (global slot `rec`).
fn is_rec(arg: &ir::Arg, rec: usize) -> bool {
    match arg {
        ir::Arg::Ref(ir::Place::Global(g)) | ir::Arg::Value(ir::Expr::Load(ir::Place::Global(g))) => *g == rec,
        _ => false,
    }
}

/// OnOpenPage of pages 64863-64868: only `Rec.Init()`, `Rec.<field> := <constant>` and `Rec.Insert()`, at least one insert.
fn inserts_rows(stmts: &[&ir::Stmt], rec: usize) -> bool {
    let on_rec = |s: &ir::Stmt, id| {
        matches!(s, ir::Stmt::Expr(ir::Expr::Builtin { id: i, receiver: Some(r), args, .. })
            if *i == id && args.is_empty() && is_rec(r, rec))
    };
    let constant = |e: &ir::Expr| match e {
        ir::Expr::Convert(_, inner) => matches!(**inner, ir::Expr::Const(_)),
        e => matches!(e, ir::Expr::Const(_)),
    };
    stmts.iter().any(|s| on_rec(s, ids::RECORD_INSERT_1))
        && stmts.iter().all(|s| {
            on_rec(s, ids::RECORD_INIT_1)
                || on_rec(s, ids::RECORD_INSERT_1)
                || matches!(s, ir::Stmt::Assign(ir::Place::Field(base, _), e)
                    if matches!(**base, ir::Place::Global(g) if g == rec) && constant(e))
        })
}

/// The logging triggers of pages 64864, 64867 and 64868 (`Log.Add('C:' + Rec.Label)`): each statement a call of a procedure
/// whose statements only assign to its own variables (the log's Add, :56), every argument and the instance read only.
fn only_calls(program: &ir::Program, stmts: &[&ir::Stmt]) -> bool {
    stmts.iter().all(|s| match s {
        ir::Stmt::Expr(ir::Expr::Call {
            object,
            routine,
            instance,
            args,
            try_call: false,
        }) => {
            instance.as_deref().is_none_or(reads)
                && args.iter().all(|a| matches!(a, ir::Arg::Value(e) if reads(e)))
                && program
                    .objects
                    .get(*object)
                    .and_then(|o| o.routines.get(*routine))
                    .is_some_and(|r| {
                        code(r.body.stmts()).iter().all(|s| {
                        matches!(s, ir::Stmt::Assign(ir::Place::Local(_) | ir::Place::Global(_), e) if reads(e))
                    })
                    })
        }
        _ => false,
    })
}

/// An expression that only reads: constants, variables and fields, operators, `Format(x)` and `Rec.Count()` (the
/// probe's log arguments, :133 and :210).
fn reads(e: &ir::Expr) -> bool {
    match e {
        ir::Expr::Const(_) | ir::Expr::Load(_) => true,
        ir::Expr::Convert(_, x) | ir::Expr::Unary(_, x) => reads(x),
        ir::Expr::Binary(_, a, b) => reads(a) && reads(b),
        ir::Expr::Builtin { id, receiver, args, .. } => {
            matches!(*id, ids::SYSTEM_FORMAT_1 | ids::RECORD_COUNT_1)
                && receiver
                    .as_deref()
                    .is_none_or(|r| matches!(r, ir::Arg::Ref(_)) || matches!(r, ir::Arg::Value(x) if reads(x)))
                && args.iter().all(|a| matches!(a, ir::Arg::Value(x) if reads(x)))
        }
        _ => false,
    }
}
