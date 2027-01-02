//! The `TestPage.*` and `TestField.*` methods. Entry points: `page_op`, `test_page_op`.
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};
use al_builtins::record_op::RecordOp;

impl Session {
    /// The `TestPage.*` / `TestField.*` methods (ADR-012).
    pub(crate) fn page_op(
        &mut self,
        method: PageOp,
        recv: Option<&mut Value>,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        self.with_page_result_used(self.ret_used, |s| s.page_op_answering(method, recv, args))
    }

    /// Runs `f` with `PageClients::result_used` as `used`, and restores it: a trigger of a page call can make a page
    /// call of its own.
    pub(super) fn with_page_result_used<T>(&mut self, used: bool, f: impl FnOnce(&mut Self) -> T) -> T {
        let outer = std::mem::replace(&mut self.pages.result_used, used);
        let r = f(self);
        self.pages.result_used = outer;
        r
    }

    fn page_op_answering(
        &mut self,
        method: PageOp,
        recv: Option<&mut Value>,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        self.note_page_method_call(method, recv.as_deref(), args);
        if let Some(Value::TestControl(c)) = recv.as_deref()
            && let Some(v) = self.by_id_call(control_of(c), method.method(), args)?
        {
            return Ok(v);
        }
        if self.without_client() {
            self.clientless_page_guard(method, recv.as_deref(), args)?;
        }
        match recv.as_deref() {
            Some(Value::TestPage(st)) => {
                self.request_ok_only_step(st_of(st), method, None)?;
                self.format_procedure_step(st_of(st), method, None)?;
            }
            Some(Value::TestControl(c)) => {
                let c = control_of(c);
                self.request_ok_only_step(&c.page, method, Some(&c.target))?;
                self.format_procedure_step(&c.page, method, Some(&c.target))?;
            }
            _ => {}
        }
        // CurrPage calls from the page's own code do not count as the test code touching the page.
        if let (Some(Value::TestPage(st)), al_builtins::page_op::PageRecv::TestPage) = (recv.as_deref(), method.recv())
        {
            let st = st_of(st).clone();
            self.flush_data_caption(&st)?;
        }
        let served = Self::filled_part_moved(recv.as_deref(), method);
        let r = self.outside_used_tries(|s| s.page_op_outer(method, recv, args));
        if let Some(st) = served.filter(|_| r.is_ok()) {
            self.note_filled_part_cursor(&st)?;
        }
        self.save_abort_swallowed(method, r)
    }

    /// A save the page refused with SaveAbort (ModifyAllowed is false, see `save_row`) ends the step without raising: the error becomes
    /// the last error and the move is not made. GoToKey raises TestRowNotFound instead (corpus:"LT Y80 Modify Denied Tests"
    /// Y80_MD_List_Set_goto: ok No, `The row does not exist on the TestPage.`). The answer of a move that did not happen is not
    /// pinned (the corpus discards it: `P.Next();` in Y80_MD_List_Set_Next_Next), so it is an unknown value: a discarded answer
    /// runs, any use of it is refused (hard rule 3).
    fn save_abort_swallowed(&mut self, method: PageOp, r: Result<Value, Signal>) -> Result<Value, Signal> {
        let Err(Signal::Error(e)) = r else { return r };
        if e.code != "SaveAbort" {
            return Err(Signal::Error(e));
        }
        match method.method() {
            PageMethod::GoToKey => Err(error_code("The row does not exist on the TestPage.", "TestRowNotFound")),
            m => {
                self.hold_error(*e)?;
                Ok(match m {
                    PageMethod::Next | PageMethod::Previous | PageMethod::First | PageMethod::Last => {
                        Value::Unknown(std::sync::Arc::from(
                            "the answer of a TestPage move that did not happen after a refused save (not pinned)",
                        ))
                    }
                    _ => Value::Null,
                })
            }
        }
    }

    fn page_op_outer(&mut self, method: PageOp, recv: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        let static_run = matches!(method, PageOp::PageRunStatic | PageOp::PageRunModalStatic);
        self.outside_request_handler(static_run, |s| s.page_op_in_world(method, recv, args))
    }

    fn page_op_in_world(
        &mut self,
        method: PageOp,
        recv: Option<&mut Value>,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        self.runner_log_other_step(crate::storage_checkpoint::NotKept::PageOperation);
        // A TestPage begins a transaction of its own (see `in_page_transaction`). Page.Run and Page.RunModal with a handler that writes are allowed under None, and the
        // transaction the page began has ended afterwards
        // (corpus:"Probe Write Tx None Model"/NoneModel_Test11_ClearsTheMarkerAgain, corpus:"Probe Write Tx None Model"/NoneModel_Test12_TestPageOperations_LeaveNoWriteTransaction, corpus:"Probe Write Tx None Model"/NoneModel_Test08_RunModal_HandlerEditsAndWrites, corpus:"Probe Write Tx None Model"/NoneModel_Test09_ClearsTheMarker, corpus:"Probe Write Tx None Model"/NoneModel_Test10_PageRun_HandlerEditsAndWrites).
        if recv.is_none() && self.no_transaction() {
            if matches!(method, PageOp::PageRunStatic | PageOp::PageRunModalStatic) {
                return self.in_page_transaction(|s| s.page_op_inner(method, recv, args));
            }
            return unsupported(format!("{method} under TransactionModel::None (not pinned)"));
        }
        if recv.is_some() && self.no_transaction() {
            return self.in_page_transaction(|s| s.page_op_inner(method, recv, args));
        }
        self.page_op_inner(method, recv, args)
    }

