use super::super::platform_close::Evidence;
use super::*;
use al_builtins::record_op::RecordOp;

/// Key index, ascending, filters (as text) and primary key of a temporary page's Rec (`temp_rec_position`).
type TempRecPosition = (usize, bool, String, Vec<Value>);
impl Session {
    pub(in crate::pages) fn page_open(&mut self, st: &St, mode: PageMode) -> Result<Value, Signal> {
        // corpus the file header of corpus:"TPC Closing Action Tests": an open variable cannot be opened; the code is
        // TestPageAlreadyOpen (corpus:"LT Y57 Blank Key Isolation"/F2_Read_CloseLeftOpen, F2_Read_CloseLeftOpen).
        if st.borrow().open {
            return Err(error_code(ALREADY_OPEN, "TestPageAlreadyOpen"));
        }
        // OpenNew of a Worksheet fails with NotSupportedPageViewMode (corpus pages/extensions/
        // corpus:"LT BL Implicit Creation"/Worksheet_OpenNew), before OnInit or OnOpenPage run (corpus:"LT Y8 OpenNew Page Types"/Y8_OpenNew_Worksheet_Triggers,
        // `log=` empty for a worksheet that declares both).
        let asked = mode;
        let mode = match self.open_on(st, OpenRoute::TestOpenNew, mode) {
            OpenOn::FirstRow(first_row) => first_row,
            OpenOn::AsAsked | OpenOn::InsertDenied => mode,
        };
        if mode == PageMode::New {
            let object = st.borrow().object as usize;
            let engine = self.engine();
            self.refuse_worksheet_create(object)?;
            if matches!(&engine.object_facts[object].page_type, Some(al_ir::PageType::Other(t)) if t == "api") {
                return Err(self.api_open_new_denied(st)?);
            }
        }
        if let Some(e) = self.report_preview_open_error(st, mode) {
            return Err(e);
        }
        // A reopened variable shows a fresh page.
        st.borrow_mut().instance = None;
        st.borrow_mut().inited = false;
        st.borrow_mut().modal = false;
        st.borrow_mut().page_run = None;
        self.pages.test_open = true;
        st.borrow_mut().test_opened_new = asked == PageMode::New;
        self.open_page(st, mode, None, None).map(|_| Value::Null)
    }

    /// The error of a Worksheet asked for the Create view mode, by `OpenNew` or by an action with `RunPageMode = Create`
    /// (corpus:"LT BL Implicit Creation"/Worksheet_OpenNew; the action: corpus-pr2227:"LT RCI Tests"/Create_InsOffWorksheet_TwoRows,
    /// Create_PlainWorksheet_TwoRows).
    pub(in crate::pages) fn refuse_worksheet_create(&self, object: usize) -> Result<(), Signal> {
        let engine = self.engine();
        if engine.object_facts[object].page_type != Some(al_ir::PageType::Worksheet) {
            return Ok(());
        }
        let Some(id) = engine.program.objects[object].id else {
            return unsupported("the Create view mode of a Worksheet without an id (the error text is not pinned)");
        };
        Err(error_code(
            format!("The view mode 'Create' is not supported by the page ID '{id}'."),
            "NotSupportedPageViewMode",
        ))
    }

    /// Whether the page has a source table (and so a `Rec`).
    pub(in crate::pages) fn has_source(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.engine.program.objects[object].rec_slot.is_some()
    }

