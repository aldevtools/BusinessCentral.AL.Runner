//! The hosts, besides the plain Card, on which the first-row rule of `first_row_which.rs` asks a part's first find `=>`.
//!
//! The rule is one: a part whose OnOpenPage left Rec on the first row of its view is asked `=>`. This module only says on
//! which further hosts a cell measured it, each with the host on a row and opened with OpenView:
//! - a Document or a ListPlus (corpus PR 2107 NoRowHostNeighbors.al, codeunit "LT NRH Tests":
//!   DocHostRow_OpenView_SelfFilledPart, ListPlusHostRow_OpenView_SelfFilledPart; corpus PR 2151 NoRowHostNeighborsMore.al,
//!   codeunit "LT NRX Tests": FirstOpen_DocHostRow_OpenView_SelfFilledPart, FirstOpen_ListPlusHostRow_OpenView_SelfFilledPart);
//!   on the Document also a part with OnAfterGetCurrRecord (DocHostRow_OpenView_CurrRecordPart_ThenSetFilter);
//! - a Card whose OnAfterGetRecord asks the part's `CurrPage.Update(false)` (corpus PR 2072 OpenFirstRowWhich.al, codeunit
//!   "LT OFR Tests": HostUpdatesPart_OpenView_PartFirstRow). The second read is `part_find_again_at_open.rs`'s.
//!
//! The part layouts, and system parts, control add-ins and other non-part controls on the host, are measured on a Document,
//! a ListPlus and the second open of the updating Card (the cells `UpdateCard_*`, corpus PR 3285 OpenFirstRowHostShapes.al, codeunit "LT PHS Tests": :45, :73, :87, :101, :115, :129,
//! :143, :381; on a ListPlus :157, :185, :199, :213, :227, :241, :255, :395).
//!
//! The cells have one part, temporary and unfiltered, Rec the stored row and a find with the Which. Every other shape on
//! these hosts keeps main's `=><`. Entry point: `Session::first_row_route`.

use super::first_row_which::{ADD_PROCEDURE, FirstPart, application_area, no_extension_change};
use super::*;
use crate::pages::pinned_body::{Callees, Names, procedure_line, routine_text};
use al_ir::PageType;

/// The host's OnAfterGetRecord and the part's procedure it calls (pages 68782 "LT OFR Host Update", 68773 "LT OFR Part").
const ASKS_PART: &str = "begin CurrPage.«C».«M»(); end";
const UPDATE_PROCEDURE: &str =
    "procedure «M»(): var «V»: Codeunit \"«L»\"; begin «V».Add('«a»'); CurrPage.Update(false); end";

/// How widely the first-row rule is measured on the route of an open.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum FirstRowRoute {
    /// A List of its own, or a part of a plain Card: every shape `first_row_which.rs` names.
    Plain,
    /// A part of a host of this module: only the shape of its cells.
    OtherHost,
}

impl Session {
    /// The measured route the open of `st` takes, if any.
    pub(super) fn first_row_route(&self, st: &St) -> Option<FirstRowRoute> {
        let current = self.declares(st, "onaftergetcurrrecord");
        if !current && self.first_row_route_measured(st) {
            return Some(FirstRowRoute::Plain);
        }
        self.other_host_measured(st, current)
            .then_some(FirstRowRoute::OtherHost)
    }

    /// Part `st` (`current`: with OnAfterGetCurrRecord) is the only part of a host of this module, on its first fill.
    fn other_host_measured(&self, st: &St, current: bool) -> bool {
        let Some((host, control)) = st.borrow().host.clone() else {
            return false;
        };
        let Some(host) = host.upgrade() else { return false };
        if !self.is_only_part_of_its_host(st) || !self.part_first_fill_measured(st, &host) {
            return false;
        }
        let object = host.borrow().object as usize;
        let part = st.borrow().object as usize;
        let program = &self.engine.program;
        let properties_plain = [object, part].iter().all(|&o| self.plain_properties(o));
        let factbox = program.objects[object]
            .page
            .as_ref()
            .is_none_or(|p| p.controls[control].factbox);
        let Some(table) = self.object_source_table(part) else {
            return false;
        };
        // The part's OnOpenPage asked at most `CurrPage.Update(false)`: no cell saves there.
        let saves = st.borrow().saving_update_asked || st.borrow().save_record_called;
        if !properties_plain
            || factbox
            || saves
            || !self.page_rec(st).borrow().temporary
            || !self.part_layout_measured(part, table)
        {
            return false;
        }
        let first = FirstPart { temporary: true, table };
        let host_is = |after_get: &dyn Fn(usize) -> bool| self.host_measured(object, control, first, after_get);
        match &self.engine.object_facts[object].page_type {
            Some(PageType::Card) => {
                !current && st.borrow().asked_before_first_read && host_is(&|r| self.asks_part_update(object, r, part))
            }
            Some(PageType::ListPlus) => !current && host_is(&|_| false),
            Some(PageType::Document) => host_is(&|_| false),
            _ => false,
        }
    }