    pub(super) fn page_op_inner(
        &mut self,
        method: PageOp,
        recv: Option<&mut Value>,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        match recv {
            None if matches!(
                method,
                PageOp::PageGetBackgroundParameters | PageOp::PageSetBackgroundTaskResult
            ) =>
            {
                self.bg_static(method, args)
            }
            None if method == PageOp::PageRunStatic || method == PageOp::PageRunModalStatic => {
                let used = self.pages.result_used;
                let from_variant = std::mem::take(&mut self.variant_refs.page_run_record);
                // The run names its page by id and hands a record (`PageRunCall::of_static`).
                let (by_id, record_arg) = (
                    matches!(args.first(), Some(Value::Integer(_))),
                    matches!(args.get(1), Some(Value::Record(_))),
                );
                if let Some(Value::Text(name)) = args.first() {
                    // An empty name: with a record AL:MetadataNotFound like page 0, without one an uncatchable
                    // NullReferenceException on BC, refused (pages/missing-object-fqn/Y89FqnMissing.al:125, :153; :113 is no [Test]).
                    if name.trim().is_empty() {
                        return match args.len() > 1 {
                            true => Err(self.missing_object("Page", 0)),
                            false => {
                                unsupported("Page.Run with an empty page name and no record (ends the session on BC)")
                            }
                        };
                    }
                    let id = self.page_id_by_qualified_name(name)?;
                    args[0] = Value::Integer(id);
                }
                let n = match args.first() {
                    Some(Value::Integer(n)) => *n,
                    other => return unsupported(format!("Page.Run with {} as the page", other.describe())),
                };
                let engine = self.engine();
                let record = match args.get(1) {
                    Some(Value::Record(r)) => Some(r.clone()),
                    // A Variant that holds a RecordRef runs the page on the RecordRef's record: the handler sees it, and a pick or an
                    // edit reaches the RecordRef and the Variant (corpus:"LT CE Page Run Tests"/PageRunModal_VariantHoldingRecordRef,
                    // corpus:"LT CE Page Run Tests"/RP_RunModal_VariantRecRef_FieldZero_Card, corpus:"LT CE Page Run Tests"/RP_RunModal_VariantRecRef_FieldNo_ListPick, corpus:"LT CE Page Run Tests"/RP_Run_VariantRecRef_FieldZero_Card
                    // RP_Run_VariantRecRef_FieldZero_Card; al-runner issue 5759).
                    Some(Value::Library(_, lib))
                        if matches!(&*lib.borrow(), al_builtins::value::LibraryValue::RecordRef(_)) =>
                    {
                        match &*lib.borrow() {
                            al_builtins::value::LibraryValue::RecordRef(r) => Some(r.clone()),
                            _ => None,
                        }
                    }
                    // A Variant that holds an Integer or a Char is no record (corpus:"LT CE Page Run Tests"/RP_RunModal_VariantNotARecord_FieldZero).
                    Some(v @ (Value::Integer(_) | Value::Char(_))) => {
                        let from = if matches!(v, Value::Integer(_)) {
                            "NavInteger"
                        } else {
                            "NavChar"
                        };
                        return Err(error_code(
                            format!(
                                "Unable to convert from Microsoft.Dynamics.Nav.Runtime.{from} to Microsoft.Dynamics.Nav.Runtime.INavRecordHandle."
                            ),
                            "Conversion",
                        ));
                    }
                    Some(Value::Library(al_builtins::library_kind::LibraryKind::RecordRef, lib))
                        if by_id
                            && method == PageOp::PageRunStatic
                            && self.page_run_of_unopened_ref(n, args.len(), from_variant, lib) =>
                    {
                        return Err(crate::unopened_refs::not_open_into_record());
                    }
                    None => None,
                    other => return unsupported(format!("Page.Run with {} as the record", other.describe())),
                };
                // A third argument is a field of the record (`Page.RunModal(Id, Rec, Rec.Field)`), arriving as its value;
                // the pinned case is the page with no handler (see `run_page_ui_with`).
                let field = match args.len() {
                    0..=2 => false,
                    3 => true,
                    _ => return unsupported("Page.Run with more than three arguments"),
                };
                // A FieldRef nobody assigned raises before anything opens (corpus:"LT P106 Run Errors":
                // P106_Err_FieldRefVariants, observation 'uninitialized').
                if let Some(Value::Library(_, lib)) = args.get(2) {
                    if matches!(
                        &*lib.borrow(),
                        al_builtins::value::LibraryValue::UserNameFieldRef { .. }
                    ) {
                        return unsupported("Page.Run with a FieldRef to a user-name system FlowField (not pinned)");
                    }
                    if !matches!(
                        &*lib.borrow(),
                        al_builtins::value::LibraryValue::FieldRef(..)
                            | al_builtins::value::LibraryValue::KeyFieldRef(..)
                    ) {
                        return Err(crate::refs::fieldref_not_initialized());
                    }
                }
                // Id 0 with a record resolves the page from the record's table LookupPageId; a
                // table without one refuses like any unknown id (corpus
                // corpus:"Test RunModal ById0 Tests").
                let mut id = n as u32;
                if n == 0 {
                    if let Some(r) = &record {
                        let table = r.borrow().table as usize;
                        let lookup = engine.program.objects[table]
                            .properties
                            .iter()
                            .find(|(k, _)| k.eq_ignore_ascii_case("LookupPageId"))
                            .map(|(_, v)| v.trim().trim_matches('"').to_string());
                        if let Some(l) = lookup {
                            let found = engine.program.objects.heads().iter().find(|o| {
                                o.is_kind(al_ir::ObjKind::Page)
                                    && (o.name.eq_ignore_ascii_case(&l) || o.id.is_some_and(|i| i.to_string() == l))
                            });
                            if let Some(i) = found.and_then(|o| o.id) {
                                id = i;
                            } else if names_uncompiled_page(&engine, &l) {
                                return unsupported(format!(
                                    "the LookupPageId of table {} is page {l}, which belongs to a dependency app and was not compiled (no code the workspace reaches uses it)",
                                    engine.program.objects[table].name
                                ));
                            }
                        }
                    }
                }
                let Some(object) = engine
                    .program
                    .objects
                    .heads()
                    .iter()
                    .position(|o| o.is_kind(al_ir::ObjKind::Page) && o.id == Some(id))
                else {
                    // A page of a dependency app that nothing reached is not compiled (ADR-013); BC has it.
                    if engine
                        .program
                        .objects
                        .heads()
                        .iter()
                        .any(|o| o.is_shell_of(al_ir::ObjKind::Page) && o.id == Some(id))
                    {
                        return unsupported(format!(
                            "page {n} belongs to a dependency app and was not compiled (no code the workspace reaches uses it)"
                        ));
                    }
                    if method == PageOp::PageRunStatic {
                        return Err(self.missing_object_of_run(
                            crate::missing_object::RunById::PageRun,
                            i64::from(n),
                            args.len(),
                        ));
                    }
                    return Err(self.missing_object("Page", i64::from(n)));
                };
                let st = Rc::new(RefCell::new(PageState::closed(object as u32)));
                // The static RunModal reports the lookup values, with or without a record: OK reads
                // LookupOK, Cancel LookupCancel (corpus:"Test Page Modal Handler Static"/StaticRunModal_ExplicitId_HandlerRunsAndOkReachesCallingAl, corpus:"Test Page Modal Handler Static"/StaticRunModal_ExplicitId_CancelReachesCallingAl
                // for the record overload;
                // corpus:"Probe Modal Results"/RunModal_Dialog_StaticVersusVariable_ReportedAction
                // and corpus:"Probe Modal Results"/RunModal_Card_StaticWithAndWithoutRecord_VersusVariable_ReportedAction for the others). A page variable reports OK and Cancel.
                // With a record, whether the caller uses the return value decides: used (assigned, passed on, compared),
                // the list opens in lookup mode with no new-row line; called as a statement it is a plain modal page
                // (the file header of corpus:"LT BE RunModal OnLookup Tests", corpus:"LT BE RunModal OnLookup Tests"/Direct_NoLookupPageId_KeyFilter_WalkOnly,
                // corpus:"LT BE RunModal OnLookup Tests"/Shape_ReturnNotUsed_WalkOnly, corpus:"LT BE RunModal OnLookup Tests"/Shape_ReturnInIf_WalkOnly, corpus:"LT BE RunModal OnLookup Tests"/Shape_RunModalZero_ReturnUsed_WalkOnly, corpus:"LT BE RunModal OnLookup Tests"/Shape_RunModalZero_ReturnNotUsed_WalkOnly Shape_RunModalZero_*).
                // Without a record the same: a statement leaves a card without its Cancel action
                // (corpus:"LT P132 Two Modals"/PW_ProbeB_Statement, corpus:"LT P132 Two Modals"/PW_ProbeB_InIf).
                let modal = method == PageOp::PageRunModalStatic;
                st.borrow_mut().static_run(modal, used, record.is_some(), field, n == 0);
                st.borrow_mut().static_run_by_id = by_id;
                st.borrow_mut().run_asserted = modal && self.run_modal_asserted();
                // A record of another table than the page's is refused before anything opens, and so is a field number the table
                // lacks (a negative one or 0 goes on; corpus:"LT P106 Run Errors": Err_WrongTableRecord,
                // Err_FieldNoNotExisting).
                if record.is_some() && self.no_source_refuses_rec(&st, args.len(), n == 0) {
                    return Err(error_code("The table IDs do not match.", "TableIdMismatch"));
                }
                if let (Some(r), true) = (&record, self.has_source(&st)) {
                    self.page_instance(&st)?;
                    if self.page_rec(&st).borrow().table != r.borrow().table {
                        return Err(error_code("The table IDs do not match.", "TableIdMismatch"));
                    }
                    if let Some(Value::Integer(no)) = args.get(2) {
                        let table = self.table(r)?;
                        if *no > 0 && !table.fields.iter().any(|f| i64::from(f.id) == i64::from(*no)) {
                            return Err(error_code(
                                format!(
                                    "The supplied field number '{no}' cannot be found in the '{}' table.",
                                    self.caption(&table)
                                ),
                                "FieldNotFound",
                            ));
                        }
                    }
                }
                // `--dev-endpoint-ui` (al-runner issue 3697): the measured shape gets the dev endpoint's answer.
                if let Some(v) =
                    self.dev_endpoint_page_run(&st, method == PageOp::PageRunModalStatic, record.is_some() || field)
                {
                    return Ok(v);
                }
                if method != PageOp::PageRunModalStatic {
                    self.note_page_run(&st, PageRunCall::of_static(by_id, record_arg, field, n, id));
                }
                self.run_page_ui_with(&st, record, method == PageOp::PageRunModalStatic, field)
            }
            Some(Value::TestPage(st)) => {
                self.fresh_page_for_held_reopen(method, st);
                let st = st_of(st).clone();
                Self::note_page_code_call(&st, method);
                let step = self.begin_hand_on_step(&st, method.method(), None, args);
                self.refuse_held_part_page_method(&st, method)?;
                self.client_call_after_action(&st, method.method(), None)?;
                self.factbox_line_call(method, &st, None, args)?;
                if method.method() != PageMethod::New {
                    st.borrow_mut().saved_by_update = false;
                }
                let arg_false = matches!(args.first(), Some(Value::Boolean(false)));
                let carried_before = st.borrow().lookup_left.move_refresh();
                self.lookup_refresh_deferred_call(method, &st, None)?;
                let carried = self.lookup_move_start(method, &st, carried_before)?;
                let moved = self.code_close_client_call(method, &st, |s| {
                    s.marked_only_unshown_call(method, &st, |s| {
                        s.shown_client_call(method, &st, None, arg_false, |s| s.test_page_op_held(method, &st, args))
                    })
                });
                self.test_call_ended(method, &st, &moved);
                self.end_hand_on_step(&st, step, &moved);
                let moved = self.lookup_move_stopped(&st, carried, moved)?;
                self.lookup_move_refresh_after(&st, &moved)?;
                Ok(moved)
            }
            Some(Value::TestControl(c)) => {
                let c = control_of(c).clone();
                let page = c.page.clone();
                let step = self.begin_hand_on_step(&page, method.method(), Some(&c.target), args);
                self.client_call_after_action(&page, method.method(), Some(&c.target))?;
                self.factbox_line_call(method, &page, Some(&c.target), args)?;
                page.borrow_mut().saved_by_update = false;
                self.lookup_refresh_deferred_call(method, &page, Some(&c.target))?;
                let result = self.code_close_client_call(method, &page, |s| {
                    s.marked_only_unshown_call(method, &page, |s| {
                        s.shown_client_call(method, &c.page, Some(&c.target), false, |s| {
                            s.test_control_op_held(method, &c, args)
                        })
                    })
                });
                self.test_call_ended(method, &page, &result);
                self.end_hand_on_step(&page, step, &result);
                Self::factbox_line_after_set_value(method, &page, &result);
                let result = self.refuse_error_after_found_row_save(&page, result);
                if method == PageOp::TestFieldSetValue {
                    return self.coded_after_set_value(&page, result);
                }
                result
            }
            other => unsupported(format!("{method} on {}", other.describe())),
        }
    }

    /// A call that only reads, on a page or a control, and runs no page code: a field's value (`field_read`; a `Value` with
    /// an argument writes, which the callers tell apart), `AssertEquals`, or a property (Caption, Editable, Enabled, Visible,
    /// HideValue, ShowMandatory, the options of a control, the validation errors, IsExpanded). Its answer does not depend on
    /// what a part shows, and it changes nothing. The filter's reads are `filter_read`.
    pub(super) fn method_only_reads(m: PageMethod) -> bool {
        Self::field_read(m)
            || matches!(
                m,
                PageMethod::AssertEquals
                    | PageMethod::Caption
                    | PageMethod::Editable
                    | PageMethod::Enabled
                    | PageMethod::Visible
                    | PageMethod::HideValue
                    | PageMethod::ShowMandatory
                    | PageMethod::OptionCount
                    | PageMethod::GetOption
                    | PageMethod::ValidationErrorCount
                    | PageMethod::GetValidationError
                    | PageMethod::IsExpanded
            )
    }

    /// A call on the test's filter that only reads it: `GetFilter`, `CurrentKey`.
    pub(super) fn filter_read(m: PageMethod) -> bool {
        matches!(m, PageMethod::GetFilter | PageMethod::CurrentKey)
    }

    /// A call that reads a field's value and changes nothing.
    pub(super) fn field_read(name: PageMethod) -> bool {
        matches!(
            name,
            PageMethod::Value
                | PageMethod::AsBoolean
                | PageMethod::AsDate
                | PageMethod::AsDateTime
                | PageMethod::AsDecimal
                | PageMethod::AsInteger
                | PageMethod::AsTime
                | PageMethod::GetField
        )
    }

    /// Only Close, OK and Cancel are pinned on a request page after New() (`request_new_blank_row`), and only Close and a part's
    /// Visible() and Editable() after a swallowed insert of a new host (`refuse_after_part_insert`).
    fn refuse_after_request_new(&self, st: &St, name: PageMethod) -> Result<PageMethod, Signal> {
        self.refuse_after_part_insert(st, Some(name), false)?;
        self.refuse_after_swallowed_part_save(st, name, None)?;
        if st.borrow().request_new_blank && !matches!(name, PageMethod::Close | PageMethod::OK | PageMethod::Cancel) {
            return unsupported(format!(
                "TestPage.{name} on a request page after New() (only Close, OK and Cancel are pinned)"
            ));
        }
        self.refuse_after_list_edit_back(st, name)?;
        Ok(name)
    }

