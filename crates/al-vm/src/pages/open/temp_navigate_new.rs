//! TestPage.OpenNew() of a page whose OnOpenPage inserted rows into Rec (al-runner issue 7811): a NavigatePage (or a
//! temporary StandardDialog) shows the row Rec stands on as OpenEdit would, and a SetValue edits it instead of inserting a
//! new one. A Card starts a new row: its insert on the inserted row at SetValue raises a TestValidation error. Two shapes
//! run it: Microsoft's SMTP Account Wizard (`open_new_wizard_shape`) and a page of the kind the probe measured
//! (`open_new_measured_page`: the page type, properties, controls and actions, which page and table triggers exist and
//! what each does to Rec, the source table). Runs under assumption `open-new-temp-navigate-page-edits-inserted-row` until
//! the corpus bump pins OpenNewTempOnOpenPageRow.al (corpus 4623dffc) and the files of corpus PR 1970. Entry points:
//! `open_new_on_onopenpage_row` (by `load_first_row`) and `set_value_insert_hits_onopenpage_row` (by the SetValue of
//! `controls.rs`).

use super::*;
use crate::pages::pinned_shape::props_in;
use crate::pages::pinned_shape::trace_log_routine;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::ids;
use al_ir as ir;

impl Session {
    /// The mode and `with_record` `load_first_row` goes on with. A test's OpenNew of a StandardDialog or NavigatePage
    /// arrives as `Edit` (`open_mode`). The row OnOpenPage left Rec on goes first (`open_new_on_onopenpage_row`); else the
    /// page opens as OpenEdit does: on the row Rec's key names, else the first row of the view (assumption
    /// open-new-dialog-first-row). Marks are not measured: an OnOpenPage that leaves `MarkedOnly` starts a new row.
    pub(super) fn open_new_load(
        &mut self,
        st: &St,
        mode: PageMode,
        with_record: bool,
    ) -> Result<(PageMode, bool), Signal> {
        let dialog = mode == PageMode::Edit && st.borrow().test_opened_new;
        if mode != PageMode::New && !dialog {
            return Ok((mode, with_record));
        }
        if let Some(with_record) = self.open_new_on_onopenpage_row(st)? {
            // A NavigatePage whose OnOpenPage inserted its rows opens on the row Rec stands on as OpenEdit does with that
            // record (al-runner issue 7811; OpenNewTempOnOpenPageRow.al:525 NavTempTwo_OpenNew_SetValue_Close shows the
            // second of two rows).
            assume(Assumption::OpenNewTempNavigatePageEditsInsertedRow);
            st.borrow_mut().mode = PageMode::Edit;
            return Ok((PageMode::Edit, with_record));
        }
        if dialog && !self.page_rec(st).borrow().marked_only {
            assume(Assumption::OpenNewDialogFirstRow);
            return Ok((mode, with_record || self.rec_names_one_of_several_rows(st)?));
        }
        st.borrow_mut().mode = PageMode::New;
        Ok((PageMode::New, with_record))
    }

    /// Whether OpenNew of this page opens on the row OnOpenPage inserted, and with which `with_record` (`load_first_row`);
    /// `None`: the OpenNew it had (a new row, OnNewRecord). How it opened: the test's own OpenNew of a top-level page, not
    /// modal, not in lookup mode, no record handed. Then one of two shapes:
    /// - a page of the measured kind (`open_new_measured_page`) of a type that opens on the row (`opens_on_row`), with Rec
    ///   standing as stored on a row of its view (`rec_on_stored_row`): it opens on that row;
    /// - else `open_new_wizard_shape`: it opens as before.
    pub(super) fn open_new_on_onopenpage_row(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        let opened = {
            let s = st.borrow();
            s.test_opened_new && s.host.is_none() && !s.modal && !s.lookup && s.set_record.is_none()
        };
        if !opened {
            return Ok(None);
        }
        let temporary = self.page_rec(st).borrow().temporary;
        let page_type = self.engine().object_facts[st.borrow().object as usize]
            .page_type
            .clone();
        if page_type.as_ref().is_some_and(|t| opens_on_row(t, temporary))
            && self.open_new_measured_page(st)?
            && self.rec_on_stored_row(st)?
        {
            return Ok(Some(true));
        }
        Ok(self.open_new_wizard_shape(st)?.then_some(false))
    }

