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
//!   - a page extension that adds a field and sets no property.
//!
//! The pages and tables of the served cells declare no trigger and no table extension, nothing subscribes to them, and
//! their printed fields are one of the shapes `printed_fields_measured` lists, by count, type and value.
//!
//! So the page's DataCaptionFields, the filter, the row, the move, the source table and the route do not decide the answer,
//! and the gate does not read them. It reads what no cell varies, and each such shape keeps main's path:
//! - a page shown as a part (`part_caption.rs` of al-runner issue 10825), another page type, another route (a Page
//!   variable's run, lookup mode, a mode switched by an action, a RunModal whose result is used);
//! - the test's OpenNew over a table with DataCaptionFields (the OpenNew cell prints the key);
//! - a new row started by `New()` (BC reads `LT LPN Lines - 0` there, without `New - `: the Card rule would add it), a
//!   row the test changed (`dirty`), no row (with the page's DataCaptionFields and a filter the List rule adds the filter
//!   value, which no cell measures; without, both rules read the caption alone, as main does);
//! - a caption set with `CurrPage.Caption` (the cell sets it in OnOpenPage, and main does not know where it was set), a page
//!   extension that sets a property;
//! - a temporary source table or temporary record (`rec.temporary`, `SourceTableTemporary` on the page, or `TableType` on
//!   the table): no trigger-free temporary shape is measured, and the cell's temporary source table is filled in OnOpenPage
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

impl Session {
    /// The caption of ListPart page `st` opened by itself, read as a Card's on a measured shape (the module header); `None`
    /// on every other page.
    pub(super) fn listpart_own_caption(&mut self, st: &St, base: &str) -> Result<Option<String>, Signal> {
        if !self.listpart_reads_as_card(st)? {
            return Ok(None);
        }
        let caption = self.card_caption(st, base.to_string())?;
        assume(Assumption::ListpartOwnCaptionAsCard);
        Ok(Some(caption))
    }

    /// Whether `st` is a ListPart page opened by itself in a shape the cells measure (the module header).
    fn listpart_reads_as_card(&self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let listpart = matches!(
            &engine.object_facts[object].page_type,
            Some(al_ir::PageType::Other(t)) if t == "listpart"
        );
        if !listpart {
            return Ok(false);
        }
        let open_new = {
            let s = st.borrow();
            // A stored row on a cell's route, or the new line the test's own OpenNew stands on, untouched.
            let stored_row = s.opened_by_a_cell_route() && !s.draft && s.cursor == Cursor::Row;
            let open_new = s.test_open_new() && s.still_as_opened() && s.draft && s.cursor == Cursor::NewLine;
            if s.host.is_some() || !(stored_row || open_new) || s.dirty || s.caption.is_some() {
                return Ok(false);
            }
            open_new
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        if rec.borrow().temporary
            || self.object_property(object, "SourceTableTemporary").is_some()
            || engine.object_facts[table.object as usize].table_type.is_some()
            || !runs_no_code(&engine, object, table.object as usize)
        {
            return Ok(false);
        }
        let values: Vec<String> = rec
            .borrow()
            .fields
            .iter()
            .map(|v| pagefmt::control_text(v, &pagefmt::ControlFormat::default(), &|_, o| o.to_string()))
            .collect();
        Ok(printed_fields_measured(&engine, &table, &values, open_new))
    }
}

/// Whether no code could change the row the caption reads, as on the served cells' pages and tables: the ListPart, its
/// page extensions and its table declare no trigger (page, control, table or field), no page extension sets a property,
/// the table has no table extension, and nothing subscribes to the events of any of them. Which value BC reads around a
/// trigger that changes the row is not measured (the trigger pages of corpus PR 2246, CurrPage.Caption and the temporary
/// source table filled in OnOpenPage, keep main's path).
fn runs_no_code(engine: &crate::Engine, object: usize, table_object: usize) -> bool {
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
    page.triggers.is_empty()
        && page.ext_triggers.is_empty()
        && quiet_controls
        && quiet_extensions
        && quiet_table
        && unheard
}

/// Whether the fields the Card rule prints are of a shape and a value the cells measure (`values`: the row's fields as
/// the caption writes them).
/// - The table's DataCaptionFields: exactly one stored field of type Text with a value, on a stored row
///   (OpenView_TableDcf_Caption, OpenView_TableDcfPageDcf_FilterR1_Caption).
/// - Else the key, of no InitValue or AutoIncrement, a Code field stored as text: one Code field, also blank
///   (OpenView_CodeKey_Caption, OpenView_CodeKeyBlank_Caption); one Integer field not 0 (OpenView_IntKey_Caption); one Text
///   field with a value (OpenView_TextKey_Caption); Code and Integer, both with a value on a stored row (corpus PR 2244 and
///   the route and move cells), both blank (`""`, `0`) on the OpenNew line (OpenNew_Lines_Caption).
fn printed_fields_measured(
    engine: &crate::Engine,
    table: &al_data::TableDef,
    values: &[String],
    open_new: bool,
) -> bool {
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
        return !open_new && f.stored && matches!(f.ty, RtType::Text(_)) && !values[i].is_empty();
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
    let shape: Vec<(&RtType, &str)> = key.iter().map(|&i| (&table.fields[i].ty, values[i].as_str())).collect();
    match shape.as_slice() {
        [(RtType::Code(_), _)] => !open_new,
        [(RtType::Integer, v)] => !open_new && *v != "0",
        [(RtType::Text(_), v)] => !open_new && !v.is_empty(),
        [(RtType::Code(_), code), (RtType::Integer, no)] if open_new => code.is_empty() && *no == "0",
        [(RtType::Code(_), code), (RtType::Integer, no)] => !code.is_empty() && *no != "0",
        _ => false,
    }
}