    pub(super) fn test_page_op(&mut self, method: PageOp, st: &St, args: &mut [Value]) -> Result<Value, Signal> {
        let name = self.refuse_after_request_new(st, method.method())?;
        self.drop_client_place(st, name, !args.is_empty());
        if let Some(v) = self.answer_after_swallowed_part_save(st, name, None, args)? {
            return Ok(v);
        }
        // The page's own calls (`CurrPage.Update`) come through here too and are not the client's.
        if method.recv() != PageRecv::Page && !matches!(name, PageMethod::First | PageMethod::Next) {
            st.borrow_mut().client_arrival.step = super::state::client_arrival::Step::Other;
        }
        if method.recv() == PageRecv::TestPart && st.borrow().link_validate_failed {
            return super::open::part_call_after_link_validate_failed(name);
        }
        let read_outside_view = method.recv() != PageRecv::Page && self.reads_row_outside_view(st, name)?;
        if (name != PageMethod::Close || st.borrow().unpinned_close) && !read_outside_view {
            self.refuse_unpinned_state(st)?;
        }
        if method.recv() == PageRecv::TestPart {
            self.first_part_access(st, name, None, false, &[])?;
        } else if (st.borrow().new_host_part_rows || method.recv() != PageRecv::Page && Self::blank_key_rows_unread(st))
            && st.borrow().host.is_none()
            && (!matches!(
                name,
                PageMethod::Close | PageMethod::New | PageMethod::OK | PageMethod::Next | PageMethod::Last
            ) || (st.borrow().trapped_blank_part_edit && name != PageMethod::Close))
        {
            // A new host whose part shows rows of the blank key: Close and New() are pinned (PartLineBeforeHostKey.al:1944
            // QH_BlankRows_OpenNew_CloseOnly, :1909 QH_BlankRows_HostNew_ThenClose), and Next and Last, which answer No, run no
            // trigger and store nothing (corpus:"LT Y17 AH Tests"/QH_BlankRows_HostNext, corpus:"LT Y17 AH Tests"/QH_BlankRows_HostLast); nothing else. After the SetValue of `trapped_card_blank_part.rs`, only Close.
            let refusal = unsupported(format!(
                "TestPage.{name} on a new, unsaved host whose part shows rows of the blank key (not pinned)"
            ));
            self.refuse_over_blank_rows(st, refusal)?;
        }
        unpinned_after_new_row(st, name)?;
        // The row the host stands on before a First, Last, GoToKey or GoToRecord, to tell a move from a stay (see below).
        let new_from_row = name == PageMethod::New && st.borrow().cursor == Cursor::Row;
        let before = self.host_row_before(st, name)?;
        let journal_before = self.journal_before_move(st, name)?;
        let waiting = if st.borrow().host.is_none() && !st.borrow().parts.is_empty() {
            self.parts_waiting_refresh(st)
        } else {
            Vec::new()
        };
        // After a GoToKey that moved a list without OnAfterGetCurrRecord every action reads the row twice before its trigger
        // (`actions.rs`), until a move clears it (corpus:"LT QG GoToKey Next Call", writer QG).
        // A move after it reads only what the move reads: Next (corpus:"LT AI List Paging Order"/Paging_GoToKeyThenWalk_Nav, every
        // `at` log empty), GoToKey, Last and First (testpage/TestPageRuntimeContracts.al:342-357 on a list with OnAfterGetRecord
        // alone). Previous reads nothing and the next action reads the new row twice (corpus:"LT QG GoToKey Next Call"/Plain_GoToKey_ThenSetValue_ThenAction
        // `previous_log` empty, `action_log` `R:R1002;R:R1002;A:act=R1002`, and Nav_GoToKey_ThenPrevious);
        // what Close reads right after it is not pinned (refused). OK of a lookup-mode page reads the row once (`controls.rs`).
        // Close after a GoToKey that ran no trigger reads the row once, also after field value reads and after an action
        // (QgGoToKeyNextCall.al:223 Plain_GoToKey_ThenValueRead, :277 Plain_GoToKey_ThenClose, :236 Plain_GoToKey_ThenSetValue_ThenAction,
        // and the Nav_ tests: `close_log` `R:R1003`); after a GoToKey that read rows it reads nothing (handlers/
        // corpus:"Probe Page Window"/List_Window_SmallTable: the next open's log holds no read of the Close). After a
        // SetValue between them (no action since) Close reads nothing: not pinned, kept for baseline case 68164
        // TestPage_SetValue_OfTheValueAlreadyHeld_StillRunsOnValidate (it does not observe the Close).
        // After an action stored one row through another variable while a list opened for edit stood on its new-row line over an
        // empty view, the list is back on that line (`actions.rs`, empty_page_after_action). First then reads the row twice and
        // runs OnAfterGetCurrRecord with xRec on it (corpus:"LT PnG Show Row"/QG_EmptyList_InsertViaOtherVariable_StepLog
        // QG_EmptyList_InsertViaOtherVariable_StepLog `first_log` `List.AGR(NEW2,Created);List.AGR(NEW2,Created);
        // List.AGCR(NEW2,NEW2)`, corpus:"LT PnG Show Row"/EmptyListInsertViaOtherVariable); Close reads nothing (`close_log` empty). OK, Next, Previous, Last and
        // GoToKey go on in the cells `empty_list_one_row.rs` admits; other calls are not pinned.
        if method.recv() != PageRecv::Page && std::mem::take(&mut st.borrow_mut().empty_list_row_behind) {
            let rec_left = std::mem::take(&mut st.borrow_mut().empty_list_rec_left);
            let action_pinned = std::mem::take(&mut st.borrow_mut().empty_list_action_pinned);
            match name {
                PageMethod::First
                    if st.borrow().open && st.borrow().cursor == Cursor::NewLine && !st.borrow().dirty =>
                {
                    return self.first_after_empty_list_action(st);
                }
                _ if name == PageMethod::Close
                    || self.one_row_behind_call_pinned(st, name, args, &rec_left, action_pinned)? => {}
                _ => {
                    return unsupported(format!(
                        "TestPage.{} after an action stored a row behind the new-row line of an empty list (not pinned)",
                        name.name()
                    ));
                }
            }
        }
        if method.recv() != PageRecv::Page
            && matches!(
                name,
                PageMethod::Next
                    | PageMethod::Previous
                    | PageMethod::Last
                    | PageMethod::GoToKey
                    | PageMethod::GoToRecord
                    | PageMethod::FindFirstField
                    | PageMethod::FindNextField
                    | PageMethod::FindPreviousField
            )
            && self.tree_over_variable(st)?
        {
            return unsupported(format!(
                "TestPage.{}() on a tree whose IndentationColumn is not a field of the source table (which rows it shows is not modelled)",
                name.name()
            ));
        }
        // See `PageState::action_landed_on_new_row`: a move then is not pinned; Close and the rest leave the mark behind.
        if method.recv() != PageRecv::Page
            && std::mem::take(&mut st.borrow_mut().action_landed_on_new_row)
            && matches!(
                name,
                PageMethod::First | PageMethod::Last | PageMethod::Next | PageMethod::Previous
            )
        {
            return unsupported(format!(
                "TestPage.{}() after an action put a list on a row the client did not hold (what it reads is not pinned)",
                name.name()
            ));
        }
        // See `PageState::action_refresh_unheld`.
        if method.recv() != PageRecv::Page
            && std::mem::take(&mut st.borrow_mut().action_refresh_unheld)
            && matches!(
                name,
                PageMethod::First
                    | PageMethod::Last
                    | PageMethod::Next
                    | PageMethod::Previous
                    | PageMethod::GoToKey
                    | PageMethod::GoToRecord
            )
        {
            return unsupported(format!(
                "TestPage.{}() after an action changed the view of a list with OnFindRecord and its refresh read more rows than the client holds (not pinned)",
                name.name()
            ));
        }
        // See `PageState::validate_refresh_unheld`.
        if method.recv() != PageRecv::Page
            && std::mem::take(&mut st.borrow_mut().validate_refresh_unheld)
            && matches!(
                name,
                PageMethod::First
                    | PageMethod::Last
                    | PageMethod::Next
                    | PageMethod::Previous
                    | PageMethod::GoToKey
                    | PageMethod::GoToRecord
            )
        {
            return unsupported(format!(
                "TestPage.{}() after a refresh from a control's OnValidate read more rows than the client holds (not pinned)",
                name.name()
            ));
        }
        // The page's own code (CurrPage in the action's trigger) is not a call of the test client: the mark stays as it is.
        let client = method.recv() != PageRecv::Page;
        let taken = if client {
            st.borrow_mut().after_goto.take()
        } else {
            None
        };
        // A SetValue read the row already: only an action keeps the mark (`read_at_set_value`).
        if let Some(left) = taken.filter(|left| !left.read() || name == PageMethod::Invoke) {
            let keep = |st: &St, left| st.borrow_mut().after_goto.keep(left);
            match name {
                PageMethod::Invoke => keep(st, left),
                // corpus:"LT QG GoToKey Next Call"/Plain_LookupHandler_GoToKey_ThenOK, corpus:"LT QG GoToKey Next Call"/Plain_LookupHandler_GoToKey_ValueRead_ThenOK _ValueRead_ThenOK (lookup-mode modal only).
                PageMethod::OK if st.borrow().lookup => keep(st, left),
                // The Invoke of the OK action reads the row (`get_record_only_read_row`).
                PageMethod::OK if self.get_record_only_cell(st)? => {}
                PageMethod::Previous => keep(st, left.after_previous()),
                PageMethod::Close if left.prev() => {
                    return unsupported(
                        "TestPage.Close right after a Previous that followed a GoToKey on a list without OnAfterGetCurrRecord (what it reads is not pinned)",
                    );
                }
                PageMethod::Close if !left.set() && method.recv() != PageRecv::Page && st.borrow().open => {
                    self.read_at_close_after_goto(st, left.quiet())?;
                }
                PageMethod::Next | PageMethod::GoToKey | PageMethod::Last | PageMethod::First | PageMethod::Close => {}
                // A read of the page itself is a field call as in `controls.rs` (kept for baseline case 68164
                // TestPage_Control_Texts_GuidDurationAndBlankNumbers, IsExpanded): an action after it is refused.
                PageMethod::IsExpanded
                | PageMethod::Caption
                | PageMethod::Editable
                | PageMethod::ValidationErrorCount
                | PageMethod::GetValidationError => keep(st, left.with_doubt()),
                _ => {
                    return unsupported(format!(
                        "TestPage.{} right after a GoToKey moved a list without OnAfterGetCurrRecord (whether the row is read again is not pinned)",
                        name.name()
                    ));
                }
            }
        }
        // First reads nothing only right after the refresh that settled the list (a field read between them is pinned:
        // corpus:"LT AI List Update Order"/Same_Nav_OnOpenRow, corpus:"LT AI List Update Order"/DropCurrent_RowsAfter_Plain); any other call ends that.
        if name != PageMethod::First && !Self::field_read(name) {
            st.borrow_mut().settled_first_row = false;
        }
        let triggers_before = st.borrow().triggers_run;
        let goto_from = self.row_before_go_to_key(st, name)?;
        let r = match self.stay_answer_or_move(method, st, args, before.as_ref(), &waiting) {
            // `CurrPage` and a `Page` variable are the page's own code, not a TestPage the test closed: BC does not raise
            // "The TestPage is not open." for them. What a method of a page that is not open (any more) does is not pinned, so
            // the call is refused instead of failing with the TestPage error (Posted Sales Document Lines.CopyLineToDoc reads
            // `CurrPage.PostedShpts.PAGE` after its RunModal returned).
            // `Run` and `RunModal` only pass on what their handler raised (corpus:"MQC Self Close Tests"/SelfClosingActionThenBuiltInOk_IsRefusedAsNotOpen).
            Err(Signal::Error(e))
                if e.code == "TestPageNotOpened"
                    && method.recv() == PageRecv::Page
                    && !matches!(name, PageMethod::Run | PageMethod::RunModal) =>
            {
                if matches!(name, PageMethod::Update | PageMethod::SaveRecord)
                    && (self.closed_after_modal_ok(st) || Self::closed_after_store(st))
                {
                    return Ok(Value::Null);
                }
                return unsupported(format!(
                    "{} called by the code of a page that is not open (what it does then is not pinned)",
                    method.method()
                ));
            }
            r => r?,
        };
        // The client runs the page's background tasks before the call returns (corpus
        // corpus:"Test Page BgTask Tests"/EnqueueBackgroundTask_CompletesBeforeOpenViewReturns). The tasks an
        // `EnqueueBackgroundTask` call queued run once it wrote its task id back (`Session::bg_drain_after_call`).
        if name != PageMethod::EnqueueBackgroundTask {
            self.bg_drain(st)?;
        }
        // A move of the host re-points its parts; a move of a part re-points the parts that take
        // their link from it (corpus:"PVD Provider Move Tests").
        let moved = match name {
            PageMethod::First
            | PageMethod::Last
            | PageMethod::Next
            | PageMethod::Previous
            | PageMethod::GoToKey
            | PageMethod::GoToRecord
            | PageMethod::FindFirstField
            | PageMethod::FindNextField
            | PageMethod::FindPreviousField => !matches!(r, Value::Boolean(false)),
            PageMethod::New => true,
            // CurrPage.Update leaves a host's parts as they are: they are not opened again (corpus
            // corpus:"Test Page NoSrc Part Tests"/DirectOpen_NoSrcHost_HostWriteIsVisibleThroughTheSameInstance);
            // whether they read their rows again is docs/probes-needed.md.
            _ => false,
        };
        // corpus:"LT AI List Update Order"/Keep_Nav (Keep_Nav), corpus:"LT AI List Update Order"/Keep_Plain (Keep_Plain), corpus:"LT AI List Update Order"/DropCurrent_RowsAfter_FindOnly, corpus:"LT AI List Update Order"/DropCurrent_RowsAfter_Plain: after a
        // GoToKey that moved a list without OnAfterGetCurrRecord nothing is read (`goto_log` empty), and the next action
        // reads the row twice before its trigger.
        if name == PageMethod::GoToKey
            && moved
            && st.borrow().open
            && !Self::shows_marked_view(st)
            && self.is_list(st)
            && self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onaftergetcurrrecord")
        {
            self.note_go_to_key_moved(st, triggers_before, goto_from)?;
        }
        if moved && st.borrow().open {
            if st.borrow().host.is_some() {
                self.sync_dependents_then_host_follows(st, name)?;
            } else if self.journal_part_stays(st, name, journal_before.as_ref())? {
                // The journal shape's part reads nothing on the measured GoToRecord that stays (`hidden_part_journal.rs`).
            } else {
                // First and Last that move the host, Next and Previous: only the linked parts follow
                // (`sync_parts_after_move`, corpus:"LT PartReads Open"/Next_SixParts_ReadsPerPartAfterHostMove, corpus:"LT PartReads Open"/LastPrevious_SixParts_ReadsPerPartAfterHostMove, corpus:"LT PartReads Open"/OpenView_SixParts_RowsPerPartAtEachHostRow, corpus:"LT PartReads Open"/OpenView_SixParts_ReadsAfterPartNavigation); a measured First/Last stay reads none
                // (`first_last_stays.rs`). Other moves re-read every part, unpinned for a part without a link.
                let stayed = self.stayed_on(st, before.as_ref())?;
                let skipped_unlinked = match (name, stayed) {
                    (PageMethod::First | PageMethod::Last, Some(b))
                        if self.first_last_stayed(st, name, b, &waiting)? =>
                    {
                        false
                    }
                    (PageMethod::Next | PageMethod::Previous, _) => {
                        self.during_host_move(HostMove::moved(name), |s| s.sync_parts_after_move_fn(st, name))?;
                        self.journal_part_after_host_move(st, name, journal_before.as_ref())?;
                        true
                    }
                    (PageMethod::First | PageMethod::Last, None) if before.is_some() => {
                        self.sheet_step_read(st, name, |s| s.sync_parts_after_move(st, name == PageMethod::First))?;
                        true
                    }
                    (PageMethod::GoToKey, _) if self.quiet_parts(st, before.as_ref(), &waiting)? => false,
                    (PageMethod::GoToKey | PageMethod::GoToRecord, Some(_)) if !st.borrow().walk_synced_parts => {
                        self.during_host_move(HostMove::stayed(name), |s| s.sync_parts_stayed(st))?;
                        false
                    }
                    (PageMethod::New, _) => {
                        self.sync_parts_after_new(st, new_from_row)?;
                        false
                    }
                    _ => {
                        self.during_host_move(HostMove::moved(name), |s| {
                            s.sync_parts_after_other_move(st, name, before.is_some() && stayed.is_none())
                        })?;
                        false
                    }
                };
                self.refresh_parts_unfollow(st, &waiting, name == PageMethod::Next, skipped_unlinked)?;
            }
        }
        self.refuse_missed_forward_move(st, name, &r)?;
        Self::end_host_move_refills(st);
        Ok(r)
    }
    /// The save of `CurrPage.Update(true)`, `CurrPage.Update()` and `CurrPage.SaveRecord()` on an open page.
    /// The refresh `CurrPage.Update(arg)` asks for, `save` when it saves. It lands after the trigger that asked for it returns (corpus
    /// corpus:"ALT Page Update Test": ValidateBegin;ValidateEnd;HostAGCR).
    fn ask_update_refresh(&mut self, st: &St, save: bool, arg: Option<&Value>) -> Result<(), Signal> {
        self.refuse_update_in_action(st)?;
        self.refuse_update_after_row_trigger_ask(st, false)?;
        self.refuse_host_ask_beside_hidden_part(st)?;
        st.borrow_mut().refresh.ask_by_update(save);
        st.borrow_mut().updates_asked += 1;
        self.note_saved_scan_update(st, save);
        st.borrow_mut().saving_update_asked |= save;
        Self::note_update_asked_on_rows_held(st);
        Self::note_part_update_in_host_validate(st, save);
        self.note_part_update_after_refill(st, save);
        self.note_part_update_in_host_open_read(st, save);
        self.drop_shown_vars(st, save);
        self.keep_part_view(st, save)?;
        self.validate_view_update(st, save);
        self.note_view_left(st)?;
        self.note_part_update_left_view(st)?;
        self.land_on_code_inserted_line(st, arg)
    }