    /// Rec's key names a stored row, filtered or with unsaved values, and the view holds several rows: the page opens on
    /// that row.
    fn rec_names_one_of_several_rows(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        Ok(self.stored_row(&rec)?.is_some() && self.view_row_count(st)? > 1)
    }

    /// Rec, without filter or marks, stands as stored on a row of its view: the row it stands on when OnOpenPage ends, for any
    /// number of rows and whatever the order (OpenNewRowCount.al, corpus PR 1970: 1, 2, 3 and 5 rows; inserts 2, 1 and
    /// 1, 3, 2; FindFirst; Get(2); a descending view. OpenNewRowDbSource.al: a database table with a row stored before or
    /// after the inserted one).
    fn rec_on_stored_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        if !rec.borrow().filters.is_empty() || rec.borrow().marked_only {
            return Ok(false);
        }
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        Ok(Self::same_values(&stored, &rec.borrow().fields))
    }

    /// Whether page `st` and its source table are of the kind the probe measured (`measured_page_code`, `measured_table`);
    /// nothing subscribes to the page or the table.
    fn open_new_measured_page(&mut self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object as usize;
        Ok(!engine.events.any_subscriber_of(object)
            && !engine.events.any_subscriber_of(table)
            && measured_page_code(self, object, table)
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
    /// Whether page `st`, opened by the test's OpenNew on a new row although OnOpenPage inserted a row, is a Card the probe
    /// measured that way, over a temporary source (OpenNewRowDbSource.al CardTempCode_*, corpus PR 1970), of the measured
    /// kind (`open_new_measured_page`), opened in mode New, top-level, without part, not modal, not in lookup mode and not
    /// run by a handler.
    fn measured_open_new_card_new_row(&mut self, st: &St) -> Result<bool, Signal> {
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
        let page_type = self.engine().object_facts[st.borrow().object as usize]
            .page_type
            .clone();
        Ok(opened
            && page_type == Some(al_ir::PageType::Card)
            && self.ui_state.page_handler_depth == 0
            && self.page_rec(st).borrow().temporary
            && self.open_new_measured_page(st)?)
    }

    /// SetValue on a non-key control of such a Card (`measured_open_new_card_new_row`) inserts its new row on the row OnOpenPage
    /// inserted and the insert fails with `e` (code DB:RecordExists): SetValue raises `Validation error for Field: ,
    /// Message = '<the error>'` (TestValidation), the field keeps the value set, and Close then succeeds with no trigger
    /// and no save (OpenNewRowDbSource.al, corpus PR 1970: CardTempCode_TypeInsertedKey and the Logged copy, the key typed
    /// equal to the inserted one, `I:A` then nothing at Close; CardTempBlankCode_LabelOnly and CardTempBlankNo_LabelOnly,
    /// the blank key of a Code and an Integer key). Only a field read and Close are measured after it. `Some`: the error
    /// SetValue raises once it has written its value (`control_set_value`); `None`: not such a page, the error goes on as
    /// it was.
    pub(in crate::pages) fn set_value_insert_hits_onopenpage_row(
        &mut self,
        st: &St,
        e: &al_builtins::native::AlError,
    ) -> Result<Option<Signal>, Signal> {
        if e.code != "DB:RecordExists" || !self.measured_open_new_card_new_row(st)? {
            return Ok(None);
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OpenNewTempNavigatePageEditsInsertedRow);
        st.borrow_mut().close.insert_failed_at_set_value();
        Ok(Some(error_code(
            format!("Validation error for Field: ,  Message = '{}'", e.message),
            "TestValidation",
        )))
    }
}

/// The page types that open on the row Rec stands on: NavigatePage over a temporary or a database source
/// (OpenNewTempOnOpenPageRow.al:306, :485 at corpus 4623dffc; OpenNewRowDbSource.al, corpus PR 1970), StandardDialog over
/// a temporary source (OpenNewRowCount.al StdDialogTempLogged_, OpenNewRowPageFacts.al StandardDialogTemp_OpenNew_SetValue_Close).
fn opens_on_row(page_type: &al_ir::PageType, temporary: bool) -> bool {
    matches!(
        (page_type, temporary),
        (al_ir::PageType::NavigatePage, _) | (al_ir::PageType::StandardDialog, true)
    )
}

/// The page code the probe measured, each fact by equality (OpenNewTempOnOpenPageRow.al at corpus 4623dffc, pages 64863
/// :68 to 64868 :217; corpus PR 1970: OpenNewRowDbSource.al, OpenNewRowCount.al, OpenNewRowPageFacts.al, one fact changed
/// per page, none of them changing the result):
/// - properties (`measured_page_properties`), no page extension, no part;
/// - controls (`measured_control`): fields bound to Rec, groups, and footer actions that only change page variables;
/// - OnOpenPage present (`inserts_rows`); OnNewRecord, OnAfterGetCurrRecord and OnClosePage that only call procedures which
///   change their own variables, with arguments that read (`only_calls`); OnInsertRecord and OnModifyRecord the same, then
///   `exit(true)`; no other trigger.
fn measured_page_code(sess: &crate::Session, object: usize, table: usize) -> bool {
    let program = &sess.engine.program;
    let o = &program.objects[object];
    let (Some(page), Some(rec)) = (o.page.as_ref(), o.rec_slot) else {
        return false;
    };
    // FindFirst, Get, a sorted view and the insert and modify properties: measured on a NavigatePage over a temporary source.
    let nav_temp = o
        .properties
        .iter()
        .any(|(k, v)| k.eq_ignore_ascii_case("PageType") && v.trim().eq_ignore_ascii_case("NavigatePage"))
        && o.properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("SourceTableTemporary") && v.trim().eq_ignore_ascii_case("true"));
    let page_var = |p: &ir::Place| matches!(p, ir::Place::Global(g) if Some(*g) != o.rec_slot && Some(*g) != o.xrec_slot && *g != page.curr_page_slot);
    let body = |r: usize| -> Vec<&ir::Stmt> { code(o.routines[r].body.stmts()) };
    let triggers = page.triggers.iter().all(|(name, r)| {
        let b = body(*r);
        match name.to_ascii_lowercase().as_str() {
            "onopenpage" => inserts_rows(&b, rec, nav_temp, &page_var),
            "onnewrecord" | "onaftergetcurrrecord" | "onclosepage" => only_calls(sess, table, &b),
            "oninsertrecord" | "onmodifyrecord" => match b.split_last() {
                Some((ir::Stmt::Exit(Some(ir::Expr::Const(ir::Const::Boolean(true)))), calls)) => {
                    only_calls(sess, table, calls)
                }
                _ => false,
            },
            _ => false,
        }
    });
    page.extensions.is_empty()
        && page.ext_triggers.is_empty()
        && page.unsupported.is_empty()
        && page
            .action_areas
            .iter()
            .all(|a| a.name.eq_ignore_ascii_case("Processing"))
        && measured_page_properties(program, object, table, nav_temp)
        && page.controls.iter().all(|c| measured_control(o, c, &page_var))
        && triggers
        && page.triggers.iter().any(|(n, _)| n.eq_ignore_ascii_case("OnOpenPage"))
}