    /// Whether `Page.Run` / `Page.RunModal` hands a record to the page `st` that has no SourceTable and the corpus probe
    /// measured it: BC fails before anything opens with `The table IDs do not match.`, whatever carries the record (a
    /// `Record`, a temporary one, a Variant that holds a Record or a RecordRef, with or without a field argument) and in
    /// every call form (corpus tests/al-language/events/page-events/NoSourceListLookupRecord.al, the `*_TableIdMismatch`
    /// cases from :300; corpus PR 2457, PageRunRecordFalse.al,
    /// PageRunRecordUnset.al, PageRunRecordOther.al, PageRunRecordId0Lookup.al). Measured pages: a List, Card or Worksheet
    /// named by its id, and a List with `Editable` unset or `false` (`no_source_list`) taken from the table's LookupPageId
    /// (`id_zero`). Marks the assumption `NoSourceListLookupRecord` when it answers true.
    pub(in crate::pages) fn no_source_refuses_rec(&self, st: &St, argc: usize, id_zero: bool) -> bool {
        let object = st.borrow().object as usize;
        let measured_page = if id_zero {
            self.no_source_list(st).is_some()
        } else {
            use al_ir::PageType::{Card, List, Worksheet};
            matches!(
                self.engine.object_facts[object].page_type,
                Some(List | Card | Worksheet)
            )
        };
        let refused = !self.has_source(st) && matches!(argc, 2 | 3) && measured_page;
        if refused {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NoSourceListLookupRecord);
        }
        refused
    }

    /// Whether main panicked handing back a static `Page.RunModal(0, Rec)` with its result used, once a TestPage handler had
    /// answered: the page from the table's LookupPageId has no SourceTable and so no `Rec` to read. The measured pages are
    /// refused before they open (`no_source_refuses_rec`); the rest reach here and stop as unmeasured. A run that ends
    /// without the hand-back (a Page-typed handler, no handler, a handler error) keeps main's answer.
    pub(in crate::pages) fn no_source_hand_back_unmeasured(&self, st: &St) -> bool {
        let s = st.borrow();
        let used = s.lookup && s.lookup_kind == LookupKind::StaticRunModal && !s.statement_run;
        used && s.lookup_page_from_table && !self.has_source(st)
    }

    /// `Some(editable_is_false)` when `st` is a List without a SourceTable whose `Editable` is unset (`false` answered) or
    /// `false` (`true` answered): the two pages the corpus probe measured. `None` for every other page.
    pub(in crate::pages) fn no_source_list(&self, st: &St) -> Option<bool> {
        let object = st.borrow().object as usize;
        let list = self.engine.object_facts[object].page_type == Some(al_ir::PageType::List);
        let editable = self.object_property(object, "Editable");
        let editable_false = editable.as_ref().is_some_and(|v| v.eq_ignore_ascii_case("false"));
        (!self.has_source(st) && list && (editable.is_none() || editable_false)).then_some(editable_false)
    }

    /// The page instance of `st`, created on first use (a `Page` variable has one before it runs).
    pub(crate) fn page_instance(&mut self, st: &St) -> Result<Rc<RefCell<al_builtins::value::Instance>>, Signal> {
        self.note_page(st.borrow().object as usize);
        if let Some(i) = st.borrow().instance.clone() {
            return Ok(i);
        }
        let released = self.take_released_form(st);
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        if let Some(why) = page.unsupported.first() {
            return unsupported(why.clone());
        }
        if let Some(why) = page.big_integer_expressions.first() {
            if !self.has(al_version::Gate::BigIntegerLiteralInControlExpressionFrom28) {
                return unsupported(why.clone());
            }
        }
        let inst = self.instance(object);
        inst.borrow_mut().globals[page.curr_page_slot] = page_value(st);
        // Each extension runs on an instance of its own that shares the page's Rec, xRec and CurrPage.
        let mut exts = Vec::new();
        for &e in &page.extensions {
            let ext = self.extension_instance(e, &inst);
            let (page_object, ext_object) = (&engine.program.objects[object], &engine.program.objects[e]);
            for (from, to) in [
                (page_object.rec_slot, ext_object.rec_slot),
                (page_object.xrec_slot, ext_object.xrec_slot),
            ] {
                if let (Some(from), Some(to)) = (from, to) {
                    let shared = inst.borrow().globals[from].clone();
                    ext.borrow_mut().globals[to] = shared;
                }
            }
            if let Some(slot) = ext_object.globals.iter().position(|g| g.name == "CurrPage") {
                ext.borrow_mut().globals[slot] = page_value(st);
            }
            exts.push((e, ext));
        }
        st.borrow_mut().ext_instances = exts;
        st.borrow_mut().instance = Some(inst.clone());
        self.note_page_instance(st);
        if released == Some(Evidence::RowAssumed) {
            self.assume_released_row(st, false);
        }
        self.seed_unopened_rec(st);
        Ok(inst)
    }

    /// The Rec of a Page variable that never ran holds what SetRecord and SetTableView handed it: its own procedures read the
    /// row SetRecord gave (corpus:"LT BL Unopened CurrPage"/SetRecord_Then_Update_List `[2] []`) and the
    /// filters SetTableView gave, on the blank row (corpus:"LT BL Unopened CurrPage"/SetTableView_Then_Update_Card `[0] [Id: 2]`).
    pub(in crate::pages) fn seed_unopened_rec(&mut self, st: &St) {
        if !self.never_ran_page_var(st) {
            return;
        }
        let (Some(inst), Some(given), view) = ({
            let s = st.borrow();
            (s.instance.clone(), s.set_record.clone(), s.set_view)
        }) else {
            return;
        };
        let object = st.borrow().object as usize;
        let Some(slot) = self.engine.program.objects[object].rec_slot else {
            return;
        };
        let Value::Record(rec) = inst.borrow().globals[slot].clone() else {
            return;
        };
        if rec.borrow().table != given.borrow().table {
            return;
        }
        let given = given.borrow();
        let mut rec = rec.borrow_mut();
        if view {
            rec.filters = given.filters.clone();
        } else {
            rec.take_buffer(&given, al_builtins::marks::Transfer::PageRun);
        }
    }

    /// Runs the page's OnInit and notes whether it wrote Rec's filters (`init_wrote_filters`): OnInit runs before the open's end,
    /// so what it set is not a measured writer and the page keeps main's text (`filter_reading_opened`). Not after a handed
    /// record, whose filters stand whatever it wrote (`page_oninit`).
    fn run_oninit(&mut self, st: &St) -> Result<(), Signal> {
        let inst = self.page_instance(st)?;
        let object = st.borrow().object as usize;
        let rec_slot = self.engine.program.objects[object].rec_slot;
        let generation = || {
            rec_slot.and_then(|slot| match &inst.borrow().globals[slot] {
                Value::Record(r) => Some(r.borrow().filter_generation.get()),
                _ => None,
            })
        };
        let before = generation();
        st.borrow_mut().editable_left.in_oninit = true;
        let r = self.page_oninit(st);
        let mut s = st.borrow_mut();
        s.editable_left.in_oninit = false;
        s.init_wrote_filters = generation() != before && !matches!(r, Ok(true));
        drop(s);
        r.map(drop)
    }

    /// A call on a `Page` variable constructs the page on first use: its instance, and OnInit once
    /// (corpus:"POI Tests"/POI_SetterBeforeRunModal_RunsAfterOnInitAndSurvives,
    /// handlers/TestPageEnumGlobal*: a getter on a variable that never ran reads the declared default).
    pub(crate) fn construct_page(&mut self, st: &St) -> Result<Rc<RefCell<al_builtins::value::Instance>>, Signal> {
        let inst = self.page_instance(st)?;
        if st.borrow().host.is_none() && !st.borrow().inited {
            st.borrow_mut().inited = true;
            // OnInit reads the page's own Editable, not what the variable was set to before (pages/PWPageVariableEditable.al:221-240;
            // testpage/PnD13_PageEditableViewMode.al:181 ViewModePage_GivenEditableTrue `onInit = No` with SetRecord
            // after the Editable call).
            let (preset, variable) = {
                let mut s = st.borrow_mut();
                (s.editable_preset.take(), s.variable_preset.take())
            };
            if self.declares_or_ext_declares(st, "oninit") {
                self.note_cleared_read(st);
            }
            let lookup_before = st.borrow().lookup;
            let r = self.run_oninit(st);
            let mut s = st.borrow_mut();
            // Kept for the variable's life: OnInit runs once, before the open resets anything.
            s.lookup_set_in_open |= s.lookup != lookup_before;
            if s.editable_preset.is_none() {
                s.editable_preset = preset;
                s.variable_preset = variable;
            }
            drop(s);
            r?;
        }
        Ok(inst)
    }

    /// `to` takes over the page `from` constructed, if it did, else starts without one.
    pub(in crate::pages) fn adopt_instance(&mut self, from: &St, to: &St) {
        if Rc::ptr_eq(from, to) {
            to.borrow_mut().instance = None;
            to.borrow_mut().inited = false;
            return;
        }
        let (instance, exts, inited) = {
            let mut f = from.borrow_mut();
            (
                f.instance.take(),
                std::mem::take(&mut f.ext_instances),
                std::mem::take(&mut f.inited),
            )
        };
        let engine = self.engine();
        if let Some(inst) = &instance {
            let page = page_of(&engine, to);
            inst.borrow_mut().globals[page.curr_page_slot] = page_value(to);
            for (e, ext) in &exts {
                let obj = &engine.program.objects[*e];
                if let Some(slot) = obj.globals.iter().position(|g| g.name == "CurrPage") {
                    ext.borrow_mut().globals[slot] = page_value(to);
                }
            }
        }
        // The part pages the variable's code reached before it ran go with the page (Warehouse Pick Summary.SetRecords hands rows to its
        // part, then Run opens the page the test trapped).
        let early = std::mem::take(&mut from.borrow_mut().hidden_parts);
        for (_, child) in &early {
            let host = child.borrow().host.as_ref().map(|(_, i)| (Rc::downgrade(to), *i));
            child.borrow_mut().host = host;
        }
        if instance.is_some() {
            self.note_trap_adopted(to);
            self.move_page_held(from, to);
        }
        let mut t = to.borrow_mut();
        t.instance = instance;
        t.ext_instances = exts;
        t.inited = inited;
        t.hidden_parts = early;
        drop(t);
        self.adopt_editable_preset(from, to);
    }

    /// A trapped `Page.Run` takes the Page variable's `Editable` preset as a handled run does, on every page shape, and the run
    /// consumes it (assumption trap-page-editable-preset).
    fn adopt_editable_preset(&self, from: &St, to: &St) {
        let preset = from.borrow_mut().hand_over_editable_preset();
        to.borrow_mut().editable_preset = preset;
    }

    /// Opens the page: OnInit, OnOpenPage, the control expressions and the first row. `record`
    /// is the record AL code handed to `Page.Run`/`SetRecord`: its filters and position become the
    /// page's view.
    ///
    /// With `bind`, the UI handler for the page is looked up after OnInit and before OnOpenPage
    /// (corpus:"POI Tests": an OnInit error surfaces as itself even where no
    /// handler is declared).
    pub(in crate::pages) fn open_page(
        &mut self,
        st: &St,
        mode: PageMode,
        record: Option<Rec>,
        bind: Option<UiKind>,
    ) -> Result<Option<Handler>, Signal> {
        st.borrow_mut().open_changes = self.store.change_counter();
        st.borrow_mut().open_stamp = self.last_stamp;
        let handed = self.data_caption_handed(st, record.as_ref());
        let handed_record = record.as_ref().map(|r| r.borrow().working_copy());
        let handler = self.open_page_as(st, mode, record, bind, false)?;
        self.note_open_end(st, handed_record);
        self.note_open_new_line_landings(st);
        // A view the open left filtered or ordered on the Field table's RelationFieldNo is not measured.
        if self.has_source(st) {
            self.relation_field_no_page_view(&self.page_rec(st))?;
        }
        let trapped = bind.is_none() && st.borrow().caught_by_trap;
        if handler.is_some() || trapped {
            self.data_caption_at_handled_open(st, bind, handed)?;
        }
        Ok(handler)
    }

    /// `page_instance`, for the open of a page in a session whose permissions a test lowered (ADR-062 stage 3): a page opened without
    /// Execute on it ends with FormAbort:Permission (corpus:"LT Y24 Perm Execute" Y24_P20_ExecuteTableDataOnly tdonly_testpage_openview,
    /// Y24_P20_ExecutePageRun tdonly_page_run); a page with AccessByPermission is refused (probe P21). Whether its control
    /// expressions with arithmetic are in a measured shape is decided here, before OnInit (`client_arithmetic_gate`).
    fn page_instance_gated(
        &mut self,
        st: &St,
        (as_part, mode, test_open): (bool, PageMode, bool),
        page: &al_ir::Page,
    ) -> Result<(), Signal> {
        self.page_instance(st)?;
        self.client_arithmetic_gate(st, mode, test_open);
        st.borrow_mut().permission_roles = self.permission_roles.clone();
        if self.permissions.is_none() {
            return Ok(());
        }
        if !as_part && !self.is_request_page(st) && self.permission_page_open_denied(st.borrow().object as usize)? {
            let caption = self.page_caption(st);
            let named = caption == self.engine.program.objects[st.borrow().object as usize].name;
            self.mark_closed(st);
            return Err(Signal::Error(Box::new(if named {
                al_builtins::native::AlError {
                    message: format!("Page {caption} has to close."),
                    code: "FormAbort:Permission".into(),
                    ..Default::default()
                }
            } else {
                al_builtins::native::unpinned_error()
            })));
        }
        if let Some(why) = page.restricted_refusals.first() {
            if self.shadow_active {
                self.shadow_note("unknown", "page open", why);
                return Ok(());
            }
            self.mark_closed(st);
            return unsupported(why.clone());
        }
        Ok(())
    }

    /// The open of `st` ran OnOpenPage and its event: the page view mark and the filter reading take note.
    fn note_opened(&mut self, st: &St, has_source: bool, record: Option<&Rec>) {
        crate::consistent_marks::page_view_opened(st, has_source.then(|| self.page_rec(st)).as_ref());
        self.filter_reading_opened(st, record);
    }

    /// The page's OnOpenPage trigger; `linked` when an action opened the page through RunPageLink, counted in
    /// `PagesState::run_page_link_opening` while the trigger runs.
    pub(crate) fn on_open_page(&mut self, st: &St, linked: bool) -> Result<Option<Value>, Signal> {
        self.pages.run_page_link_opening += u32::from(linked);
        let before = self.rec_before_open(st)?;
        self.note_set_record_filters(st);
        let filters_before = self.filters_before_open(st);
        let caption_before = st.borrow().caption.clone();
        let opened = self.on_open_page_noting_lookup(st);
        // A caption OnOpenPage replaces (set in OnInit, say) stays `Elsewhere`: only OnOpenPage's own is measured.
        if caption_before.is_none() && st.borrow().caption.is_some() {
            st.borrow_mut().caption_set.changed_by_on_open_page();
        }
        self.pages.run_page_link_opening -= u32::from(linked);
        if let Some(filters_before) = filters_before {
            self.note_open_page_filters(st, filters_before);
        }
        self.note_rec_before_open(st, before)?;
        opened
    }

    /// `open_page`, or with `as_part` the opening of a part's page: everything up to and including
    /// the page's OnOpenPage, leaving its rows to the host (`sync_part`), which knows the link.
    pub(in crate::pages) fn open_page_as(
        &mut self,
        st: &St,
        mode: PageMode,
        record: Option<Rec>,
        bind: Option<UiKind>,
        as_part: bool,
    ) -> Result<Option<Handler>, Signal> {
        let source = self.page_source_table(st);
        let saved = std::mem::replace(&mut self.permission_opening_source, source);
        let r = self.open_page_as_inner(st, mode, record, bind, as_part);
        self.mark_released_row(st, true);
        self.permission_opening_source = saved;
        r
    }

    /// The object index of the source table of the page `st` runs; `None` for a page without one.
    pub(in crate::pages) fn page_source_table(&self, st: &St) -> Option<usize> {
        self.object_source_table(st.borrow().object as usize)
    }

    /// The object index of the source table of page object `object`; `None` for a page without one.
    pub(in crate::pages) fn object_source_table(&self, object: usize) -> Option<usize> {
        let engine = self.engine();
        let o = &engine.program.objects[object];
        o.rec_slot.and_then(|s| match o.globals.get(s).map(|g| &g.ty) {
            Some(al_builtins::value::RtType::Record(t, _)) => Some(*t as usize),
            _ => None,
        })
    }

    /// OnOpenPage, noting the lookup mode the page was opened in where the trigger switched it (`opened_as_lookup`).
    /// A TableRelation lookup runs the trigger before the open too (`lookup_pre_open`): the mode before that first run counts.
    pub(in crate::pages) fn on_open_page_noting_lookup(&mut self, st: &St) -> Result<Option<Value>, Signal> {
        let opened_in = {
            let s = st.borrow();
            if s.lookup_kind == LookupKind::Relation {
                s.opened_as_lookup()
            } else {
                s.lookup
            }
        };
        let opened = self.page_trigger(st, "onopenpage", vec![]);
        let mut s = st.borrow_mut();
        s.lookup_before_open_trigger = (s.lookup != opened_in).then_some(opened_in);
        opened
    }

    /// OnInit of a page not constructed yet, the settings it leaves, and the parts' OnInit.
    fn run_page_init(&mut self, st: &St) -> Result<(), Signal> {
        // A `Page` variable whose procedure ran before this open was constructed then, and its
        // OnInit has run (corpus:"POI Tests"/POI_SetterBeforeRunModal_RunsAfterOnInitAndSurvives).
        // A second run of the same variable does not run OnInit again (corpus:"W2 Init Tests":
        // PageVariable_RunModalTwice, BC 27.5 and 29.0); a reopened TestPage is a fresh page (`page_open`).
        let init = st.borrow_mut().begin_open_init();
        if init {
            self.run_oninit(st)?;
        }
        // `Editable(false)` on the variable before it runs applies after OnInit: OnInit still
        // reads Yes (corpus pages/PWPageVariableEditable.al:221-240).
        st.borrow_mut().editable_after_init();
        if st.borrow().editable_off {
            self.shows_setting(st)?;
        }
        // The parts' OnInit runs between the host's OnInit and its OnOpenPage (corpus
        // corpus:"Probe Part Triggers"/PartPage_OnInitRunsBetweenHostOnInitAndHostOnOpenPage).
        self.init_parts(st)?;
        Ok(())
    }

    /// A repeater with ShowAsTree over an IndentationColumn that is a field but not an Integer field is not pinned. One over a page
    /// variable is refused when the TestPage moves between its rows (`tree_over_variable`). The cut itself is made after
    /// OnOpenPage (`apply_tree_cut`).
    fn refuse_tree_over_other_field_type(&mut self, st: &St) -> Result<(), Signal> {
        let Some(expr) = self.tree_indentation(st) else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let name = expr
            .trim()
            .strip_prefix("Rec.")
            .unwrap_or(expr.trim())
            .trim_matches('"')
            .to_string();
        match table.fields.iter().find(|f| f.name.eq_ignore_ascii_case(&name)) {
            Some(f) if !matches!(f.ty, RtType::Integer) => {
                self.mark_closed(st);
                unsupported("ShowAsTree over an IndentationColumn that is not an Integer field (not pinned)")
            }
            _ => Ok(()),
        }
    }

    fn open_page_as_inner(
        &mut self,
        st: &St,
        mode: PageMode,
        record: Option<Rec>,
        bind: Option<UiKind>,
        as_part: bool,
    ) -> Result<Option<Handler>, Signal> {
        let test_open = std::mem::take(&mut self.pages.test_open);
        self.pages.opens_started += 1;
        let rec_unpinned = st.borrow_mut().open_rec_unpinned.take();
        st.borrow_mut().run_page_link_opened = rec_unpinned.is_some();
        st.borrow_mut().run_page_link_open_moved = false;
        st.borrow_mut().create_action_filters = None;
        let rec_fill = st.borrow_mut().open_rec_fill.take();
        let mut handler = None;
        let engine = self.engine();
        let page = page_of(&engine, st);
        page.assumes.iter().for_each(|a| al_builtins::assumptions::assume(*a));
        engine.tables.mark(st.borrow().object as usize);
        engine.events.apps.mark_reached(st.borrow().object as usize);
        self.page_instance_gated(st, (as_part, mode, test_open), page)?;
        self.mark_released_row(st, false);
        let language = al_builtins::format::FormatCtx::language(&*self);
        {
            let mut s = st.borrow_mut();
            let first_run = !s.ran;
            self.forget_flags_at_reopen(&mut s, first_run, (test_open, mode));
            s.open = true;
            s.open_language = Some(language);
            s.writes_before_open = self.tx.write_counts.all;
            s.ran = true;
            s.mode = mode;
            s.cursor = Cursor::None;
            s.draft = false;
            s.new_row_inserted_by_trigger = false;
            s.test_opened_new = test_open && s.test_opened_new && mode != PageMode::View;
            s.opened_by_test = test_open;
            s.mode_switched_since_open = false;
            s.forget_pinned_scenario();
            s.closed_by = None;
            s.never_stored = false;
            s.dirty = false;
            s.frozen_visible = Vec::new();
            s.visible_route_unmeasured = false;
            s.forget_captions_at_open();
            s.moving_next = false;
            s.window.clear();
            s.window.from_start = false;
            s.window.forget_end();
            s.window.whole = false;
            s.opened_on_moved_rec = false;
            s.onopenpage_kept_rec = false;
            s.forget_moved_rec_open();
            s.temp_reads_once_more = false;
            s.reads_once_more_in = None;
            s.focus = None;
            s.focus_in_row = false;
            s.errors = Vec::new();
            s.trigger_errors = Vec::new();
            s.set_no_row(crate::pages::blank_record::NoRow::Off);
            s.reset_empty_open();
            s.refused = false;
            s.pending = None;
            s.result = None;
            s.forget_editable_set_by_code();
            s.set_controls = Vec::new();
            s.agr_xrec = None;
            s.agcr_xrec = None;
            s.row_vars = Default::default();
            s.row_exprs = Default::default();
            s.row_exprs_live = false;
            s.row_prop_vars = Default::default();
            s.agcr_after_new = false;
            reset_host_row_flags(&mut s);
            s.expanded = Vec::new();
            s.tree_shown = Vec::new();
            s.caption_at_open(first_run);
            s.opening = true;
            s.set_record_after_close = false;
            s.row_before_action = None;
            s.left_row_unmeasured = false;
            s.ran_non_modal = false;
            s.or_group_dropped = false;
            s.unpinned_filter_fields = Vec::new();
            s.view_number_fields = Vec::new();
            s.placeholder_line = false;
            reset_row_line_flags(&mut s);
            s.parts = Vec::new();
            s.closed_parts = Vec::new();
            s.areas = self.application_areas.clone();
        }
        if let Err(e) = self.create_parts(st) {
            self.mark_closed(st);
            return Err(e);
        }
        let has_source = self.has_source(st);
        // SourceTableView is the page's own view of its table (corpus
        // pages/triggers/TestPageFindRecord.al:192 PlainPage_WithoutTheTriggers_WalksTheTableDescending);
        // how it combines with the view of a record handed to Page.Run is pinned by corpus:"LT P145 Page Run View".
        let source_view = engine.program.objects[st.borrow().object as usize]
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("SourceTableView"))
            .map(|(_, v)| crate::views::property_view(v.trim()));
        // A request page's SourceTableView leaves its `Rec` without the view's filter: OnOpenPage reads `VERSION(1)
        // SORTING(DocNo,LineNo)`, no filters and every row (corpus:"LT Y Request Page Tests"/SourceTableView_RequestPageRecord_HasTheView, a view that sorts by
        // the primary key and filters with a CONST). Another sorting or another kind of filter is not pinned.
        let source_view = match source_view {
            Some(view) if self.is_request_page(st) && has_source => {
                self.request_source_view_pinned(st, &view)?;
                None
            }
            other => other,
        };
        self.note_part_order_before_view(st, has_source)?;
        // The part control's SubPageView comes first: its filters land in the link group, its
        // sorting and order set the key and direction. The part page's own SourceTableView then
        // sets only the halves it names (corpus the file header of corpus:"SPO Tests").
        let sub_view = self.sub_page_view(st).map(|v| crate::views::sub_page_view_text(&v));
        if let (Some(view), true) = (&sub_view, has_source) {
            let rec = self.page_rec(st);
            let table = self.table(&rec)?;
            self.set_view_in(&rec, &table, view, Some(parts::LINK_GROUP), false, true, false)?;
        }
        // A record handed to Page.Run brings its own filters, key and order; they come first and the page's
        // SourceTableView then adds to them: the record's filters stay in their groups, the view's land in group 2 beside the
        // record's own group 2, the view's SORTING replaces the record's key and the record's direction stays (types/text-code-char/
        // corpus:"LT P145 Page Run View"/P145_A_RecFilterSameFieldAsView, corpus:"LT P145 Page Run View"/P145_A_RecFilterOverlappingView, corpus:"LT P145 Page Run View"/P145_A_RecFilterOtherField, corpus:"LT P145 Page Run View"/P145_A_RecKeyDescending,
        // _RecKeyPrimary, _RecFilterInGroup1, _RecFilterInGroup2). A view that names an ORDER is an assumption (page-run-record-view-order-applies).
        // A stored record handed to a card whose source table is temporary: BC shows the row (OnAfterGetRecord reads it,
        // corpus:"LT BE Card OnFindRecord Tests"/CardTemp_PageRun_StoredRec `O:1/stored/;R:1/stored/`), but
        // whether the row is copied into the page's temporary table or read from the database (which decides what the page
        // writes, counts and steps to) is not pinned: refused (docs/probes-needed.md).
        // A record keyed on a row-dependent FlowField: refused (`page_record_refusal`).
        self.page_record_refusal(st, record.as_ref(), has_source)?;
        let record = self.record_without_its_view(st, record)?;
        note_handed_primary(st, record.as_ref());
        self.note_given_record(st, record.as_ref());

        if let (Some(r), true) = (&record, has_source) {
            let rec = self.page_rec(st);
            let src = r.borrow();
            let mut dst = rec.borrow_mut();
            dst.take_buffer(&src, al_builtins::marks::Transfer::PageRun);
            dst.filters = src.filters.clone();
            dst.key = src.key;
            dst.adhoc = src.adhoc.clone();
            // The marks and MarkedOnly come along: the page shows the marked rows only, of a real and of a temporary record
            // (corpus:"LT P146 View Marked Temp"/P146_PageRunModal_MarkedOnly_Real, corpus:"LT P146 View Marked Temp"/P146_PageRunModal_Temporary
            // P146_PageRunModal_Temporary). A page variable's SetRecord or SetTableView with marks is refused there (not pinned).
            dst.marks = src.marks.clone();
            dst.marked_only = src.marked_only;
            // A record that is no temporary one (a view only, see SetTableView) leaves a page whose source table is temporary on its own rows.
            if src.temporary || !dst.temporary {
                dst.temporary = src.temporary;
                dst.temp_id = src.temp_id.clone();
            }
            dst.ascending = src.ascending;
        }
        if let (Some(view), true) = (source_view, has_source) {
            // A view that names an ORDER on a page run on a record: the view's direction wins over the record's, whatever
            // the record's key and direction (corpus:"LT P145 Page Run View"/SfSeed, corpus:"LT P145 Page Run View"/SF_B_NoRecordArgument, corpus:"LT P145 Page Run View"/SF_B_EmptyRecord, corpus:"LT P145 Page Run View"/SF_B_RecViewKeyAscending, corpus:"LT P145 Page Run View"/SF_B_RecViewKeyDescending, corpus:"LT P145 Page Run View"/SF_B_RecOtherKeyAscending, corpus:"LT P145 Page Run View"/SF_B_RecFilterAscending, corpus:"LT P145 Page Run View"/SF_C_NoRecordArgument, corpus:"LT P145 Page Run View"/SF_C_RecViewKeyDescending, corpus:"LT P145 Page Run View"/SF_C_RecPrimaryKeyDescending, corpus:"LT P145 Page Run View"/SfListCHandler, SF_B_*, SF_C_*).
            // A record an action's RunObject hands it has its own assumption (run-page-link-target-view, runobject.rs).
            let rec = self.page_rec(st);
            let table = self.table(&rec)?;
            // The platform applies the view in filter group 2: the page's own AL reads it with
            // FilterGroup(2) and finds group 0 empty (corpus testpage/TestPageSourceTableView.al:
            // FiltersAreInFilterGroup2WhenOnOpenPageRuns).
            // The filters the handed record carries in group 2 (Bank Acc. Reconciliation.OpenWorksheet sets the statement there) stay: the view
            // adds its own to the group instead of replacing it (corpus:"LT P145 Page Run View"/P145_A_RecFilterInGroup2).
            let kept: Vec<_> = if record.is_some() {
                rec.borrow().filters.iter().filter(|f| f.group == 2).cloned().collect()
            } else {
                Vec::new()
            };
            let crate::views::PageSourceView {
                view,
                enum_consts,
                blank_dates,
                number_fields,
            } = match crate::views::page_source_view(&table, &view) {
                Ok(v) => v,
                Err(e) => {
                    self.mark_closed(st);
                    return Err(e);
                }
            };
            // The text a `0D` view filter reads back as is not pinned: a page with code that could read it is refused, and a
            // TestPage Filter read of the field refuses (see `test_filter_op`).
            if !blank_dates.is_empty() {
                if self.page_code_runs(st, true) {
                    self.mark_closed(st);
                    return unsupported(
                        "SourceTableView const(0D) or filter(0D) on a page with code that could read the filter (its text is not pinned)",
                    );
                }
                st.borrow_mut().unpinned_filter_fields = blank_dates;
            }
            // Pinned for a page the test opened itself (OpenView, corpus:"PG VwBlank Tests"/TryReadC20Const, corpus:"PG VwBlank Tests"/SourceTableView_C20Const_RowsAndFilters, corpus:"PG VwBlank Tests"/TryReadReported, corpus:"PG VwBlank Tests"/SourceTableView_Reported_RowsAndFilters); a page run with a record keeps the
            // earlier reading.
            if test_open && record.is_none() {
                st.borrow_mut().view_number_fields = number_fields;
            }
            self.set_view_in(&rec, &table, &view, Some(2), sub_view.is_some(), false, false)?;
            merge_view_filters(&mut rec.borrow_mut(), &enum_consts, kept);
            self.mark_page_view(st, (test_open, record.is_some(), sub_view.is_some()), &rec);
        }
        if has_source {
            self.refuse_tree_over_other_field_type(st)?;
        }
        let result = (|| {
            self.run_page_init(st)?;
            let mut unattended = false;
            if let Some(kind) = bind {
                if self.pages.lenient_bind {
                    // A RunObject action opens the page, runs OnInit and OnOpenPage, and only then
                    // looks for a handler; with none it goes no further, so the first row is never
                    // read (testpage/TestPageRunObjectContracts.al:330-346: "card.OnInit;card.OnOpenPage;").
                    // A page opened in Create mode reads its new row first (:corpus:"ARPX Tests"/ActionCreate_NoHandler_TableWithRows, corpus:"ARPX Tests"/ActionCreate_NoHandler_EmptyTable).
                    let object = st.borrow().object;
                    handler = self.try_bind_page_handler(kind, object)?;
                    unattended = handler.is_none() && mode != PageMode::New;
                } else {
                    handler = Some(self.bind_page_handler(kind, st.borrow().object)?);
                }
            }
            // The parameters string of `Report.RunRequestPage(Id, Parameters)`, after OnInit (see `run_request_page`).
            let seed = st.borrow_mut().request_seed.take();
            if let Some(xml) = seed {
                let (inst, exts, object) = {
                    let s = st.borrow();
                    (
                        s.instance.clone().expect("an open request page"),
                        s.ext_instances.clone(),
                        s.object as usize,
                    )
                };
                self.refuse_seeded_view_after_init(&inst, object, &xml)?;
                self.apply_request_parameters(&inst, &exts, object, &xml, crate::pages::ParamsCall::RunRequestPage)?;
            } else {
                self.restore_page_values(st)?;
            }
            self.check_page_events(st, handler.is_some())?;
            // A temporary source: Rec as it stands before OnOpenPage, to tell a row set before the open from one OnOpenPage set.
            let (before_open, part_mark) = (self.temp_rec_mark(st, has_source)?, self.part_rec_mark(st, has_source)?);
            if let (Some(why), true) = (rec_unpinned, has_source) {
                self.page_rec(st).borrow_mut().unpinned_buffer = Some(why);
            }
            // The linked fields of an action's `RunPageLink`, filled into Rec before OnOpenPage; the others stay blank
            // (corpus:"ARLG Tests", see `run_page_link_fill`).
            if has_source {
                let rec = self.page_rec(st);
                let mut r = rec.borrow_mut();
                r.run_page_link = None;
                if let Some((fill, link)) = &rec_fill {
                    for (pos, value) in fill {
                        r.fields[*pos] = value.clone();
                    }
                    r.run_page_link = rec_unpinned.map(|_| link.clone());
                }
            }
            self.pages.run_page_link_open_moved = false;
            self.drop_handed_or_group(st, has_source);
            if std::mem::take(&mut st.borrow_mut().open_create_measured) && has_source {
                let filters = self.page_rec(st).borrow().filters.to_vec();
                st.borrow_mut().create_action_filters = Some(filters);
            }
            let filled = (has_source && rec_fill.is_some()).then(|| self.page_rec(st));
            let opened = self.on_open_page_by_action(st, filled, rec_unpinned.is_some());
            st.borrow_mut().opening = false;
            st.borrow_mut().run_page_link_open_moved = std::mem::take(&mut self.pages.run_page_link_open_moved);
            if rec_unpinned.is_some() && has_source {
                self.page_rec(st).borrow_mut().unpinned_buffer = None;
            }
            // An error out of the OnOpenPage of a request page with a source table, with its handler bound, is not pinned: it could
            // leave the handler queued for a later codeunit (corpus reports/request-page/RsRequestPageRec.al:153, report 88563;
            // al-runner issue 5756). Without a handler the run fails before OnOpenPage (corpus:"LT Y Request Page Tests"/RS_RequestPageRec_NoHandler_FailsBeforeOnOpenPage).
            if let Err(Signal::Error(_)) = &opened {
                if has_source && self.is_request_page(st) {
                    return unsupported(
                        "an error out of the OnOpenPage of a request page with a source table (whether its handler stays queued is not pinned)",
                    );
                }
            }
            opened?;
            self.note_temp_rec_kept(st, before_open)?;
            self.page_event(st, "onopenpageevent", None, None)?;
            self.note_part_rec_moved(st, part_mark)?;
            self.cut_rec_after_onopenpage(st, has_source)?;
            self.note_opened(st, has_source, record.as_ref());
            if unattended {
                return Ok(());
            }
            let mut new_line = has_source && self.offers_new_line_at_open(st)?;
            // A record handed to the page filtered to one Enum or Option value the blank row does not hold: no blank line shows
            // (corpus:"LT CE Page Run Tests" RunModal_EnumFilter_RowsAndNewRowDefault, RunModal_OptionFilter_RowsAndNewRowDefault,
            // `[2][5]`; a Boolean filter the blank row matches keeps it, corpus:"Test Modal New Row Line"/Plain_RunModalById_HasTheNewRowLine).
            if new_line {
                if let Some(r) = &record {
                    if self.enum_filter_excludes_blank(st, r)? {
                        new_line = false;
                    }
                }
            }
            st.borrow_mut().new_line = new_line;
            self.freeze_visible(st)?;
            self.client_xor_open(st, mode, test_open, false)?;
            // The parts open right after the host's own OnOpenPage, before its first row is read
            // (corpus:"Test Page Part Agcr Tests"/PartFiresOnHostOpen_NoTouch).
            self.open_parts(st)?;
            if as_part {
                return Ok(());
            }
            let waiting = self.parts_waiting_refresh(st);
            st.borrow_mut().open_read = true;
            let opens = self.pages.opens_started;
            let (loaded, origin) = self.traced(st, |s| s.load_first_row_at_open(st, mode, record.is_some()));
            st.borrow_mut().open_read = false;
            st.borrow_mut().test_opened_new = false;
            st.borrow_mut().field_captions_settled = true;
            let fed = (record.is_some() || opens != self.pages.opens_started, handler.is_some());
            let loaded = self.page_open_read_denial(st, (mode, test_open), fed, origin.as_deref(), loaded)?;
            self.open_row_error(st, mode, test_open, loaded, origin)?;
            self.client_arithmetic_open_error(st)?;
            self.client_xor_open(st, mode, test_open, true)?;
            // A card over a table with no row to show stands on a blank Rec that was never stored: an action cannot have deleted it.
            if has_source && !self.is_list(st) && st.borrow().cursor == Cursor::Row && !st.borrow().draft {
                let rec = self.page_rec(st);
                let never = self.stored_row(&rec)?.is_none();
                st.borrow_mut().never_stored = never;
            }
            self.note_open_without_rows(st)?;
            self.sync_parts_at_list_open(st)?;
            self.refresh_parts_then_fn_tail(st, &waiting)
        })();
        if let Err(e) = result.map_err(|e| self.client_arithmetic_failed_open(st, e)) {
            // The open raises the error itself and leaves the variable closed
            // (corpus the file header of corpus:"TPT Teardown Tests").
            self.mark_closed(st);
            return Err(e);
        }
        self.settle_modal_worksheet_first_row(st);
        // Every page of the tree computes its expression values as it opens (corpus:"LT QJ Part Propagation Tests"/RP_SharedState_FactBoxAction `opened`).
        if !as_part {
            self.shown_opened(st);
        }
        Ok(handler)
    }

    /// Whether the page declares OnFindRecord and its SourceTableView has a WHERE part: the shape
    /// corpus:"LT QC Find View Tests" pins (corpus bump 33).
    pub(in crate::pages) fn find_page_filtered_view(&self, st: &St) -> bool {
        self.declares(st, "onfindrecord")
            && self.engine.object_facts[st.borrow().object as usize].has_source_table_view
            && self.source_view_filters(st)
    }

    /// `find_page_filtered_view` on a page with neither OnAfterGetRecord nor OnAfterGetCurrRecord, the pages of writer QC's probe:
    /// moves inside the rows the client holds ask the page nothing (corpus:"LT QC Find View Tests"/ViewList_FirstNextLastPrevious, corpus:"LT QC Find View Tests"/ViewList_GoToKey, corpus:"LT QC Find View Tests"/NextList_NextLog, corpus:"LT QC Find View Tests"/DocPart_OpenEdit_LinesOfH2).
    /// Pinned for an ascending view and for a descending one on a List page; a descending part is refused by
    /// `refuse_descending_filtered_find_move`.
    /// Also a List page (not a part) with Editable = false whose SourceTableView only sorts, ascending or descending: it moves as
    /// the filtered view does (testpage/PnF06FindListMoves.al:1521-1934 RK_Desc_* and RK_Asc_*, pages 88070-88073;
    /// `sorted_find_list_pinned`).
    pub(in crate::pages) fn filtered_find_list_without_row_triggers(&self, st: &St) -> bool {
        (self.find_page_filtered_view(st) || self.sorted_find_list_pinned(st))
            && !self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onaftergetcurrrecord")
            && (self.page_rec(st).borrow().ascending || self.descending_find_list_pinned(st))
    }

    /// A List page (not a part), Editable = false, with OnFindRecord and a SourceTableView without a WHERE part: the shape of writer
    /// RK's pages 88070-88073 (corpus:"LT PnF Find List Moves"), whose moves ask the page nothing. An editable page, a part, or a page whose
    /// view sets no key is not pinned.
    pub(super) fn sorted_find_list_pinned(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let props = &self.engine.program.objects[object].properties;
        self.declares(st, "onfindrecord")
            && self.engine.object_facts[object].has_source_table_view
            && !self.source_view_filters(st)
            && props
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case("SourceTableView") && crate::views::view_clauses(v).sorting)
            && props
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case("Editable") && v.trim().eq_ignore_ascii_case("false"))
            && self.descending_find_list_pinned(st)
    }

    /// A List page (not a part) with OnFindRecord, a descending filtered SourceTableView and no row trigger: its moves ask the
    /// page nothing, as on an ascending view (testpage/PnF06FindListMoves.al:825-908 QV_DescKind_FindOnly_Moves
    /// and QV_DescKind_FindNext_Moves, every move's log empty; AL Runner issue 5682). A part is not pinned.
    pub(super) fn descending_find_list_pinned(&self, st: &St) -> bool {
        st.borrow().host.is_none()
            && matches!(
                self.engine.object_facts[st.borrow().object as usize].page_type,
                Some(al_ir::PageType::List)
            )
    }

    /// A move (First, Last, Next, Previous, GoToKey) on a list with OnFindRecord, a descending filtered SourceTableView and no row
    /// trigger: the rows it lands on are pinned (corpus:"LT QC Find View Tests"/DescList_OpenAndWalk `first = Yes:5`, `walk = 5,3,1`), whether
    /// the page is asked for them is not: refused.
    pub(in crate::pages) fn refuse_descending_filtered_find_move(&self, st: &St) -> Result<(), Signal> {
        if self.is_list(st)
            && self.find_page_filtered_view(st)
            && !self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onaftergetcurrrecord")
            && !self.page_rec(st).borrow().ascending
            && !self.descending_find_list_pinned(st)
        {
            return unsupported(
                "a move on a list with OnFindRecord and a descending filtered SourceTableView (whether the page is asked is not pinned)",
            );
        }
        Ok(())
    }

    /// Whether the page's SourceTableView has a WHERE part.
    pub(super) fn source_view_filters(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.engine.program.objects[object]
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("SourceTableView"))
            .is_some_and(|(_, v)| crate::views::view_clauses(v).filters)
    }

    /// Whether the blank row of a page run on `rec` fails one of `rec`'s filters on a field the new row does not take from the
    /// filter (a key field, or any field with PopulateAllFields, takes a single value): true for a single Enum or Option value
    /// (pinned, see the caller); any other filter keeps the blank line.
    pub(super) fn enum_filter_excludes_blank(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        let table = rec.borrow().table as usize;
        let fresh = self.initial_fields(table);
        let object = st.borrow().object as usize;
        let populate_all = self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("PopulateAllFields") && is_true(v));
        let engine = self.engine.clone();
        let Some(t) = engine.program.objects[table].table.as_ref() else {
            return Ok(false);
        };
        let mut hidden = false;
        // The page's own record decides what it shows: a SourceTableTemporary, a SourceTableView where() or a filter OnOpenPage
        // added keeps main's rule (no cell has one), and so does a record whose filters are not the handed ones.
        let page_rec = self.page_rec(st);
        for f in rec.borrow().filters.iter() {
            let single = match &f.expr {
                al_builtins::filter::FilterExpr::Range(Some(a), Some(b)) => ops::compare(a, b).is_ok_and(|o| o.is_eq()),
                al_builtins::filter::FilterExpr::Eq(_) => true,
                _ => false,
            };
            if single && (populate_all || t.keys[0].contains(&f.field)) {
                continue;
            }
            if f.expr.matches(&fresh[f.field])? {
                continue;
            }
            let typed_single = matches!(&f.expr, al_builtins::filter::FilterExpr::Range(Some(_), Some(_))) && single;
            // A List caught by Trap from Page.Run(Id, Rec) keeps it last for an Option value, alone or next to one Boolean,
            // Integer or Code filter, all in filter group 0 (corpus PR 2058 at c322d074, HandedFilterCardLanding.al:1179
            // `b1a`-`b2b`, :1197 `b3`; HandedFilterPageFacts.al:2309 P15_Reads `opt` `rows=2,3,0,`); the pinned cells run
            // RunModal in lookup mode.
            if typed_single
                && matches!(t.fields[f.field].ty, RtType::Option(_))
                && self.trapped_list_run(st)
                && crate::records::same_filters(&page_rec.borrow().filters, &rec.borrow().filters)
                && Self::option_new_line_filter_set(t, &page_rec.borrow().filters)
                && self.one_or_two_stored_matches(&page_rec)?
            {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TrappedListOptionFilterNewLine);
                continue;
            }
            if typed_single && matches!(t.fields[f.field].ty, RtType::Enum(_) | RtType::Option(_)) {
                hidden = true;
                continue;
            }
            // Any other filter the blank row fails keeps the blank line: a Boolean (pages/triggers/
            // corpus:"LT MLK Tests" P157_NonKeyFilter `[0///No/]` with Active = true), and the Text, Code and range shapes
            // 63 baseline cases walk past (corpus:"W1 Nav Tests", corpus:"LT MLK Tests", P197, P157 and others; the
            // lane-page-views PR lists them).
        }
        Ok(hidden)
    }

    /// Whether one or two stored rows pass `rec`'s filters, the counts of the cells that keep the blank line (HandedFilterCardLanding.al
    /// :1179 b1a two rows, b1b, b1c, b2a, b2b, b3 one row; HandedFilterPageFacts.al:2309 P15_Reads `opt` two rows). A temporary
    /// source and every other count (none, three, twenty) keep main's rule.
    fn one_or_two_stored_matches(&mut self, rec: &Rec) -> Result<bool, Signal> {
        if rec.borrow().temporary {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        Ok(matches!(
            self.record_op(RecordOp::Count, &probe, &mut [])?,
            Value::Integer(1 | 2)
        ))
    }

    /// The filter sets of the cells that keep the blank line for an Option value (`enum_filter_excludes_blank`), by equality:
    /// in filter group 0 one Option filter of a single value alone (HandedFilterCardLanding.al:1179 `b1a`-`b1c`), or with
    /// `Flag = true` or `Flag = false` as a single value (`b2a`, `b2b`), or with an Integer range of two different ends
    /// (`b3`, Num 25..45), or with a Code range of two different ends (HandedFilterPageFacts.al:2309 P15_Reads `opt`, Tag B2..D4).
    /// Two Option filters, another group, a two-value Boolean range, an Integer or Code single value and every other filter
    /// keep main's rule.
    fn option_new_line_filter_set(t: &al_ir::Table, filters: &[al_builtins::filter::FieldFilter]) -> bool {
        use al_builtins::filter::FilterExpr;
        let option_single = |f: &al_builtins::filter::FieldFilter| {
            matches!(t.fields[f.field].ty, RtType::Option(_))
                && matches!(&f.expr, FilterExpr::Range(Some(Value::Option(a, _)), Some(Value::Option(b, _))) if a == b)
        };
        let companion = |f: &al_builtins::filter::FieldFilter| match (&t.fields[f.field].ty, &f.expr) {
            (RtType::Boolean, FilterExpr::Range(Some(Value::Boolean(a)), Some(Value::Boolean(b)))) => a == b,
            (RtType::Integer, FilterExpr::Range(Some(Value::Integer(a)), Some(Value::Integer(b)))) => a < b,
            (RtType::Code(_), FilterExpr::Range(Some(Value::Code(a)), Some(Value::Code(b)))) => a < b,
            _ => false,
        };
        filters.iter().all(|f| f.group == 0)
            && match filters {
                [o] => option_single(o),
                [a, b] => (option_single(a) && companion(b)) || (option_single(b) && companion(a)),
                _ => false,
            }
    }

    /// A List the static `Page.Run(Id, Rec)` ran, caught by `TestPage.Trap`, not modal.
    fn trapped_list_run(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.engine.object_facts[object].page_type == Some(al_ir::PageType::List)
            && st.borrow().trapped_static_run_with_record()
    }

    /// Whether the page has code that runs after OnOpenPage and could read its `Rec`: another trigger, a control or action
    /// trigger, an extension; with `open`, OnInit and OnOpenPage count too.
    pub(super) fn page_code_runs(&self, st: &St, open: bool) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        page.triggers
            .iter()
            .any(|(n, _)| open || (n != "oninit" && n != "onopenpage"))
            || !page.extensions.is_empty()
            || !page.ext_triggers.is_empty()
            || page
                .controls
                .iter()
                .any(|c| !c.triggers.is_empty() || !c.ext_triggers.is_empty())
    }

    /// Filters OnOpenPage left in `FilterGroup(-1)` do not limit the rows the page shows: the record counts the OR rows inside the
    /// trigger, the page shows every row (corpus:"LT CD TestPage Leads"/Item63_FilterGroupMinus1_InOnOpenPage).
    /// Later code reads Rec without them (`or_group_drop_pinned` says which shapes are pinned; the others are refused on a page
    /// with code that could read Rec later). A TestPage `Filter` read is pinned with MarkedOnly only (see `test_filter_op`).
    pub(super) fn drop_or_group(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        if !rec
            .borrow()
            .filters
            .iter()
            .any(|f| f.group == al_builtins::filter::OR_GROUP)
        {
            return Ok(());
        }
        let reads_later = self.page_code_runs(st, false);
        if reads_later && !self.or_group_drop_pinned(st) {
            return unsupported(
                "FilterGroup(-1) filters left by OnOpenPage, with marks but without MarkedOnly, on a page with code that runs later (what Rec holds then is not pinned)",
            );
        }
        rec.borrow_mut()
            .filters
            .retain(|f| f.group != al_builtins::filter::OR_GROUP);
        st.borrow_mut().or_group_dropped = true;
        Ok(())
    }

    /// A Worksheet run modally: First right after the open, on the row it opened on, reads nothing (testpage/
    /// corpus:"LT RM Ws Gone Row Tests"/RM_Ws_RunModal_DeleteAllUpdate `handler first = Yes`, `handler open log` only the open's reads).
    /// Opened by OpenEdit, OpenView or Page.Run, or another page type, First keeps reading the row as before (not pinned).
    fn settle_modal_worksheet_first_row(&self, st: &St) {
        let engine = self.engine();
        if st.borrow().modal
            && engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::Worksheet)
            && self.is_list(st)
            && st.borrow().cursor == Cursor::Row
            && !st.borrow().draft
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
        {
            st.borrow_mut().settled_first_row = true;
        }
    }

    /// An AL error escaping the first row a TestPage reads when it opens. OpenEdit of a card turns an error of OnFindRecord,
    /// OnAfterGetRecord or OnAfterGetCurrRecord into "Page <caption> has to close." (corpus testpage/
    /// CcPageLeads.al:520-557, TriggerError_OnFindRecord, _OnAfterGetRecord, _OnAfterGetCurrRecord). OpenView raises the error
    /// itself (corpus:"TPT Teardown Tests"/CardTrigger_FailedOpen_Act_RaisesNotOpen, corpus:"TPT Teardown Tests"/CardTrigger_FailedOpen_SetValue_RaisesNotOpen, corpus:"TPT Teardown Tests"/CardTrigger_FailedOpen_First_RaisesNotOpen, CardTrigger_FailedOpen_*), and an error of a control
    /// expression comes out as it is at OpenEdit too (corpus:"AFT Expression Timing Tests"/FailingFormat_OpenEditRaisesTheExpressionError
    /// FailingFormat_OpenEditRaisesTheExpressionError). What OpenEdit of another page type raises for such a trigger error is
    /// not pinned: its text and code cannot be read. Pages opened any other way keep their own rules.
    pub(super) fn open_row_error(
        &mut self,
        st: &St,
        mode: PageMode,
        test_open: bool,
        r: Result<(), Signal>,
        origin: Option<String>,
    ) -> Result<(), Signal> {
        let row_trigger = matches!(
            origin.as_deref(),
            Some("onfindrecord" | "onaftergetrecord" | "onaftergetcurrrecord")
        );
        let e = match r {
            Err(Signal::Error(e)) if test_open && mode == PageMode::Edit && row_trigger => e,
            other => return other,
        };
        // A control add-in call (the add-in is never created in a test session) does not close the page: OpenEdit of a card
        // raises the add-in's error itself, out of OnAfterGetRecord with its own code and out of OnAfterGetCurrRecord with
        // `:TargetInvocation` added (corpus:"LT AC ControlAddIn" TZ_CallInOnAfterGetRecord_TestPageOpen,
        // TZ_CallInOnAfterGetCurrRecord_TestPageOpen, BC28PLUS). Out of OnFindRecord it is not pinned.
        if e.code == crate::control_add_in::NOT_CREATED {
            // Pinned by corpus:"LT AC ControlAddIn" TZ_CallInOnAfterGetRecord_TestPageOpen, TZ_CallInOnAfterGetCurrRecord_TestPageOpen, TZ_CallInOnClosePage_TestPageClose, TZ_TwoProceduresFromActions_PageStaysUsable (was assumption `control-add-in-call-trigger-contexts`).
            let mut e = e;
            match origin.as_deref() {
                Some("onaftergetrecord") if self.is_card(st) && self.has_source(st) => return Err(Signal::Error(e)),
                Some("onaftergetcurrrecord") if self.is_card(st) && self.has_source(st) => {
                    e.code = format!("{}:TargetInvocation", e.code);
                    return Err(Signal::Error(e));
                }
                _ => return Err(Signal::Error(Box::new(al_builtins::native::unpinned_error()))),
            }
        }
        if self.is_card(st) && self.has_source(st) {
            if let Some(withheld) = self.client_arithmetic_row_trigger_error(st) {
                return Err(withheld);
            }
            let caption = self.page_caption(st);
            return Err(self.has_to_close(st, &e, caption));
        }
        Err(Signal::Error(Box::new(al_builtins::native::unpinned_error())))
    }

    /// Whether the implicit row of a page over no table runs OnAfterGetRecord (see `load_first_row`).
    fn no_source_runs_after_get_record(&self, st: &St, confirm: bool) -> bool {
        (!self.is_card(st) || self.is_request_page(st)) && !self.no_source_type_pinned(st) && !confirm
    }

    /// Whether reading the implicit row of a page over no table runs AL code: a row trigger of the page or an extension, a
    /// subscriber of its row events, or a property `populate_expressions` evaluates (the source expressions themselves are
    /// evaluated by the read of the control).
    pub(in crate::pages) fn no_source_row_runs_code(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let after_get_record = self.no_source_runs_after_get_record(st, self.no_source_confirm_shape(st));
        (after_get_record
            && (self.declares_or_ext_declares(st, "onaftergetrecord")
                || engine.events.is_subscribed(object, "onaftergetrecordevent")))
            || self.declares_or_ext_declares(st, "onaftergetcurrrecord")
            || engine.events.is_subscribed(object, "onaftergetcurrrecordevent")
            || page_of(&engine, st).controls.iter().any(|c| {
                c.prop("captionclass").is_some()
                    || matches!(
                        c.prop("autoformatexpression"),
                        Some(ir::PropVal::Routine(_) | ir::PropVal::Ext(..))
                    )
            })
    }

    /// The first row a page shows when it opens (or when a part is linked afresh).
    pub(in crate::pages) fn load_first_row(
        &mut self,
        st: &St,
        mode: PageMode,
        with_record: bool,
    ) -> Result<(), Signal> {
        let has_source = self.has_source(st);
        if !has_source {
            // OpenNew of a page over no table: by page type (`no_source_open_new`).
            if mode == PageMode::New && !self.is_request_page(st) && self.no_source_open_new(st)? == NoSourceNew::Denied
            {
                return Err(self.no_source_open_new_denied(st)?);
            }
            // A page over no table shows its one implicit row: the expressions, then OnAfterGetCurrRecord. A card runs no
            // OnAfterGetRecord (P146PageExprSetValue.al:420 QG_NoSource_OpenEdit_StepLog, :440 QG_NoSource_OpenView_StepLog
            // `qg open;qg agcr;`), nor does any page type `no_source_type_pinned` names (corpus:"LT PNS Events"/NoSourceList_OpenView_EventLog
            // NoSourceList_OpenView_EventLog `List.page.OnOpenPage;List.OnOpenPageEvent;List.page.OnAfterGetCurrRecord;...`, and the
            // same log for every page type there); for another page type it is not pinned and stays as it was.
            st.borrow_mut().cursor = Cursor::Row;
            self.populate_expressions(st)?;
            // A ConfirmationDialog the test opened with OpenView or OpenNew runs none either (corpus PR 2041,
            // corpus-pr2041:"LT PNS Events"/NoSourceConfirmDialog_OpenView_EventLog and _OpenNew_EventLog: the log has no OnAfterGetRecord).
            let confirm = self.no_source_confirm_shape(st);
            if confirm && self.declares(st, "onaftergetrecord") {
                super::super::no_source_events::mark_no_source_confirm();
            }
            if self.no_source_runs_after_get_record(st, confirm) {
                self.page_trigger(st, "onaftergetrecord", vec![])?;
            }
            self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
            self.no_source_open_current_record_event(st)?;
            return Ok(());
        }
        // The page that cannot insert fails its OpenNew here, after OnInit and OnOpenPage (`open_mode`).
        if mode == PageMode::New
            && st.borrow().test_opened_new
            && self.open_on(st, OpenRoute::TestOpenNew, mode) == OpenOn::InsertDenied
        {
            return Err(self.insert_denied_open_error(st)?);
        }
        let (mode, with_record) = self.open_new_load(st, mode, with_record)?;
        if mode == PageMode::New {
            // corpus testpage/TestPageCreateModeNewRecordArgs.al:212-239: OnOpenPage, then
            // OnNewRecord with BelowxRec true and xRec on the last row.
            // A page with an OnFindRecord trigger is opened the same way: the trigger is not asked, xRec is the last row
            // (corpus:"LT OpenNew FindRecord", a card and a list, empty and with rows).
            self.ret_used = true;
            let rec = self.page_rec(st);
            let last = self.record_op(RecordOp::FindLast, &rec, &mut [])?;
            self.open_new_draft(st, !matches!(last, Value::Boolean(true)))?;
            st.borrow_mut().draft_from_open = true;
            return Ok(());
        }
        self.group1_set_at_open(st, with_record)?;
        let row_before_open = self.card_opens_from_row_before_open(st, with_record)?;
        if with_record || row_before_open.is_some() {
            // The page opens on the record the caller handed it, when that row exists
            // (corpus:"Test Page Run Handler Tests"/PageHandlerReceivesTheRecordPassedToPageRun).
            let find_from_rec = row_before_open == Some(true);
            let rec = self.page_rec(st);
            // A list that serves its rows from OnFindRecord is asked `=>` for the record it was handed, as the page holds it,
            // and reads on from there as when it opens (corpus:"LT AI List Paging Order"/PageRun_RecordOnFifthRow
            // `F:=>=Yes;R:R1005;...;R:R1012;N:1=0;R:R1005;N:-1=-1;R:R1004;...;R:R1001;N:-1=0`, corpus:"LT AI List Paging Order"/PageRun_RecordWithFilterOnFifthRow).
            // A card is asked `=` once, after OnOpenPage, with Rec as OnOpenPage left it, over a temporary or a database
            // table (pages/triggers/BeCardOnFindRecord.al:292 CardTempFind_PageRun_TempRec `F:=:1/passed/in memory`,
            // :309 CardTempFind_PageRun_StoredRec, and the CardDbFind_* tests).
            // Without a record, a Card's trigger has answered yes to `=` already (`card_opens_from_row_before_open`).
            if self.declares(st, "onfindrecord") && (!with_record || self.stored_row(&rec)?.is_some()) {
                let which = if self.is_list(st) { "=>" } else { "=" };
                // A filtered view is asked the same (corpus:"LT QC Find View Tests"/ViewList_PageRunOnFilteredOutRow,
                // corpus:"LT QC Find View Tests"/ViewCard_PageRunOnFilteredOutRow).
                let filtered_view = self.find_page_filtered_view(st);
                let handed = rec.borrow().working_copy();
                let handed_row = self.row_key(&rec)?;
                if with_record && !self.nav_find(st, which)? {
                    // A card whose filtered view leaves out the handed row is asked `=` and then `=><`, and opens on what that
                    // finds (corpus branch al-runtime-rs-staging-qc eca98051, corpus:"LT QC Find View Tests"/ViewCard_PageRunOnFilteredOutRow
                    // ViewCard_PageRunOnFilteredOutRow `find(=)=No:4;find(=><)=Yes:5;`, corpus:"LT QC Find View Tests"/FallbackCard_KeyFilterOnFilteredOutRow).
                    // A list whose `=>` fails, a card that finds nothing with `=><` either, and a page without a filtered view are
                    // not pinned, except a Card AL code opened (`card_asks_past_hidden_row`).
                    if self.is_list(st) || !(filtered_view || self.card_asks_past_hidden_row(st)?) {
                        return unsupported("OnFindRecord finds no row for the record handed to the page (not pinned)");
                    }
                    // The second call sees the handed record's filters again, whatever the first call did to them
                    // (corpus:"LT QC Find View Tests"/FallbackCard_KeyFilterOnFilteredOutRow: the first call clears the key filter, the
                    // second still fails before it clears it, `find(=><)=No,again=Yes:5`). A first call that moved the record
                    // or changed its key or order is not pinned.
                    let moved = !Self::same_key(&self.row_key(&rec)?, &handed_row);
                    {
                        let now = rec.borrow();
                        if moved || now.key != handed.key || now.ascending != handed.ascending {
                            drop(now);
                            return unsupported(
                                "OnFindRecord('=') moved the record handed to the card or changed its key (what the next call sees is not pinned)",
                            );
                        }
                    }
                    rec.borrow_mut().filters = handed.filters.clone();
                    if !self.nav_find(st, "=><")? {
                        return unsupported(
                            "OnFindRecord finds no row for the record handed to the card, with `=` and `=><` (not pinned)",
                        );
                    }
                }
                st.borrow_mut().cursor = Cursor::Row;
                st.borrow_mut().landing_first = true;
                let r = self.arrive(st);
                st.borrow_mut().landing_first = false;
                r?;
                let from_start = self.is_list(st);
                st.borrow_mut().window.from_start = from_start;
                return Ok(());
            }
            if self.handed_or_group_list_on_row(st)? {
                if st.borrow().lookup_held_row {
                    self.lead_read_of_held_row(st)?;
                }
                return self.open_on_rec_moved_by_onopenpage(st);
            }
            if self.handed_rec_list_opens_on_moved_row(st)? {
                return self.open_on_rec_moved_by_onopenpage(st);
            }
            if !find_from_rec && self.stored_row(&rec)?.is_some() {
                self.ret_used = true;
                let mut pk = self.table(&rec)?.primary_key(&rec.borrow().fields);
                if matches!(self.record_op(RecordOp::Get, &rec, &mut pk)?, Value::Boolean(true)) {
                    // A row the view does not admit is not the page's: it opens on the first row at or after it in the view
                    // (corpus:"LT STV Tests"/P157_List_SetRecordThenSetTableView_RecordOutsideView
                    // `B` over `Grp = 1` opens on `C`, P157_Card_SetRecordOutsideView).
                    if !rec.borrow().filters.is_empty() {
                        if self.nav_find(st, "=>")? {
                            st.borrow_mut().cursor = Cursor::Row;
                            // A list that lands on the first row of its view reads it as a list opened on its first row does:
                            // the window, the row once more, then OnAfterGetCurrRecord, and First afterwards reads nothing
                            // (corpus:"LT PnG RunObject Options"/LinkAndViewOnAList#'link' LinkAndViewOnAList `link`, an action's
                            // RunPageLink on the key handing the list the host's row: `List.AGR(RP2,Two);List.AGR(RP2,Two);
                            // List.AGCR(RP2,RP2)`, the same reads as a handed record that names no row, corpus:"LT PnG New Record"/HandedRecordNonKeyFilters
                            // HandedRecordNonKeyFilters). Landing on another row of the view keeps the reads it had before.
                            if self.is_list(st) && self.on_first_row_of_view(&rec)? {
                                st.borrow_mut().landing_first = true;
                                let r = self.arrive(st);
                                st.borrow_mut().landing_first = false;
                                r?;
                                st.borrow_mut().window.from_start = true;
                                return Ok(());
                            }
                            return self.arrive(st);
                        }
                    } else {
                        st.borrow_mut().cursor = Cursor::Row;
                        // A modal list handed a record that names the first row of its unfiltered view reads it as a list
                        // opened on its first row does (the window, the row once more, then OnAfterGetCurrRecord), and a GoToKey
                        // then reads the new row twice (corpus:"LT Y7 Lookup Typed Reads"/Y7_PageRunModalRecord_GoToKey_TypedReads_OK
                        // Y7_PageRunModalRecord_GoToKey_TypedReads_OK `open=R:A,R:B,R:C,R:A,R:A,C:A;goto=Yes;after goto=R:B,R:B,C:B`).
                        // A page run without modal keeps the reads it had before (not pinned).
                        if self.is_list(st) && st.borrow().modal && self.on_first_row_of_view(&rec)? {
                            st.borrow_mut().landing_first = true;
                            let r = self.arrive(st);
                            st.borrow_mut().landing_first = false;
                            r?;
                            st.borrow_mut().window.from_start = true;
                            return Ok(());
                        }
                        return self.arrive(st);
                    }
                }
            }
            self.modal_page_asks_find_equals(st, true)?;
            // A record that names no row of the view (a blank one, a SetTableView, a row outside the view or not in the table)
            // opens the page `=><` from the record's own values: the row itself, else the next one in the view's direction, else
            // the one before. A descending view opened on a blank record lands on its last row (corpus:"W2 Page Props Tests"/SetTableView_DescendingOrder
            // SetTableView_DescendingOrder `[A]`; corpus:"LT PSV Page View Row"/P184_RunModal_NoRecord_DescendingView
            // P184_RunModal_NoRecord_DescendingView `1`, corpus:"LT PSV Page View Row"/P184_RunModal_RecordWithOwnFilterAndKey `1`), a record past the
            // last row on the last row (corpus:"LT P94 Page Run"/Run_WithRecordNotInTable
            // `id=3`, corpus:"LT P81 Page Temp Source"/PageVar_SetRecord_TempRecord `D2`).
            // An action's RunPageView opens on the first row of its view instead (corpus:"ARPV Tests"/RunPageView_OrderDescending_ReversesTheOpenedPage
            // RunPageView_OrderDescending_ReversesTheOpenedPage `cur=4`); `lenient_bind` marks that open (run_object_page).
            if !self.declares(st, "onfindrecord") && !self.pages.lenient_bind {
                // A List run with Page.Run (not modal) on a record that is still blank, whose view is descending, enters on the first
                // row of the view, not where `=><` lands (al-runner issue 6114; corpus writer TW, branch al-runtime-rs-staging-tw,
                // corpus:"LT TW View Order Tests"/DescViewAscRecPageRun, corpus:"LT TW View Order Tests"/DescViewDescRecPageRun
                // `entry=E3S30`, against corpus:"LT TW View Order Tests"/DescViewAscRec, RunModal, `entry=E2S10`).
                if self.is_list(st)
                    && st.borrow().last_run_modal == Some(false)
                    && st.borrow().set_record.is_none()
                    && st.borrow().host.is_none()
                    && !st.borrow().lookup
                    && !self.page_rec(st).borrow().ascending
                    && self.engine.program.objects[st.borrow().object as usize]
                        .properties
                        .iter()
                        .any(|(k, v)| {
                            k.eq_ignore_ascii_case("SourceTableView")
                                && crate::views::view_parts(v).is_some_and(|parts| {
                                    parts
                                        .iter()
                                        .any(|(w, body)| w == "ORDER" && body.trim().eq_ignore_ascii_case("descending"))
                                })
                        })
                {
                    let rec = self.page_rec(st);
                    let table = rec.borrow().table as usize;
                    let initial = self.initial_fields(table);
                    if Self::same_values(&rec.borrow().fields, &initial) {
                        // Pinned by corpus:"LT TW View Order Tests" (was assumption `page-run-blank-record-descending-view-first-row`).
                        return self.page_first_row(st);
                    }
                }
                return self.page_first_row_from(st, "=><", true, Forward::No);
            }
        } else if st.borrow().host.is_none()
            // The base page's or a page extension's OnOpenPage: a base without the trigger and an extension with it opens on the
            // row the extension left Rec on, as the pinned cases with both do (corpus:"LT OG Get Chain Tests"/Og_ExtList_OpenView_Base0Ext1
            // Og_ExtList_OpenView_Base0Ext1; al-runner issue 6924).
            // A temporary Worksheet counts only its own OnOpenPage: with the trigger in an extension alone it keeps the first row
            // it always had (al-runner issue 6924, SalesPriceShipmentTypeActivateLinesDuplicatesShowOK/ShowCancel).
            && (self.declares(st, "onopenpage")
                || (self.declares_or_ext_declares(st, "onopenpage") && !self.is_temp_worksheet(st))
                || self.temp_ws_preloaded_without_onopenpage(st)?)
            && (!self.declares(st, "onfindrecord") || self.temp_worksheet_set_before_open(st))
            && !self.is_request_page(st)
        {
            if self.temp_ws_preloaded_without_onopenpage(st)? {
                return self.open_temp_ws_preloaded(st);
            }
            if let Some(modal_list) = self.init_record_on_a_key_no_row_has(st)? {
                return if modal_list {
                    self.open_on_rec_moved_by_onopenpage(st)
                } else {
                    self.page_first_row(st)
                };
            }
            self.read_rec_in_its_key(st)?;
            if self.rec_moved_by_onopenpage(st)? {
                return self.open_on_rec_moved_by_onopenpage(st);
            }
        } else if st.borrow().host.is_none()
            && self.is_request_page(st)
            && self.has_source(st)
            && self.declares(st, "onopenpage")
            && self.request_rec_moved_by_onopenpage(st)?
        {
            return self.open_on_rec_moved_by_onopenpage(st);
        } else if self.part_rec_left_by_host(st)? {
            return self.open_part_on_host_row(st);
        }
        if self.open_part_on_moved_rec(st)? {
            return Ok(());
        }
        if !with_record {
            self.modal_page_asks_find_equals(st, false)?;
        }
        self.page_first_row(st)
    }

    /// A report request page with a source table whose OnOpenPage left Rec on a stored row other than the first of its view: true
    /// when the page opens on that row. Pinned by corpus:"LT Y Request Page Tests"/RS_RequestPageRec_ModifyAndInsert_InOnOpenPage
    /// RS_RequestPageRec_ModifyAndInsert_InOnOpenPage (Rec inserted on `N/1`, the handler reads `docno = N`, `descr = inserted`) and
    /// corpus:"LT Y Request Page Tests"/RS_RequestPageRec_ReadInReportTriggers (FindFirst then Next, the handler reads `A` and `second`). A blank key or Rec on the
    /// first row opens on the first row, as before. A temporary source, another key, a filter, Rec on a key no row has or holding
    /// values its row does not, and the find and record triggers of the page are not pinned for a moved Rec: refused.
    pub(super) fn request_rec_moved_by_onopenpage(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let table = self.table(&rec)?;
        let blank: Vec<Value> = table.keys[0]
            .iter()
            .map(|&f| self.default_value(&table.fields[f].ty))
            .collect();
        if Self::same_key(&key, &blank) {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        if let Value::Boolean(true) = self.record_op(RecordOp::FindFirst, &probe, &mut [])? {
            if Self::same_key(&self.row_key(&probe)?, &key) {
                return Ok(false);
            }
        }
        let refuse = |what: &str| -> Result<bool, Signal> {
            unsupported(format!(
                "a request page whose OnOpenPage left Rec on a row other than the first of its view, {what} (which row it opens on is not pinned)"
            ))
        };
        if rec.borrow().temporary {
            return refuse("over a temporary source");
        }
        if rec.borrow().key != 0 {
            return refuse("in a key other than the primary key");
        }
        if !rec.borrow().filters.is_empty() {
            return refuse("with a filter set");
        }
        if [
            "onfindrecord",
            "onnextrecord",
            "onaftergetrecord",
            "onaftergetcurrrecord",
        ]
        .iter()
        .any(|t| self.declares(st, t))
        {
            return refuse("with find or record triggers");
        }
        match self.stored_row(&rec)? {
            None => refuse("on a key no row has"),
            Some(stored) if !Self::same_values(&stored, &rec.borrow().fields) => {
                refuse("holding values its stored row does not")
            }
            Some(_) => Ok(true),
        }
    }

    /// A Card or List over a database table opened without a record, in a key other than the primary key, whose Rec is still the
    /// initial record (OnOpenPage left it alone) and stands on a primary key no row has because a key field has an InitValue.
    /// `Some(true)` for a List run modally, which opens `=><` from Rec (corpus:"LT RM Init Key Tests"/RM_List_RunModal
    /// RM_List_RunModal opens on Line 2, `R:2;R:1;R:3;R:2;R:4;R:2;R:2;R:2;C:2;`); `Some(false)` otherwise, which opens on the first
    /// row of the view (corpus:"LT RM Init Key Tests"/RM_List_OpenEdit, corpus:"LT RM Init Key Tests"/RM_List_OpenView _OpenView, corpus:"LT RM Init Key Tests"/RM_List_PageRun _PageRun on Line 4, corpus:"LT RM Init Key Tests"/RM_ListDesc_OpenEdit on 3, corpus:"LT RM Init Key Tests"/RM_Card_OpenEdit
    /// RM_Card_OpenEdit and corpus:"LT RM Init Key Tests"/RM_Card_RunModal on 4). A filtered view, lookup mode or OnNextRecord are not pinned and go on
    /// as before (`read_rec_in_its_key` refuses them).
    pub(super) fn init_record_on_a_key_no_row_has(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        let rec = self.page_rec(st);
        if rec.borrow().key == 0 || rec.borrow().temporary || !rec.borrow().filters.is_empty() {
            return Ok(None);
        }
        let page_type = &self.engine.object_facts[st.borrow().object as usize].page_type;
        if !matches!(page_type, Some(al_ir::PageType::Card | al_ir::PageType::List))
            || st.borrow().lookup
            || self.declares(st, "onnextrecord")
            || self.declares(st, "onfindrecord")
        {
            return Ok(None);
        }
        let table = rec.borrow().table as usize;
        let initial = self.initial_fields(table);
        if !Self::same_values(&rec.borrow().fields, &initial) {
            return Ok(None);
        }
        let key = self.row_key(&rec)?;
        let t = self.table(&rec)?;
        let blank: Vec<Value> = t.keys[0].iter().map(|&f| self.default_value(&t.fields[f].ty)).collect();
        if Self::same_key(&key, &blank) || self.stored_row(&rec)?.is_some() {
            return Ok(None);
        }
        Ok(Some(st.borrow().modal && self.is_list(st)))
    }

    /// A Card or List over a database table opened without a record, whose OnOpenPage left Rec on a row in a key other than the
    /// primary key (a SourceTableView sorting or a SetCurrentKey): before the page finds its row, it reads the row of Rec's
    /// primary key, filters aside, and runs OnAfterGetRecord on it; it then finds from that row in Rec's key.
    /// Pinned by corpus pages/onopenpage-moves-rec/QrMovedTests.al:228 QR_Card_OpenView_SetCurrentKeyGet `O:B;R:B;R:B;C:B;`,
    /// :345 QR_List_OpenView_SetCurrentKeyGet, and the QS_KeyAsc_*, QS_KeyDesc_* and QS_KeyWhere_* tests from :856: QS_KeyAsc_Card_GetC
    /// `O:C;R:C;R:C;C:C;`, QS_KeyAsc_Card_FindFirst `O:D;R:D;R:D;C:D;` (on the first row of the view too), QS_KeyAsc_Card_KeyAssigned
    /// (`"No." := 'C'` without a read opens on `C|bravo`: the stored row's Name is what the key finds from),
    /// QS_KeyWhere_Card_GetD `O:D;R:D;R:C;C:C;` (D is outside the view's WHERE, read all the same), QS_KeyWhere_Card_Run_GetD
    /// (Page.Run). A card run modally does not read first (QS_KeyDesc_Card_RunModal_FindLast `O:D;R:D;C:D;`); a list run modally
    /// in such a key, and a key no row has, are not pinned. A blank primary key reads nothing (QS_KeyAsc_Card_NoMove `O:;R:D;C:D;`).
    pub(super) fn read_rec_in_its_key(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        if rec.borrow().key == 0 || rec.borrow().temporary {
            return Ok(());
        }
        let page_type = &self.engine.object_facts[st.borrow().object as usize].page_type;
        // A Worksheet over a database table reads the row first by every route, run modally and in lookup mode too
        // (corpus:"LT RZ Ws Secondary Key Open" RZ_Lookup_RecBeforeView `O:HDR;R:HDR;R:X;...`,
        // RZ_RunModal_*, RZ_OpenEdit_*, RZ_OpenView_*, also when Rec is the first row of the view, RZ_Lookup_RecFirstOfView).
        let worksheet = matches!(page_type, Some(al_ir::PageType::Worksheet)) && !self.declares(st, "onnextrecord");
        if !worksheet
            && (!matches!(page_type, Some(al_ir::PageType::Card | al_ir::PageType::List))
                || st.borrow().lookup
                || self.declares(st, "onnextrecord"))
        {
            return Ok(());
        }
        let mut pk = self.row_key(&rec)?;
        let table = self.table(&rec)?;
        let blank: Vec<Value> = table.keys[0]
            .iter()
            .map(|&f| table.fields[f].ty.clone())
            .collect::<Vec<_>>()
            .iter()
            .map(|ty| self.default_value(ty))
            .collect();
        if Self::same_key(&pk, &blank) {
            return Ok(());
        }
        if st.borrow().modal && !worksheet {
            if self.is_list(st) {
                return unsupported(
                    "a list run modally without a record whose OnOpenPage left Rec on a row in a key other than the primary key (not pinned)",
                );
            }
            return Ok(());
        }
        self.ret_used = true;
        if !matches!(self.record_op(RecordOp::Get, &rec, &mut pk)?, Value::Boolean(true)) {
            return unsupported(
                "a page opened without a record whose OnOpenPage left Rec, in a key other than the primary key, on a primary key no row has (not pinned)",
            );
        }
        self.populate_current(st)
    }

    /// A page without OnFindRecord opened without a record, whose OnOpenPage left Rec on a key that is neither blank nor the
    /// first row of the view: true when the page opens `=><` from Rec as OnOpenPage left it. A Card or List page, opened by
    /// TestPage OpenView/OpenEdit, Page.Run or Page.RunModal, opens on the row Rec was left on, in the view OnOpenPage set, and
    /// on the nearest row of the view when Rec is outside the filter it set (corpus
    /// pages/onopenpage-moves-rec/QrMovedTests.al:175 QR_Card_OpenView_Get `C|bravo`, :188 _FindLast, :201 _FindFirstNext,
    /// :214 _SetRangeFindLast, :227 _SetCurrentKeyGet, :240 _KeyAssigned `C` without a read, :253 _GetThenFilterExcludes `B` for
    /// C with filter A..B, :279 QR_Card_OpenEdit_Get, :292-396 the same for a List, :540 QR_Card_PageRun_Get, :555
    /// QR_List_PageRun_Get, :600 QR_Card_RunModal_Get, :615 QR_List_RunModal_FindLast). A temporary source OnOpenPage fills opens
    /// on the row Rec was left on too (:409 QR_TempCard_OpenView_NoMove `D` after the inserts, :474 QR_TempList_OpenView_NoMove,
    /// :422-526, :570, :585, :630). Another page type, a page in lookup mode or with OnNextRecord are not pinned: refused (a
    /// temporary source of another page type keeps the first row, as before: corpus:"Test TmpInt ListPart"/TempIntegerPart_SelfLoaded_FirstRowIsNumberOne,
    /// corpus:"TP Var Control Caption"/PrecompiledPage_PageVariableControl_NoCaption_IsTheControlName, corpus:"BNR Blank Part Tests"/NoRow_TempListInsertingInOnOpenPage_ShowsARow do not tell the two apart). A part is
    /// not asked (the caller checks). Tests-ERM 134710 EmptySetup reaches it (Payment Registration Setup inserts the user's row
    /// in OnOpenPage while another user's row sorts first).
    pub(super) fn rec_moved_by_onopenpage(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let page_type = &self.engine.object_facts[st.borrow().object as usize].page_type;
        let pinned_type = matches!(page_type, Some(al_ir::PageType::Card | al_ir::PageType::List));
        let list_type = matches!(page_type, Some(al_ir::PageType::List));
        let worksheet_type = matches!(page_type, Some(al_ir::PageType::Worksheet));
        // A Worksheet over a temporary source whose row was set before the open is pinned (`set_before` below), and so is one
        // whose OnOpenPage moved Rec (writer Y57, below). A Worksheet over a database table is handled below.
        let temp_worksheet = rec.borrow().temporary && matches!(page_type, Some(al_ir::PageType::Worksheet));
        let set_before = temp_worksheet && st.borrow().onopenpage_kept_rec;
        if rec.borrow().temporary && !pinned_type && !temp_worksheet {
            return Ok(false);
        }
        let key = self.row_key(&rec)?;
        let table = self.table(&rec)?;
        let blank: Vec<Value> = table.keys[0]
            .iter()
            .map(|&f| table.fields[f].ty.clone())
            .collect::<Vec<_>>()
            .iter()
            .map(|ty| self.default_value(ty))
            .collect();
        if Self::same_key(&key, &blank) {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        let first = match self.record_op(RecordOp::FindFirst, &probe, &mut [])? {
            Value::Boolean(true) => Some(self.row_key(&probe)?),
            _ => None,
        };
        if first.as_ref().is_some_and(|f| Self::same_key(f, &key)) {
            return Ok(false);
        }
        if set_before {
            // A temporary Worksheet whose row was set before the open (a procedure of the page variable filled it and left Rec
            // on a row; OnOpenPage left Rec as it was) opens on that row as a List does, `=><` from Rec (corpus
            // pages/onopenpage-moves-rec/QrMovedTests.al:2410 QT_TempWs_RunModal_B `O:B;R:B;R:C;R:D;R:B;R:A;R:B;R:B;C:B;`,
            // :2426 _BB_Between `C`, :2442 _E_PastLast `D`, :2490 QT_TempWs_Lookup_B, :2506 _Lookup_BB_Between, :2665
            // QT_TempWs_Run_B, :2679 _Run_BB_Between). With OnNextRecord it opens there too, run modally, in lookup mode or not
            // (:2538 QT_TempWsNext_RunModal_B, :2554 _BB_Between, :2570 QT_TempWsNext_Lookup_B); with OnFindRecord and
            // OnNextRecord, run modally outside lookup mode, it is asked `=>` (:2586 QT_TempWsFind_RunModal_B `F:=>>B`, :2602).
            // In a key other than the primary key it is pinned run modally outside lookup mode, without either trigger (:2458
            // QT_TempWs_RunModal_ByName_B). The other forms are past the pins.
            let (modal, lookup) = {
                let s = st.borrow();
                (s.modal, s.lookup)
            };
            let next = self.declares(st, "onnextrecord");
            let find = self.declares(st, "onfindrecord");
            let in_pk = rec.borrow().key == 0;
            let pinned = match (in_pk, next, find) {
                (true, false, false) => modal || !lookup,
                (true, true, false) => modal,
                (true, true, true) => modal && !lookup,
                (false, false, false) => modal && !lookup,
                _ => false,
            };
            if !pinned {
                return unsupported(
                    "a temporary Worksheet whose row was set before it opened, in this mode, key or with these find triggers (which row it opens on is not pinned)",
                );
            }
            return Ok(true);
        }
        if temp_worksheet && self.temp_tree_worksheet_in_key(st) {
            return Ok(true);
        }
        if temp_worksheet && self.tree_indentation(st).is_none() {
            // A temporary Worksheet (not a tree) whose OnOpenPage filled it and moved Rec opens on the row Rec was left on, the
            // nearest of the view in key order when Rec is outside it, as the temporary List does: in the primary key and
            // another, by OpenView, OpenEdit, Page.Run, RunModal and in lookup mode, with OnNextRecord too
            // (corpus:"LT QR Moved Tests" QR_TempWs_* and QR_TempWsNext_*, writer Y57).
            return Ok(true);
        }
        if temp_worksheet {
            // A temporary tree Worksheet (outside `temp_tree_worksheet_in_key`) whose OnOpenPage moved Rec or changed its key, its
            // order or its filters: both paths below make a choice no corpus test pins (which row it opens on), so both mark the
            // assumption worksheet-temp-source-open-row.
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::WorksheetTempSourceOpenRow);
            // Only a Rec in the primary key, outside lookup mode and without OnNextRecord, from which `=><` reaches a row other
            // than the first of the view, takes the assumed path (page 498 leaves Rec on an entry summary it did not insert,
            // past the purchase line's). Any other temporary Worksheet keeps the first row, as before (the same assumption; the Item Tracking Lines page, whose OnOpenPage changes the key, reaches it in many Microsoft tests).
            if rec.borrow().key != 0 || st.borrow().lookup || self.declares(st, "onnextrecord") {
                return Ok(false);
            }
            // Where `=><` from Rec lands, as the open does (`open_on_rec_moved_by_onopenpage`): on the first row of the view the
            // page opens as it always did.
            let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
            self.ret_used = true;
            if !matches!(
                self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=><".into())])?,
                Value::Boolean(true)
            ) {
                return Ok(false);
            }
            let landed = self.row_key(&probe)?;
            if first.as_ref().is_some_and(|f| Self::same_key(f, &landed)) {
                return Ok(false);
            }
            return Ok(true);
        }
        // A temporary List whose row was set before the open opens on that row in lookup mode too (QrMovedTests.al:2650
        // QT_TempList_Lookup_B `O:B;R:B;R:C;R:D;R:B;R:A;R:B;R:B;C:B;`); a List whose OnOpenPage moved Rec, in lookup mode, is not
        // pinned.
        let pinned_lookup = st.borrow().lookup
            && st.borrow().modal
            && rec.borrow().temporary
            && rec.borrow().key == 0
            && st.borrow().onopenpage_kept_rec
            && list_type;
        // A Worksheet over a database table in the primary key, without OnNextRecord (OnFindRecord the caller rules out), opens
        // on the row OnOpenPage left Rec on by every route, in lookup mode too; so does a List in lookup mode whose Rec is on
        // the last row of its view
        // (corpus:"LT RT Fill Tests"/RT_FillWs_Lookup_ABC_OK `O:C;R:C;R:B;R:A;R:C;R:C;C:C;`, corpus:"LT RT Fill Tests"/RT_FillWs_Lookup_ACB_OK _ACB_OK on
        // B, corpus:"LT RT Fill Tests"/RT_FillWs_RunModal_ABC_Moves RunModal, corpus:"LT RT Fill Tests"/RT_FillWs_LookupRunModal_ACB_Moves lookup RunModal, corpus:"LT RT Fill Tests"/RT_FillWs_PageRun_ABC_Moves Page.Run, corpus:"LT RT Fill Tests"/RT_FillWs_OpenEdit_ABC_Moves, corpus:"LT RT Fill Tests"/RT_FillWs_OpenEdit_ACB_Moves OpenEdit, corpus:"LT RT Fill Tests"/RT_FillWs_OpenView_ACB_Moves OpenView, corpus:"LT RT Fill Tests"/RT_FillList_Lookup_ABC_OK).
        // A List in lookup mode on another row, another key or OnNextRecord are not pinned.
        if !rec.borrow().temporary && rec.borrow().key == 0 && !self.declares(st, "onnextrecord") {
            let list_lookup_on_last = list_type && st.borrow().lookup && {
                let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
                self.ret_used = true;
                match self.record_op(RecordOp::FindLast, &probe, &mut [])? {
                    Value::Boolean(true) => Self::same_key(&self.row_key(&probe)?, &key),
                    _ => false,
                }
            };
            if worksheet_type || list_lookup_on_last {
                return Ok(true);
            }
        }
        // The same Worksheet in another key opens on the row `=><` from Rec reaches in that key, by every route, in lookup mode
        // too, with the row triggers reading as in the primary key (corpus:"LT RZ Ws Secondary Key Open":
        // RZ_Lookup_RecBeforeView `O:HDR;R:HDR;R:X;R:Y;R:X;R:X;R:X;C:X`, RecInsideView, RecAfterView, RecBetweenViewRows,
        // RecBeforeBySecondaryAfterByPrimary, RecFirstOfView, and the RunModal, OpenEdit and OpenView routes). OnNextRecord is not
        // pinned.
        if worksheet_type && !rec.borrow().temporary && rec.borrow().key != 0 && !self.declares(st, "onnextrecord") {
            return Ok(true);
        }
        // A StandardDialog over a database table whose procedure put Rec on a row before a Page variable ran it modally opens on
        // that row as a Card does (corpus:"PNL Page Var Open Row"/Dialog_GetThirdRowInProcedure_RunModal `O:C R:C C:C`,
        // shown C; al-runner issue 7474). In lookup mode, from Page.Run or with OnNextRecord it is not pinned.
        let dialog_run_modal = self.engine.object_facts[st.borrow().object as usize].page_type
            == Some(al_ir::PageType::StandardDialog)
            && !rec.borrow().temporary
            && st.borrow().modal
            && !st.borrow().lookup
            && st.borrow().modal_run == ModalRun::Variable
            && !self.declares(st, "onnextrecord");
        if dialog_run_modal {
            return Ok(true);
        }
        if !pinned_type || (st.borrow().lookup && !pinned_lookup) || self.declares(st, "onnextrecord") {
            if self.card_keeps_row_of_onopenpage(st)? {
                return Ok(true);
            }
            return unsupported(
                "a page opened without a record whose OnOpenPage left Rec on a row other than the first of its view (which row it opens on is not pinned)",
            );
        }
        Ok(true)
    }

    /// The key, order, filters (as text) and primary key of a temporary page's Rec (None for a database source): what tells a row set before
    /// the open from one OnOpenPage set.
    pub(super) fn temp_rec_position(&self, st: &St) -> Result<Option<TempRecPosition>, Signal> {
        let rec = self.page_rec(st);
        if !rec.borrow().temporary {
            return Ok(None);
        }
        let pk = self.row_key(&rec)?;
        let r = rec.borrow();
        Ok(Some((r.key, r.ascending, format!("{:?}", r.filters), pk)))
    }

    /// `temp_rec_position` of a page with a source table; `None` without one.
    fn temp_rec_mark(&self, st: &St, has_source: bool) -> Result<Option<TempRecPosition>, Signal> {
        if has_source {
            self.temp_rec_position(st)
        } else {
            Ok(None)
        }
    }

    /// After OnOpenPage: whether it left a temporary Rec as it stood `before` (`onopenpage_kept_rec`).
    fn note_temp_rec_kept(&self, st: &St, before: Option<TempRecPosition>) -> Result<(), Signal> {
        if let Some(before) = before {
            let kept = self.temp_rec_position(st)?.is_some_and(|now| {
                now.0 == before.0 && now.1 == before.1 && now.2 == before.2 && Self::same_key(&now.3, &before.3)
            });
            st.borrow_mut().onopenpage_kept_rec = kept;
        }
        Ok(())
    }

    /// A Worksheet page over a temporary source whose OnOpenPage left Rec as it stood before the open.
    pub(in crate::pages) fn temp_worksheet_set_before_open(&self, st: &St) -> bool {
        st.borrow().onopenpage_kept_rec
            && self.page_rec(st).borrow().temporary
            && matches!(
                self.engine.object_facts[st.borrow().object as usize].page_type,
                Some(al_ir::PageType::Worksheet)
            )
    }

    /// Opens a Card or List on the row OnOpenPage left Rec on (see `rec_moved_by_onopenpage`): `=><` from Rec, so a Rec outside
    /// the view it set lands on the nearest row of the view (QrMovedTests.al:253 QR_Card_OpenView_GetThenFilterExcludes `B` for
    /// C with filter A..B, `O:C;R:B;C:B;`). In a key other than the primary key the row was read before (`read_rec_in_its_key`),
    /// and a list reads each row once more (`reads_once_more_in_its_key`). A list's open read goes on above the row (`read_rows_above_the_moved_rec`); its rows then start at the first row of the
    /// view. A view with no row is not pinned.
    pub(super) fn open_on_rec_moved_by_onopenpage(&mut self, st: &St) -> Result<(), Signal> {
        self.note_temp_list_open(st)?;
        let rec = self.page_rec(st);
        // A temporary source in a key other than the primary key: a card keeps the read after the find it had.
        let temp_key = rec.borrow().key != 0 && rec.borrow().temporary;
        // A temporary Worksheet in a key set before the open (`rec_moved_by_onopenpage` lets only the pinned form through) reads
        // as a list over a database table in such a key does: the row of Rec's primary key first, then each row once more
        // (QrMovedTests.al:2458 QT_TempWs_RunModal_ByName_B `O:B;R:B;R:B;R:A;R:B;R:C;R:D;R:B;R:B;R:B;C:B;`, next `R:A;R:A;R:A;C:A;`,
        // as :345 QR_List_OpenView_SetCurrentKeyGet).
        let mut temp_ws_key = temp_key && self.temp_worksheet_set_before_open(st);
        // A temporary List whose OnOpenPage changed the key (`temp_list_key_open`, gap G5-19). A part opened on the row
        // its OnOpenPage left Rec on reads that row first and goes on below (`part_rec_row.rs` `other_order_measured`).
        let list = self.is_list(st);
        if temp_key && list && !temp_ws_key && !st.borrow().part_on_host_row {
            match self.temp_list_key_open(st)? {
                super::temp_list_key::TempListKeyOpen::Opened => return Ok(()),
                super::temp_list_key::TempListKeyOpen::ReadOnceMore
                | super::temp_list_key::TempListKeyOpen::FromBuffer => temp_ws_key = true,
            }
        } else if temp_ws_key {
            let mut pk = self.row_key(&rec)?;
            self.ret_used = true;
            if !matches!(self.record_op(RecordOp::Get, &rec, &mut pk)?, Value::Boolean(true)) {
                return unsupported(
                    "a temporary Worksheet opened in a key other than the primary key on a primary key no row has (not pinned)",
                );
            }
            self.populate_current(st)?;
            st.borrow_mut().temp_reads_once_more = true;
        }
        let find = self.declares(st, "onfindrecord");
        // The first row of the view, to tell whether `=><` lands on it (a copy of the record, so the page's own is not moved).
        let first = if list {
            let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
            self.ret_used = true;
            match self.record_op(RecordOp::FindFirst, &probe, &mut [])? {
                Value::Boolean(true) => Some(self.row_key(&probe)?),
                _ => None,
            }
        } else {
            None
        };
        // A temporary Worksheet with OnFindRecord whose row was set before the open is asked `=>` (QrMovedTests.al:2586
        // QT_TempWsFind_RunModal_B `O:B;F:=>>B;...`, :2602 _BB_Between `F:=>>C`).
        if !self.nav_find(st, if find { "=>" } else { "=><" })? {
            return unsupported(
                "a page opened without a record whose OnOpenPage left Rec where its view has no row (not pinned)",
            );
        }
        // A list whose Rec is outside the view and lands on its first row opens as a list on its first row does
        // (corpus:"LT QR Moved Tests" QS_Where_List_GetA `O:A;R:B;R:C;R:D;R:B;R:B;C:B;` = QS_Where_List_NoMove after `O:`;
        // QS_KeyWhere_List_GetD `O:D;R:D;R:C;R:B;R:A;R:C;R:C;R:C;C:C;`).
        let landed = self.row_key(&rec)?;
        if list && first.as_ref().is_some_and(|f| Self::same_key(f, &landed)) {
            if find || temp_ws_key {
                return unsupported(
                    "a temporary Worksheet whose row was set before it opened, landing on the first row of its view from a row outside it (not pinned)",
                );
            }
            return self.page_first_row(st);
        }
        if temp_key && !temp_ws_key {
            self.populate_current(st)?;
        }
        {
            let mut s = st.borrow_mut();
            s.cursor = Cursor::Row;
            s.landing_first = true;
            s.open_reads_above = list;
        }
        let r = self.arrive(st);
        {
            let mut s = st.borrow_mut();
            s.landing_first = false;
            s.open_reads_above = false;
        }
        r?;
        st.borrow_mut().window.from_start = list;
        st.borrow_mut().opened_on_moved_rec = list;
        Ok(())
    }
}

