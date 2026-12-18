//! The open of a top-level page over an empty view in the cells corpus PR 1873 measured (al-runner issue 10118;
//! pinned), and what `Page.GetRecord` and the record of `Page.RunModal(0, Rec)`
//! hold after it (corpus PR 1882, al-runner issue 10142). Files: pages/run-modal/empty-lookup-validate/
//! EmptyLookupValidate.al (1873 at 917c1753b, the `:` lines below) and pages/run-modal/empty-lookup-getrecord/ (1882 at db4db9015;
//! the other closes of the lookup: `empty_open_left_on_cancel`, `empty_open_left_in`, `empty_open_test_close_measured`).
//!
//! After OnOpenPage the client copies each primary-key field whose filter is one value (filter groups -1 to 7) onto a blank
//! record and validates it with a blank xRec, in primary key order (OnBeforeValidateEvent, the field's OnValidate with
//! CurrFieldNo 0, OnAfterValidateEvent), then runs OnNewRecord and OnAfterGetCurrRecord. How often, and what an error of the
//! validation does, depends on how the page was run and on its type (`EmptyOpen`). `Page.RunModal(0, Rec)` and a Page
//! variable ran over a table whose rows the filters hide too; every other cell ran over an empty table, and over a table with
//! rows keeps main's landing. Every other shape keeps the landing of `page_first_row_from`, among them a SourceTableTemporary page
//! handed a record of a table with rows (:851 shows the stored row, which the runner's view does not hold; al-runner issue
//! 10166).
//! Entry: `empty_view_open_cell` (the allowlist), `open_empty_view_cell`, `empty_open_get_record`, `empty_open_hand_back`,
//! `empty_open_test_close_measured`.
use super::*;
use crate::pages::page_run_close::PageRunCall;

/// A measured cell: how often the landing runs, whether the page then shows the line, and what a validation error does.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(in crate::pages) enum EmptyOpen {
    /// A List in lookup mode: once, no row shown (:88 RunModal0_Empty_PkFg0 `H(//,first=No)`, :459 RunModalId_, :478
    /// Instance_LookupMode_, :736 RunModalEd_, :795 RunModalNoIns_, :870 RunModal0_TempRec_, :1052
    /// RunModalPlain_; a SourceTableTemporary page handed a record over an empty table: :814 RunModalTemp_RecNormal_PkFg0, :833
    /// _RecNormal_NoFilter, :957 RunModalTemp_TempRec_Empty_PkFg0). A validation error aborts the open (:107, :543, :755, :1251).
    LookupList,
    /// A Card in lookup mode: twice, no row shown (:976 RunModalCard_Empty_PkFg0); an error aborts the open (:995).
    LookupCard,
    /// The statement form of `Page.RunModal(Id, Rec)` on an editable List or Worksheet, and `Page.Run(Id, Rec)` of an editable
    /// List: twice, the line shown (:1159 Stmt_RunModalEd_Empty_PkFg0, :1376 Stmt_RunModalWs_Empty_PkFg0, :626
    /// RunTrapEd_Empty_PkFg0). A validation error stops the landing, the page shows no row and the error stays the last error
    /// (:1176 Stmt_RunModalEd_Empty_PkFg0_FailFlag, :1393 Stmt_RunModalWs_, :1410 RunTrapEd_Empty_PkFg0_FailFlag).
    StatementList,
    /// The statement form on a Card: twice, no row shown (:1017 Stmt_RunModalCard_Empty_PkFg0). A validation error that
    /// fails both times: the page shows no row and the error stays the last error (:1358 Stmt_RunModalCard_Empty_PkFg0_FailFlag).
    StatementCard,
    /// A Worksheet in lookup mode: twice, the line shown, its OK found (:1210 RunModalWs_Empty_PkFg0 `LookupOK`, :1339
    /// RunModalWs_Empty_PkFg0_Cancel). A validation error of the first landing aborts the open (:1317 RunModalWs_Empty_PkFg0_Fails).
    LookupWorksheet,
}

