use super::super::blank_record::{Cause, NoRow};
use super::super::part_held_row::HeldXRec;
use super::first_row_which::Forward;
use super::*;
use al_builtins::record_op::RecordOp;

/// How `land_on_new_line_staged` ended.
pub(in crate::pages) enum Landing {
    Done,
    /// A stamped key value failed its validation, before OnNewRecord ran.
    StampFailed(Box<al_builtins::native::AlError>),
    /// The page's OnNewRecord trigger raised.
    NewRecordFailed(Box<al_builtins::native::AlError>),
    /// An OnNewRecordEvent subscriber raised.
    NewRecordEventFailed(Box<al_builtins::native::AlError>),
}

/// A page before its landing on a new line (`Session::undo_landing`).
pub(in crate::pages) struct BeforeLanding {
    /// The variables of the page and of its extensions; Rec and xRec are among the page's.
    globals: Vec<(Rc<RefCell<al_builtins::value::Instance>>, Vec<Value>)>,
    line: (Cursor, bool, bool, NewLineEntry),
    lower_key: Option<Vec<Value>>,
}

/// `v`, a record as a copy of its own.
fn record_copied(v: &Value) -> Value {
    match v {
        Value::Record(r) => Value::Record(Rc::new(RefCell::new(r.borrow().working_copy()))),
        v => v.clone(),
    }
}

/// The xRec a landing on a new line validates its stamped key values with.
#[derive(Clone, Copy)]
pub(in crate::pages) enum StampXRec<'a> {
    /// The line as stamped; a blank record on a part whose xRec is blank.
    OfPage,
    /// A blank record, the values in primary key order: a top-level page, only the cells of `empty_view_open.rs`.
    EmptyViewCell,
    /// A blank record, the values of `blank_record_stamps` in primary key order (`blank_record_filters.rs`).
    BlankRecord,
    /// The row a part on its untouched blank line holds (`part_held_row.rs` `stamp_links_on_blank_line`).
    Held(&'a HeldXRec),
}

