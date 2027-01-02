//! What the SubPageLink of a part reads from a host row that is new and not stored yet: the values the row holds, after the
//! filters stamped it, OnNewRecord ran (`PageState::draft_start`) and the test typed, when a measured action with
//! `RunPageMode = Create` opened the page
//! (corpus-pr3173:"LT CDD Tests"/RunPageModeCreate_Document_TargetLinesPart `lines:OnAfterGetCurrRecord [Order,]`,
//! corpus-pr3173:"LT CDD Tests"/RunPageModeCreate_Document_AllTogether `info:OnAfterGetCurrRecord [H2]`), and which calls on
//! such a part store the host first (`Session::call_on_started_part`) and how a move of such a part lands
//! (`Session::started_part_move`).
//! Every other new row links the blank value (`Session::link_filters`). On such a page a
//! SetValue also makes a part read again whose link holds a blank value, though the field it set is not in the link
//! (`Session::set_value_rereads_blank_link`). Both rules apply to every measured Create action, the plain one too; a run is
//! flagged `run-object-create-onto-view` only where one of them answers differently than a blank link would (`flag`).

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};
use al_ir as ir;
use std::cell::RefCell;
use std::rc::Rc;

use super::{Cursor, PageState, St, page_of, unsupported};
use crate::records::same_key;
use crate::{Session, Signal};

/// Which step asks for a save of the page's row (`save_row_by`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum SaveStep {
    /// An action runs next.
    Action,
    /// Code of a FactBox saves the edit this module leaves pending (`explicit_save_step`).
    KeptEdit,
    /// Close, a move and every other step.
    Other,
}

/// The new row of the measured Create action that opened `p`, as it started, also after it was stored and while the page
/// stands on it (`Session::on_started_row`). A row the page moved to and a row `New()` started are not measured (al-runner
/// issue 12791).
fn started_row(p: &PageState) -> Option<&Vec<Value>> {
    let measured = p.host.is_none() && !p.draft_from_new && p.create_action_filters.is_some();
    p.draft_start.as_ref().filter(|_| measured)
}

/// Where a part stands that shows the rows of the values its Create host holds.
#[derive(Clone, Copy, PartialEq, Eq)]
enum StartedPart {
    Content,
    FactBox,
}

/// Whether the row of `p` is a new host row that is not stored yet.
pub(super) fn unsaved_host(p: &PageState) -> bool {
    p.host.is_none() && p.draft && !p.draft_stored
}

impl Session {
    /// The value the link of part `child` reads from field `field` of page `host`: `None` when the row of `host` is no new,
    /// unsaved host row or links the blank value.
    pub(super) fn started_value(&self, host: &St, child: &St, field: usize) -> Option<Value> {
        let control = child.borrow().host.as_ref().map(|(_, c)| *c)?;
        let p = host.borrow();
        started_row(&p)
            .filter(|_| unsaved_host(&p) && self.part_place_measured(host, control))
            .and_then(|row| self.new_row_link_value(host, row, field))
    }