/// How the page was run, read from its state by equality.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum Opener {
    /// `Page.RunModal(0, Rec)` with its return value used.
    StaticZeroLookup,
    /// `Page.RunModal(Id, Rec)` with its return value used.
    StaticIdLookup,
    /// A Page variable's `LookupMode(true)` and `RunModal()`.
    VariableLookup,
    /// `Page.RunModal(Id, Rec)` called as a statement.
    StaticIdStatement,
    /// `Page.Run(Id, Rec)` caught by `TestPage.Trap()` (the only `Page.Run` the probe ran, :626).
    StaticIdRun,
}

/// The page properties the probe's pages set, and nothing else (EmptyLookupValidateObjects.al pages 76580-76586).
const MEASURED_PAGE_PROPERTIES: &[&str] = &[
    "PageType",
    "SourceTable",
    "ApplicationArea",
    "UsageCategory",
    "Editable",
    "InsertAllowed",
    "SourceTableTemporary",
];

/// What a read of the values a silent open left refuses with: the corpus pins only the cancelled-lookup value of such an open.
pub(in crate::pages) const SILENT_READ_UNPINNED: &str =
    "a read of the values a silent static lookup open left (only the cancelled-lookup value is pinned)";

impl Session {
    /// The measured cell the open of `st` over its empty view is, or `None` (main's landing).
    pub(in crate::pages) fn empty_view_open_cell(&mut self, st: &St) -> Result<Option<EmptyOpen>, Signal> {
        let Some(opener) = self.empty_view_opener(st) else {
            return Ok(None);
        };
        if !self.empty_view_page_measured(st) || !self.empty_view_record_measured(st)? {
            return Ok(None);
        }
        let object = st.borrow().object as usize;
        let page_type = self.engine.object_facts[object].page_type.clone();
        // Each property is absent (false) or holds the one value the probe gave it (true); another value: `None`.
        let measured = |name: &str, value: &str| match self.object_property(object, name) {
            None => Some(false),
            Some(v) if v.eq_ignore_ascii_case(value) => Some(true),
            Some(_) => None,
        };
        let (Some(read_only), Some(no_insert), Some(temp_source)) = (
            measured("Editable", "false"),
            measured("InsertAllowed", "false"),
            measured("SourceTableTemporary", "true"),
        ) else {
            return Ok(None);
        };
        let temp_rec = self.page_rec(st).borrow().temporary && !temp_source;
        // Whether the table (or the handed temporary record) holds a row outside the view. Only `Page.RunModal(0, Rec)` was
        // run over such a table (:354 RunModal0_FilteredEmpty_PkFg0, :912 RunModal0_TempRec_WithRow_FilteredEmpty); every
        // other cell ran over an empty table (`Start(false)`).
        // A SourceTableTemporary page handed a record: the database table too (:851 shows its stored row), every such cell ran
        // over an empty one.
        let Some(table_rows) = self.page_table_has_rows(st) else {
            return Ok(None);
        };
        let table_rows = match (temp_source, table_rows) {
            (true, false) => match self.page_table_has_rows_in(st, true) {
                Some(rows) => rows,
                None => return Ok(None),
            },
            _ => table_rows,
        };
        use Opener::*;
        use al_ir::PageType::{Card, List, Worksheet};
        Ok(
            match (
                opener,
                page_type,
                read_only,
                no_insert,
                temp_source,
                temp_rec,
                table_rows,
            ) {
                // :88 and the other RunModal0_ cells, :870 RunModal0_TempRec_Empty_PkFg0; :354 and :912 over a table with rows.
                (StaticZeroLookup, Some(List), true, false, false, _, _) => Some(EmptyOpen::LookupList),
                // :459 RunModalId_Empty_PkFg0, :1052 RunModalPlain_Empty_PkFg0; over a table whose row the filters hide,
                // corpus PR 1882 at db4db9015 (GetRecordRunModalIdCloseKinds.al RunModalId_Hidden_*: the caller's record as
                // over an empty table).
                (StaticIdLookup, Some(List), true, false, false, false, _) => Some(EmptyOpen::LookupList),
                // :814 RunModalTemp_RecNormal_PkFg0, :833 _NoFilter, :1251 _Fails, :957 RunModalTemp_TempRec_Empty_PkFg0.
                (StaticIdLookup, Some(List), true, false, true, false, false) => Some(EmptyOpen::LookupList),
                // :1210 RunModalWs_Empty_PkFg0, :1317 _Fails, :1339 _Cancel.
                (StaticIdLookup, Some(Worksheet), false, false, false, false, false) => {
                    Some(EmptyOpen::LookupWorksheet)
                }
                // :478 Instance_LookupMode_Empty_PkFg0; over a table whose row the filters hide, corpus PR 1882
                // (pages/run-modal/empty-lookup-getrecord/GetRecordHiddenRows.al, the GetRecord of every TpCancel cell).
                (VariableLookup, Some(List), true, false, false, false, _) => Some(EmptyOpen::LookupList),
                // :736 RunModalEd_Empty_PkFg0, :795 RunModalNoIns_Empty_PkFg0.
                (StaticIdLookup, Some(List), false, _, false, false, false) => Some(EmptyOpen::LookupList),
                (StaticIdLookup, Some(Card), false, false, false, false, false) => Some(EmptyOpen::LookupCard),
                (StaticIdStatement, Some(List | Worksheet), false, false, false, false, false) => {
                    Some(EmptyOpen::StatementList)
                }
                (StaticIdRun, Some(List), false, false, false, false, false) => Some(EmptyOpen::StatementList),
                (StaticIdStatement, Some(Card), false, false, false, false, false) => Some(EmptyOpen::StatementCard),
                _ => None,
            },
        )
    }