    fn save_from_update(&mut self, method: PageOp, st: &St) -> Result<Value, Signal> {
        self.save_blank_line_update_true(st, method);
        if method == PageOp::PageSaveRecord {
            self.refuse_host_ask_beside_hidden_part(st)?;
            st.borrow_mut().save_record_called = true;
            st.borrow_mut().saves_asked += 1;
            self.save_record_on_code_inserted_line(st)?;
        }
        // CurrPage.SaveRecord() in the OnValidate of a part's control changes neither Rec nor xRec of the stored row; a new
        // row gets its inserted key in Rec while xRec stays the blank new row
        // (pages/parts/QjPartPropagation.al:733 QJ_SubformSaveRecord_StoredRow `S.V.after(10000 r=5 x=1 ...)`,
        // :764 QJ_SubformSaveRecord_NewRow `S.V.after(20000 r=5 x=0 x.ln=0 delta=5)`). Pinned for a ListPart only.
        // On the pages `pages/validate_xrec.rs` pins, any save inside a control's validation keeps xRec until the step ends.
        let step_save_xrec = self.validate_step_save_xrec(st)?;
        let keep_xrec = step_save_xrec.is_some()
            || (method == PageOp::PageSaveRecord
                && {
                    let s = st.borrow();
                    s.validating_control && s.host.is_some()
                }
                && self.is_list(st));
        if keep_xrec {
            let xrec = self.page_xrec_fields(st);
            if let Some(seen) = step_save_xrec {
                self.set_xrec_fields(st, seen);
            }
            self.save_record_now(st, method)?;
            let stored = self.page_rec(st).borrow().fields.clone();
            self.set_xrec_fields(st, xrec);
            self.validate_step_saved(st, &stored);
            st.borrow_mut().xrec_after_validate = Some(stored.into_vec());
        } else {
            self.save_record_now(st, method)?;
        }
        // What `CurrPage.Update(true)` saved (al-vm pages/leave_new_line.rs, corpus:page:"PNL NR List").
        st.borrow_mut().saved_by_update = method != PageOp::PageSaveRecord;
        self.code_inserted_saved(st)?;
        self.note_row_stored_by_save(st)?;
        Ok(Value::Null)
    }

    /// The record a Page variable that is not open keeps from `SetRecord`: its own values and Blobs. The rows of a temporary
    /// record stay with it, so the page shows the table's rows
    /// (corpus:"LT P81 Page Temp Source"/PageVar_SetRecord_TempRecord: `D1`, `D2`).
    pub(super) fn record_for_a_page_variable(r: &Rec) -> Rec {
        let copy = Rc::new(RefCell::new(
            r.borrow().transfer(al_builtins::marks::Transfer::PageSetRecord),
        ));
        al_builtins::stream::own_contents(&mut copy.borrow_mut().fields);
        copy.borrow_mut().crm_opened.into_new_record();
        copy.borrow_mut().temporary = false;
        copy.borrow_mut().temp_id = None;
        Self::without_marked_only(&copy);
        copy
    }

