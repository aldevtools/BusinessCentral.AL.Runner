//! The caption `TestPage.Caption()` reads on a ListPart page opened by itself (not shown as a part): a Card's, not a List's
//! (al-runner issue 10829). Entry: `listpart_own_caption` (by `test_page_caption`, `format.rs`); `None` sends every shape
//! no cell measures down main's List path there.
//!
//! Evidence (assumption `listpart-own-caption-as-card` until it is pinned), the same on BC 27.5, 28.5 and 29.0:
//! - corpus PR 2244, testpage/parts/ListPartPageOwnCaption.al, "LT LPC Tests": a ListPart with or without its own
//!   DataCaptionFields, opened with OpenView or OpenEdit, filtered on the key or not, on its first row and after Next()
//!   reads `<caption> - <key>` (`LT LPC Dcf Lines - R1 ∙ 10000`), where a List page with the same DataCaptionFields reads
//!   the filter value (`LT LPC Dcf List - R1`); on an empty table its caption alone.
//! - corpus PR 2246, testpage/parts/ListPartPageOwnCaptionNeighbours.al, "LT LPN Tests", one fact at a time from a ListPart
//!   without DataCaptionFields opened with OpenView on its first row, each read as a Card reads it (`card_caption`):
//!   - the key: one Code field (`- K1`), one Code field on its blank row (the caption alone), one Integer field
//!     (`- 12345`), one Text field (`- Alpha`);
//!   - the table's DataCaptionFields (a Text field) replace the key, also beside the page's own (`- D11`); the page's own
//!     DataCaptionFields on a field outside the key, with a filter on it, add nothing (`- R1 ∙ 20000`);
//!   - the caption source: a Caption property, CaptionML's ENU text;
//!   - the rows: a SourceTableView, a temporary source table filled in OnOpenPage;
//!   - the moves: GoToKey, GoToRecord, Last, Last then Previous;
//!   - the routes of `PageState::opened_by_a_cell_route` (OpenEdit; Trap, a PageHandler of the static `Page.Run(Id, Rec)`;
//!     a ModalPageHandler of the static `Page.RunModal(Id, Rec)`) and OpenNew (`New - LT LPN Lines - 0`, as
//!     corpus:"LT P113 DataCaption"/P113_DC_CardNewRecord pins a Card's new row);
//!   - a page extension that adds a field and sets no property.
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
//! - a printed field of a type no cell measures: a key field other than Code, Integer or Text, a table data caption field
//!   other than Text.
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
        let o = &engine.program.objects[object];
        let ext_sets_property = o.page.as_ref().is_some_and(|p| {
            p.extensions
                .iter()
                .any(|&e| !engine.program.objects[e].properties.is_empty())
        });
        if ext_sets_property {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let table_dcf = engine.program.objects[table.object as usize]
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("DataCaptionFields"))
            .map(|(_, v)| v.clone())
            .filter(|v| !v.trim().is_empty());
        let measured = match table_dcf {
            // The cells' table data caption field is of type Text (`LT LPN Dcf Line`.Description), on a stored row: the
            // OpenNew cell prints the key.
            Some(_) if open_new => false,
            Some(names) => names.split(',').all(|name| {
                let name = name.trim().trim_matches('"');
                table
                    .fields
                    .iter()
                    .find(|f| f.name.eq_ignore_ascii_case(name))
                    .is_some_and(|f| matches!(f.ty, RtType::Text(_)))
            }),
            // The cells' key fields are of type Code, Integer and Text.
            None => table.keys.first().is_some_and(|key| {
                key.iter()
                    .all(|&i| matches!(table.fields[i].ty, RtType::Code(_) | RtType::Integer | RtType::Text(_)))
            }),
        };
        Ok(measured)
    }
}