impl Session {
    /// Whether the page carries the blank line past its data: an editable,
    /// insert-allowed repeater opened with OpenEdit (corpus
    /// corpus:"Test Page New Row Line Tests", gating arms).
    pub(in crate::pages) fn offers_new_line(&mut self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let has_repeater = page.controls.iter().any(|c| c.kind == ir::ControlKind::Repeater);
        let props = &engine.program.objects[object].properties;
        let prop_false = |n: &str| {
            props
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case(n) && v.trim().eq_ignore_ascii_case("false"))
        };
        // A tree shows no blank line, opened by Page.Run, Page.RunModal or a Page variable (corpus:"LT AH Tree Tests"/Tree_ThroughPageRun,
        // corpus:"LT AH Tree Tests"/Tree_ThroughPageVariableRun, corpus:"LT AH Tree Tests"/Tree_ThroughPageVariableRunModal, corpus:"LT AH Tree Tests"/Tree_ThroughPageRunModal `rows_initial = T1 T5`).
        let tree = self.tree_indentation(st).is_some();
        // A Worksheet over a temporary source carries it opened with OpenView too: Next from its last row answers true on the
        // blank line (corpus:"LT QR Moved Tests" QR_TempWs_OpenView_NoMove `next` `Yes|`, `next log`
        // `C:;`, _FindLast, _RangeFindLast, _GetOutsideRange, QR_TempWsNext_OpenView_NoMove, writer Y57).
        let temp_worksheet_view = st.borrow().mode == PageMode::View
            && engine.object_facts[object].page_type == Some(al_ir::PageType::Worksheet)
            && self.page_rec(st).borrow().temporary;
        let offered = has_repeater
            && !tree
            && (st.borrow().mode == PageMode::Edit || temp_worksheet_view)
            && !self.lookup_list(st)
            && !prop_false("Editable")
            && !flag_denied(&engine, object, "InsertAllowed")?;
        drop(engine);
        // A repeater whose Editable is false shows no line (`repeater_line`).
        Ok(offered && self.repeater_line(st)? != RepeaterLine::Denied)
    }

    /// Whether `st` is a List page in lookup mode. Such a list has no new-row line, pinned for each kind of lookup:
    /// `LookupMode(true)` on a page variable (corpus:"Test Modal New Row Line"/Plain_LookupModeTrue_HasNoNewRowLine
    /// Plain_LookupModeTrue_HasNoNewRowLine), the static `Page.RunModal(Id, Rec)` whose return value is used (called as a
    /// statement it is no lookup and keeps the line: corpus:"Test Modal New Row Line"/Plain_RunModalById_HasTheNewRowLine; corpus:"LT BE RunModal OnLookup Tests"/Direct_NoLookupPageId_KeyFilter_WalkOnly, corpus:"LT BE RunModal OnLookup Tests"/Shape_ReturnNotUsed_WalkOnly) and the page a
    /// TableRelation lookup opens (corpus:"LT P133 Relation Lookups"/P133_Lookup_SeveralArms_FirstArmMatches, corpus:"LT P133 Relation Lookups"/P133_Lookup_SeveralArms_SecondArmMatches: Next from its last row answers false). A page
    /// in lookup mode always has one of the three kinds (`PageState::open_as_lookup`, `set_lookup_mode`): the list of
    /// kinds says what is pinned, it filters nothing today.
    pub(in crate::pages) fn lookup_list(&self, st: &St) -> bool {
        let (on, kind) = {
            let s = st.borrow();
            (s.lookup, s.lookup_kind)
        };
        on && matches!(
            kind,
            LookupKind::Variable | LookupKind::StaticRunModal | LookupKind::Relation
        ) && self.is_list_page(st)
    }

    /// Whether a repeater of the page declares `Editable` with anything but the literal `true`.
    pub(in crate::pages) fn repeater_says_editable(&self, st: &St) -> bool {
        let engine = self.engine();
        page_of(&engine, st).controls.iter().any(|c| {
            c.kind == ir::ControlKind::Repeater
                && match c.prop("editable") {
                    Some(ir::PropVal::Lit(v)) => !v.trim().eq_ignore_ascii_case("true"),
                    Some(_) => true,
                    None => false,
                }
        })
    }

    // ---- rows ---------------------------------------------------------------------------

    /// The page is a part its host left out of the control tree (`hidden_parts`: Visible came out false).
    pub(in crate::pages) fn is_hidden_part(&self, st: &St) -> bool {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        host.is_some_and(|h| h.borrow().hidden_parts.iter().any(|(_, c)| Rc::ptr_eq(c, st)))
    }

    /// The platform `CurrPage.Activate` on a page that is shown (corpus PR 3022), called from the page's own OnAction or
    /// OnOpenPage; every other trigger refuses. In an action, a Card or List the test opened and a Card under Page.RunModal is
    /// an unhandled page; a Card under Page.Run, and a ListPart on a Card the test opened or Page.Run ran, raise nothing and
    /// run no row trigger again. In OnOpenPage (test open, and a Card under Page.Run) the page is not shown yet and nothing
    /// happens. `Activate(true)` in an action was not measured on a Card AL code ran, and a Page.Run that a TestPage trapped
    /// was not measured at all.
    pub(in crate::pages) fn activate_shown(&self, st: &St, refresh: bool) -> Result<(), Signal> {
        use al_builtins::assumptions::{Assumption, assume};
        use al_ir::PageType::{Card, List, Other};
        let s = st.borrow();
        let page_type = |s: &PageState| self.engine.object_facts[s.object as usize].page_type.as_ref();
        let card = page_type(&s) == Some(&Card);
        let by_test = s.opened_by_test && s.host.is_none() && matches!(page_type(&s), Some(Card | List));
        let run = s.page_run.is_some() && !s.modal && card;
        let host = s.host.as_ref().and_then(|(h, _)| h.upgrade());
        let part = matches!(page_type(&s), Some(Other(t)) if t == "listpart")
            && host.is_some_and(|h| {
                let h = h.borrow();
                !h.modal && (h.opened_by_test || h.page_run.is_some()) && page_type(&h) == Some(&Card)
            });
        let (silent, unhandled) = if self.innermost_trigger_is(st, TriggerKind::OpenPage) {
            (!s.modal && (by_test || run), false)
        } else if self.innermost_trigger_is(st, TriggerKind::Action) {
            (part || (run && !refresh), by_test || (s.modal && card && !refresh))
        } else {
            (false, false)
        };
        if !silent && !unhandled {
            return unsupported("Page.Activate on a page the test client shows (not pinned)");
        }
        assume(Assumption::OwnProcedureBesidePageMethod);
        if silent {
            return Ok(());
        }
        let id = self.engine.program.objects[s.object as usize].id.unwrap_or_default();
        Err(error_code(format!("Unhandled UI: Page {id}"), "MissingUIHandler"))
    }

    /// A Page variable the test client does not show: it never ran, or its page closed. Not a part, not a typed handler's page.
    pub(in crate::pages) fn page_var_not_shown(&self, st: &St) -> bool {
        let s = st.borrow();
        !s.open && !s.typed_handler && s.host.is_none()
    }

    /// A Page variable that never ran (see `page_var_not_shown`).
    pub(in crate::pages) fn never_ran_page_var(&self, st: &St) -> bool {
        self.page_var_not_shown(st) && !st.borrow().ran
    }

    /// Whether the page or one of its page extensions declares trigger `name` (lower case). The extension's trigger runs
    /// after the page's (`page_trigger`), so an open that asks whether OnOpenPage ran code counts both.
    pub(in crate::pages) fn declares_or_ext_declares(&self, st: &St, name: &str) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        page.triggers.iter().any(|(n, _)| n == name) || page.ext_triggers.iter().any(|(n, _, _)| n == name)
    }

    /// The page has no page extension and no event subscriber: nothing outside its own code observes or changes its triggers.
    pub(in crate::pages) fn unextended_unsubscribed(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        page_of(&engine, st).extensions.is_empty() && !engine.events.any_subscriber_of(object)
    }

    /// Whether the page declares trigger `name` (lower case) of its own.
    pub(in crate::pages) fn declares(&self, st: &St, name: &str) -> bool {
        let engine = self.engine();
        page_of(&engine, st).triggers.iter().any(|(n, _)| n == name)
    }

    /// FindFirst (`which` "-") or FindLast ("+") of the page's rowset. A page that declares
    /// OnFindRecord serves its rows from the trigger, which receives `Which` and answers whether it
    /// found a row (corpus:"ALT Page Find Record Tests"/OnFindRecord_FirstAnswersTheFirstRowOfTheTriggerRowset, corpus:"ALT Page Find Record Tests"/OnFindRecord_LastAndPreviousWalkTheTriggerRowset). The strings the client
    /// really passes are `=`, `=>` and `=><` forms the corpus pins only for a deleted row
    /// (corpus:"ALT Page Update Gone Test"/List_DeletedByAction_OnFindRecord_PicksTheRow); `-` and `+` are assumed (docs/probes-needed.md).
    pub(in crate::pages) fn nav_find(&mut self, st: &St, which: &str) -> Result<bool, Signal> {
        if self.declares(st, "onfindrecord") {
            self.note_part_rec_before_find(st)?;
            let v = self.page_trigger(st, "onfindrecord", vec![Value::Text(which.into())])?;
            return Ok(matches!(v, Some(Value::Boolean(true))));
        }
        let rec = self.page_rec(st);
        self.ret_used = true;
        Ok(matches!(
            match which {
                "-" => self.record_op(RecordOp::FindFirst, &rec, &mut [])?,
                "+" => self.record_op(RecordOp::FindLast, &rec, &mut [])?,
                w => self.record_op(RecordOp::Find, &rec, &mut [Value::Text(w.into())])?,
            },
            Value::Boolean(true)
        ))
    }

    /// Next(steps) of the page's rowset: OnNextRecord when the page declares it, which answers how
    /// many rows it moved (corpus:"ALT Page Find Record Tests"/OnNextRecord_NextWalksTheTriggerRowsetAndStopsAtItsEnd).
    pub(in crate::pages) fn nav_next(&mut self, st: &St, steps: i32) -> Result<bool, Signal> {
        if self.declares(st, "onnextrecord") {
            let v = self.page_trigger(st, "onnextrecord", vec![Value::Integer(steps)])?;
            return Ok(matches!(v, Some(Value::Integer(n)) if n != 0));
        }
        let rec = self.page_rec(st);
        self.ret_used = true;
        let moved = self.record_op(RecordOp::Next, &rec, &mut [Value::Integer(steps)])?;
        Ok(matches!(moved, Value::Integer(n) if n != 0))
    }

    /// Lands on the first row of the view when the page opens: a stored row, else
    /// the new-row line, else nothing. The expressions of the controls are evaluated for
    /// an empty view too (corpus the file header of corpus:"AFT Expression Timing Tests").
    /// Whether `rec` stands on the first row of its view (found on a copy, so `rec` does not move).
    pub(in crate::pages) fn on_first_row_of_view(&mut self, rec: &Rec) -> Result<bool, Signal> {
        self.on_end_row_of_view(rec, RecordOp::FindFirst)
    }

    /// Whether `rec` stands on the last row of its view (found on a copy, so `rec` does not move).
    pub(in crate::pages) fn on_last_row_of_view(&mut self, rec: &Rec) -> Result<bool, Signal> {
        self.on_end_row_of_view(rec, RecordOp::FindLast)
    }

    fn on_end_row_of_view(&mut self, rec: &Rec, end: RecordOp) -> Result<bool, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        if !matches!(self.record_op(end, &probe, &mut [])?, Value::Boolean(true)) {
            return Ok(false);
        }
        Ok(Self::same_key(&self.row_key(&probe)?, &self.row_key(rec)?))
    }

    pub(in crate::pages) fn page_first_row(&mut self, st: &St) -> Result<(), Signal> {
        // A page that serves its rows from OnFindRecord is asked `=><` when it opens (corpus
        // corpus:"PC Reads Probe"/FindList_OnFindRecordAndOnNextRecord, `open`).
        // A SourceTableView that sorts descending asks the same (corpus:"LT CE Page Run Tests"
        // OpenView_DescendingWithOnFindRecord_CurrentRow `find(=><)=1`).
        let mut forward = Forward::No;
        let which = if self.declares(st, "onfindrecord") {
            // A view that filters asks the same `=><` once, list, card and list part alike
            // (corpus:"LT QC Find View Tests"/ViewList_OpenView_FindStringAndRow, corpus:"LT QC Find View Tests"/ViewCard_OpenView_FindStringAndRow,
            // corpus:"LT QC Find View Tests"/DocPart_OpenEdit_LinesOfH1).
            // A list page variable run in lookup mode (LookupMode(true)) with no record is asked `=>` (pages/list-order/
            // corpus:"LT QG GoToKey Next Call"/Nav_LookupHandler_GoToKey_ThenOK `log` `F:=>=Yes;R:R1001;N:1=1;...`). So is a list the
            // static Page.RunModal(0 or Id, Rec) runs in lookup mode, positioned or not (corpus branch al-runtime-rs-staging-r6962,
            // corpus:"LT SRF Tests" StaticRunModalZero_FilteredNotPositioned_FirstThenOK `F:=>=Yes;R:V2;...`,
            // _FilteredOnRow_, _NoFilterNotPositioned_, StaticRunModalPageId_; issue 6992). What the list of a TableRelation
            // lookup is asked nothing pins: that lookup is refused before the page opens
            // (`refuse_relation_lookup_onto_find_list`), so the `=><` below is never the answer for that kind.
            let (lookup, asks_forward) = {
                let s = st.borrow();
                (
                    s.lookup,
                    matches!(s.lookup_kind, LookupKind::Variable | LookupKind::StaticRunModal),
                )
            };
            if std::mem::take(&mut st.borrow_mut().part_refind_forward) {
                // A part's read again after its own CurrPage.Update(true) (`part_refresh_find_forward.rs`, al-runner issue 7820),
                // or its first read after its host moved its Rec (`host_moved_part_rec.rs`, al-runner issue 10668).
                "=>"
            } else if std::mem::take(&mut st.borrow_mut().find_first_after_no_row) {
                "-"
            } else if lookup && asks_forward && self.is_list(st) {
                "=>"
            } else {
                // Rec left on a stored row of its view by OnOpenPage, in the pinned or assumed shapes of a list or list part
                // (`first_row_which.rs`).
                forward = self.onopenpage_row_asks_forward(st)?;
                match forward {
                    Forward::No if self.action_dialog_asks_equals(st)? => "=",
                    Forward::No => "=><",
                    _ => "=>",
                }
            }
        } else {
            "-"
        };
        self.page_first_row_from(st, which, false, forward)
    }

    /// The key of the first row of the page's view, read on a copy of the record (the page's own is not moved).
    pub(in crate::pages) fn first_view_row_key(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let rec = self.page_rec(st);
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        match self.record_op(RecordOp::FindFirst, &probe, &mut [])? {
            Value::Boolean(true) => Ok(Some(self.row_key(&probe)?)),
            _ => Ok(None),
        }
    }

    /// `page_first_row`, finding the first row with `which`. With `handed` (a `=><` from a handed record) a row other than the
    /// first of the view starts a window that does not begin at the view's start.
    pub(in crate::pages) fn page_first_row_from(
        &mut self,
        st: &St,
        which: &str,
        handed: bool,
        forward: Forward,
    ) -> Result<(), Signal> {
        st.borrow_mut().find_window_at_view_start = false;
        st.borrow_mut().update_reread_no_row = false;
        st.borrow_mut().drop_held();
        self.end_empty_list_landing(st);
        self.clear_served_part(st);
        // The first row of the view, to tell whether a `=><` landed on it (a copy of the record, so the page's own is not moved).
        let first_key = if handed && self.is_list(st) {
            self.first_view_row_key(st)?
        } else {
            None
        };
        // A part of a Document or Card host opened for view on no row shows no row, though rows of the blank key exist
        // (pages/parts/PartLineBeforeHostKey.al:1797 QH_OpenView_NoRow_BlankKeyLinesExist
        // `part_description=[]`, a part linked by SubPageLink over a stored table), but for the measured unlinked parts that
        // read as on a host with a row (`unlinked_part.rs`). So does the part of such a host opened for edit over an empty table, which shows no row
        // (`runs_on_blank_record`): :2720 R6920_DocAfterGet_BlankRows_OpenEdit_VisibleFirst, :3578
        // R6920_CardOpenPage_BlankRows_OpenEdit_EditableFirst and the other R6920_*_BlankRows_OpenEdit_* tests `description=[]`,
        // `open=[] fired at least once: LP.OnNewRecord` as without rows (:2727, :2733).
        // The open's own read is the first read of the page; a later one follows a test filter (`blank_record.rs` `Cause`).
        let cause = if st.borrow().before_first_open_row {
            Cause::Open
        } else {
            Cause::Filter
        };
        let engine = self.engine();
        let part_temporary = self.page_rec(st).borrow().temporary;
        let host_shows_no_row_as = |view: bool| {
            st.borrow()
                .host
                .as_ref()
                .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
                .is_some_and(|(h, c)| {
                    let hb = h.borrow();
                    let mode_ok = if view {
                        hb.mode == PageMode::View
                    } else {
                        // Pinned for a part linked by a field to the host's table, over a table of its own (the R6920 pages);
                        // an unlinked or temporary part of such a host keeps what it was handed, as before.
                        hb.no_row() != NoRow::Off
                            && !part_temporary
                            && page_of(&engine, &h).controls[c]
                                .part_link
                                .as_ref()
                                .is_some_and(|l| l.entries.iter().any(|e| matches!(e, ir::LinkEntry::Field(..))))
                    };
                    hb.host.is_none()
                        && mode_ok
                        && hb.cursor == Cursor::None
                        && match self.engine.object_facts[hb.object as usize].page_type {
                            Some(al_ir::PageType::Document | al_ir::PageType::Card) => true,
                            // Opened for view, a ListPlus host behaves the same (corpus:"LT R6953 Tests"/ListPlusHost_OpenView_NoRow_PartTriggers
                            // _PartTriggers, _PartInGroup, corpus:"LT R6953 Tests"/ListPlusHost_OpenView_NoRow_PartFirst _PartFirst `No`, corpus:"LT R6953 Tests"/ListPlusHost_OpenView_NoRow_HiddenPart _HiddenPart; issue 6953).
                            Some(al_ir::PageType::ListPlus) => view,
                            _ => false,
                        }
                })
        };
        let edit_host_no_row = host_shows_no_row_as(false);
        let view_host_no_row = host_shows_no_row_as(true);
        drop(engine);
        // The measured unlinked ListParts read their rows on such a host (`unlinked_part.rs`; corpus PR 2072
        // OpenFirstRowWhich.al:989, corpus PR 2107 NoRowHostNeighbors.al); opened for edit they are not served.
        let unlinked_reads = (view_host_no_row || edit_host_no_row) && self.unlinked_part_reads(st)?;
        let host_shows_no_row = (view_host_no_row && !unlinked_reads) || edit_host_no_row;
        // It is asked at every landing, as an open that is not served (OpenEdit and OpenNew too) marks the part's log.
        if !unlinked_reads {
            self.note_unserved_open(st)?;
        }
        // A part that filled its own temporary source starts that read from `=>`, as the cells measure (corpus PR 2072
        // OpenFirstRowWhich.al:989 `F:=>=Yes;R:R1;...`; PR 2107 NoRowHostNeighbors.al:436, PR 2151
        // NoRowHostNeighborsMore.al:1580); the stored part keeps `=><` (PR 2107 NoRowHostNeighbors.al:491).
        let which = if unlinked_reads && which == "=><" && self.page_rec(st).borrow().temporary {
            "=>"
        } else {
            which
        };
        let found = if host_shows_no_row {
            None
        } else {
            self.find_at_open(st, which, forward)?
        };
        if let Some(landing) = found {
            // A part linked by a field that shows rows of a host that is a new, unsaved record: BC inserts the host at Close although
            // nothing was typed (PartLineBeforeHostKey.al:1057 PYB_OpenNew_LinkedPart_BlankKeyRowsExist `close =
            // [HP.OnInsertRecord: | H.OnInsert:]`). Not modelled: refused.
            let new_host_link = st
                .borrow()
                .host
                .as_ref()
                .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
                .filter(|(h, c)| {
                    let hb = h.borrow();
                    hb.draft
                        && !hb.draft_stored
                        && page_of(&self.engine(), h).controls[*c]
                            .part_link
                            .as_ref()
                            .is_some_and(|l| l.entries.iter().any(|e| matches!(e, ir::LinkEntry::Field(..))))
                });
            // The host is inserted when a part field is read or the part's First runs, not at Close (PartLineBeforeHostKey.al
            // QH_BlankRows_*; :838 reads a part field before Close): `first_part_access`. What else the host and its part may do
            // in this state is refused (`refuse_new_host_part_rows`).
            if let Some((h, _)) = new_host_link {
                // A Card host is pinned for Close only (QH_BlankRows_CardHost); `new_host_on_part_access` refuses its part calls.
                if h.borrow().host.is_some()
                    || !matches!(
                        self.engine.object_facts[h.borrow().object as usize].page_type,
                        Some(al_ir::PageType::Document | al_ir::PageType::Card)
                    )
                {
                    return unsupported(
                        "a linked part that shows rows while its host is a new, unsaved record of a page other than a Document or Card page (not pinned)",
                    );
                }
                h.borrow_mut().new_host_part_rows = true;
            }
            st.borrow_mut().cursor = Cursor::Row;
            st.borrow_mut().landing_first = true;
            st.borrow_mut().first_row_landing = landing;
            let r = self.arrive(st);
            st.borrow_mut().landing_first = false;
            st.borrow_mut().first_row_landing = Default::default();
            // An error of the rows a modal page reads when it opens comes out with the code of the client's abort (misc/
            // corpus:"LT PnG Page Close"/TeardownInHandlerReportsForNonLookupRunModal `af236`, `af260`, `af285`).
            let r = match r {
                Err(Signal::Error(mut e)) if st.borrow().modal && e.code == "Dialog" => {
                    e.code = "ClientPageAbort:FormAbort".into();
                    Err(Signal::Error(e))
                }
                other => other,
            };
            r?;
            // The window starts at the first row of the view.
            let rec = self.page_rec(st);
            let landed = self.row_key(&rec)?;
            let from_start =
                self.is_list(st) && (!handed || first_key.as_ref().is_some_and(|k| Self::same_key(k, &landed)));
            st.borrow_mut().window.from_start = from_start;
            Ok(())
        } else if let Some(cell) = self.empty_view_open_cell(st)? {
            // A measured open over an empty view (`empty_view_open.rs`, al-runner issue 10118).
            self.open_empty_view_cell(st, cell)
        } else if self.land_over_empty_view(st, cause)? {
            // The landing of a top-level page over an empty view (`blank_record.rs`).
            self.populate_expressions(st)
        } else if st.borrow().new_line {
            // After the failed step of `failed_step_blank.rs` the page shows the new-row line one time fewer.
            let once = self.failed_step_lands_on_new_line(st);
            if st.borrow().host.is_some() {
                if once {
                    self.land_on_part_open_line_runs(st, 2)?;
                } else {
                    self.land_on_part_open_line(st)?;
                }
            } else {
                self.land_on_new_line_over_empty_view(st)?;
            }
            // A list with no row but the blank line reads it twice, as a list of one row reads its row (misc/lt-probes-needed-3/
            // PnC07TestPage.al:New_OnEmptyPage `OnNewRecord` three times with the New() call, misc/lt-probes-needed-7/
            // corpus:"LT PnG New Record"/HandedRecordKeyFieldFilter `OnNewRecord;AGCR(FILTERED,FILTERED)` twice).
            // xRec is blank again at the second OnNewRecord (corpus:"LT PnG Refresh"/QL_Jnl_SheetFG2_OpenOnNoRow
            // `P.NEW(T1/B1/0 x=//0 below=Yes);P.AGCR(T1/B1/0 x=T1/B1/0)` twice).
            if self.is_list(st) && st.borrow().host.is_none() && !once {
                self.second_new_line_landing(st)?;
            }
            self.populate_expressions(st)
        } else if self.empty_temp_navigate_page_by_set_record(st) {
            let rec = self.page_rec(st);
            let blank = self.initial_fields(rec.borrow().table as usize);
            rec.borrow_mut().fields = blank;
            self.populate_expressions(st)
        } else {
            // A list part that shows no row of a host opened for view runs its OnNewRecord once, the link value set without
            // validation, and then shows no row (corpus:"LT DL Tests"/Stored
            // PYB_OpenView_ExistingHost `[LP.OnNewRecord:D6]`). What the part's fields read afterwards is kept as before (blank).
            // Only a host that shows a stored row is pinned.
            let host_on_row = st
                .borrow()
                .host
                .as_ref()
                .and_then(|(h, _)| h.upgrade())
                .is_some_and(|h| h.borrow().cursor == Cursor::Row && !h.borrow().draft);
            let view_part = self.has_source(st)
                && host_on_row
                && (st.borrow().mode == PageMode::View || self.read_only_chain_part(st))
                && page_of(&self.engine(), st)
                    .controls
                    .iter()
                    .any(|c| c.kind == ir::ControlKind::Repeater);
            if view_part && self.read_only_chain_part(st) {
                self.note_read_only_chain_part_new_record(st);
            }
            // A host over no row: the part runs OnNewRecord once too, with the blank link value and no validation, and
            // OnAfterGetCurrRecord once; the host runs neither (PartLineBeforeHostKey.al:1722 QH_OpenView_NoRow_Document
            // `[LP.OnNewRecord:]`, :1530 _TraceHost `[TH.OnOpenPage | CP.OnOpenPage | CP.OnNewRecord: below=Yes |
            // CP.OnAfterGetCurrRecord:/0]`, :1562 _UnlinkedPart, :1602 QH_OpenView_RowFilteredAway after the host's filter
            // left no row). Pinned for a Document or Card host, and measured for a ListPlus host (`host_shows_no_row`); another
            // host is refused.
            let view_part_no_host_row = self.has_source(st)
                && !host_on_row
                && !host_shows_no_row
                && !unlinked_reads
                && st.borrow().host.is_some()
                && st.borrow().mode == PageMode::View
                && page_of(&self.engine(), st)
                    .controls
                    .iter()
                    .any(|c| c.kind == ir::ControlKind::Repeater)
                && (self.declares(st, "onnewrecord")
                    || self
                        .engine()
                        .events
                        .is_subscribed(st.borrow().object as usize, "onnewrecordevent"));
            if view_part_no_host_row {
                return unsupported(
                    "OnNewRecord of a list part whose host was opened for view on no row (whether BC runs it is not pinned)",
                );
            }
            // A measured unlinked part over an empty stored table runs OnNewRecord there too, after its OnFindRecord found no
            // row (corpus PR 2107 NoRowHostNeighbors.al:511 CardHostNoRow_OpenView_StoredPartEmpty `F:=><=No;W;`).
            // A part whose Provider passes no row runs both there in every mode, a CardPart too.
            if view_part
                || (self.has_source(st) && self.link_without_provider_row(st).is_some())
                || ((host_shows_no_row || unlinked_reads) && self.has_source(st) && st.borrow().mode == PageMode::View)
            {
                let rec = self.page_rec(st);
                let table = rec.borrow().table as usize;
                let fresh = self.initial_fields(table);
                rec.borrow_mut().fields = fresh;
                self.stamp_from_filters(st, false)?;
                self.page_trigger(st, "onnewrecord", vec![Value::Boolean(true)])?;
                self.page_event(st, "onnewrecordevent", None, Some(true))?;
                // The part then runs OnAfterGetCurrRecord and its event subscribers once on the blank row, after OnNewRecord and
                // with the link value in place (PartLineBeforeHostKey.al:1813 QH_OpenView_NoRow_TraceHost `CP.OnNewRecord: below=Yes |
                // CP.OnAfterGetCurrRecord:/0`, :1610 _CurrRecordOnlyPart `OP.OnAfterGetCurrRecord:/0`, :1642 _BlankKeyLinesExist,
                // :1666 _RowFilteredAway `CP.OnNewRecord:D6 below=Yes | CP.OnAfterGetCurrRecord:D6/0` on a host that stands on a row).
                self.populate_expressions(st)?;
                self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
                self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
                // Rec then holds the link values for the part's later code (`empty_part_rec`).
                self.empty_part_rec(st)?;
            } else if self.factbox_blank_landing(st)? || self.card_part_of_new_host(st) {
                self.card_part_blank_on_new_host(st)?;
            } else if self.has_source(st) && st.borrow().host.is_some() && st.borrow().mode == PageMode::Edit {
                // A part of a host that moved to a row without lines holds no row of the old link: Rec is blank, so the part's
                // action sees no Line No. (corpus:"PG R6889 RS Probe"/RunStep4, corpus:"PG R6889 RS Probe"/PG6889RS_Step4_EmptyPartFilteredHostTypeResetsFields PG6889RS_Step4_ `ACT;CU;T.INS(10);...`,
                // a host filtered to D2|D3 and moved there by GoToRecord from D1, whose part held D1's lines). A ListPart of a
                // Card or Document host keeps the values its link pins (`empty_part_rec`).
                self.empty_part_rec(st)?;
            }
            self.populate_expressions(st)
        }
    }

    /// The landing of a top-level page on its new-row line over an empty view that `blank_record.rs` does not own (a failed-step
    /// line, a second run of a list's landing). OnNewRecord runs there (pages/properties/PageTypesEmptyTable.al:260
    /// Card_OpenEdit_EmptyTable). An error it or OnAfterGetCurrRecord raises there is not pinned for these shapes, so it is
    /// refused (`blank_record.rs` `land_blank_record` serves the error of the landing it owns).
    pub(in crate::pages) fn land_on_new_line_over_empty_view(&mut self, st: &St) -> Result<(), Signal> {
        match self.land_on_new_line_staged(st, StampXRec::OfPage) {
            Ok(Landing::Done) => Ok(()),
            Ok(Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e) | Landing::StampFailed(e)) => {
                Self::refuse_empty_view_landing_error(Err(Signal::Error(e)))
            }
            Err(e) => Self::refuse_empty_view_landing_error(Err(e)),
        }
    }

    /// The refusal of `land_on_new_line_over_empty_view` for an error its landing raised.
    pub(in crate::pages) fn refuse_empty_view_landing_error(landed: Result<(), Signal>) -> Result<(), Signal> {
        match landed {
            Err(Signal::Error(_)) => unsupported(
                "an error raised by OnNewRecord or OnAfterGetCurrRecord at the open of a page over an empty view, or at a read of it after a filter emptied it (what BC does with the error is not pinned)",
            ),
            other => other,
        }
    }

    pub(in crate::pages) fn land_on_new_line(&mut self, st: &St) -> Result<(), Signal> {
        match self.land_on_new_line_as(st, StampXRec::OfPage)? {
            Some(e) => Err(Signal::Error(e)),
            None => Ok(()),
        }
    }

    /// OnNewRecord with BelowxRec true, then its event; tells which of the two raised.
    pub(in crate::pages) fn new_record_staged(&mut self, st: &St) -> Result<Landing, Signal> {
        let pending = self.tx.open.deferred_insert.is_some();
        let landing = self.new_record_and_event(st)?;
        if !pending && st.borrow().before_first_open_row && self.is_source_dialog(st) {
            self.insert_deferred_at_dialog_open();
        }
        Ok(landing)
    }

    fn new_record_and_event(&mut self, st: &St) -> Result<Landing, Signal> {
        match self.page_trigger(st, "onnewrecord", vec![Value::Boolean(true)]) {
            Err(Signal::Error(e)) => return Ok(Landing::NewRecordFailed(e)),
            other => other?,
        };
        match self.page_event(st, "onnewrecordevent", None, Some(true)) {
            Err(Signal::Error(e)) => return Ok(Landing::NewRecordEventFailed(e)),
            other => other?,
        };
        Ok(Landing::Done)
    }

    /// `land_on_new_line`, the stamped key values validated with `seen` as xRec. An error of that validation comes back as
    /// `Some`, before OnNewRecord runs.
    pub(in crate::pages) fn land_on_new_line_as(
        &mut self,
        st: &St,
        seen: StampXRec,
    ) -> Result<Option<Box<al_builtins::native::AlError>>, Signal> {
        match self.land_on_new_line_staged(st, seen)? {
            Landing::Done => Ok(None),
            Landing::StampFailed(e) => Ok(Some(e)),
            Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e) => Err(Signal::Error(e)),
        }
    }

    /// What `undo_landing` puts back.
    pub(in crate::pages) fn before_landing(&self, st: &St) -> BeforeLanding {
        let s = st.borrow();
        BeforeLanding {
            globals: (s.instance.iter())
                .chain(s.ext_instances.iter().map(|(_, i)| i))
                .map(|i| {
                    let copies = i.borrow().globals.iter().map(record_copied).collect();
                    (i.clone(), copies)
                })
                .collect(),
            line: (s.cursor, s.draft, s.placeholder_line, s.new_line_entry),
            lower_key: s.lower_key.clone(),
        }
    }

    /// Takes back a landing (`land_on_new_line_staged`) of a page that just opened, which ended in an error: the page is as before
    /// it, with its variables, Rec and xRec. A list, dictionary or array variable, a SingleInstance codeunit and the database keep
    /// what the failed trigger did to them.
    pub(in crate::pages) fn undo_landing(&mut self, st: &St, before: BeforeLanding) {
        for (instance, copies) in before.globals {
            for (now, was) in instance.borrow_mut().globals.iter_mut().zip(copies) {
                match (&*now, was) {
                    // In place: a caller can hold the same record.
                    (Value::Record(now), Value::Record(was)) => {
                        *now.borrow_mut() = was.borrow().working_copy();
                    }
                    (_, was) => *now = was,
                }
            }
        }
        self.pages.failed_trigger = None;
        let mut s = st.borrow_mut();
        (s.cursor, s.draft, s.placeholder_line, s.new_line_entry) = before.line;
        s.lower_key = before.lower_key;
    }

    /// `land_on_new_line_as`, telling an error of OnNewRecord (or its event) from one of the stamped key values; an error
    /// of OnAfterGetCurrRecord comes out as `Err`.
    pub(in crate::pages) fn land_on_new_line_staged(&mut self, st: &St, seen: StampXRec) -> Result<Landing, Signal> {
        // A repeater whose Editable is false or true by its value is pinned (`repeater_line`; New() on a repeater that says
        // false lands on a blank row and raises nothing, corpus:"LT Y65 RO Tests"/Y65_RO_List `new=ok:`).
        // Another expression is not pinned: Tests-ERM 139846 ShouldOpenJobQueueEntriesForCreatedJobQueuesIfOptionSelected walks
        // a list that must show no blank line, so landing on it is refused rather than run.
        if self.repeater_line(st)? == RepeaterLine::Unknown {
            return unsupported(
                "the blank new-row line of a list whose repeater's Editable is an expression other than page variables (whether it shows is not pinned)",
            );
        }
        // A new line is not a row `start_draft` started: no typed key is told from it (`PageState::draft_start`).
        st.borrow_mut().draft_start = None;
        st.borrow_mut().draft_from_open = false;
        st.borrow_mut().draft_from_new = false;
        st.borrow_mut().blank_after_empty_last = false;
        self.end_filter_line(st)?;
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        self.note_lower_key(st)?;
        let fresh = self.initial_fields(table);
        rec.borrow_mut().fields = fresh;
        {
            let mut s = st.borrow_mut();
            s.placeholder_line = true;
            s.split_burned = false;
            s.cursor = Cursor::NewLine;
            s.draft = true;
            s.new_line_entry = NewLineEntry::Moved;
            s.typed_before_key = false;
            s.new_record_changed_line = false;
            s.blank_line_update_true = false;
            s.update_kept_line = false;
        }
        self.failed_step_arrives_on_new_line(st)?;
        // The blank line of a part is a started record: the client runs NewRecord when it becomes
        // current (corpus testpage/TestPagePartDraftLineLink.al:LinkedPart_DraftLine_*,
        // corpus:"ONRC Tests"). A top-level list does the same, and both then
        // run OnAfterGetCurrRecord on the blank row (corpus:"Probe Part Triggers":
        // 258-273 TopLevelList_BlankLine_RunsOnNewRecord, Part_BlankLine_RunsOnNewRecord).
        // A part whose host record is not saved yet links to a blank value, which is validated like any other
        // (pages/parts/PartLineBeforeHostKey.al:398, :400; see `sync_part`).
        let stamped = match seen {
            StampXRec::Held(held) => self.stamp_links_on_blank_line(st, Some(held)),
            StampXRec::EmptyViewCell | StampXRec::BlankRecord => {
                let order = match seen {
                    StampXRec::BlankRecord => super::part_links::StampOrder::BlankRecord,
                    _ => super::part_links::StampOrder::PrimaryKey,
                };
                let blank = self.initial_fields(table).into_vec();
                self.stamp_from_filters_seen_as_in(st, blank, order, false)
            }
            StampXRec::OfPage => {
                let held = st.borrow().host.is_some().then(|| self.held_in_xrec(st));
                let blank = held.filter(|h| self.blank_held_xrec(st, &h.row).is_some());
                self.stamp_links_on_blank_line(st, blank.as_ref())
            }
        };
        match stamped {
            Err(Signal::Error(e)) => return Ok(Landing::StampFailed(e)),
            other => other?,
        }
        match self.new_record_staged(st)? {
            Landing::Done => {}
            failed => return Ok(failed),
        }
        // xRec is the new record itself there (corpus:"LT PnG New Record"/HandedRecordNoFilters `AGCR(,)`,
        // PnGHandedRecord `AGCR(FILTERED,FILTERED)`).
        self.set_xrec(st);
        self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
        self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        Ok(Landing::Done)
    }
}

impl Session {
    /// The page is a Worksheet over a temporary source.
    pub(in crate::pages) fn is_temp_worksheet(&self, st: &St) -> bool {
        self.page_rec(st).borrow().temporary
            && matches!(
                self.engine.object_facts[st.borrow().object as usize].page_type,
                Some(al_ir::PageType::Worksheet)
            )
    }
}