    pub(super) fn test_page_op_inner(&mut self, method: PageOp, st: &St, args: &mut [Value]) -> Result<Value, Signal> {
        if method.recv() == PageRecv::TestPage
            && self.is_request_page(st)
            && !self.has_source(st)
            && let Some(r) = self.request_page_without_source_op(st, method.method(), args)
        {
            return r;
        }
        match method.method() {
            // `TestPart.Visible` / `.Enabled` read the part control of the host: a part that is
            // reachable at all is visible (corpus testpage/parts/TestTestPart.al:TestPart_Visible_*).
            // A part whose Visible expression came out false answers No (corpus:"LT PnG Part Triggers":
            // HiddenPartExpression).
            PageMethod::Visible if method.recv() == PageRecv::TestPart => {
                self.require_open(st)?;
                let host = st.borrow().host.clone();
                match host.and_then(|(h, i)| h.upgrade().map(|h| (h, i))) {
                    Some((h, i)) => Ok(Value::Boolean(self.control_visible(&h, i)?)),
                    None => Ok(Value::Boolean(true)),
                }
            }
            PageMethod::Enabled if method.recv() == PageRecv::TestPart => {
                self.require_open(st)?;
                let host = st.borrow().host.clone();
                match host.and_then(|(h, i)| h.upgrade().map(|h| (h, i))) {
                    Some((h, i)) => Ok(Value::Boolean(self.control_enabled(&h, i)?)),
                    None => unsupported("TestPart.Enabled on a page that is not a part"),
                }
            }
            // The id is a compiler-generated control id (`get_field.rs`); a table field number is not one
            // (corpus:"Test TestPart"/TestPart_GetField_TakesAControlIdNotATableFieldNo).
            PageMethod::Filter => {
                self.require_open(st)?;
                Ok(self.filter_handle(st))
            }
            PageMethod::GetField => {
                self.require_open(st)?;
                match args.first() {
                    Some(Value::Integer(n)) => self.get_field_by_id(st, *n),
                    _ => unsupported("TestPart.GetField without an id"),
                }
            }
            PageMethod::OpenEdit | PageMethod::OpenView | PageMethod::OpenNew => {
                st.borrow_mut().caught_by_trap = false;
                st.borrow_mut().trapped_run = None;
                let mode = match method.method() {
                    PageMethod::OpenEdit => PageMode::Edit,
                    PageMethod::OpenView => PageMode::View,
                    _ => PageMode::New,
                };
                self.page_open(st, mode)
            }
            PageMethod::Close if method.recv() != PageRecv::Page => self.page_close(st),
            m @ (PageMethod::First | PageMethod::Last | PageMethod::Next | PageMethod::Previous) => {
                self.require_open(st)?;
                if self.blank_key_host_move(st, m)? {
                    return Ok(Value::Boolean(false));
                }
                let before = st.borrow().triggers_run;
                let r = self.page_move(st, m)?;
                Self::note_client_move(st, m, before, matches!(r, Value::Boolean(true)));
                Ok(r)
            }
            PageMethod::GoToKey => {
                self.require_open(st)?;
                self.blank_key_host_move(st, PageMethod::GoToKey)?;
                self.test_go_to_key(st, args)
            }
            m @ (PageMethod::FindFirstField | PageMethod::FindNextField | PageMethod::FindPreviousField) => {
                self.require_open(st)?;
                self.page_find_field(st, m, args)
            }
            // A page that is not a tree has nothing to expand (docs only; the corpus calls them,
            // corpus:"Test Page Advanced"/Page_Expand_DoesNotThrow, corpus:"Test Page Advanced"/Page_IsExpanded_ReturnsBoolean, asserting nothing about the answer).
            // On a tree (a repeater with ShowAsTree) Expand shows or hides the rows below the current one (`tree_expand`).
            PageMethod::Expand => {
                self.require_open(st)?;
                let engine = self.engine();
                let tree = page_of(&engine, st).controls.iter().any(|c| {
                    c.kind == ir::ControlKind::Repeater
                        && matches!(c.prop("showastree"), Some(ir::PropVal::Lit(v)) if unquote(v).eq_ignore_ascii_case("true"))
                });
                if tree {
                    let on = match args.first() {
                        Some(v) => ops::truthy(v)?,
                        None => return unsupported("Expand without an argument on a tree page (not pinned)"),
                    };
                    self.tree_expand(st, on)?;
                }
                Ok(Value::Null)
            }
            PageMethod::IsExpanded => {
                self.require_open(st)?;
                // On a tree, whether the row was expanded with Expand(true) (corpus:"LT AH Tree Tests"/Walk).
                if self.has_source(st) && self.tree_indentation(st).is_some() && st.borrow().cursor == Cursor::Row {
                    let key = self.row_key(&self.page_rec(st))?;
                    return Ok(Value::Boolean(
                        st.borrow().expanded.iter().any(|k| Self::same_key(k, &key)),
                    ));
                }
                Ok(Value::Boolean(false))
            }
            PageMethod::SaveAsXml => self.request_save_as_xml(st, args),
            PageMethod::SaveAsPdf => self.request_save_as_render(st, args, "Pdf"),
            PageMethod::SaveAsExcel => self.request_save_as_render(st, args, "Excel"),
            m @ (PageMethod::OK
            | PageMethod::Cancel
            | PageMethod::Yes
            | PageMethod::No
            | PageMethod::Preview
            | PageMethod::Print) => {
                self.require_open(st)?;
                if matches!(m, PageMethod::Preview | PageMethod::Print) {
                    self.request_preview_print_pinned(st, m.name(), false)?;
                }
                if !self.modal_builtin_found(st, m.name())? {
                    // Code TestActionNotFound (corpus:"LT P106 Run Instance"/P106_Inst_RunModal_List `af100`; a list lookup that shows no
                    // row: corpus:"LT P129 Page Misc"/TV_GetRecord_AfterLookupOk_FilteredToNoRow).
                    return Err(error_code(
                        format!("The built-in action = {m} is not found on the page."),
                        "TestActionNotFound",
                    ));
                }
                Ok(test_control(st.clone(), ControlTarget::BuiltIn(m.to_string())))
            }
            m @ (PageMethod::Edit | PageMethod::View) => self.take_mode_action(st, m),
            // `ObjectId(UseNames)`: `Page <id>`, or with names (the default) `Page <Caption>`, the object name when
            // the page has no Caption. Taken from the probed report form (corpus:"PW Refused Builtins Probe"/ReportObjectId_CurrReportInCaptionedReport, corpus:"PW Refused Builtins Probe"/ReportObjectId_CurrReportInReportWithoutCaption, corpus:"PW Refused Builtins Probe"/ReportObjectId_ReportVariable,
            // BC 27.5; the page form is pinned by corpus:"PR Oid Probe"). It reads the object, so
            // a page that has not run answers too.
            PageMethod::ObjectId if method.recv() == PageRecv::Page => {
                let names = match args.first() {
                    None => true,
                    Some(Value::Boolean(b)) => *b,
                    Some(other) => return unsupported(format!("Page.ObjectId with {}", other.describe())),
                };
                let engine = self.engine();
                let o = &engine.program.objects[st.borrow().object as usize];
                if !names {
                    return crate::object_ids::object_id_text("Page", o.id);
                }
                let caption = match o.properties.iter().find(|(k, _)| k.eq_ignore_ascii_case("Caption")) {
                    Some((_, v)) => match crate::recmeta::string_literal(v) {
                        Some(c) => c,
                        None => return unsupported("Page.ObjectId of a page whose Caption is not a literal"),
                    },
                    None => o.name.clone(),
                };
                Ok(Value::Text(format!("Page {caption}").into()))
            }
            // `CurrPage.Caption := x` sets the page's caption for as long as it stays open; without an
            // argument it answers the caption in force (corpus:page:"TP Dynamic Caption Card"/OnOpenPage).
            PageMethod::Caption if method.recv() == PageRecv::Page => {
                if let Some(answer) = self.closed_page_caption(st, args)? {
                    return Ok(answer);
                }
                self.require_open(st)?;
                match args.first() {
                    Some(v) => match al_builtins::native::text_of(v) {
                        Some(t) => {
                            st.borrow_mut().assign_caption(t.to_string(), false);
                            Ok(Value::Null)
                        }
                        None => unsupported(format!("CurrPage.Caption with {}", v.describe())),
                    },
                    None => {
                        self.refuse_assumed_open_curr_page_caption(st)?;
                        Ok(Value::Text(self.shown_page_caption(st).into()))
                    }
                }
            }
            // `ObjectId(UseNames)` (CurrPage and a Page variable alike, open or not): `Page <id>`, or with names, the
            // default, `Page <Caption>` and the object name when the page has no Caption (corpus:"PR Oid Probe").
            PageMethod::ObjectId if method.recv() == PageRecv::Page => {
                let names = match args.first() {
                    None => true,
                    Some(v) => ops::truthy(v)?,
                };
                let engine = self.engine();
                let o = &engine.program.objects[st.borrow().object as usize];
                if !names {
                    return crate::object_ids::object_id_text("Page", o.id);
                }
                let caption = o
                    .properties
                    .iter()
                    .find(|(k, _)| k.eq_ignore_ascii_case("Caption"))
                    .map(|(_, v)| unquote(v))
                    .unwrap_or_else(|| o.name.clone());
                Ok(Value::Text(format!("Page {caption}").into()))
            }
            PageMethod::Caption => {
                self.require_open(st)?;
                Ok(Value::Text(self.test_page_caption(st)?.into()))
            }
            // `CurrPage.PromptMode := PromptMode::Prompt` states what a PromptDialog already starts in:
            // the pages of corpus:page:"TBA Prompt Declared" and corpus:page:"TBA Prompt Bare" do it in OnOpenPage
            // and the tests around them (corpus:"TBA Tests" (a)-(j)) see an ordinary dialog.
            // The other modes are not pinned.
            PageMethod::PromptMode => match args.first() {
                Some(Value::Option(n, members)) if members.get(*n as usize).is_some_and(|m| m == "Prompt") => {
                    Ok(Value::Null)
                }
                Some(Value::Enum(..)) | Some(Value::Option(..)) => {
                    unsupported("CurrPage.PromptMode other than Prompt (not pinned)")
                }
                other => unsupported(format!("CurrPage.PromptMode with {}", other.describe())),
            },
            PageMethod::Editable if method.recv() == PageRecv::Page => {
                // A Page variable that has not run (Base App sets `Languages.Editable := false` before
                // `RunModal`): no "not open" error. It reads true until set, and what it was set to is
                // what the page opens with, for Run and RunModal alike
                // (corpus:"Probe Page Variable Editable").
                if !st.borrow().open {
                    return match args.first() {
                        Some(v) => {
                            let on = ops::truthy(v)?;
                            self.build_next_form(st)?;
                            st.borrow_mut().editable_preset = Some(on);
                            Ok(Value::Null)
                        }
                        // What it was set to, else the page's own `Editable` property (corpus
                        // corpus:"PW Page Editable Probe"/ViewPage_EditableTrueBeforeRunModal, corpus:"PW Page Editable Probe"/EditablePage_CurrPageEditableInTriggers: a page with `Editable = false`
                        // reads No before it runs).
                        None => self.page_var_editable(st),
                    };
                }
                match args.first() {
                    // CurrPage.Editable(false) in OnOpenPage makes the page, page-variable controls
                    // included, read-only; Editable(true) there does not widen a View page. Calls
                    // from later triggers leave TestPage.Editable() alone (corpus
                    // testpage/TestPageControlEditableRoutes.al:536-555, TestPageEditable_Tests.al:150-180;
                    // their effect on Rec-bound controls is docs/probes-needed.md).
                    Some(v) => {
                        let on = ops::truthy(v)?;
                        if st.borrow().opening {
                            let open_editable = st.borrow().open_editable.assigned(on);
                            st.borrow_mut().open_editable = open_editable;
                            if !on {
                                self.shows_setting(st)?;
                                let mut s = st.borrow_mut();
                                if !s.editable_off {
                                    s.editable_off_in_open = true;
                                }
                                s.editable_off = true;
                            }
                        } else {
                            let mut s = st.borrow_mut();
                            s.editable_set_after_open = true;
                            if s.running_action.is_some() {
                                s.editable_set_later = Some(on);
                            }
                        }
                        Ok(Value::Null)
                    }
                    // After `CurrPage.Editable(false)` in an action, page code in the same action reads No
                    // (corpus:page:"LT TC Curr List", corpus:"LT TC Bare Page Methods"/SetEditableFalse_BareMatchesCurrPage); the next
                    // action reads the page's own value (corpus:"LT P82 CurrPage"/Editable_ReadInTrigger). What
                    // `Editable(true)` there reads back is not pinned: on an editable page it reads Yes as before, on a read-only page it is refused.
                    None if st.borrow().editable_set_later == Some(false) => Ok(Value::Boolean(false)),
                    None if st.borrow().editable_set_later == Some(true) && !self.page_editable(st) => unsupported(
                        "CurrPage.Editable() read after CurrPage.Editable(true) on a read-only page (not pinned)",
                    ),
                    // Read from page code on an OpenNew page after CurrPage.Editable(false): only TestPage.Editable() is
                    // pinned there (corpus:"LT CD TestPage Leads"/Item49_LockCard_OpenNew).
                    None if self.open_lock(st) == Some(PageMode::New) => unsupported(
                        "CurrPage.Editable() read on a page opened with OpenNew whose OnOpenPage called CurrPage.Editable(false) (not pinned)",
                    ),
                    None => Ok(Value::Boolean(self.page_editable(st))),
                }
            }
            PageMethod::Editable => {
                self.require_open(st)?;
                self.test_page_editable(st).map(Value::Boolean)
            }
            PageMethod::Trap => {
                // The next plain Page.Run of this page type opens into this variable
                // (corpus:"Test Page Run Handler Tests"/TrapReceivesTheNonModalPageAndItStaysOpen).
                st.borrow_mut().trapping = true;
                // A second Trap() on the same page, from this or another variable, replaces the first.
                let object = st.borrow().object;
                self.pages
                    .traps
                    .retain(|t| !Rc::ptr_eq(t, st) && t.borrow().object != object);
                self.pages.traps.push(st.clone());
                Ok(Value::Null)
            }
            PageMethod::LookupMode => match args.first() {
                Some(v) => {
                    let on = ops::truthy(v)?;
                    self.build_next_form(st)?;
                    let mut s = st.borrow_mut();
                    if s.relation_origin == Some(super::relation_lookup_close::RelationOrigin::Variable) {
                        return unsupported("LookupMode set on a variable control's lookup page (not pinned)");
                    }
                    s.lookup_set_in_open |= s.opening;
                    s.editable_left.lookup_set_in_init |= s.editable_left.in_oninit;
                    s.set_lookup_mode(on);
                    drop(s);
                    Ok(Value::Null)
                }
                None => self.page_var_lookup_mode(st),
            },
            // `P.SetRecord(Rec)` hands the page variable the record it shows when it runs (corpus:"TSR Tests").
            PageMethod::SetRecord => match args.first() {
                Some(Value::Record(r)) => self.page_var_set_record(st, r),
                other => unsupported(format!("Page.SetRecord with {}", other.describe())),
            },
            // `CurrPage.SetSelectionFilter(var Rec)` on a list the test client stands on a row of: the record is
            // filtered to that row (corpus:"Probe Page Close Selection"/SetSelectionFilter_OnAListPositionedOnARow_FiltersToThatRow). A
            // record that already has filters, and a page on no row, are not pinned.
            PageMethod::SetSelectionFilter => {
                if let Some(Value::Record(dst)) = args.first() {
                    if self.selection_of_a_closed_marked_only_page(st, dst)? {
                        return Ok(Value::Null);
                    }
                }
                // A Page variable that never ran and has no OnInit is built here for its blank record (the blank-row path below;
                // corpus:"LT P82 Page Var"/BeforeRun_Members `selectionfilter = Yes`). One with OnInit is not pinned, except on a
                // variable a failed RunModal cleared or a run released, whose OnInit runs again (`page_var_view.rs`).
                if st.borrow().instance.is_none()
                    && self.never_ran_page_var(st)
                    && matches!(args.first(), Some(Value::Record(_)))
                    && (st.borrow().cleared_by_error || self.is_released(st) || !self.declares(st, "oninit"))
                {
                    self.note_unpinned_next_use(st);
                    self.construct_page(st)?;
                }
                let (Some(Value::Record(dst)), Some(inst)) = (args.first(), st.borrow().instance.clone()) else {
                    return unsupported("Page.SetSelectionFilter of a page that never ran (not pinned)");
                };
                let object = st.borrow().object as usize;
                let Some(slot) = self.engine.program.objects[object].rec_slot else {
                    return unsupported("Page.SetSelectionFilter of a page without a source table (not pinned)");
                };
                let Value::Record(src) = inst.borrow().globals[slot].clone() else {
                    return unsupported("Page.SetSelectionFilter: the page's Rec is no record");
                };
                if src.borrow().table != dst.borrow().table {
                    // On `CurrPage` and on a page variable, on a row and on none (corpus PR 3022).
                    assume(Assumption::OwnProcedureBesidePageMethod);
                    return Err(Signal::Error(Box::new(al_builtins::native::AlError {
                        message: "The table IDs do not match.".into(),
                        code: "TableIdMismatch".into(),
                        code_read_hit: Some(Assumption::OwnProcedureBesidePageMethod),
                        ..Default::default()
                    })));
                }
                crate::records::write_call_xrec::note_buffer_read(&src, None);
                // A part on no row whose Rec holds the values its SubPageLink set selects that record: a filter on its key and a
                // count of 0, whether the table has rows of other documents or none (corpus branch al-runtime-rs-staging-r6962,
                // corpus:"LT SFL Tests" SetSelectionFilter_LinkedPartOnNoRow_TableHasOtherRows, _TableEmpty
                // `rec=95656/A/0 count=0 filters=Table ID: 95656, No.: A, Line No.: 0`; issue 6964). Marks are not pinned: none is set.
                let linked_no_row = self.linked_part_on_no_row(st, &src, dst);
                let mut empty_modal_worksheet = false;
                if st.borrow().cursor != Cursor::Row && !linked_no_row && !self.closed_on_handler_set_record(st) {
                    // A page on no row because its table is empty selects nothing, and the record keeps no filter
                    // (corpus:"LT P82 CurrPage"/SetSelectionFilter_EmptyPage: `sel=0 filter=''`). A page on no row
                    // over a table that has rows is not pinned.
                    let table_empty = self.selection_into_empty_table(st, dst);
                    if table_empty {
                        return self.record_op(RecordOp::SetRecFilter, dst, &mut []);
                    }
                    if self.selection_of_a_test_page_filtered_to_nothing(st, &src, dst)? {
                        return Ok(Value::Null);
                    }
                    // A page whose Rec is the blank record (a part that is hidden, or not yet on a row) hands a record without
                    // filters or marks the filter on the blank key, `Id: 0` and a count of 0
                    // (corpus:"LT HPSF Tests"/SelectionFilter_HiddenLiteral_FilterAndCount,
                    // _HiddenByVariable_, _VisiblePart_): that is the blank-row path below.
                    let initial = self.initial_fields(src.borrow().table as usize);
                    let blank_rec = self.is_blank_row(&src);
                    let plain_dst = self.plain_no_row_selection_destination(dst, &initial)?;
                    // Pinned for the page of a part, and for a Page variable that never ran and was handed no record or view: a
                    // ListPart over a temporary Integer (`Number: 0`, count 1 of the Integer table), a List and a Card (`Id: 0`,
                    // count 0) (corpus:"LT BL Unopened CurrPage"/Never_Opened_Part_TryFunction, corpus:"LT BL Unopened CurrPage"/Never_Opened_List_TryFunction, corpus:"LT BL Unopened CurrPage"/Never_Opened_Card_TryFunction Never_Opened_*_TryFunction).
                    let unopened_var = self.never_ran_page_var(st) && {
                        let s = st.borrow();
                        s.set_record.is_none() && !s.set_view
                    };
                    let held = blank_rec && (st.borrow().host.is_some() || unopened_var || self.on_open_new_row(st))
                        || plain_dst && self.selection_after_opened_row_left(st);
                    empty_modal_worksheet =
                        plain_dst && self.empty_modal_worksheet_selection(st, &src, dst, &initial)?;
                    if empty_modal_worksheet {
                        st.borrow_mut().empty_selection_given = true;
                    }
                    if !(plain_dst && (held || empty_modal_worksheet || self.on_list_new_line_blank_key(st, &src)?)) {
                        // The closed page variable is asked last: it flags, so it only takes a shape nothing else answers.
                        if blank_rec && self.select_after_close_on_no_row(st, dst)? {
                            return Ok(Value::Null);
                        }
                        return unsupported(
                            "Page.SetSelectionFilter of a page on no row of a table that has rows (not pinned)",
                        );
                    }
                    if Rc::ptr_eq(dst, &src) {
                        st.borrow_mut().selection_on_rec = true;
                    }
                }
                // A record that already has filters ends with the filter of the selected row alone: a filter on another field and
                // on the key field, a range on the key, and the page's own filters copied from Rec are gone; a mark and MarkedOnly stay
                // (corpus:"LT P128 Sel Tests"/P128_SetSelectionFilter_IntoRecordsWithFilters_SecondRow,
                // _MarkCopyTemporary (without the mark), _CalledTwiceOnOneRecord, _PageWithOwnFilter_CopyOfRec).
                // A record that has marks and MarkedOnly on, with a mark outside the selected row, ends with the selected row marked
                // as well: `Marked: Yes, Code: C` in the filters, MarkedOnly still on and a count of 1
                // (P128_SetSelectionFilter_IntoRecordsWithFilters_MarkCopyTemporary, `marked A only`); marks without MarkedOnly end
                // the same way without `Marked: Yes` (corpus:"LT AP TestPage Tests"/Ap15_SetSelectionFilter_IntoMarkedRecord). MarkedOnly without marks and a
                // mark on the selected row are not pinned.
                let selected_key = {
                    let t = self.table(dst)?;
                    t.primary_key(&src.borrow().fields)
                };
                let marked = !dst.borrow().marks.is_empty();
                let marked_only = dst.borrow().marked_only;
                // The page's record is the blank one (the page stands on no stored row, as in a handler that opened it): the record
                // takes the filter on the blank key and keeps its marks and MarkedOnly as they were, with no mark added
                // (corpus:"LT SSN Tests"/Marks_WithoutMarkedOnly, MarkedOnly_WithoutMarks,
                // Mark_OnSelectedRow, MarkedOnly_MarkOnOtherRow: `Id: 0`, `Marked: Yes, Id: 0`, count 0).
                let blank_row =
                    empty_modal_worksheet || self.is_blank_row(&src) || self.on_list_new_line_blank_key(st, &src)?;
                if !blank_row
                    && ((marked_only && !marked)
                        // A record whose only mark is the selected row (an earlier call on it left that mark) ends as it was
                        // (corpus:"LT P128 Sel Tests"/P128_SetSelectionFilter_CalledTwiceOnOneRecord,
                        // corpus:"LT P135 Sel Filter Tests":
                        // P135_SelFilter_GroupMarkedPresetTwice); the selected row marked among others is not pinned.
                        || (dst.borrow().marks.len() > 1
                            && dst.borrow().marks.iter().any(|m| {
                                m.len() == selected_key.len()
                                    && m.iter().zip(&selected_key).all(|(a, b)| {
                                        al_builtins::ops::compare(a, b).ok() == Some(std::cmp::Ordering::Equal)
                                    })
                            })))
                {
                    return unsupported(
                        "Page.SetSelectionFilter into a record with MarkedOnly and no marks, or with the selected row marked among others (not pinned)",
                    );
                }
                dst.borrow_mut().clear_filters();
                self.replace_page_record(dst, &src);
                // The primary key's fields alone get the filter, whatever the current key: a record with `SetCurrentKey(Grp, Name)` ends
                // with `Id: 2` only and keeps its key (corpus:"LT P135 Sel Filter Tests":
                // P135_SelFilter_FreshRecord_AndOtherFieldFilters `keyed`).
                self.filter_on_primary_key(dst, dst)?;
                // The selected row ends as the only marked row: a fresh record gets it marked
                // (corpus:"LT CD TestPage Leads"/Item60_SelectionFilter_SourceTableViewDescending, corpus:"LT CD TestPage Leads"/Item60_SelectionFilter_AscendingFalseInOnOpenPage, Item60_SelectionFilter_*, `marked=2,`), and the marks of
                // other rows are gone, with or without MarkedOnly (corpus:"LT AP TestPage Tests"/Ap15_SetSelectionFilter_IntoMarkedRecord,
                // Ap15_SetSelectionFilter_IntoMarkedRecord, `rows=C*;after=C`).
                if !blank_row && !linked_no_row {
                    dst.borrow_mut().marks = vec![selected_key];
                }
                Ok(Value::Null)
            }
            // Which record a page variable reports after it ran is not pinned: no corpus test calls GetRecord
            // (docs/probes-needed.md). Refused when reached, like SetSelectionFilter.
            // `P.GetRecord(var Rec)` after the page ran: the row it stood on when it closed, the picked row after
            // OK and the last positioned row after Cancel too, without filters
            // (corpus:"Probe Page Close Selection"/SetSelectionFilter_OnAListPositionedOnARow_FiltersToThatRow, corpus:"Probe Page Close Selection"/PickRowTwoHandler, corpus:"Probe Page Close Selection"/CancelOnRowThreeHandler, corpus:"Probe Page Close Selection"/GetRecord_AfterOk_IsThePickedRow).
            PageMethod::GetRecord => self.page_get_record(st, args),
            PageMethod::SetTableView => match args.first() {
                Some(Value::Record(r)) => {
                    self.note_unpinned_next_use(st);
                    self.page_var_set_table_view(st, r)
                }
                other => unsupported(format!("Page.SetTableView with {}", other.describe())),
            },
            PageMethod::EnqueueBackgroundTask => {
                self.require_open(st)?;
                self.bg_enqueue(st, args)
            }
            PageMethod::CancelBackgroundTask => {
                self.require_open(st)?;
                self.bg_cancel(st, args)
            }
            PageMethod::RunPageBackgroundTask => {
                self.require_open(st)?;
                self.bg_run_page_task(st, args)
            }
            PageMethod::Run => self.run_page_var(st, false),
            PageMethod::RunModal => self.page_var_run_modal(st),
            // `CurrPage.Close()` in a procedure of a Page variable that never ran does nothing and the procedure goes on
            // (corpus:"LT Closed Close Tests"/Close_NeverRun, Close_NeverRun), and so does
            // `Close()` of a Page variable whose modal page closed: after its handler failed (corpus:"LT Closed Close Tests"/Close_AfterModalClosed
            // Close_AfterModalClosed) and after it closed with OK (corpus:"LT P82 Page Var"/AfterRunModal_Members).
            // So does `CurrPage.Close()` in OnOpenPage of a Card over no table opened with OpenEdit (`no_source_close_in_open_ignored`).
            PageMethod::Close if method.recv() == PageRecv::Page && self.close_does_nothing(st) => self.ask_held(st),
            // In a Page-typed PageHandler of Page.Run the handler's Close does nothing: no trigger, and the handler goes on
            // (corpus:"LT Y17 PH Tests"/PageTypedHandler_RunWithRecord_Close `handler;closed;`).
            PageMethod::Close
                if method.recv() == PageRecv::Page && st.borrow().typed_run_handler && !st.borrow().open =>
            {
                Ok(Value::Null)
            }
            PageMethod::Close if method.recv() == PageRecv::Page => {
                self.require_open(st)?;
                self.restore_shown_row_on_close(st)?;
                let a = self.close_action(st, "Close");
                let restored = st.borrow().close_restored_row;
                let fields = restored.then(|| self.page_rec(st).borrow().fields.clone());
                let r = self.close_by_page_code(st, &a)?;
                self.note_code_close_veto(st, &a)?;
                // Under Page.RunModal the record variable gets the shown row the call read back, although the page closes with
                // LookupCancel (corpus:"LT PnG Refresh"/QN_CloseQ_Sheet_RunModal_OtherChanged_CloseInAction
                // `run-modal-result = LookupCancel`, `row-after = A,orig A`; corpus:"LT PnG Refresh"/QN_CloseQ_List_RunModal_OtherChanged_CloseInAction the List page). Pinned for that read back only.
                if let Some(fields) = fields.filter(|_| a == "LookupCancel") {
                    let mut s = st.borrow_mut();
                    // Pinned, so it goes before a row noted on the assumption (`modal_answer.rs` `note_left_record`).
                    if s.selection.is_none() || s.selection_assumed.is_some() {
                        s.selection = Some(fields.into_vec());
                        s.selection_assumed = None;
                    }
                }
                Ok(r)
            }
            PageMethod::New => {
                self.require_open(st)?;
                self.filter_line_new(st)
            }
            PageMethod::ValidationErrorCount => {
                self.require_open(st)?;
                let s = st.borrow();
                // A typed key that OK could not save counts as one error (`request_source_table.rs`).
                let unsaved = matches!(s.taken_key, Some(super::request_source_table::TakenKey::AtOk(_)));
                let count = s.errors.len() + usize::from(unsaved);
                Ok(Value::Integer(count as i32))
            }
            PageMethod::GetValidationError => {
                self.require_open(st)?;
                let i = match args.first() {
                    Some(Value::Integer(i)) => *i,
                    // No index: the page's errors joined by CR LF (testpage/F3ValidationAddinFilter.al:GetValidationError_TwoErrors
                    // line 238, two errors; one error and none at :225 and :272). Three or more are not pinned.
                    None => {
                        let s = st.borrow();
                        if s.errors.len() > 2 {
                            return unsupported(
                                "GetValidationError without an index with three or more errors (not pinned)",
                            );
                        }
                        let all: Vec<&str> = s.errors.iter().map(|(_, t)| t.as_str()).collect();
                        return Ok(Value::Text(all.join("\r\n").into()));
                    }
                    _ => return unsupported("GetValidationError with a non-integer index"),
                };
                let s = st.borrow();
                match usize::try_from(i - 1).ok().and_then(|n| s.errors.get(n)) {
                    Some((_, t)) => Ok(Value::Text(t.clone().into())),
                    // Index 0 is pinned (corpus:"Probe TestPage Contracts"/TestPage_GetValidationError_Index0_Throws: text and code);
                    // an index past the last error is assumed to raise the same (docs/probes-needed.md).
                    None => Err(error_code("Index out of bounds.", "IndexOutOfBounds")),
                }
            }
            // A part the page's own code created without opening it (a literal `Visible = false`) has no
            // client to refresh: `CurrPage.Update` in its procedure does nothing, with and without the argument
            // (corpus:"LT HP UpdateFalse Tests"/UpdateFalse_LiteralInvisible_OpenEdit,
            // corpus:"LT HP UpdateTrue Tests"/UpdateTrue_LiteralInvisible_OpenEdit). Base Application's Approval FactBox ends
            // `UpdateApprovalEntriesFromSourceRecord` with it.
            PageMethod::Update if st.borrow().host.is_some() && !st.borrow().open => Ok(Value::Null),
            // A Page variable the client does not show has no client either; called directly or from its own procedure:
            // - never ran: `Update(false)`, `Update(true)` and `SaveRecord()` do nothing and the code goes on
            //   (corpus:"LT Closed Update Tests"/Update_NeverRun;
            //   corpus:"LT P82 Page Var"/BeforeRun_Members; corpus:"LT BL Unopened CurrPage"/Never_Opened_Part_TryFunction,
            //   corpus:"LT BL Unopened CurrPage"/Never_Opened_List_TryFunction, corpus:"LT BL Unopened CurrPage"/Never_Opened_Card_TryFunction, corpus:"LT BL Unopened CurrPage"/SetRecord_Then_Update_List, corpus:"LT BL Unopened CurrPage"/SetTableView_Then_Update_Card after SetRecord and SetTableView);
            // - its modal page closed: `Update(false)` and `SaveRecord()` do nothing (corpus:"LT Closed Update Tests"/Update_AfterModalClosed
            //   Update_AfterModalClosed; corpus:"LT P82 Page Var"/AfterRunModal_Members).
            // - never ran, `Update()` without an argument: does nothing, also on a NavigatePage without a source table and
            //   before a RunModal of the same variable (corpus:"LT Y50 UN Tests"/G516_NavigatePage_UpdateNoArg_ThenRunModal_EmptyHandler T1, corpus:"LT Y50 UN Tests"/G516_NavigatePage_UpdateNoArg_Alone T2,
            //   corpus:"LT Y50 UN Tests"/G516_Card_UpdateNoArg_BeforeRun T3, corpus:"LT Y50 UN Tests"/G516_PageVar_UpdateNoArg_FromOutside T5); after a modal run closed with OK, `Update()` and `Update(true)` do nothing (corpus:"LT Y50 UN Tests"/G516_PageVar_UpdateNoArg_AfterModalClosed T6,
            //   `closed_after_modal_ok` in `test_page_op`).
            PageMethod::Update | PageMethod::SaveRecord
                if method.recv() == PageRecv::Page && self.page_var_not_shown(st) && {
                    let ran = st.borrow().ran;
                    match (method, args.first()) {
                        (PageOp::PageSaveRecord, _) => true,
                        (_, Some(Value::Boolean(false))) => true,
                        (_, Some(Value::Boolean(true)) | None) => !ran,
                        _ => false,
                    }
                } =>
            {
                self.never_run_update(method, st, args)
            }
            PageMethod::Update | PageMethod::SaveRecord => {
                self.require_open(st)?;
                // CurrPage.Update() without an argument saves (the parameter defaults to true).
                let save = (method == PageOp::PageSaveRecord) || !matches!(args.first(), Some(Value::Boolean(false)));
                // A hidden part's Update records and saves nothing (`hidden_part_update.rs`).
                if method != PageOp::PageSaveRecord && self.hidden_part_update_does_nothing(st)? {
                    return Ok(Value::Null);
                }
                self.note_currpage_save(st, method == PageOp::PageSaveRecord, save);
                if method == PageOp::PageSaveRecord {
                    self.shown_vars_unmeasured(st);
                    self.refuse_update_after_row_trigger_ask(st, true)?;
                } else {
                    self.ask_update_refresh(st, save, args.first())?;
                }
                if !save {
                    self.validate_step_update_false(st)?;
                    return Ok(Value::Null);
                }
                if self.marked_action_update_back_to_row(st, method)? {
                    return Ok(Value::Null);
                }
                self.save_from_update(method, st)
            }
            // `Page.Activate([Refresh])` answers Yes and raises nothing where the test client shows no page:
            // - a Page variable that never ran, with and without Refresh, called directly and from its own procedure
            //   (corpus:"LT P82 Page Var"/BeforeRun_Members; corpus:"LT BL Unopened CurrPage"/Never_Opened_Part_TryFunction,
            //   corpus:"LT BL Unopened CurrPage"/Never_Opened_List_TryFunction, corpus:"LT BL Unopened CurrPage"/Never_Opened_Card_TryFunction Never_Opened_*_TryFunction);
            // - a Page variable whose modal page closed (corpus:"LT P82 Page Var"/AfterRunModal_Members);
            // - a part its host hid, by a literal `Visible = false` (never opened) or by an expression (opened, not shown), called
            //   from the host's OnAfterGetCurrRecord; no part trigger runs (corpus:"LT HP Activate Tests"/Activate_LiteralInvisible_OpenEdit
            //   Activate_LiteralInvisible_OpenEdit, corpus:"LT HP Activate Tests"/Activate_ExprInvisible_OpenEdit);
            // - the page of a typed ModalPageHandler (`var P: Page`), with and without Refresh
            //   (corpus:"LT P94 Page Modal"/Activate_InsideModalHandler, corpus:"LT P94 Page Modal"/Activate_InsideModalHandlerRefresh ..Refresh).
            // A shown page: `activate_shown`. A Refresh of an open page whose row triggers would run again is not pinned.
            PageMethod::Activate if method.recv() == PageRecv::Page => {
                let refresh = matches!(args.first(), Some(Value::Boolean(true)));
                let (open, typed) = {
                    let s = st.borrow();
                    (s.open, s.typed_handler)
                };
                if !open && !typed {
                    return Ok(Value::Boolean(true));
                }
                if !(typed || self.is_hidden_part(st)) {
                    self.activate_shown(st, refresh)?;
                    return Ok(Value::Boolean(true));
                }
                if refresh
                    && [
                        "onaftergetrecord",
                        "onaftergetcurrrecord",
                        "onfindrecord",
                        "onnextrecord",
                    ]
                    .iter()
                    .any(|t| self.declares(st, t))
                {
                    return unsupported(
                        "Page.Activate(true) on an open page with row triggers (whether they run again is not pinned)",
                    );
                }
                Ok(Value::Boolean(true))
            }
            PageMethod::GoToRecord => {
                self.require_open(st)?;
                self.blank_key_host_move(st, PageMethod::GoToRecord)?;
                let Some(Value::Record(r)) = args.first() else {
                    return unsupported("GoToRecord without a record");
                };
                let table = self.table(r)?;
                crate::records::handed_back::note_read(r);
                let mut key: Vec<Value> = table.primary_key(&r.borrow().fields);
                self.page_go_to_record(st, &mut key)
            }
            other => unsupported(format!("TestPage.{other}")),
        }
    }