/// The flags a list's earlier run left about its rows and its new-row line.
/// The filters of a page's SourceTableView (group 2) after `set_view_in`, with the filters the caller kept for group 2 merged in.
/// An Enum const is held as a typed value, as SetRange holds one (see `page_source_view`). A field the view filters itself keeps
/// the view's filter alone (two equal filters of one field read as a doubled value when a new line takes it: Purchase Price List's
/// "Price Type").
fn merge_view_filters(
    r: &mut al_builtins::value::RecordState,
    enum_consts: &[usize],
    kept: Vec<al_builtins::filter::FieldFilter>,
) {
    for f in r
        .filters
        .iter_mut()
        .filter(|f| f.group == 2 && enum_consts.contains(&f.field))
    {
        if let al_builtins::filter::FilterExpr::Eq(v) = &f.expr {
            f.expr = al_builtins::filter::FilterExpr::Range(Some(v.clone()), Some(v.clone()));
        }
    }
    let viewed: Vec<usize> = r.filters.iter().filter(|f| f.group == 2).map(|f| f.field).collect();
    r.filters
        .extend(kept.into_iter().filter(|f| !viewed.contains(&f.field)));
}

fn reset_row_line_flags(s: &mut crate::pages::PageState) {
    s.gone_blank_no_new_line = false;
    s.gone_blank_shows_line = false;
    s.gone_view_list = false;
    s.list_view.reset();
}

