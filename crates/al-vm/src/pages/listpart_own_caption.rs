//! The caption `TestPage.Caption()` reads on a ListPart page opened by itself (not shown as a part): a Card's, not a List's
//! (al-runner issue 10829). Entry: `listpart_own_caption` (by `test_page_caption`, `format.rs`); `None` sends every shape
//! no cell measures down main's List path there.
//!
//! Evidence (assumption `listpart-own-caption-as-card` until it is pinned), the same on BC 27.5, 28.5 and 29.0:
//! - corpus PR 2244 (merged on corpus master), testpage/parts/ListPartPageOwnCaption.al, "LT LPC Tests": a ListPart with or without its own
//!   DataCaptionFields, opened with OpenView or OpenEdit, filtered on the key or not, on its first row and after Next()
//!   reads `<caption> - <key>` (`LT LPC Dcf Lines - R1 ∙ 10000`), where a List page with the same DataCaptionFields reads
//!   the filter value (`LT LPC Dcf List - R1`); on an empty table its caption alone.
//! - corpus PR 2246 (merged as b5e07c8), testpage/parts/ListPartPageOwnCaptionNeighbours.al, "LT LPN Tests", one fact at a time from a ListPart
//!   without DataCaptionFields opened with OpenView on its first row, each read as a Card reads it (`card_caption`):
//!   - the key: one Code field (`- K1`), one Code field on its blank row (the caption alone), one Integer field
//!     (`- 12345`), one Text field (`- Alpha`);
//!   - the table's DataCaptionFields (a Text field) replace the key, also beside the page's own (`- D11`); the page's own
//!     DataCaptionFields on a field outside the key, with a filter on it, add nothing (`- R1 ∙ 20000`);
//!   - the caption source: a Caption property, CaptionML's ENU text;
//!   - the rows: a SourceTableView;
//!   - the moves: GoToKey, GoToRecord, Last, Last then Previous;
//!   - the routes of `PageState::opened_by_a_cell_route` (OpenEdit; Trap, a PageHandler of the static `Page.Run(Id, Rec)`;
//!     a ModalPageHandler of the static `Page.RunModal(Id, Rec)`) and OpenNew (`New - LT LPN Lines - 0`, as
//!     corpus:"LT P113 DataCaption"/P113_DC_CardNewRecord pins a Card's new row);
//!   - a page extension that adds a field and sets no property;
//!   - New() after OpenEdit: `LT LPN Lines - 0`, without `New - ` (OpenEdit_Lines_New_Caption);
//!   - SetValue on Description after OpenEdit, before any save: as before it (OpenEdit_Lines_SetValue_Caption);
//!   - `CurrPage.Caption := '<literal>'` as the whole OnOpenPage, read after OpenView: that caption, then the key
//!     (OpenView_CurrPageCaption_Caption);
//! - corpus PR 2559 (merged as 4e00835), the same file, on the same three:
//!   - New() over an empty table, a filter no row meets, one row, from the last and a middle row, twice
//!     (OpenEdit_EmptyTable_New_Caption, _NoMatch_, _OneRow_, _Last_, _Middle_, OpenEdit_NewTwice_Caption), and after a
//!     SetValue on a page variable (OpenEdit_SetVariable_New_Caption): `- 0`;
//!   - a write on the new line, also a refused one, on a page variable, a key field or Description
//!     (OpenEdit_New_Set..._Caption): still `- 0`;
//!   - OpenEdit over no row, before New() or a write: `- 0` too (the first Caption of OpenEdit_EmptyTable_New_Caption and _NoMatch_);
//!   - SetValue and CurrPage.Caption with a filter on the key, the page's DataCaptionFields or both, SetValue after a move
//!     and twice, CurrPage.Caption then Next(): the caption, then the key (the _SetValue_ and _CurrPageCaption_ cells);
//!   - a blank CurrPage.Caption literal is not replaced: ` - R1 ∙ 10000` (OpenView_BlankCurrPageCaption_Caption, _Space).
//! - corpus PR 2637 (merged as f759fb0), the same file: First, Last, Next, Previous, GoToKey, GoToRecord and the three Find*Field calls on the
//!   line OpenEdit over no row stands on (then New()) and after New() over no row or rows: a move that stays on that line keeps `- 0`, one that lands on a row
//!   reads that row's caption.
//!
//! The pages and tables of the served cells declare no other trigger and no table extension, nothing subscribes to them, and
//! their printed fields are one of the shapes `printed_fields_measured` lists, by count, type and value.
//!
//! So the page's DataCaptionFields, the filter, the row, the move, the source table and the route do not decide the answer,
//! and the gate does not read them. It reads what no cell varies, and each such shape keeps main's path:
//! - a page shown as a part (`part_caption.rs` of al-runner issue 10825), another page type, another route (a Page
//!   variable's run, lookup mode, a mode switched by an action, a RunModal whose result is used);
//! - OpenNew, New(), SetValue and CurrPage.Caption over a table with DataCaptionFields or another key (their cells print
//!   the Code and Integer key);
//! - New() after any other open, or a new line on a page with AutoSplitKey or DataCaptionFields; a write of a key field on a
//!   new line; a write on the line OpenEdit over no row stands on; the line of New() or of OpenEdit over no row after a sort, a filter that
//!   follows a move or New(), or another call no cell makes there (`note_new_line_call`); a SetValue that leaves a stored row changed
//!   on a key field, on a page variable's control or after OpenNew; no row but that new line (with the page's
//!   DataCaptionFields and a filter the List rule adds the filter value, which no cell measures; without, both rules read
//!   the caption alone, as main does);
//! - a caption set with `CurrPage.Caption` anywhere else, by an OnOpenPage that does more, or read on another route, and a
//!   page extension that sets a property;
//! - a temporary record (`rec.temporary`: a temporary `Rec` passed in, `SourceTableTemporary` on the page, `TableType =
//!   Temporary` on the table): no trigger-free temporary shape is measured, and the cell's temporary source table is filled in OnOpenPage
//!   (BC reads `LT LPN Temp Lines - T1 ∙ 10000`);
//! - code on the page or its table (`runs_no_code`): a trigger, a table extension, a subscriber;
//! - printed fields of a count, type or value no cell measures (`printed_fields_measured`): a FlowField, two or more or a
//!   blank table data caption field; a key of three or more fields or another type pair, an Integer 0, a blank Text, one
//!   blank of two; a key field with InitValue or AutoIncrement, a Code key field with a non-text SQLDataType.
//!
//! A DataCaptionExpression on the ListPart never reaches this entry (`data_caption_expression_caption` answers first, as
//! the cells' `- D11` and `- D12` after Next() read on main already).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::ids;
use al_builtins::page_op::PageMethod as M;
use pinned_shape::{TestCall, code_stmts};