    /// The opener of `st`, when it is one the probe ran: a top-level page, a record handed, no field number.
    pub(super) fn empty_view_opener(&self, st: &St) -> Option<Opener> {
        let s = st.borrow();
        if s.host.is_some() || s.field_run || s.mode != PageMode::Edit {
            return None;
        }
        let lookup = s.lookup.then_some(s.lookup_kind);
        match (s.modal, s.modal_run, lookup, s.static_run_record_only, s.statement_run) {
            (true, ModalRun::Static, Some(LookupKind::StaticRunModal), true, false) => {
                Some(if s.lookup_page_from_table {
                    Opener::StaticZeroLookup
                } else {
                    Opener::StaticIdLookup
                })
            }
            (true, ModalRun::Variable, Some(LookupKind::Variable), false, false) => Some(Opener::VariableLookup),
            (true, ModalRun::Static, None, true, true) if !s.lookup_page_from_table => Some(Opener::StaticIdStatement),
            (false, ModalRun::Other, None, false, false)
                if s.caught_by_trap && s.trapped_run == Some(PageRunCall::StaticWithRecord) =>
            {
                Some(Opener::StaticIdRun)
            }
            _ => None,
        }
    }

    /// The page code and layout of the probe's pages: no extension, no OnFindRecord or OnNextRecord, no tree, a repeater
    /// without Editable, only the measured properties.
    pub(super) fn empty_view_page_measured(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        page.extensions.is_empty()
            && !page
                .triggers
                .iter()
                .any(|(n, _)| n == "onfindrecord" || n == "onnextrecord")
            && !page
                .controls
                .iter()
                .any(|c| c.kind == ir::ControlKind::Repeater && c.prop("editable").is_some())
            && engine.program.objects[object]
                .properties
                .iter()
                .all(|(k, _)| MEASURED_PAGE_PROPERTIES.iter().any(|m| m.eq_ignore_ascii_case(k)))
            && self.has_source(st)
            && self.tree_indentation(st).is_none()
    }