    /// CurrPage.SaveRecord / Update(true): write the page's row now.
    fn save_record_now(&mut self, st: &St, method: PageOp) -> Result<(), Signal> {
        if self.filter_line_store(st)? {
            return Ok(());
        }
        self.filter_line_before_save(st)?;
        {
            // Page code changed Rec: SaveRecord writes it whether or not the client typed anything
            // (corpus:"Test Page Trigger Events", ModifyRecordEvent_PageDrivenSave_*).
            // Page code that inserted the new row itself and copied it into Rec hands the page
            // that row (corpus:"ONG Tests"/OpenNew_ThenTyping_EditsTheTemplateRowRatherThanInsertingAnother).
            let call = if method == PageOp::PageSaveRecord {
                super::refresh_new_line::FoundRowSave::SaveRecord
            } else {
                super::refresh_new_line::FoundRowSave::UpdateTrue
            };
            if self.save_found_row_from_new_line(st, call)? {
                return Ok(());
            }
            if st.borrow().draft && !st.borrow().draft_stored && {
                let rec = self.page_rec(st);
                self.stored_row(&rec)?.is_some()
            } {
                let mut s = st.borrow_mut();
                s.draft = false;
                s.dirty = false;
                drop(s);
                self.set_xrec(st);
                return Ok(());
            }
            // The same on the new line of a ListPart on a Document host whose code changed Rec (a page variable control's OnValidate
            // validated it into a field): CurrPage.Update() inserts the line (corpus:"PG NV New Row Page Variable"/Plain_NewRow_VariableWithUpdateFirst
            // Plain_NewRow_VariableWithUpdateFirst `V-UPD 0 | T-V 0 1 | INS 0 1 | T-I 0 1`, corpus:"PG NV New Row Page Variable"/Delayed_NewRow_VariableWithUpdateFirst DelayedInsert, corpus:"PG NV New Row Page Variable"/Split_NewRow_VariableWithUpdateFirst AutoSplitKey
            // `INS 20000 1`, corpus:"PG NV New Row Page Variable"/DelayedSplit_NewRow_VariableWithUpdateFirst, corpus:"PG NV New Row Page Variable"/DelayedSplitPop_NewRow_VariableWithUpdateFirst).
            let changed = {
                let s = st.borrow();
                s.cursor == Cursor::NewLine && s.draft
            } && !Self::same_values(&self.page_rec(st).borrow().fields, &self.page_xrec_fields(st));
            let pinned = changed && self.new_row_part_pinned(st);
            let on_card = changed && !pinned && self.linked_list_part_on_card(st);
            if on_card && !st.borrow().dirty {
                assume(Assumption::XRecExtTriggersPartCaller);
            }
            let new_line_changed = pinned || on_card;
            if st.borrow().cursor == Cursor::Row || new_line_changed {
                st.borrow_mut().dirty = true;
            }
            self.pages.spelling.by_save_record = method == PageOp::PageSaveRecord;
            let saved = self.explicit_save_step(st).and_then(|step| self.save_row_by(st, step));
            self.pages.spelling.by_save_record = false;
            saved.map(|_| ())
        }
    }

