//! What the SubPageLink of a part reads from a host row that is new and not stored yet: the row as it started, after the filters
//! stamped it and OnNewRecord ran (`PageState::draft_start`), when a measured action with `RunPageMode = Create` opened the page
//! (corpus-pr3173:"LT CDD Tests"/RunPageModeCreate_Document_TargetLinesPart `lines:OnAfterGetCurrRecord [Order,]`,
//! corpus-pr3173:"LT CDD Tests"/RunPageModeCreate_Document_AllTogether `info:OnAfterGetCurrRecord [H2]`). What
//! the test typed since is not read. Every other new row links the blank value (`Session::link_filters`). On such a page a
//! SetValue also makes a part read again whose link holds a blank value, though the field it set is not in the link
//! (`Session::set_value_rereads_blank_link`). Both rules apply to every measured Create action, the plain one too; a run is
//! flagged `run-object-create-onto-view` only where one of them answers differently than a blank link would (`flag`).

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::value::{RtType, Value};
use al_ir as ir;

use super::{PageState, St, page_of};
use crate::records::same_key;
use crate::{Session, Signal};

/// The new row of the measured Create action that opened `p`, as it started, also after it was stored and while the page
/// stands on it (`Session::on_started_row`). A row the page moved to and a row `New()` started are not measured (al-runner
/// issue 12791).
fn started_row(p: &PageState) -> Option<&Vec<Value>> {
    let measured = p.host.is_none() && !p.draft_from_new && p.create_action_filters.is_some();
    p.draft_start.as_ref().filter(|_| measured)
}

/// Whether the row of `p` is a new host row that is not stored yet.
pub(super) fn unsaved_host(p: &PageState) -> bool {
    p.host.is_none() && p.draft && !p.draft_stored
}

impl Session {
    /// The value the link of part `child` reads from field `field` of page `host`: `None` when the row of `host` is no new,
    /// unsaved host row or links the blank value.
    pub(super) fn started_value(&self, host: &St, child: &St, field: usize) -> Option<Value> {
        let p = host.borrow();
        started_row(&p)
            .filter(|_| unsaved_host(&p) && !child.borrow().links_blank_key)
            .and_then(|row| self.new_row_link_value(host, row, field))
    }

    /// The value a link reads from field `field` of the unsaved row of `host` that started as `started`, by the type of the
    /// field and whether it is in the primary key:
    /// - outside the key, Code and Integer: the value the row started with (corpus-pr3192:"RPM Create Part Link"/NC_0, NI_0);
    /// - Integer in the key: the value the row holds, a typed one too (corpus-pr3192:"RPM Create Part Key Start"/I_R, I_T);
    /// - Option or Enum in the key: the value the row started with, while nothing else was typed
    ///   (corpus-pr3173:"LT CDD Tests"/RunPageModeCreate_Document_TargetLinesPart);
    /// - Code in the key: blank, though OnNewRecord set it (corpus-pr3192:"RPM Create Part Key Start"/C_R). So does every type
    ///   that is not measured.
    fn new_row_link_value(&self, host: &St, started: &[Value], field: usize) -> Option<Value> {
        let engine = self.engine();
        let rec = self.page_rec(host);
        let rec = rec.borrow();
        let table = engine.program.objects[rec.table as usize].table.as_ref()?;
        let (start, held) = (&started[field], &rec.fields[field]);
        match (&table.fields[field].ty, table.keys[0].contains(&field)) {
            (RtType::Code(_) | RtType::Integer, false) => Some(start.clone()),
            (RtType::Integer, true) => Some(held.clone()),
            (RtType::Option(_) | RtType::Enum(_), true) => {
                Self::same_values(std::slice::from_ref(start), std::slice::from_ref(held)).then(|| start.clone())
            }
            _ => None,
        }
    }

    /// Links part `child` (control `control` of `host`) to the blank key from here on, as a part of every other new row, and
    /// reads its rows again: a call no cell serves on the rows of the started values (`call_keeps_started_rows`).
    pub(super) fn link_blank_key(&mut self, host: &St, control: usize, child: &St) -> Result<(), Signal> {
        child.borrow_mut().links_blank_key = true;
        self.sync_part(host, control, child)
    }

    /// Whether the link of the part `control` of `host` reads host fields and each had a value other than blank when the new row
    /// of `host` started: the rows the part shows are not those of the blank key.
    pub(super) fn links_started_values(&self, host: &St, control: usize) -> bool {
        flag(self.all_link_values(host, control, true).unwrap_or(false))
    }

    /// Whether part `part` is a FactBox that shows the rows of the values its new, unsaved host started with, before anything
    /// was typed: `Editable()` of its fields is false (corpus-pr3192:"RPM Create Part First Call"/FEDB, FEDE, LEDB, LEDE; the
    /// content part of DEDB and DEDE says true).
    pub(super) fn started_factbox_field_read_only(&self, part: &St) -> bool {
        let host = part.borrow().host.as_ref().and_then(|(h, c)| Some((h.upgrade()?, *c)));
        let Some((host, control)) = host else {
            return false;
        };
        let untyped = {
            let p = host.borrow();
            unsaved_host(&p) && !p.dirty
        };
        untyped
            && page_of(&self.engine(), &host).controls[control].factbox
            && !self.extension_chain_part(&host, control)
            && self.links_started_values(&host, control)
    }