    /// The record facts of the probe: a primary key of Option and Code fields without table extension validate triggers,
    /// every filter in a group of 0 to 7 (:129 RunModal0_Empty_PkFg2; :1623-:1728 RunModal0_Empty_PkFg1, _PkFg3 to _PkFg7),
    /// no marks; a handed FilterGroup(-1) filter only alone and on a key field (:1749 _PkFgMinus1; `or_group.rs` dropped it
    /// before OnOpenPage). A filter in group 1 holds for every record of the table for the session (`group1_sessions.rs`).
    fn empty_view_record_measured(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        self.lookup_record_measured(st, &rec)
    }

    /// `empty_view_record_measured` of the record `rec` (the one handed in, where the page has not taken it yet).
    pub(super) fn lookup_record_measured(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        let engine = self.engine();
        let schema = engine.program.objects[table.object as usize]
            .table
            .as_ref()
            .expect("table");
        let key_measured = table.keys[0].iter().all(|&pos| {
            let f = &schema.fields[pos];
            matches!(f.ty, RtType::Code(_) | RtType::Option(_))
                && f.ext_before_validate.is_empty()
                && f.ext_after_validate.is_empty()
        });
        let handed_or_measured = match &st.borrow().or_group_handed[..] {
            [] => true,
            [f] => table.keys[0].contains(&f.field),
            _ => false,
        };
        let r = rec.borrow();
        Ok(
            key_measured
                && handed_or_measured
                && !r.marked_only
                && r.filters.iter().all(|f| (0..=7).contains(&f.group)),
        )
    }

    /// Lands `st` as `cell` measured (see `EmptyOpen`).
    pub(in crate::pages) fn open_empty_view_cell(&mut self, st: &St, cell: EmptyOpen) -> Result<(), Signal> {
        let quiet_page = self.silent_lookup_page(st, cell)?;
        let calls = self.calls_made;
        let twice = cell != EmptyOpen::LookupList;
        let shows_line = matches!(cell, EmptyOpen::StatementList | EmptyOpen::LookupWorksheet);
        let table = self.page_rec(st).borrow().table as usize;
        let blank = self.initial_fields(table);
        for pass in 0..if twice { 2 } else { 1 } {
            self.set_xrec_fields(st, blank.to_vec());
            if let Some(e) = self.land_on_new_line_as(st, true)? {
                return self.empty_view_validate_failed(st, cell, e, pass == 1);
            }
        }
        // No AL code ran: the stamped values stay unseen until a reader of them (`empty_open_left_on_cancel`) marks the assumption.
        let silent = quiet_page && self.calls_made == calls;
        if shows_line {
            let stamped = !Self::same_values(&self.page_rec(st).borrow().fields, &blank);
            let mut s = st.borrow_mut();
            s.split_starts_low = stamped;
            s.empty_open_line_lookup = cell == EmptyOpen::LookupWorksheet;
        } else {
            self.show_no_row_after_empty_open(st);
            let left = self.page_rec(st).borrow().fields.to_vec();
            let mut s = st.borrow_mut();
            s.empty_open_fields = Some(left);
            s.empty_open_silent = silent;
        }
        self.populate_expressions(st)
    }