/// What the page stands on, one variant per measured way to it.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Shape {
    /// A stored row on a cell's route, untouched.
    Stored,
    /// The new line of the test's OpenNew, untouched.
    OpenNew,
    /// The new line of the test's New() after its OpenEdit: BC has no `New - ` there.
    NewAfterOpenEdit,
    /// The new line the test's OpenEdit stands on over a view with no row, before any New() or write: no `New - ` either.
    OpenEditOverNoRow,
    /// The stored row of the test's OpenEdit with an unsaved SetValue on a field outside the key.
    Typed,
    /// The stored row of the test's OpenView, the caption set in the page's OnOpenPage.
    CaptionFromOnOpenPage,
}

impl Session {
    /// The caption of ListPart page `st` opened by itself, read as a Card's on a measured shape (the module header); `None`
    /// on every other page.
    pub(super) fn listpart_own_caption(&mut self, st: &St, base: &str) -> Result<Option<String>, Signal> {
        let Some(shape) = self.listpart_reads_as_card(st)? else {
            return Ok(None);
        };
        let caption = if matches!(shape, Shape::NewAfterOpenEdit | Shape::OpenEditOverNoRow) {
            self.row_caption(st, base.to_string())?
        } else {
            self.card_caption(st, base.to_string())?
        };
        assume(Assumption::ListpartOwnCaptionAsCard);
        Ok(Some(caption))
    }

