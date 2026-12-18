//! `Last` past the first window of a long list page with code: the entry condition of `long_view.rs::last_past_the_window`
//! for the lists of corpus PR 2357 (assumption `last-long-list-code`, corpus-pr2357:"PNL Last On Long List Code").
//!
//! The cells measure the walk: `Last` reads every row from the end of the window to the last row (OnAfterGetRecord, and the
//! extension's OnAfterGetRecord right after each), then the last row again and its OnAfterGetCurrRecord, and a FactBox part
//! follows to the last row. They measure it on three lists of one table (NoPart, Part: a FactBox CardPart linked by the key, and
//! an action, PartExt: Part and a page extension with its own OnAfterGetRecord and one more field), opened by `TestPage.OpenView`
//! or by a Page variable with `LookupMode(true)` and `RunModal`, with or without `Editable(false)` first. What the trigger
//! bodies compute is the code running, not part of the walk: the condition reads the structure of the cells (the triggers the
//! lists declare, their controls, the part and its link, the extension), and of the bodies only that they keep Rec where it is and
//! write no row (`long_view_triggers.rs`). Entry points: `long_view_code_opening`, `long_view_code_is`, `long_view_code_served`.

use super::long_view_triggers::triggers_keep_rows;
use super::pinned_shape::{NextEnd, PinnedEnd, Reads};
use super::*;

/// The page properties of the cells' lists and part (corpus-pr2357:page:"PNL LC List Ext"): the ones of the plain pin and
/// `Editable`, which must be `false` when it is there.
const PROPERTIES: &[&str] = &[
    "pagetype",
    "sourcetable",
    "applicationarea",
    "usagecategory",
    "caption",
    "editable",
];

/// The triggers a list and a part of the cells declare, and the one trigger their page extension declares.
const ROW_TRIGGERS: [&str; 2] = ["onaftergetcurrrecord", "onaftergetrecord"];
const EXTENSION_TRIGGER: &str = "onaftergetrecord";

impl Session {
    /// Whether the Page variable with `LookupMode(true)` and `RunModal`, no `Editable(false)` before it, the one way
    /// of opening that `long_view.rs` has no pin for (corpus-pr2357:"PNL Last On Long List Code"/NoPart_LookupVar_41Rows_Last
    /// and its 61 and 100 rows cells; every count past two windows is served, measured at 41, 61 and 100 with no difference; the page says `Editable = false` itself, `long_view_code_is`). The other two ways
    /// (`OpenView`, the lookup after `Editable(false)`) are the pinned ones of `long_view.rs`.
    pub(super) fn long_view_code_opening(&self, st: &St) -> bool {
        let s = st.borrow();
        !s.opened_by_test
            && s.mode == PageMode::Edit
            && s.modal
            && s.lookup
            && s.modal_run == ModalRun::Variable
            && s.editable_preset.is_none()
            && !s.new_line
    }