/// The flags a new host row, a first part access and New() on a request page set, the draft OpenNew or New() started
/// (`draft_from_open`, `draft_from_new`, `draft_start`) and how the page came onto its new line (`new_line_entry`); a page
/// that runs again starts without them (al-runner issue 7752: `start_draft` sets them again, so nothing depends on an
/// earlier run's values).
fn reset_host_row_flags(s: &mut crate::pages::PageState) {
    s.draft_from_open = false;
    s.draft_from_new = false;
    s.create_shown_row = false;
    s.new_line_entry = crate::pages::array_element_editable::NewLineEntry::None;
    s.draft_start = None;
    s.part_accessed = false;
    s.before_new = Default::default();
    s.new_row_focus_was = None;
    s.typed_new_row = Default::default();
    s.typed_new_control = None;
    s.typed_row_inserted_on_main = false;
    s.served_unsaved = false;
    s.host_write_served = false;
    s.part_pass = Default::default();
    s.new_host_part_rows = false;
    s.trapped_blank_part_edit = false;
    s.trapped_empty_part_skipped = false;
    s.host_stored_by_part_access = false;
    s.part_insert_swallowed = false;
    s.part_save_swallowed = None;
    s.saved_by_part_call = None;
    s.new_row_stored_by_part_access = false;
    s.blank_key_edit_reread = false;
    s.request_new_blank = false;
}