    /// The shape of `st` when it is a ListPart page opened by itself that the cells measure (the module header).
    fn listpart_reads_as_card(&mut self, st: &St) -> Result<Option<Shape>, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let listpart = matches!(
            &engine.object_facts[object].page_type,
            Some(al_ir::PageType::Other(t)) if t == "listpart"
        );
        if !listpart {
            return Ok(None);
        }
        let Some(shape) = page_shape(&st.borrow()) else {
            return Ok(None);
        };
        if matches!(shape, Shape::NewAfterOpenEdit | Shape::OpenEditOverNoRow)
            && (effective_prop(&engine, object, "AutoSplitKey")?.is_some()
                || effective_prop(&engine, object, "DataCaptionFields")?.is_some())
        {
            return Ok(None);
        }
        if shape == Shape::OpenEditOverNoRow && self.view_has_rows(&self.page_rec(st)) {
            return Ok(None);
        }
        if shape == Shape::Typed && !self.typed_outside_the_key(st)? {
            return Ok(None);
        }
        if shape == Shape::NewAfterOpenEdit && !self.no_key_field_written(st)? {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let caption_trigger = shape == Shape::CaptionFromOnOpenPage;
        if rec.borrow().temporary || !runs_no_code(&engine, object, table.object as usize, caption_trigger) {
            return Ok(None);
        }
        let values: Vec<String> = rec
            .borrow()
            .fields
            .iter()
            .map(|v| pagefmt::control_text(v, &pagefmt::ControlFormat::default(), &|_, o| o.to_string()))
            .collect();
        Ok(printed_fields_measured(&engine, &table, &values, shape).then_some(shape))
    }

    /// Whether the test wrote no control that shows a field of the primary key (what a key write on a new line leaves in the
    /// caption is not measured: the one cell's write is refused).
    fn no_key_field_written(&self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let table = self.table(&self.page_rec(st))?;
        let page = page_of(&engine, st);
        let key = table.keys.first();
        Ok(!st.borrow().set_controls.iter().any(
            |&idx| matches!(page.controls[idx].binding, ir::Binding::Field(i) if key.is_some_and(|k| k.contains(&i))),
        ))
    }

    /// Whether every control the test wrote on `st` shows a table field outside the primary key (the measured one is
    /// Description; what a written key field shows is not measured).
    fn typed_outside_the_key(&self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let table = self.table(&self.page_rec(st))?;
        let page = page_of(&engine, st);
        let key = table.keys.first();
        Ok(st.borrow().set_controls.iter().all(
            |&idx| matches!(page.controls[idx].binding, ir::Binding::Field(i) if key.is_some_and(|k| !k.contains(&i))),
        ))
    }
}

/// Notes `call` of the test on page `s`, before it runs: after a sort, a filter that follows a move or New(), or a call on
/// a new line that no caption cell makes there, neither of the two new lines of `Shape::NewAfterOpenEdit` and
/// `Shape::OpenEditOverNoRow` is served until the page is opened again (a stored row and the OpenNew line are, as before).
/// The cells make value reads, writes, Caption reads, New and the moves on those lines, and a filter only before any move
/// or New(); no cell sorts.
pub(super) fn note_new_line_call(s: &mut PageState, call: TestCall) {
    let filter = matches!(call, TestCall::Page(M::Filter) | TestCall::Other(M::SetFilter));
    let sort = matches!(call, TestCall::Other(M::Ascending | M::SetCurrentKey));
    let moves = matches!(
        call,
        TestCall::Page(M::New | M::First | M::Last | M::Next | M::Previous | M::GoToKey | M::GoToRecord)
            | TestCall::Page(M::FindFirstField | M::FindNextField | M::FindPreviousField)
    );
    let measured_on_the_line = moves
        || filter
        || matches!(
            call,
            TestCall::Read | TestCall::Write(_) | TestCall::Page(M::Caption) | TestCall::Other(M::AssertEquals)
        );
    let on_new_line = s.draft && s.cursor == Cursor::NewLine;
    s.unmeasured_new_line_call |= sort || (filter && s.moved_since_open) || (on_new_line && !measured_on_the_line);
    s.moved_since_open |= moves;
}