    /// The `Last` of a page that `long_view_code_is` read ran: the run is flagged, and the page lets through only the calls the
    /// cells make after it: a read of the Id control or of a part's control, then `OK()` and its `Invoke` in a lookup, or `Close`
    /// of a page the test opened (every other call, `Next` and `Previous` among them, is refused as before).
    pub(super) fn long_view_code_served(st: &St) {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LastLongListCode);
        let by_test = st.borrow().opened_by_test;
        st.borrow_mut().pinned_end = Some(PinnedEnd {
            reason: "a call of the test after Last on a long list with code, other than a read, OK and its action, or Close (not measured)",
            reads: Reads::Values(&[0]),
            caption: false,
            part_reads: true,
            one_action: true,
            first_ends: false,
            part_visible: false,
            part_moves: false,
            no_writes: true,
            next: NextEnd::Refused,
            close: by_test,
            ok: !by_test,
            walk: false,
        });
    }

    /// Whether page `st` is a list of the cells' structure (corpus-pr2357:page:"PNL LC List NoPart", "PNL LC List", "PNL LC List
    /// Ext"), every fact by equality:
    /// - the page: PageType List over a stored table, the properties of `PROPERTIES`, no subscriber; the triggers
    ///   OnAfterGetRecord and OnAfterGetCurrRecord and no other; controls that are repeaters, groups, fields of Rec, actions with
    ///   no trigger but OnAction, and no more than one FactBox part, all with literal properties;
    /// - its page extensions: none, or one that declares only OnAfterGetRecord, fields of Rec and actions, no subscriber;
    /// - its part, if any (corpus-pr2357:page:"PNL LC Part"): a CardPart over the same table that declares OnAfterGetRecord and
    ///   OnAfterGetCurrRecord and no page extension, fields of Rec, no subscriber; linked `SubPageLink = Key = field(Key)` by the
    ///   one field of the table's primary key and no view;
    /// - the trigger bodies keep Rec where it is and write no row (`triggers_keep_rows`);
    /// - for a lookup opened without `Editable(false)` first, the page says `Editable = false` itself.
    ///
    /// Open mode, the calls so far, the view and the row count are read by the caller.
    pub(super) fn long_view_code_is(&self, st: &St) -> Result<bool, Signal> {
        if st.borrow().pinned_end.is_some() {
            return Ok(false);
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let table = self.table(&self.page_rec(st))?.object as usize;
        // Every list of the cells says `Editable = false` itself (corpus-pr2357:page:"PNL LC List NoPart" :111, "PNL LC List" :150,
        // "PNL LC List Ext" :214): a page without it, opened by OpenView or a lookup, is not measured.
        if !editable_false(&engine, object)? {
            return Ok(false);
        }
        let app = engine.program.objects[object].app;
        if engine.program.apps.get(app as usize).is_none_or(|a| a.dependency)
            || engine.program.objects[table].app != app
        {
            return Ok(false);
        }
        let page = page_of(&engine, st);
        let Some(parts) = parts_of(&engine, table, page, app) else {
            return Ok(false);
        };
        let mut triggers: Vec<(usize, usize)> = page.triggers.iter().map(|&(_, r)| (object, r)).collect();
        triggers.extend(page.ext_triggers.iter().map(|&(_, e, r)| (e, r)));
        let part_object = parts.first().copied();
        if let Some(p) = part_object {
            let part = engine.program.objects[p].page.as_ref().expect("a part page");
            triggers.extend(part.triggers.iter().map(|&(_, r)| (p, r)));
        }
        // The cells' table (corpus-pr2357:table:"PNL LC Row" :33): an Integer and a Text field, stored, no relation, no trigger of
        // the table or of a field, no extension. A FlowField, a Blob or a field with code is not measured.
        let table_ok = self.table_code_is(table, &[])
            && engine.program.objects[table].table.as_ref().is_some_and(|t| {
                t.unsupported.is_empty()
                    && t.fields.iter().all(|f| {
                        f.stored
                            && !f.relation
                            && !f.auto_increment
                            && f.on_validate.is_none()
                            && matches!(f.ty, RtType::Integer | RtType::Text(_))
                    })
            });
        Ok(table_ok
            && engine.object_facts[object].page_type == Some(ir::PageType::List)
            && !engine.events.any_subscriber_of(object)
            && properties_are_plain(&engine, object)
            && trigger_names_are(page, &ROW_TRIGGERS)
            && extensions_are(&engine, page, app)
            && triggers_keep_rows(&engine, object, &triggers))
    }
}

/// The part controls of list page `object` over `table` when every control of the page (and of the extension) is one of the
/// cells', else `None`; the object of the one FactBox part, if there is one, checked too (`part_is`).
fn parts_of(engine: &Engine, table: usize, page: &ir::Page, app: u32) -> Option<Vec<usize>> {
    let mut parts = Vec::new();
    for c in &page.controls {
        let literal = control_props_are_measured(c);
        let fine = match c.kind {
            ir::ControlKind::Repeater => c.binding == ir::Binding::None && c.triggers.is_empty(),
            ir::ControlKind::Field => matches!(c.binding, ir::Binding::Field(_)) && c.triggers.is_empty(),
            ir::ControlKind::Action | ir::ControlKind::ActionGroup => {
                c.binding == ir::Binding::None && c.triggers.iter().all(|(n, _)| n == "onaction")
            }
            ir::ControlKind::Part => {
                let part = c.factbox && c.binding == ir::Binding::None && c.triggers.is_empty();
                part && c.part_page.is_some_and(|p| part_is(engine, p, table, c, app)) && {
                    parts.extend(c.part_page);
                    true
                }
            }
            _ => false,
        };
        if !(fine && literal && c.ext_triggers.is_empty()) {
            return None;
        }
    }
    (parts.len() <= 1).then_some(parts)
}