    // ---- opening and closing ------------------------------------------------------------
}

impl Session {
    /// Whether SetSelectionFilter of the part `st` stands on no row while its Rec `src` holds the values its SubPageLink set (not the
    /// blank record), into a record `dst` without filters or marks (see the caller for the pin).
    fn linked_part_on_no_row(&mut self, st: &St, src: &Rec, dst: &Rec) -> bool {
        st.borrow().cursor != Cursor::Row && st.borrow().host.is_some() && !self.is_blank_row(src) && {
            let d = dst.borrow();
            d.marks.is_empty() && !d.marked_only && d.filters.is_empty()
        }
    }

    /// Filters `dst` on each primary key field to the value `from` holds there, in `dst`'s filter group.
    pub(super) fn filter_on_primary_key(&mut self, dst: &Rec, from: &Rec) -> Result<(), Signal> {
        let t = self.table(dst)?;
        for &p in &t.keys[0] {
            let v = from.borrow().fields[p].clone();
            let expr = al_builtins::filter::FilterExpr::Range(Some(v.clone()), Some(v));
            let mut d = dst.borrow_mut();
            let group = d.filter_group;
            d.filters.push(al_builtins::filter::FieldFilter::new(p, expr, group));
        }
        Ok(())
    }

    /// Whether the open page `st` hands its selection to a record `dst` without filters whose table holds no row.
    fn selection_into_empty_table(&mut self, st: &St, dst: &Rec) -> bool {
        st.borrow().open
            && dst.borrow().filters.is_empty()
            && matches!(
                self.record_op(RecordOp::IsEmpty, dst, &mut []),
                Ok(Value::Boolean(true))
            )
    }
}