/// The shape the state of page `s` puts it in, whatever its objects declare.
fn page_shape(s: &PageState) -> Option<Shape> {
    if s.host.is_some() {
        return None;
    }
    let test_edit = s.cell_route() == Some(state::CellRoute::TestOpen) && s.mode == PageMode::Edit;
    let stored = !s.draft && s.cursor == Cursor::Row;
    let new_line = s.draft && s.cursor == Cursor::NewLine;
    let calls_measured = !s.unmeasured_new_line_call;
    if s.caption.is_some() {
        let measured = s.caption_set.by_on_open_page()
            && s.cell_route() == Some(state::CellRoute::TestOpen)
            && s.mode == PageMode::View
            && stored
            && !s.dirty;
        return measured.then_some(Shape::CaptionFromOnOpenPage);
    }
    if stored && !s.dirty && s.opened_by_a_cell_route() {
        Some(Shape::Stored)
    } else if stored && test_edit && s.set_value_held && s.errors.is_empty() {
        Some(Shape::Typed)
    } else if new_line && !s.dirty && s.test_open_new() && s.still_as_opened() {
        Some(Shape::OpenNew)
    } else if new_line
        && calls_measured
        && s.draft_from_new
        && s.opened_by_test
        && s.mode == PageMode::Edit
        && s.still_as_opened()
    {
        Some(Shape::NewAfterOpenEdit)
    } else if new_line
        && calls_measured
        && !s.dirty
        && s.set_controls.is_empty()
        && s.placeholder_line
        && !s.draft_from_new
        && test_edit
    {
        Some(Shape::OpenEditOverNoRow)
    } else {
        None
    }
}

/// Whether no code could change the row the caption reads, as on the served cells' pages and tables: the ListPart, its
/// page extensions and its table declare no trigger (page, control, table or field), no page extension sets a property,
/// the table has no table extension, and nothing subscribes to the events of any of them. Which value BC reads around a
/// trigger that changes the row is not measured (the temporary source table of corpus PR 2246, filled
/// in OnOpenPage, keeps main's path). `caption_trigger`: the page's one trigger may be the measured
/// OnOpenPage, which only sets the caption (`sets_only_the_caption`).
pub(crate) fn runs_no_code(engine: &crate::Engine, object: usize, table_object: usize, caption_trigger: bool) -> bool {
    let objects = &engine.program.objects;
    let Some(page) = objects[object].page.as_ref() else {
        return false;
    };
    let quiet_controls = page
        .controls
        .iter()
        .all(|c| c.triggers.is_empty() && c.ext_triggers.is_empty());
    // A page extension's triggers are in `ext_triggers` (page) and in the controls' `ext_triggers` (a `modify` block).
    let quiet_extensions = page.extensions.iter().all(|&e| objects[e].properties.is_empty());
    let quiet_table = objects[table_object]
        .table
        .as_ref()
        .is_some_and(|t| t.extensions.is_empty())
        && !objects[table_object].routines.iter().any(|r| r.is_trigger);
    let unheard = [object, table_object]
        .iter()
        .chain(page.extensions.iter())
        .all(|&o| !engine.events.any_subscriber_of(o));
    let quiet_page = match page.triggers.as_slice() {
        [] => !caption_trigger,
        [(name, r)] => {
            caption_trigger && name.eq_ignore_ascii_case("onopenpage") && sets_only_the_caption(engine, object, *r)
        }
        _ => false,
    };
    quiet_page && page.ext_triggers.is_empty() && quiet_controls && quiet_extensions && quiet_table && unheard
}