/// The page properties measured: PageType, SourceTable, `SourceTableTemporary = true` (or none, a database table), Caption,
/// ApplicationArea, `UsageCategory = Administration` (OpenNewRowPageFacts.al pages 57262 "PGOR Nav Caption" and 57256
/// "PGOR Nav Wizard"); on a NavigatePage over a temporary source also `DelayedInsert = true` (57250), `InsertAllowed =
/// false` (57251), `ModifyAllowed = false` (57252, whose Close fails with "Page cannot be saved.") and a SourceTableView
/// that sorts by the primary key in descending order (OpenNewRowCount.al pages 57236, 57237).
fn measured_page_properties(program: &ir::Program, object: usize, table: usize, nav_temp: bool) -> bool {
    let key_descending = || {
        let t = program.objects[table].table.as_ref()?;
        let names: Vec<String> = t
            .keys
            .first()?
            .iter()
            .map(|k| t.fields[*k].name.to_ascii_lowercase())
            .collect();
        Some(format!("sorting({})order(descending)", names.join(",")))
    };
    program.objects[object].properties.iter().all(|(k, v)| {
        let v = v.trim();
        match k.to_ascii_lowercase().as_str() {
            "pagetype" | "sourcetable" | "caption" | "applicationarea" => true,
            "sourcetabletemporary" => v.eq_ignore_ascii_case("true"),
            "usagecategory" => v.eq_ignore_ascii_case("Administration"),
            "delayedinsert" => nav_temp && v.eq_ignore_ascii_case("true"),
            "insertallowed" | "modifyallowed" => nav_temp && v.eq_ignore_ascii_case("false"),
            "sourcetableview" => {
                let written: String = v
                    .chars()
                    .filter(|c| !c.is_whitespace())
                    .collect::<String>()
                    .to_ascii_lowercase();
                nav_temp && key_descending().is_some_and(|k| k == written)
            }
            _ => false,
        }
    })
}