    /// The value a part's link takes from the started row (`started_value`) of a host of table `table`, flagged where it is not
    /// the blank value.
    pub(super) fn link_started_value(&self, table: usize, field: usize, value: Value) -> Value {
        let blank = self.engine().program.objects[table]
            .table
            .as_ref()
            .is_some_and(|t| is_blank(&value, &t.fields[field].ty));
        flag(!blank);
        value
    }

    /// Whether a SetValue on the new row of `host` makes the part `control` read again though the field it set is not in the
    /// part's link: the part links a blank value. A part whose link values are all set reads only when one of them changes
    /// (corpus-pr3173:"LT CDD Tests"/RunPageModeCreate_Document_AllTogetherSetValue: after `page:OnValidate` three `lines:OnAfterGetCurrRecord`).
    pub(super) fn set_value_rereads_blank_link(&self, host: &St, control: usize) -> bool {
        flag(
            self.all_link_values(host, control, false)
                .is_some_and(|all_set| !all_set),
        )
    }

    /// Notes the key of the new row of `st` once it is stored (`PageState::created_row_key`).
    pub(super) fn note_created_row(&mut self, st: &St) {
        if started_row(&st.borrow()).is_some() && st.borrow().created_row_key.is_none() {
            let key = self.row_key(&self.page_rec(st)).ok();
            st.borrow_mut().created_row_key = key;
        }
    }

    /// Whether the stored row the page shows is the one its Create action started.
    fn on_started_row(&self, st: &St, p: &PageState) -> bool {
        p.created_row_key
            .as_ref()
            .zip(self.row_key(&self.page_rec(st)).ok())
            .is_some_and(|(noted, shown)| same_key(noted, &shown))
    }

    /// Whether every host field the link of the part `control` reads is other than blank, in the row as it started or, with
    /// `started` false and the row stored, in the row the page shows. `None`: a part that links no host field, one linked through
    /// a Provider or to the blank key (`link_blank_key`), or a page no measured Create action opened.
    fn all_link_values(&self, host: &St, control: usize, started: bool) -> Option<bool> {
        let engine = self.engine();
        let p = host.borrow();
        let started_row = started_row(&p)?;
        let link = page_of(&engine, host).controls[control].part_link.as_ref()?;
        let blank_key = p
            .parts
            .iter()
            .any(|(c, part)| *c == control && part.borrow().links_blank_key);
        if blank_key || (!p.draft && !self.on_started_row(host, &p)) {
            return None;
        }
        let rec = self.page_rec(host);
        let rec = rec.borrow();
        let table = engine.program.objects[rec.table as usize].table.as_ref()?;
        let fields: Vec<usize> = link.entries.iter().filter_map(ir::LinkEntry::host_field).collect();
        if link.provider.is_some() || fields.is_empty() {
            return None;
        }
        let shown = !started && !unsaved_host(&p);
        Some(fields.iter().all(|&f| {
            let value = if shown {
                Some(rec.fields[f].clone())
            } else {
                self.new_row_link_value(host, started_row, f)
            };
            value.is_some_and(|value| !is_blank(&value, &table.fields[f].ty))
        }))
    }
}

/// Whether BC serves call `m` on the rows of the values the new row started with, on a part of a host of type `host`
/// (`factbox`: the part is in its `area(FactBoxes)`). Every other call links the blank key again (`link_blank_key`).
/// - All parts: a field read, AssertEquals, Caption, Previous, Visible, Enabled, Editable (corpus-pr3192:"RPM Create Part First
///   Call", the D, F and L cells).
/// - Parts of a Document or a Card: First, Next, New, DrillDown, Lookup, AssistEdit and an action
///   (corpus-pr3192:"RPM Create Part Other Calls"/DDDB, DACB, FACB).
/// - Content parts of a Document or a Card: Last, SetValue and a filter too (same codeunit, DLAB, DSVB). Not GoToKey, which reads
///   the rows in another order than al-runner (DGKE); a FactBox part differs in Last and SetValue as well (FLAB, FSVB).
pub(super) fn call_keeps_started_rows(
    host: Option<&ir::PageType>,
    factbox: bool,
    m: PageMethod,
    field_read: bool,
) -> bool {
    use PageMethod as M;
    let read = field_read
        || matches!(
            m,
            M::AssertEquals | M::Caption | M::Previous | M::Visible | M::Enabled | M::Editable
        );
    if !matches!(host, Some(ir::PageType::Document | ir::PageType::Card)) {
        return read;
    }
    read || matches!(
        m,
        M::First | M::Next | M::New | M::DrillDown | M::Lookup | M::AssistEdit | M::Invoke
    ) || (!factbox && matches!(m, M::Last | M::SetValue | M::Value | M::Filter))
}

fn is_blank(value: &Value, ty: &RtType) -> bool {
    Session::same_values(std::slice::from_ref(value), &[Value::default_for(ty)])
}

/// `changed`, flagged when true: the measured Create action's rule then answers differently than the blank link of a new row.
fn flag(changed: bool) -> bool {
    if changed {
        assume(Assumption::RunObjectCreateOntoView);
    }
    changed
}