    /// Part page `object` over `table` has the layout of a measured part (corpus PR 3285 OpenFirstRowHostShapesParts.al):
    /// one repeater, and in it fields of Rec or the pinned expression (a stored Text field of Rec plus a literal), each
    /// at most hidden by `Visible = false`, with at most an OnValidate, which no fill runs.A part with no repeater is asked `=`, which is not served here.
    fn part_layout_measured(&self, object: usize, table: usize) -> bool {
        use al_ir::{Binding, ControlKind, PropVal};
        /// `field(CalcCtl; Rec.Name + 'x')`.
        const EXPRESSION: &str = "begin exit((Rec.\"«F»\" + '«a»')); end";
        let program = &self.engine.program;
        let Some(page) = program.objects[object].page.as_ref() else {
            return false;
        };
        let repeaters: Vec<usize> = (0..page.controls.len())
            .filter(|&i| page.controls[i].kind == ControlKind::Repeater)
            .collect();
        let &[repeater] = repeaters.as_slice() else {
            return false;
        };
        // The cells' field is a stored Text field: no other type was measured.
        let stored_text = |name: &str| {
            let fields = program.objects[table].table.as_ref().map(|t| &t.fields);
            fields.is_some_and(|all| {
                all.iter().any(|f| {
                    f.name.eq_ignore_ascii_case(name)
                        && f.stored
                        && f.calc.is_none()
                        && matches!(f.ty, al_builtins::value::RtType::Text(_))
                })
            })
        };
        let expression = |r: usize| {
            let mut called = Callees::new();
            let text = routine_text(program, object, r, &mut called);
            let mut names = Names::default();
            called.is_empty()
                && text.is_some_and(|t| names.line_is(&t, EXPRESSION))
                && names.bound('F').is_some_and(stored_text)
        };
        let shown_or_hidden = |p: &(String, PropVal)| {
            application_area(p)
                || (p.0 == "visible" && matches!(&p.1, PropVal::Lit(v) if v.eq_ignore_ascii_case("false")))
        };
        page.dropped_parts == 0
            && page.controls.iter().all(|c| {
                no_extension_change(c)
                    && match c.kind {
                        ControlKind::Repeater => {
                            c.parent.is_none() && c.triggers.is_empty() && c.props.iter().all(application_area)
                        }
                        ControlKind::Field => {
                            c.parent == Some(repeater)
                                && c.triggers.iter().all(|(n, _)| n == "onvalidate")
                                && c.props.iter().all(shown_or_hidden)
                                && match c.binding {
                                    Binding::Expr(r) => expression(r),
                                    _ => self.binds_a_stored_field(table, c),
                                }
                        }
                        _ => false,
                    }
            })
    }

    /// Page `object` declares no property but the plain ones and SourceTableTemporary.
    pub(super) fn plain_properties(&self, object: usize) -> bool {
        self.engine.program.objects[object].properties.iter().all(|(k, _)| {
            let k = k.to_ascii_lowercase();
            crate::pages::pinned_shape::PLAIN_PROPERTIES.contains(&k.as_str()) || k == "sourcetabletemporary"
        })
    }

    /// Routine `r` of host `object` only calls a procedure of page `part` that logs a text and asks `CurrPage.Update(false)`.
    fn asks_part_update(&self, object: usize, r: usize, part: usize) -> bool {
        let program = &self.engine.program;
        let mut names = Names::default();
        let mut called = Callees::new();
        let host_reads = routine_text(program, object, r, &mut called).is_some_and(|t| names.line_is(&t, ASKS_PART));
        let &[(page, procedure)] = called.as_slice() else {
            return false;
        };
        let mut inner = Callees::new();
        let part_reads = host_reads
            && page == part
            && procedure_line(program, page, procedure, &mut inner)
                .is_some_and(|t| names.line_is(&t, UPDATE_PROCEDURE));
        let &[(log, add)] = inner.as_slice() else {
            return false;
        };
        let mut none = Callees::new();
        part_reads
            && !self.engine.events.any_subscriber_of(log)
            && procedure_line(program, log, add, &mut none).is_some_and(|t| t == ADD_PROCEDURE)
            && none.is_empty()
    }
}