/// A control measured (OpenNewRowPageFacts.al, corpus PR 1970), none with a trigger of its own except an action's OnAction:
/// - a field bound to a field of Rec with ApplicationArea, Caption, ToolTip and InstructionalText its only properties
///   (pages 57240, 57244 to 57246);
/// - a group with Caption and InstructionalText its only properties (57241, 57256), a repeater without property (57258
///   "PGOR List Temp");
/// - an action whose only properties are ApplicationArea, Caption, `InFooterBar = true` and Enabled bound to an expression
///   that reads, and whose OnAction only assigns to variables of the page what reads (57242, 57243, 57256: `Step += 1;
///   BackEnabled := Step > 1;`), never Rec, xRec or CurrPage.
fn measured_control(o: &ir::Object, c: &ir::Control, page_var: &dyn Fn(&ir::Place) -> bool) -> bool {
    let props_in = |allowed: &[&str]| props_in(&c.props, allowed);
    let reading_routine =
        |r: usize| matches!(code(o.routines[r].body.stmts()).as_slice(), [ir::Stmt::Exit(Some(e))] if reads(e));
    let no_ext = c.ext_triggers.is_empty() && c.run_object.is_none() && c.action_ref.is_none() && c.part_page.is_none();
    no_ext
        && match c.kind {
            ir::ControlKind::Field => {
                matches!(c.binding, ir::Binding::Field(_))
                    && c.triggers.is_empty()
                    && props_in(&["ApplicationArea", "Caption", "ToolTip", "InstructionalText"])
            }
            ir::ControlKind::Group => c.triggers.is_empty() && props_in(&["Caption", "InstructionalText"]),
            ir::ControlKind::Repeater => c.triggers.is_empty() && c.props.is_empty(),
            ir::ControlKind::Action => {
                c.props.iter().all(|(k, v)| match (k.to_ascii_lowercase().as_str(), v) {
                    ("applicationarea" | "caption", _) => true,
                    ("infooterbar", ir::PropVal::Lit(l)) => l.trim().eq_ignore_ascii_case("true"),
                    ("enabled", ir::PropVal::Routine(r)) => reading_routine(*r),
                    _ => false,
                }) && c.triggers.iter().all(|(n, r)| {
                    n.eq_ignore_ascii_case("OnAction")
                        && code(o.routines[*r].body.stmts())
                            .iter()
                            .all(|s| matches!(s, ir::Stmt::Assign(p, e) if page_var(p) && reads(e)))
                })
            }
            _ => false,
        }
}