/// Whether routine `r` of page `object` is one statement, `CurrPage.Caption := '<literal>'`
/// (OpenView_CurrPageCaption_Caption).
fn sets_only_the_caption(engine: &crate::Engine, object: usize, r: usize) -> bool {
    let Some(curr_page) = engine.program.objects[object].page.as_ref().map(|p| p.curr_page_slot) else {
        return false;
    };
    let [ir::Stmt::Expr(ir::Expr::Builtin { id, receiver, args, .. })] =
        code_stmts(&engine.program, object, r).as_slice()
    else {
        return false;
    };
    *id == ids::PAGE_CAPTION_1
        && matches!(receiver.as_deref(), Some(ir::Arg::Ref(ir::Place::Global(g))) if *g == curr_page)
        && matches!(args.as_slice(), [ir::Arg::Value(v)] if matches!(v.unconverted(), ir::Expr::Const(ir::Const::Text(_))))
}

/// Whether the fields the Card rule prints are of a shape and a value the cells measure (`values`: the row's fields as
/// the caption writes them).
/// - The table's DataCaptionFields: exactly one stored field of type Text with a value, on a stored row
///   (OpenView_TableDcf_Caption, OpenView_TableDcfPageDcf_FilterR1_Caption).
/// - Else the key, of no InitValue or AutoIncrement, a Code field stored as text: one Code field, also blank
///   (OpenView_CodeKey_Caption, OpenView_CodeKeyBlank_Caption); one Integer field not 0 (OpenView_IntKey_Caption); one Text
///   field with a value (OpenView_TextKey_Caption); Code and Integer, both with a value on a stored row (corpus PR 2244 and
///   the route and move cells), both blank (`""`, `0`) on a new line (OpenNew_Lines_Caption, OpenEdit_Lines_New_Caption).
///
/// Every shape but `Shape::Stored` is measured on the Code and Integer key only.
fn printed_fields_measured(engine: &crate::Engine, table: &al_data::TableDef, values: &[String], shape: Shape) -> bool {
    let new_line = matches!(
        shape,
        Shape::OpenNew | Shape::NewAfterOpenEdit | Shape::OpenEditOverNoRow
    );
    let table_dcf = engine.program.objects[table.object as usize]
        .properties
        .iter()
        .find(|(k, _)| k.eq_ignore_ascii_case("DataCaptionFields"))
        .map(|(_, v)| v.clone())
        .filter(|v| !v.trim().is_empty());
    if let Some(names) = table_dcf {
        let names: Vec<&str> = names.split(',').map(|n| n.trim().trim_matches('"')).collect();
        let [name] = names.as_slice() else {
            return false;
        };
        let Some(i) = table.fields.iter().position(|f| f.name.eq_ignore_ascii_case(name)) else {
            return false;
        };
        let f = &table.fields[i];
        return shape == Shape::Stored && f.stored && matches!(f.ty, RtType::Text(_)) && !values[i].is_empty();
    }
    let Some(key) = table.keys.first() else {
        return false;
    };
    let ir_fields = engine.program.objects[table.object as usize]
        .table
        .as_ref()
        .map(|t| &t.fields);
    let plain = key.iter().all(|&i| {
        let f = &table.fields[i];
        let ir = ir_fields.and_then(|fs| fs.iter().find(|ir| ir.name.eq_ignore_ascii_case(&f.name)));
        f.stored
            && f.code_storage == al_data::CodeStorage::Text
            && ir.is_some_and(|ir| ir.init.is_none() && ir.init_text.is_none() && !ir.auto_increment)
    });
    if !plain {
        return false;
    }
    let printed: Vec<(&RtType, &str)> = key.iter().map(|&i| (&table.fields[i].ty, values[i].as_str())).collect();
    match printed.as_slice() {
        [(RtType::Code(_), _)] => shape == Shape::Stored,
        [(RtType::Integer, v)] => shape == Shape::Stored && *v != "0",
        [(RtType::Text(_), v)] => shape == Shape::Stored && !v.is_empty(),
        [(RtType::Code(_), code), (RtType::Integer, no)] if new_line => code.is_empty() && *no == "0",
        [(RtType::Code(_), code), (RtType::Integer, no)] => !code.is_empty() && *no != "0",
        _ => false,
    }
}