    /// Whether `st` is the page of corpus:"LT Y68 Pg Tests"/Q3_TestPageHandler_OK_NoRow_NonEditableList and corpus:"LT Y68 Pg Tests"/Q3_TestPageHandler_Cancel_NoRow_NonEditableList
    /// _Cancel_NoRow_NonEditableList (page 93650): a List with `Editable = false` that a Page variable runs in lookup mode over a
    /// table whose rows the filters hide, whose only AL code is its OnOpenPage, with no subscriber to its events. Such an open,
    /// when its landing runs no AL code either, shows no row as main did (corpus:"LT Y68 Pg Tests"/Q3_TestPageHandler_OK_NoRow_NonEditableList `TestActionNotFound`), so it marks nothing; a read
    /// of the values it left does (`empty_open_left_on_cancel`).
    fn silent_lookup_page(&mut self, st: &St, cell: EmptyOpen) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        let read_only = self
            .object_property(object, "Editable")
            .is_some_and(|v| v.eq_ignore_ascii_case("false"));
        let opener = self.empty_view_opener(st);
        let engine = self.engine();
        let routines = &engine.program.objects[object].routines;
        let page = page_of(&engine, st);
        let only_open_trigger = routines.len() == 1 && page.triggers.len() == 1 && page.triggers[0].0 == "onopenpage";
        let unsubscribed = !engine.events.any_subscriber_of(object);
        drop(engine);
        let measured = cell == EmptyOpen::LookupList
            && opener == Some(Opener::VariableLookup)
            && read_only
            && only_open_trigger
            && unsubscribed;
        Ok(measured && self.page_table_has_rows(st) == Some(true))
    }

    /// After the OK or Cancel of a Worksheet a measured lookup open left on its new line (`EmptyOpen::LookupWorksheet`): what
    /// the handed `Rec` holds is not pinned (:1210 and :1339 do not read it), so a later use of it refuses. `true`: refused.
    pub(in crate::pages) fn empty_open_line_rec_unpinned(st: &St, handed: &Option<Rec>) -> bool {
        let Some(r) = handed.as_ref().filter(|_| st.borrow().empty_open_line_lookup) else {
            return false;
        };
        r.borrow_mut().unpinned_buffer = Some(
            "Rec after Page.RunModal(Id, Rec) of a Worksheet in lookup mode that opened over an empty view on its new line (not pinned)",
        );
        true
    }

    /// The page shows no row: the controls read blank and First() answers false (`H(//,first=No)`).
    fn show_no_row_after_empty_open(&mut self, st: &St) {
        let mut s = st.borrow_mut();
        s.cursor = Cursor::None;
        s.draft = false;
        s.blank_on_open = true;
    }

    /// A stamped key value failed its validation (`second_pass`: in the second landing, after the first passed): OnNewRecord
    /// does not run.
    fn empty_view_validate_failed(
        &mut self,
        st: &St,
        cell: EmptyOpen,
        mut e: Box<al_builtins::native::AlError>,
        second_pass: bool,
    ) -> Result<(), Signal> {
        match cell {
            // The open stops with the client's abort and the OnValidate text; the handler and OnClosePage do not run (:107
            // RunModal0_Empty_PkFg0_Fails `run|code` = `ClientPageAbort:FormAbort`, :995 RunModalCard_Empty_PkFg0_Fails).
            EmptyOpen::LookupList | EmptyOpen::LookupCard if e.code == "Dialog" => {
                e.code = "ClientPageAbort:FormAbort".into();
                Err(Signal::Error(e))
            }
            // :1317 RunModalWs_Empty_PkFg0_Fails `run|code` = `ClientPageAbort:FormAbort` after the first validation.
            EmptyOpen::LookupWorksheet if e.code == "Dialog" && !second_pass => {
                e.code = "ClientPageAbort:FormAbort".into();
                Err(Signal::Error(e))
            }
            // The page opens showing no row and the handler runs; GetLastErrorText reads the error (:1176, :1393, :1410).
            EmptyOpen::StatementList if e.code == "Dialog" && !second_pass => {
                self.show_no_row_after_failed_validate(st, *e)
            }
            // A Card validates again and fails again, then shows no row (:1358 `T.VNo(ORD-X..);T.VNo(ORD-X..);H(//,first=No)`).
            EmptyOpen::StatementCard if e.code == "Dialog" && !second_pass => {
                self.hold_error(*e)?;
                let table = self.page_rec(st).borrow().table as usize;
                let blank = self.initial_fields(table);
                self.set_xrec_fields(st, blank.to_vec());
                match self.land_on_new_line_as(st, true)? {
                    Some(again) if again.code == "Dialog" => self.show_no_row_after_failed_validate(st, *again),
                    _ => unsupported(
                        "a page over an empty view whose key validation failed once and then passed (not measured)",
                    ),
                }
            }
            _ => Self::refuse_empty_view_landing_error(Err(Signal::Error(e))),
        }
    }

    /// After a failed validation: the error is the last error, the Rec blank and the page shows no row.
    fn show_no_row_after_failed_validate(&mut self, st: &St, e: al_builtins::native::AlError) -> Result<(), Signal> {
        self.hold_error(e)?;
        let table = self.page_rec(st).borrow().table as usize;
        let blank = self.initial_fields(table);
        self.page_rec(st).borrow_mut().fields = blank;
        self.show_no_row_after_empty_open(st);
        self.populate_expressions(st)
    }

    /// The Rec a served open left, while the page's Rec still holds it, after the page closed with `LookupCancel` by the
    /// test's Cancel (`Cancel().Invoke()`, a close by an action) or by the platform after the handler returned without an
    /// action, also after it caught the error of OK on no row (1882 at db4db9015, GetRecordPageVarCloseKinds.al
    /// PageVar_Empty_KeyFg0_New_TpNoAction, _TpOKCaught: the values of the test's Cancel). A Page-typed handler runs no
    /// trigger and hands back a blank record (1882 GetRecordPageVarEmpty.al:40-:231), main's answer.
    /// Returns the values and whether the open was silent (`silent_lookup_page`): a silent open's values are pinned only where
    /// they equal the cancelled-lookup rule's, so a reader of a silent open refuses otherwise (`SILENT_READ_UNPINNED`).
    fn empty_open_left_on_cancel(&self, st: &St) -> Option<(Vec<Value>, bool)> {
        let s = st.borrow();
        let left = s.empty_open_fields.as_ref()?;
        let by_test_or_platform = matches!(s.closed_by, Some(ClosedBy::Action | ClosedBy::Platform));
        let cancelled = s.result.as_deref() == Some("LookupCancel") && by_test_or_platform;
        let kept = Self::empty_open_left_in(st, &self.page_rec(st));
        if !(s.ran && cancelled && kept) {
            return None;
        }
        Some((left.clone(), s.empty_open_silent))
    }

    /// `Page.GetRecord` of a Page variable's lookup closed by the test's Cancel after a served open: the page's Rec as the open
    /// left it, the stamped keys with what their OnValidate and OnNewRecord wrote, no filters (1882 GetRecordPageVarEmpty.al:592
    /// PageVar_Empty_KeyFg0_New_TpCancel `Quote/ORD-X///N-ORD-X`, `getrecord view` without WHERE; :296 _NoFilter_New_TpCancel
    /// `Quote////N-`; GetRecordHiddenRows.al the same over a hidden row). `None`: main's answer.
    /// After a silent open the read is pinned when it hands back what main's rule for a cancelled lookup does
    /// (`cancelled_lookup_filter_keys`, corpus:"LT Y68 Pg Tests"/Q3_TestPageHandler_Cancel_NoRow_NonEditableList `no=[ZZ]`).
    pub(in crate::pages) fn empty_open_get_record(&mut self, st: &St, src: &Rec) -> Result<Option<Vec<Value>>, Signal> {
        let variable = {
            let s = st.borrow();
            s.lookup
                && s.lookup_kind == LookupKind::Variable
                && s.modal_run == ModalRun::Variable
                && s.empty_open_fields.is_some()
        };
        if !variable {
            return Ok(None);
        }
        let Some((left, silent)) = self.empty_open_left_on_cancel(st) else {
            return Ok(None);
        };
        // A silent open's values are pinned only where they equal what the cancelled-lookup rule gives (Y68LookupGetRecord.al:446).
        if silent {
            let pinned = self.cancelled_lookup_filter_keys(st, src)?;
            if pinned.is_none_or(|p| !Self::same_values(&p, &left)) {
                return unsupported(SILENT_READ_UNPINNED);
            }
        }
        Ok(Some(left))
    }

    /// Whether the page's Rec still holds what a served open left: main read a blank Rec there, so a reader no measured rule
    /// answers reads it as blank (`page_get_record.rs`).
    pub(in crate::pages) fn empty_open_left_in(st: &St, src: &Rec) -> bool {
        let s = st.borrow();
        s.empty_open_fields
            .as_ref()
            .is_some_and(|left| Self::same_values(&src.borrow().fields, left))
    }

    /// The record `Page.RunModal(0, Rec)` hands back after a `LookupCancel` close (`empty_open_left_on_cancel`) over a served
    /// open: the page's Rec as the open left it; the caller's record keeps its filters (1882 GetRecordRunModal0Empty.al, every
    /// `TpCancel` cell: `caller` `Quote/ORD-X///N-ORD-X` with `caller view` `WHERE(Field3=1(ORD-X))`; GetRecordHiddenRows.al
    /// the same over a hidden row; GetRecordRunModal0CloseKinds.al the `TpNoAction` and `TpOKCaught` cells). So does
    /// `Page.RunModal(Id, Rec)` with its return value used of the probe's List: `Editable = false`, no
    /// SourceTableTemporary, a database record (1882 at db4db9015, GetRecordRunModalIdCloseKinds.al RunModalId_Empty_KeyFg0_*
    /// and RunModalId_Hidden_* `TpCancel`, `TpNoAction`, `TpOKCaught`). Every other page, and a temporary record handed to
    /// `Page.RunModal(0, Rec)` (1882 handed only database records), keeps main's answer: Rec unchanged.
    /// A silent open's values are not pinned there (the second field): the caller marks the handed record unpinned.
    pub(in crate::pages) fn empty_open_hand_back(&self, st: &St) -> Option<(Vec<Value>, bool)> {
        let (static_lookup, zero) = {
            let s = st.borrow();
            let static_lookup = s.lookup && s.lookup_kind == LookupKind::StaticRunModal && !s.statement_run;
            (static_lookup, s.lookup_page_from_table)
        };
        let measured =
            static_lookup && (zero && !self.page_rec(st).borrow().temporary || self.empty_open_probe_list(st));
        measured.then(|| self.empty_open_left_on_cancel(st)).flatten()
    }

    /// Whether a `TestPage.Close()` in the ModalPageHandler of `st` is one 1882 measured on its List over a view with no rows:
    /// a Page variable in lookup mode after a served open (GetRecordPageVarCloseKinds.al PageVar_Hidden_KeyFg0_New_TpClose,
    /// `getrecord` `Quote////`), and `Page.RunModal(0, Rec)` and `Page.RunModal(Id, Rec)` called as a statement
    /// (GetRecordRunModal0CloseKinds.al, GetRecordRunModalIdCloseKinds.al, the `TpClose` cells: the caller's record keeps its
    /// values and filters). RunModal raises the text of the pinned close and the page's Rec is blank without filters (1882
    /// at db4db9015, every `TpClose` cell: `runmodal|code` `TestCodeUnit`). The statement form is no served open, so it checks
    /// the measured page and record facts here (`empty_view_page_measured`, `empty_view_record_measured`).
    pub(in crate::pages) fn empty_open_test_close_measured(&mut self, st: &St) -> Result<bool, Signal> {
        let (variable_served, statement) = {
            let s = st.borrow();
            let variable_served = s.lookup && s.lookup_kind == LookupKind::Variable && s.empty_open_fields.is_some();
            (variable_served, s.statement_run && s.modal_run == ModalRun::Static)
        };
        let measured = self.empty_open_probe_list(st)
            && (variable_served
                || statement
                    && !self.page_view_has_rows(st)
                    && self.empty_view_page_measured(st)
                    && self.empty_view_record_measured(st)?);
        Ok(measured)
    }

    /// The List of 1882 (GetRecordAfterEmptyLookupObjects.al pages 76590-76592): `Editable = false`, no
    /// SourceTableTemporary, a database record handed.
    fn empty_open_probe_list(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let is = |name: &str, value: &str| {
            self.object_property(object, name)
                .is_some_and(|v| v.eq_ignore_ascii_case(value))
        };
        let list = self.engine.object_facts[object].page_type == Some(al_ir::PageType::List);
        list && is("Editable", "false")
            && self.object_property(object, "SourceTableTemporary").is_none()
            && !self.page_rec(st).borrow().temporary
    }
}