impl Session {
    /// Before page `s` takes the open `now` (opened by the test, mode): on a second open (`!first_run`), binds the built-in View and
    /// Edit actions taken on the earlier open to it (`ModeActions::page_reopens`, with the mode and the close it left and the test
    /// method it opened in) and clears the flags of the first open that `forget_earlier_open_flags` names. Every open records the
    /// test method it opens in (`PageState::opened_in_test_method`).
    fn forget_flags_at_reopen(&self, s: &mut crate::pages::PageState, first_run: bool, now: (bool, PageMode)) {
        let earlier_test_method = std::mem::replace(&mut s.opened_in_test_method, self.pages.test_methods_started);
        s.new_denied_by_rule = false;
        if s.close.save_failed_assumed() {
            s.close.save_failure_cleared();
        }
        s.open_writes = Some(self.write_mark());
        s.card_landed = false;
        s.test_set_filter = false;
        if first_run {
            return;
        }
        s.mode_actions.page_reopens(crate::pages::state::EarlierOpen {
            mode: s.mode,
            test_close: s.closed_by == Some(crate::pages::ClosedBy::TestClose),
            test_method: earlier_test_method,
        });
        let page_type = self.engine.object_facts[s.object as usize].page_type.clone();
        let reopen = Reopen {
            earlier: (s.opened_by_test, s.mode),
            now,
            page_type,
        };
        forget_earlier_open_flags(s, &reopen);
    }
}