/// Refuses a step after a new row that no cell measures.
/// - A card whose OnNewRecord inserted its new row: only Close of the unchanged row is pinned (corpus
///   corpus:"LT CF Page Leads"/TryCloseNewCard, corpus:"LT CF Page Leads"/Card_OnNewRecordInserts_OpenNewSetClose, corpus:"LT CF Page Leads"/List_FlowFilterColumn_PageAndExtension Card_OnNewRecordInserts_OpenNewSetClose).
/// - New on the untouched draft may keep its parts, bypassing the landing guard that checks the stored source row.
///   Corpus PR 1797 measures the first New from that row; a second New after the skipped part callback is not pinned.
fn unpinned_after_new_row(st: &St, name: PageMethod) -> Result<(), Signal> {
    if st.borrow().new_row_inserted_by_trigger && st.borrow().open && (name != PageMethod::Close || st.borrow().dirty) {
        return unsupported(format!(
            "TestPage.{name} on a card whose OnNewRecord inserted the new row itself (not pinned)"
        ));
    }
    if name != PageMethod::New {
        return Ok(());
    }
    let mut page = st.borrow_mut();
    if page.draft && page.trapped_empty_part_skipped {
        return unsupported(
            "TestPage.New() on an existing trapped Card draft after skipping an empty part's callback (not pinned)",
        );
    }
    page.trapped_empty_part_skipped = false;
    Ok(())
}