/// The probe's tables (OpenNewTempOnOpenPageRow.al:23, :36 at corpus 4623dffc; OpenNewRowTables.al, corpus PR 1970):
/// DataClassification and Caption the only properties of the table; DataClassification, Caption, InitValue and
/// OptionMembers the only properties of each field; any key; no trigger on the table or its fields, no table extension.
fn measured_table(program: &ir::Program, object: usize) -> bool {
    let o = &program.objects[object];
    let Some(table) = o.table.as_ref() else {
        return false;
    };
    table.extensions.is_empty()
        && table.unsupported.is_empty()
        && props_in(&o.properties, &["DataClassification", "Caption"])
        && table.fields.iter().all(|f| {
            f.id >= 2_000_000_000
                || props_in(
                    &f.properties,
                    &["DataClassification", "Caption", "InitValue", "OptionMembers"],
                )
        })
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

/// OnOpenPage of the measured pages: `Rec.Init()`, `Rec.<field> := <constant>` and `Rec.Insert()`, at least one insert
/// (OpenNewTempOnOpenPageRow.al pages 64863-64868 at corpus 4623dffc), a variable of the page assigned what reads
/// (OpenNewRowPageFacts.al 57243 `Step := 1; NextEnabled := true;`, corpus PR 1970); with `nav_temp` also `Rec.FindFirst()`
/// and `Rec.Get(<constant>)` (OpenNewRowCount.al pages 57232 to 57235).
fn inserts_rows(stmts: &[&ir::Stmt], rec: usize, nav_temp: bool, page_var: &dyn Fn(&ir::Place) -> bool) -> bool {
    let constant = |e: &ir::Expr| match e {
        ir::Expr::Convert(_, inner) => matches!(**inner, ir::Expr::Const(_)),
        e => matches!(e, ir::Expr::Const(_)),
    };
    let on_rec = |s: &ir::Stmt, id, with_constant: bool| {
        matches!(s, ir::Stmt::Expr(ir::Expr::Builtin { id: i, receiver: Some(r), args, .. })
        if *i == id && is_rec(r, rec) && match args.as_slice() {
            [] => !with_constant,
            [ir::Arg::Value(e)] => with_constant && constant(e),
            _ => false,
        })
    };
    stmts.iter().any(|s| on_rec(s, ids::RECORD_INSERT_1, false))
        && stmts.iter().all(|s| {
            on_rec(s, ids::RECORD_INIT_1, false)
                || on_rec(s, ids::RECORD_INSERT_1, false)
                || nav_temp && (on_rec(s, ids::RECORD_FINDFIRST_1, false) || on_rec(s, ids::RECORD_GET_1, true))
                || matches!(s, ir::Stmt::Assign(ir::Place::Field(base, _), e)
                    if matches!(**base, ir::Place::Global(g) if g == rec) && constant(e))
                || matches!(s, ir::Stmt::Assign(p, e) if page_var(p) && reads(e))
        })
}

/// The logging triggers of pages 64864, 64867 and 64868 (`Log.Add('C:' + Rec.Label)`): each statement a call of a procedure
/// without attributes (so no event publisher), every argument and the instance read only, and the procedure is one of two:
/// the private log's Add, whose statements only assign to its own variables (`own_variable`; :56), or the shared trace's Add
/// (`trace_log_routine`: it adds the line to a list of its own and, with its Boolean on, inserts a row into the trace's entry
/// table, which is not `table`, the page's source table; the Boolean is never on, decided from the program).
fn only_calls(sess: &crate::Session, table: usize, stmts: &[&ir::Stmt]) -> bool {
    let program = &sess.engine.program;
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
                    .and_then(|o| Some((o, o.routines.get(*routine)?)))
                    .is_some_and(|(o, r)| {
                        r.attributes.is_empty()
                            && code(r.body.stmts())
                                .iter()
                                .all(|s| matches!(s, ir::Stmt::Assign(p, e) if own_variable(o, p) && reads(e)))
                    })
                    // The shared trace's Add (PGORLogH.Codeunit.al:540, OpenNewTempOnOpenPageRow.al:348 at corpus b9d177abd).
                    || trace_log_routine(&sess.engine, *object, *routine, &[table])
        }
        _ => false,
    })
}

/// A variable a procedure of object `o` owns: its own local, or a global of a compiled codeunit (the log's `Entries`, :56).
/// Never a global of the page, so never Rec or xRec.
fn own_variable(o: &ir::Object, p: &ir::Place) -> bool {
    match p {
        ir::Place::Local(_) => true,
        ir::Place::Global(_) => o.kind == ir::ObjKind::Codeunit && !o.uncompiled,
        _ => false,
    }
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