/// Whether `part` (page `p`) is the FactBox of the cells: a CardPart over `table` with OnAfterGetRecord and OnAfterGetCurrRecord,
/// fields of Rec, no extension, no subscriber, linked by the one field of the primary key of `table`, no view, no provider
/// (corpus-pr2357:page:"PNL LC Part", page:"PNL LC List"/Details).
fn part_is(engine: &Engine, p: usize, table: usize, part: &ir::Control, app: u32) -> bool {
    let o = &engine.program.objects[p];
    let Some(page) = o.page.as_ref() else {
        return false;
    };
    let key = engine.program.objects[table]
        .table
        .as_ref()
        .map(|t| t.keys[0].as_slice());
    let link = part.part_link.as_ref().is_some_and(|l| {
        l.view.is_none()
            && l.provider.is_none()
            && l.consts.is_empty()
            && l.not_blank.is_empty()
            && l.enum_values.is_empty()
            && matches!((l.entries.as_slice(), key), ([ir::LinkEntry::Field(a, b)], Some([k])) if a == k && b == k)
    });
    let controls = page.controls.iter().all(|c| {
        let literal = control_props_are_measured(c);
        let fine = match c.kind {
            ir::ControlKind::Field => matches!(c.binding, ir::Binding::Field(_)),
            _ => false,
        };
        fine && literal && c.triggers.is_empty() && c.ext_triggers.is_empty()
    });
    // The part page says `Editable = false` itself (corpus-pr2357:page:"PNL LC Part" :278) and is of the list's app.
    link && controls
        && o.app == app
        && editable_false(engine, p).unwrap_or(false)
        && matches!(&engine.object_facts[p].page_type, Some(ir::PageType::Other(t)) if t == "cardpart")
        && super::pinned_body::page_table(&engine.program, p) == Some(table)
        && page.extensions.is_empty()
        && page.ext_triggers.is_empty()
        && trigger_names_are(page, &ROW_TRIGGERS)
        && properties_are_plain(engine, p)
        && !engine.events.any_subscriber_of(p)
}

/// The page extensions of `page`: none, or one with OnAfterGetRecord and no other trigger, no subscriber to it and no property of its own.
fn extensions_are(engine: &Engine, page: &ir::Page, app: u32) -> bool {
    match page.extensions.as_slice() {
        [] => page.ext_triggers.is_empty(),
        &[e] => {
            engine.program.objects[e].app == app
                && !engine.events.any_subscriber_of(e)
                && engine.program.objects[e].properties.is_empty()
                && matches!(page.ext_triggers.as_slice(), [(n, o, _)] if n == EXTENSION_TRIGGER && *o == e)
        }
        _ => false,
    }
}

/// Whether the page's own trigger names are exactly `want`.
fn trigger_names_are(page: &ir::Page, want: &[&str]) -> bool {
    let mut have: Vec<&str> = page.triggers.iter().map(|(n, _)| n.as_str()).collect();
    have.sort_unstable();
    have == want
}

/// Whether every property page `object` declares is one of `PROPERTIES`.
fn properties_are_plain(engine: &Engine, object: usize) -> bool {
    engine.program.objects[object]
        .properties
        .iter()
        .all(|(k, _)| PROPERTIES.contains(&k.to_ascii_lowercase().as_str()))
}

/// The control properties of the cells' controls: ApplicationArea on every control, Caption on the action and on the extension's
/// field, each a literal (corpus-pr2357:page:"PNL LC List"/Ping, "PNL LC List Ext Ext"/ExtName). Any other property (Visible,
/// Enabled, Editable, ColumnSpan, ...) is not measured.
fn control_props_are_measured(c: &ir::Control) -> bool {
    c.props
        .iter()
        .all(|(k, v)| matches!(v, ir::PropVal::Lit(_)) && matches!(k.as_str(), "applicationarea" | "caption"))
}

/// Page `object` declares `Editable = false` itself, as every page of the cells does.
fn editable_false(engine: &Engine, object: usize) -> Result<bool, Signal> {
    let named = engine.program.objects[object]
        .properties
        .iter()
        .any(|(k, _)| k.eq_ignore_ascii_case("editable"));
    Ok(named && flag_denied(engine, object, "Editable")?)
}