    /// The value a link reads from field `field` of the unsaved row of `host` that started as `started`, by the type of the
    /// field and whether it is in the primary key:
    /// - outside the key, Code and Integer: the value the row holds (corpus-pr3192:"RPM Create Part Link"/NC_0, NI_0), a typed
    ///   one too (corpus-pr3214:"RPM Create Part Typed Later"/H_D_H2, H_F_H2);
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
            (RtType::Code(_), false) | (RtType::Integer, _) => Some(held.clone()),
            (RtType::Option(_) | RtType::Enum(_), true) => {
                Self::same_values(std::slice::from_ref(start), std::slice::from_ref(held)).then(|| start.clone())
            }
            _ => None,
        }
    }

    /// Whether the part `control` of `host` is where the part calls are measured: a part in the FactBoxes of any host, or a
    /// content part of a Document or Card host. Every other part links the blank value, as on any other new row.
    fn part_place_measured(&self, host: &St, control: usize) -> bool {
        page_of(&self.engine(), host).controls[control].factbox
            || matches!(
                self.engine.object_facts[host.borrow().object as usize].page_type,
                Some(ir::PageType::Document | ir::PageType::Card)
            )
    }

    /// A test call reaches part `child`, whose linked host fields are all set, of a page a measured Create action opened, while
    /// the host is new or edited and not stored. A content part stores the host first, whatever the call; a part in the
    /// FactBoxes only at a write (`writes`, a SetValue) and at an action
    /// (corpus-pr3192:"RPM Create Part First Call", corpus-pr3192:"RPM Create Part Other Calls" and
    /// corpus-pr3214:"RPM Create Part Typed Later"). It does so at a later call too, and after something was typed into the
    /// host. `Ok(true)`: the call was handled here; `Ok(false)`: another part, or a stored host whose edit the call saves.
    pub(super) fn call_on_started_part(
        &mut self,
        host: &St,
        child: &St,
        m: PageMethod,
        writes: bool,
    ) -> Result<bool, Signal> {
        let control = child.borrow().host.as_ref().map(|(_, c)| *c);
        let Some(control) = control else { return Ok(false) };
        let open = {
            let h = host.borrow();
            h.open && h.cursor != Cursor::None && !h.part_insert_swallowed
        };
        if !open || !self.all_link_values(host, control, false).unwrap_or(false) {
            return Ok(false);
        }
        let stores = self.part_call_stores_host(host, control, writes || m == PageMethod::Invoke);
        let text_link = writes && self.links_text_key(host, control, child)?;
        // A CardPart that shows a stored row has cells for the edit a write under a text-key link leaves pending, as a list
        // part has (corpus-pr3246:"RPM Create Part Card Write").
        let other_factbox =
            text_link && page_of(&self.engine(), host).controls[control].factbox && !self.is_list(child);
        let card_part_row = other_factbox
            && self.page_type(child) == Some(&ir::PageType::from_text("cardpart"))
            && self.view_has_rows(child)?;
        if !unsaved_host(&host.borrow()) {
            let host_edited = host.borrow().dirty;
            // The value typed into the host stored it, and its edit is still pending
            // (corpus-pr3246:"RPM Create Part Card Write"/HostFirstThenWrite).
            if card_part_row && host_edited {
                child.borrow_mut().write_into_blank_link = flag(true);
            }
            // A call passed on answers as any other part; a FactBox call kept here does too, unless the host holds an edit
            // that a part call would save.
            flag(!stores && host_edited);
            return Ok(!stores);
        }
        // No cell has another page type, or a write that inserts a line.
        if other_factbox && !card_part_row {
            return unsupported(super::draft::BLANK_LINK_PART_LINE);
        }
        flag(true);
        let content = self.part_call_stores_host(host, control, false);
        self.note_blank_key_part_call(host, m, writes, content);
        if stores {
            if text_link {
                child.borrow_mut().write_into_blank_link = true;
            }
            return self.insert_new_host_for_part(host, m, true, false);
        }
        // The host stays unsaved and takes its key next, also while another part shows rows of the blank key.
        host.borrow_mut().new_host_part_rows = false;
        Ok(true)
    }

    /// Whether the table of part `child` holds a row inside the filters its link gave it.
    fn view_has_rows(&mut self, child: &St) -> Result<bool, Signal> {
        let probe = self.page_rec(child).borrow().working_copy();
        let empty = self.record_op(RecordOp::IsEmpty, &Rc::new(RefCell::new(probe)), &mut [])?;
        Ok(matches!(empty, Value::Boolean(false)))
    }

    /// Whether the link of the part `control` sets a Code or Text field of the primary key of `child`'s table from a host field:
    /// a new host links it blank, so a write that inserts a line is refused (`draft.rs` `insert_draft_row`).
    fn links_text_key(&mut self, host: &St, control: usize, child: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let rec = self.page_rec(child);
        let table = self.table(&rec)?;
        let link = page_of(&engine, host).controls[control].part_link.as_ref();
        Ok(link.is_some_and(|l| {
            l.entries.iter().any(|e| {
                matches!(e, ir::LinkEntry::Field(f, _) if table.keys[0].contains(f)
                    && matches!(table.fields[*f].ty, RtType::Code(_) | RtType::Text(_)))
            })
        }))
    }

    fn part_call_stores_host(&self, host: &St, control: usize, write_or_action: bool) -> bool {
        write_or_action || !page_of(&self.engine(), host).controls[control].factbox
    }

    /// Whether part `child` is a FactBox that `call_on_started_part` answers for: its New() and its moves store nothing of the
    /// host, and its writes stored it already.
    pub(super) fn started_factbox(&self, child: &St) -> bool {
        flag(self.started_part(child) == Some(StartedPart::FactBox))
    }

    /// Whether `child` is such a FactBox and a stored row of it holds an edit: `save_row_by` leaves it pending. A SetValue on a
    /// host field outside the key and the part's link neither saves it nor reads the part, and a later action stores it
    /// (corpus-pr3214:"RPM Create Part Typed Later"/X_F_HM, X_F_HMAC).
    pub(super) fn holds_kept_edit(&self, child: &St) -> bool {
        let edited = {
            let c = child.borrow();
            c.open && c.dirty && !c.draft
        };
        edited && self.keeps_edit(child)
    }

    /// Whether Close and a move leave the edit of a stored row of part `child` pending: such a FactBox that is a list part, or
    /// a CardPart whose write stored the host (`written_card_part`). On another part the edit is saved as on any other page.
    pub(super) fn keeps_edit(&self, child: &St) -> bool {
        (self.is_list(child) || self.written_card_part(child)) && self.started_factbox(child)
    }

    /// Whether a test write into part `child`, a CardPart in the FactBoxes, stored its Create host: the edit shows in the part
    /// and Close drops it (corpus-pr3246:"RPM Create Part Card Write").
    fn written_card_part(&self, child: &St) -> bool {
        child.borrow().write_into_blank_link && !self.is_list(child)
    }

    /// The cells of `written_card_part` have only field reads and writes of that part, and Close, after the write. Any other
    /// client call on the page or a part of it, and a save or an update from page code, refuse.
    pub(super) fn refuse_after_card_part_write(&self, st: &St, method: PageOp, control: bool) -> Result<(), Signal> {
        let host = Self::root_page(st);
        if host.borrow().create_action_filters.is_none() || !host.borrow().open {
            return Ok(());
        }
        let m = method.method();
        let on_written = self.written_card_part(st);
        let measured = match method.recv() {
            PageRecv::Page => !matches!(m, PageMethod::Update | PageMethod::SaveRecord),
            _ if control => on_written && (Self::field_read(m) || m == PageMethod::SetValue),
            _ => m == PageMethod::Close,
        };
        if measured || !host.borrow().parts.iter().any(|(_, c)| self.written_card_part(c)) {
            return Ok(());
        }
        unsupported(format!(
            "{m} after a write into a CardPart FactBox of a page opened with RunPageMode = Create (not measured)"
        ))
    }

    /// Runs a validate trigger of a control of page `st`: its own OnValidate, or OnBeforeValidate or OnAfterValidate of a page
    /// extension. `explicit_save_step` reads it as the code that asks a save. `part_code` is false for an extension trigger
    /// on a control not bound to a field of Rec: no cell measures a save of a part from it.
    pub(super) fn as_validate_trigger<T>(&mut self, st: &St, part_code: bool, code: impl FnOnce(&mut Self) -> T) -> T {
        let outer = st.borrow_mut().validate_trigger.replace(part_code);
        let result = code(self);
        st.borrow_mut().validate_trigger = outer;
        result
    }

    /// What `CurrPage.SaveRecord` and `CurrPage.Update(true)` ask of the save. Called by such a FactBox from its OnValidate,
    /// also a page variable control's, they store the edit that Close and a move leave pending; OnModifyRecord then sees as
    /// xRec the row the running SetValue found (corpus-pr3214:"RPM Create Part Typed Later"/C_Save_CL, C_Save_NX, C_UpdT_CL,
    /// C_UpdT_NX, C_Upd_CL, C_N_ExtraSave, C_N_VarSave, C_N_VarUpdT). The same from OnBeforeValidate or OnAfterValidate of
    /// its page extension on a control of Rec, also after a test write into the part (assumption
    /// `run-object-create-onto-view`, corpus-pr3246:"RPM Part Save From Ext"/A_NBS to B_OAT). Called by a validate trigger
    /// of a host control they store nothing
    /// (corpus-pr3214:"RPM Create Part Typed Later"/C_N_HostPartSave, C_N_HostPartUpdT;
    /// corpus-pr3246:"RPM Part Save From Ext"/H_NBS to H_OAT).
    ///
    /// A save from other code of the part (lookup, drilldown, action) is measured by no cell. It stores as it did before this
    /// rule, but not after a test write into a blank key link (`write_into_blank_link`): the test was refused at that write
    /// before, so it keeps that refusal.
    pub(super) fn explicit_save_step(&mut self, st: &St) -> Result<SaveStep, Signal> {
        let on_row = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft
        };
        // A page without a source table has no Rec to compare; the save does nothing there.
        if !on_row || !self.has_source(st) {
            return Ok(SaveStep::Other);
        }
        let now = self.page_rec(st).borrow().fields.to_vec();
        if Self::same_values(&now, &self.page_xrec_fields(st)) || !self.keeps_edit(st) {
            return Ok(SaveStep::Other);
        }
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let by_host = host.is_some_and(|h| h.borrow().validate_trigger.is_some());
        let own = st.borrow().validate_trigger == Some(true);
        if by_host && !own {
            return Ok(SaveStep::Other);
        }
        if own {
            self.set_xrec_fields(st, Self::validate_step_before(st).unwrap_or(now));
        } else if st.borrow().write_into_blank_link {
            return unsupported(super::draft::BLANK_LINK_PART_LINE);
        }
        Ok(SaveStep::KeptEdit)
    }

    /// Where part `child` stands on its host, when `call_on_started_part` answers for it.
    fn started_part(&self, child: &St) -> Option<StartedPart> {
        let (host, control) = child
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| Some((h.upgrade()?, *c)))?;
        self.all_link_values(&host, control, false)?.then(|| {
            if page_of(&self.engine(), &host).controls[control].factbox {
                StartedPart::FactBox
            } else {
                StartedPart::Content
            }
        })
    }

    /// Whether the cells of `started_part_move` have part `child`: its link has one entry, its Rec is not temporary and the
    /// test set no filter on it. Every other part moves as any other part.
    fn part_move_measured(&self, child: &St) -> bool {
        let host = child.borrow().host.as_ref().and_then(|(h, c)| Some((h.upgrade()?, *c)));
        let Some((host, control)) = host else { return false };
        let link = page_of(&self.engine(), &host).controls[control]
            .part_link
            .as_ref()
            .map(|l| l.entries.len());
        link == Some(1) && child.borrow().test_filters.is_empty() && !self.page_rec(child).borrow().temporary
    }

    /// A move of part `st`, whose whole view the client holds, onto a row it holds; `want` is the key of a GoToKey. `None`: not
    /// such a part, or a move no cell has, which goes the way of any other part.
    ///
    /// - First on the first row reads and saves nothing, also while that row holds a typed value
    ///   (corpus-pr3214:"RPM Create Part Typed Later"/H_D_SV, H_F_SV).
    /// - First off the untouched line New() started, and GoToKey onto another row, read the row twice and run
    ///   OnAfterGetCurrRecord (corpus-pr3214:"RPM Create Part Typed Later"/H_D_NW, S_F_NW, S_F_GK).
    /// - Last on a part in the FactBoxes does the same: it is not editable, so it has no blank line to pass
    ///   (corpus-pr3214:"RPM Create Part Typed Later"/S_F_LA, S_L_LA). A content part passes it (`part_last_first`).
    /// - Next on the last row of a FactBox answers No and reads nothing (corpus-pr3214:"RPM Create Part Typed Later"/X_F_NN,
    ///   X_L_NN, X_F_UN, U_F_SVNX).
    pub(super) fn started_part_move(
        &mut self,
        st: &St,
        how: PageMethod,
        want: Option<&[Value]>,
    ) -> Result<Option<bool>, Signal> {
        let Some(part) = self
            .started_part(st)
            .filter(|_| self.part_view_held(st) && self.part_move_measured(st))
        else {
            return Ok(None);
        };
        let now = self.row_key(&self.page_rec(st))?;
        let (on_row, off_new_line, dirty, held, target) = {
            let s = st.borrow();
            let at = |key: &[Value]| s.window.iter().position(|w| same_key(&w.key, key));
            (
                (s.cursor == Cursor::Row && !s.draft).then(|| at(&now)).flatten(),
                s.draft && s.draft_from_new && how == PageMethod::First,
                s.dirty,
                s.window.len(),
                want.and_then(at),
            )
        };
        let target = match how {
            PageMethod::First if held > 0 => 0,
            PageMethod::Last if part == StartedPart::FactBox && held > 0 => held - 1,
            PageMethod::Next if part == StartedPart::FactBox && held > 0 && on_row == Some(held - 1) => {
                return Ok(flag(true).then_some(false));
            }
            PageMethod::GoToKey => match target {
                Some(target) => target,
                None => return Ok(None),
            },
            _ => return Ok(None),
        };
        if on_row == Some(target) {
            // A clean row goes the way of any other part, which reads nothing either and is not flagged.
            return Ok((how == PageMethod::First && dirty && flag(true)).then_some(true));
        }
        if (dirty && part == StartedPart::Content) || (on_row.is_none() && !off_new_line) {
            return Ok(None);
        }
        flag(true);
        let before = self.xrec_before_move(st);
        {
            let mut s = st.borrow_mut();
            s.take_after_new();
            s.cursor = Cursor::Row;
            s.draft = false;
            // The move drops what a SetValue left unsaved on the row it leaves.
            s.dirty = false;
        }
        self.read_client_row_from(st, target, false, before)?;
        Ok(Some(true))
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
    pub(super) fn on_started_row(&self, st: &St, p: &PageState) -> bool {
        p.created_row_key
            .as_ref()
            .zip(self.row_key(&self.page_rec(st)).ok())
            .is_some_and(|(noted, shown)| same_key(noted, &shown))
    }

    /// Whether every host field the link of the part `control` reads is other than blank, in the row as it started or, with
    /// `started` false and the row stored, in the row the page shows. `None`: a part that links no host field, one linked through
    /// a Provider, a place no cell measures (`part_place_measured`), or a page no measured Create action opened.
    pub(super) fn all_link_values(&self, host: &St, control: usize, started: bool) -> Option<bool> {
        let engine = self.engine();
        let p = host.borrow();
        let started_row = started_row(&p)?;
        let link = page_of(&engine, host).controls[control].part_link.as_ref()?;
        if !self.part_place_measured(host, control) || (!p.draft && !self.on_started_row(host, &p)) {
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