/// A second open of a TestPage variable: how the test opened it before and now, and the page's type.
struct Reopen {
    earlier: (bool, PageMode),
    now: (bool, PageMode),
    page_type: Option<al_ir::PageType>,
}

/// Clears `save_failed` (the client's save before a step failed) in the reopen corpus:"PG6 FL Reopen State"/SaveFailed_CloseReopen_SaveAgain
/// measured (group G8: after a save that failed in the table's OnModify on Next, nothing carries into the second open): a Card
/// the test opened itself both times, with OpenEdit, whose first open made exactly the calls of corpus:"PG6 FL Reopen State"/SaveFailed_CloseReopen_SaveAgain (`measured_first_open`).
/// Whether it was cleared. Every other reopen keeps the flag, as before.
///
/// Every other flag keeps carrying, as before; the probe sets none of them where it would show:
/// - `action_ran` (corpus:"PG6 FL Reopen State"/ActionRan_CloseReopen_InvokeAgain): its one reader, `moved_onto_deleted_shape`, needs a repeater, so a Card logs the same either way;
/// - `expr_set_no_source` (:437): the probe's control is bound to a page variable, and only a control bound to an expression
///   sets the flag;
/// - `save_aborted` (a save that ModifyAllowed = false denied; the probe aborts the save through OnModifyRecord, :386);
/// - `gone_temp_list` (a read-only temporary list that lost its only row; the probe's list keeps two rows, :469).
fn forget_earlier_open_flags(s: &mut crate::pages::PageState, r: &Reopen) -> bool {
    let edit = (true, PageMode::Edit);
    r.earlier == edit
        && r.now == edit
        && r.page_type == Some(al_ir::PageType::Card)
        && measured_first_open(s)
        && std::mem::take(&mut s.save_failed)
}

/// The test's calls on the first open of `s`, reads of a control left out, are those of corpus:"PG6 FL Reopen State"/SaveFailed_CloseReopen_SaveAgain:
/// GoToKey, one SetValue, the Next whose save failed, Close; then the running OpenEdit of the reopen (corpus:"PG6 FL Reopen State"/SaveFailed_CloseReopen_SaveAgain).
fn measured_first_open(s: &crate::pages::PageState) -> bool {
    use crate::pages::pinned_shape::TestCall;
    use TestCall::Page;
    use al_builtins::page_op::PageMethod;
    crate::pages::pinned_shape::test_calls_but_reads(s).is_some_and(|calls| {
        matches!(
            calls[..],
            [
                Page(PageMethod::GoToKey),
                TestCall::Write(_),
                Page(PageMethod::Next),
                Page(PageMethod::Close),
                Page(PageMethod::OpenEdit)
            ]
        )
    })
}

/// Notes whether a record handed to page `st` at its open is in the primary key, ascending, with no ad hoc sort order, as
/// the cells of ListNewLineExtraCodeCodedSortedView.al hand theirs (`PageState::open_handed_primary`, read by
/// `coded_view_sorted`); a record handed descending keeps main's way (review of al-runner PR 9610, 11:38Z; the neighbor
/// NewLine_ViewSortedRecordHandedDescending).
fn note_handed_primary(st: &St, record: Option<&Rec>) {
    st.borrow_mut().open_handed_primary = record.is_some_and(|r| {
        let r = r.borrow();
        r.key == 0 && r.adhoc.is_none() && r.ascending && r.field_descending == 0
    });
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::pages::pinned_shape::TestCall;
    use al_builtins::page_op::PageMethod;

    /// A page that runs again starts without the draft its earlier OpenNew started (al-runner issue 7752, item 3).
    #[test]
    fn a_page_that_runs_again_forgets_the_draft_of_its_last_open_new() {
        let mut s = crate::pages::PageState::closed(1);
        s.draft_from_open = true;
        s.draft_start = Some(vec![Value::Boolean(true)]);
        reset_host_row_flags(&mut s);
        assert!(!s.draft_from_open);
        assert!(s.draft_start.is_none());
    }

    /// The reopen corpus:"PG6 FL Reopen State" measured clears `save_failed`; a neighbor that differs in one fact keeps it (main's
    /// result), and the flags the probe cannot tell apart or did not reach always carry.
    #[test]
    fn earlier_open_flags_clear_only_in_the_measured_reopen() {
        use al_ir::PageType::{Card, Document, List};
        let run = |earlier: (bool, PageMode), now: (bool, PageMode), page_type: al_ir::PageType| {
            let mut s = crate::pages::PageState::closed(1);
            s.save_failed = true;
            s.action_ran = true;
            s.expr_set_no_source = true;
            s.gone_temp_list = true;
            s.save_aborted = true;
            s.test_calls = MEASURED_CALLS.to_vec();
            let cleared = forget_earlier_open_flags(
                &mut s,
                &Reopen {
                    earlier,
                    now,
                    page_type: Some(page_type),
                },
            );
            let kept = [s.action_ran, s.expr_set_no_source, s.gone_temp_list, s.save_aborted];
            assert_eq!(kept, [true; 4]);
            (cleared, s.save_failed)
        };
        let edit = (true, PageMode::Edit);
        let view = (true, PageMode::View);
        assert_eq!(run(edit, edit, Card), (true, false));
        // Another page type, another mode on either open, an open the test did not make: kept.
        let kept = (false, true);
        assert_eq!(run(edit, edit, Document), kept);
        assert_eq!(run(view, view, List), kept);
        assert_eq!(run(view, view, Card), kept);
        assert_eq!(run(view, edit, Card), kept);
        assert_eq!(run(edit, (true, PageMode::New), Card), kept);
        assert_eq!(run((false, PageMode::Edit), edit, Card), kept);
        assert_eq!(run(edit, (false, PageMode::Edit), Card), kept);
    }

    /// The calls on the page when corpus:"PG6 FL Reopen State"/SaveFailed_CloseReopen_SaveAgain opens it again: those of its first open (GoToKey, SetValue,
    /// the Next whose save failed, Close; reads between them do not count), then the running OpenEdit.
    const MEASURED_CALLS: &[TestCall] = &[
        TestCall::Page(PageMethod::GoToKey),
        TestCall::Write(1),
        TestCall::Page(PageMethod::Next),
        TestCall::Page(PageMethod::Close),
        TestCall::Page(PageMethod::OpenEdit),
    ];

    /// A first open whose save failed on another step than Next, or that made other calls, keeps `save_failed` (main's result).
    #[test]
    fn earlier_open_flags_clear_only_after_the_measured_calls() {
        let run = |calls: &[TestCall], overflow: bool| {
            let mut s = crate::pages::PageState::closed(1);
            s.save_failed = true;
            s.test_calls = calls.to_vec();
            s.test_calls_overflow = overflow;
            let edit = (true, PageMode::Edit);
            let r = Reopen {
                earlier: edit,
                now: edit,
                page_type: Some(al_ir::PageType::Card),
            };
            (forget_earlier_open_flags(&mut s, &r), s.save_failed)
        };
        assert_eq!(run(MEASURED_CALLS, false), (true, false));
        let mut with_read = MEASURED_CALLS.to_vec();
        with_read.insert(2, TestCall::Read);
        assert_eq!(run(&with_read, false), (true, false));
        let kept = (false, true);
        assert_eq!(run(MEASURED_CALLS, true), kept);
        let action = [
            TestCall::Page(PageMethod::GoToKey),
            TestCall::Write(1),
            TestCall::Other(PageMethod::Invoke),
            TestCall::Page(PageMethod::Close),
            TestCall::Page(PageMethod::OpenEdit),
        ];
        assert_eq!(run(&action, false), kept);
        assert_eq!(run(&MEASURED_CALLS[1..], false), kept);
        let mut twice = MEASURED_CALLS.to_vec();
        twice.insert(3, TestCall::Page(PageMethod::Next));
        assert_eq!(run(&twice, false), kept);
    }
}
