//! A save that the first call on a part tries fails, and BC swallows the error: the call answers as it would have and no
//! error reaches the test. Two saves are tried there: the insert of a new host (`swallow_part_prop_insert`) and the save of a
//! host's unsaved edit (`swallow_part_call_save`).
//!
//! The insert of a new host that the first `Visible()` or `Editable()` of a field-linked part tries (`new_host_on_part_access`)
//! fails. Pinned by pages/parts/PartLineBeforeHostKey.al R7031_* (codeunit 67582, pages 95604-95606; corpus PR 1134, in the
//! pin since c9aac994), the same on all three supported majors and for a part whose Visible is the constant true, a
//! variable set to false in OnNewRecord or a variable set to true in OnOpenPage:
//! - the page's OnInsertRecord runs, then the table's OnInsert; when either raises, no error reaches the test and Visible() and
//!   Editable() answer their normal values (:4032 R7031_ConstTrue_TableError_VisibleFirst `visible = Yes`, `visible_log =
//!   [P.OnInsertRecord: | H.OnInsert:]`; :4072 R7031_ConstTrue_PageError_VisibleFirst `visible_log = [P.OnInsertRecord:]`: the
//!   table's OnInsert does not run after OnInsertRecord raised);
//! - the host is not stored (`after_visible = 0 hosts, 1 lines`);
//! - nothing tries again: a second Visible() or Editable() and Close() run no insert trigger and the host stays unsaved
//!   (`editable_log = []`, `close_log = []`, `after_close = 0 hosts, 1 lines`; :4212 R7031_VarFalse_PageError_EditableFirst).
//!
//! Only a TestField error of triggers that wrote nothing to the database and changed no field of the record is measured
//! (whether BC rolls back a write made before the error is not pinned). Any other error, and any later call on the host or its
//! parts other than Close and Visible() or Editable() of a part, is refused. What GetLastErrorText reads after the swallowed
//! error is not pinned.
//!
//! For a part without a link the same holds at `Visible()` of the part for an `Error()` (code Dialog) raised in the body of
//! the host table's OnInsert, of the host page's OnInsertRecord or of an OnBeforeInsertEvent subscriber of the host table
//! (`new_host_part_access.rs` `insert_error_from_measured_hook`; corpus PR 2062
//! pages/parts/NewHostUnlinkedPartRoutes.al Error_{ListPlus,Card,Document}_PartVisible, PageError_*, SubscriberError_*:
//! `read` = `true`, 0 hosts, `close_log` = `[]`), and for an OnInsertRecord that answered false (Veto_*,
//! `new_host_part_access.rs`); there only Close is measured after it, and any call on the part is refused.
//!
//! The save of the pending row of a host or of a part at the first call on a part (`part_call_stores_pending.rs`), through
//! assumption `unlinked-part-call-save-failure-swallowed` (corpus PR 2213 pages/parts/NewHostTypedPartCallShapes.al Fail_*,
//! corpus PR 2142 NewHostTypedAfterPartRead.al TypedFail_*, corpus PR 2805 PendingRows*.al C_Card_Fails, G_* and K_*). Whatever
//! the error is, the call answers as it would have; GetLastErrorText and GetLastErrorCode read the error (Fail_*_LastError);
//! the stored row stays as it was; the page shows the record as before the save, so a field the trigger set before its error is
//! not shown (K_Card_CHANGE); a row the trigger wrote before the error stays (K_Card_WRITE).
//!
//! Afterwards the host and its parts store nothing any more, at a part call, at a write to a part or at Close, also not a value
//! typed after the failure (K_Card_FAIL_Qty, K_Card_FAIL_Qty_Close, K_Card_FAIL_OthersSetValue, G_Card_OK_LinesValue).
//! The host's Next(), Previous() and Last() answer false, First() true, and New() starts nothing (Fail_*_ThenNext ...
//! Fail_*_ThenNew, K_Card_FAIL_Next). The other later calls of the host and its parts answer as M_*, N_* and S_* measured them
//! (`answer_after_swallowed_part_save`, `shown_row_after_swallowed_part_save`). A SetValue of a control whose field runs a validate trigger raises TestValidation,
//! "This field cannot be validated since the key fields are not valid.", with the Refresh hint on a Card and a Document host
//! (Fail_*_ThenTypedValidated). An `Error('')` leaves the edit pending: Close saves again (K_Card_EMPTY).
//!
//! After a TestField error only reads of the host's fields are measured, and a Card left open does not close at the end of the
//! test, which passes (Fail_*_TestField_Open; `test_end.rs`). Close after it and a second call on the part are refused: corpus
//! PR 2213 holds those cells (Held_Fail_*_TestField ended the BC session where the test runner isolates codeunits). Any
//! other call after a swallowed save is refused (`refuse_after_swallowed_part_save`).

use super::*;
use al_builtins::native::AlError;
use al_builtins::page_op::PageMethod;

/// The field number of SystemId.
const SYSTEM_ID: u32 = 2_000_000_000;

impl Session {
    /// The insert that `m` (Visible or Editable of a part) tried on `host` failed with `e`. `writes` is the write mark and
    /// `fields` the host record's fields before the insert; `code`: the one error code measured for this part. `Ok(())`: the
    /// error is swallowed.
    pub(super) fn swallow_part_prop_insert(
        &mut self,
        host: &St,
        m: PageMethod,
        e: &AlError,
        writes: (i64, u64),
        fields: &[Value],
        code: &str,
    ) -> Result<(), Signal> {
        if e.code != code {
            return unsupported(format!(
                "an error other than {code} in the insert of a new host that {m} of its part tried (only {code} is pinned)"
            ));
        }
        if self.write_mark() != writes {
            return unsupported(format!(
                "a failed insert of a new host that {m} of its part tried, after its triggers wrote to the database (whether BC rolls the writes back is not pinned)"
            ));
        }
        let rec = self.page_rec(host);
        // The insert gives the record its SystemId before the triggers run; the other fields must be as before. The page's record
        // is put back as it was, without the SystemId (which SystemId it holds after the failed insert is not pinned; nothing
        // pinned after the swallow reads it).
        let table = self.table(&rec)?;
        let changed = rec.borrow().fields.iter().zip(fields).enumerate().any(|(i, (a, b))| {
            table.fields.get(i).is_none_or(|f| f.id != SYSTEM_ID)
                && !Self::same_values(std::slice::from_ref(a), std::slice::from_ref(b))
        });
        if changed || rec.borrow().fields.len() != fields.len() {
            return unsupported(format!(
                "a failed insert of a new host that {m} of its part tried, after its triggers changed the record (what the page shows then is not pinned)"
            ));
        }
        rec.borrow_mut().fields = fields.to_vec().into();
        let mut h = host.borrow_mut();
        h.dirty = false;
        h.part_insert_swallowed = true;
        drop(h);
        // What GetLastErrorText reads after the swallowed error is not pinned.
        self.replace_last_error(al_builtins::native::unpinned_error());
        Ok(())
    }

    /// The save of the pending row of `st`, `host` or a part of it, failed with `e` at the first call on a part; `before` holds
    /// the page record's fields before the save (module header).
    pub(super) fn swallow_part_call_save(&mut self, host: &St, st: &St, e: AlError, before: &[Value]) {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::UnlinkedPartCallSaveFailureSwallowed);
        self.page_rec(st).borrow_mut().fields = before.to_vec().into();
        let silent = e.message.is_empty();
        let kind = if e.code == "TestField" {
            SwallowedSave::TestField
        } else {
            SwallowedSave::Error {
                text: e.message.as_str().into(),
                part: st.borrow().host.as_ref().map(|&(_, i)| i),
                filter_set: false,
            }
        };
        st.borrow_mut().dirty = silent || kind == SwallowedSave::TestField;
        if !silent {
            host.borrow_mut().part_save_swallowed = Some(kind);
        }
        self.replace_last_error(e);
    }

    /// Whether a failed save of a part call ended every later save of `st`'s page (module header).
    pub(super) fn stores_nothing_after_swallow(st: &St) -> bool {
        matches!(
            Self::tree_root(st).0.borrow().part_save_swallowed,
            Some(SwallowedSave::Error { .. })
        )
    }

    /// TestPage.Close() of `st` after the swallowed save of a part call: after a TestField error it is refused, corpus PR 2213
    /// holds that cell.
    pub(super) fn close_after_swallowed_part_save(&self, st: &St) -> Result<(), Signal> {
        if st.borrow().part_save_swallowed == Some(SwallowedSave::TestField) {
            return unsupported(
                "TestPage.Close() after a TestField error that the save at the first call on a part without a link swallowed (not pinned)",
            );
        }
        Ok(())
    }

    /// What call `m` on `st` (on `target` of it, or on the page itself) answers after a swallowed error, where BC does not
    /// answer it as before the failure (module header): the page neither moves nor runs an action, and its parts take no new
    /// row. `None`: the call goes its usual way (GoToRecord and GoToKey: `shown_row_after_swallowed_part_save`).
    pub(super) fn answer_after_swallowed_part_save(
        &mut self,
        st: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
        args: &[Value],
    ) -> Result<Option<Value>, Signal> {
        use PageMethod::*;
        let host = Self::tree_root(st).0;
        let Some(SwallowedSave::Error { text, part, .. }) = host.borrow().part_save_swallowed.clone() else {
            return Ok(None);
        };
        let on_part = !Rc::ptr_eq(&host, st);
        let kind = self.target_kind(st, target);
        let answer = match (on_part, target, m) {
            (false, None, Next | Previous | Last) => super::Value::Boolean(false),
            (false, None, First) => super::Value::Boolean(true),
            // The shown row is the only one the search looks at (M_HostFindFirstFieldSame, _KeySame, _Stored, _Statement).
            (false, None, FindFirstField) => {
                let Some(shown) = self.shown_row_matches(st, args)? else {
                    return Ok(None);
                };
                if shown {
                    super::Value::Boolean(true)
                } else {
                    let from = self.miss_from(st);
                    self.go_to_key_miss_in_place(st, &from, self.ret_used)?
                }
            }
            (false, None, FindNextField | FindPreviousField) => super::Value::Boolean(false),
            (false, None, ValidationErrorCount) => super::Value::Integer(1),
            (false, None, GetValidationError) if args.is_empty() => super::Value::Text(text.as_ref().into()),
            (false, Some(ControlTarget::Filter), SetFilter) => {
                if let Some(SwallowedSave::Error { filter_set, .. }) = &mut host.borrow_mut().part_save_swallowed {
                    *filter_set = true;
                }
                super::Value::Null
            }
            (false, None, New) | (false, Some(ControlTarget::Filter), SetCurrentKey) => super::Value::Null,
            (false, Some(ControlTarget::BuiltIn(name)), Invoke) if name == "View" || name == "Edit" => {
                super::Value::Null
            }
            (false, _, Invoke) if kind == Some(ir::ControlKind::Action) => super::Value::Null,
            (true, None, New) => return Err(self.new_denied_error(st)?),
            // The part whose own row failed stays editable (S_PartReads); every other one is not.
            (true, _, Editable) if kind == Some(ir::ControlKind::Field) && !Self::is_part(st, part) => {
                super::Value::Boolean(false)
            }
            _ => return Ok(None),
        };
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::UnlinkedPartCallSaveFailureSwallowed);
        Ok(Some(answer))
    }

    /// Whether the row the page shows has the value a FindFirstField with `args` looks for; `None`: not a control of the page.
    pub(super) fn shown_row_matches(&mut self, st: &St, args: &[Value]) -> Result<Option<bool>, Signal> {
        let [super::Value::TestControl(c), wanted] = args else {
            return Ok(None);
        };
        let ControlTarget::Control(idx) = control_of(c).target else {
            return Ok(None);
        };
        Ok(Some(Self::variant_matches(&self.control_value(st, idx)?, wanted)))
    }

    /// GoToRecord or GoToKey to the key `want` on host `st` after a swallowed error: whether it is the row the page shows, the
    /// only one BC answers Yes for. `None`: another state.
    pub(super) fn shown_row_after_swallowed_part_save(
        &mut self,
        st: &St,
        want: &[Value],
    ) -> Result<Option<bool>, Signal> {
        if st.borrow().host.is_some() || !Self::stores_nothing_after_swallow(st) {
            return Ok(None);
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::UnlinkedPartCallSaveFailureSwallowed);
        let shown = self.page_rec(st);
        let table = self.table(&shown)?;
        let shown = table.primary_key(&shown.borrow().fields);
        Ok(Some(Self::same_key(want, &shown)))
    }

    /// Whether `st` is the part in control `part` of its host.
    fn is_part(st: &St, part: Option<usize>) -> bool {
        part.is_some() && st.borrow().host.as_ref().map(|&(_, i)| i) == part
    }

    fn target_kind(&self, st: &St, target: Option<&ControlTarget>) -> Option<ir::ControlKind> {
        match target {
            Some(&ControlTarget::Control(idx)) => Some(page_of(&self.engine(), st).controls[idx].kind.clone()),
            _ => None,
        }
    }

    /// A call `m` on `st` (on `target` of it, or on the page itself) after the swallowed save of a part call: only the calls
    /// the cells of the module header make afterwards pass.
    pub(super) fn refuse_after_swallowed_part_save(
        &self,
        st: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> Result<(), Signal> {
        use PageMethod::*;
        let host = Self::tree_root(st).0;
        let Some(swallowed) = host.borrow().part_save_swallowed.clone() else {
            return Ok(());
        };
        let on_part = !Rc::ptr_eq(&host, st);
        let any_error = swallowed != SwallowedSave::TestField;
        // The part whose row failed, and the host's moves and error list then, are not measured. A GoToRecord of the host after a
        // part call raises a CLR exception in BC itself (S_GoToRecord, a standalone run on 28.5, not in the corpus); without a
        // part call before it, BC raises nothing (GoToRecord_AfterPartRowFailed_NoOtherPartCall), and nothing was swallowed here.
        if let SwallowedSave::Error { part: Some(part), .. } = swallowed
            && target.is_none()
            && match m {
                GoToRecord | GoToKey | FindFirstField | FindNextField | FindPreviousField => !on_part,
                ValidationErrorCount | GetValidationError => true,
                New => Self::is_part(st, Some(part)),
                _ => false,
            }
        {
            return unsupported(format!(
                "TestPage.{m} after a swallowed failure to store the row of a part (not pinned)"
            ));
        }
        // BC keeps the filter the test set and shows the same row (M_HostSetFilterGetFilter): the runtime does not keep it.
        if matches!(swallowed, SwallowedSave::Error { filter_set: true, .. }) && !on_part && m == GetFilter {
            return unsupported(
                "TestPage.Filter.GetFilter after a SetFilter that follows a swallowed failure (not implemented)",
            );
        }
        let measured = match (on_part, target) {
            _ if !any_error => !on_part && m == if target.is_none() { Close } else { Value },
            (false, None) => matches!(
                m,
                Close
                    | OK
                    | Cancel
                    | View
                    | Edit
                    | Next
                    | Previous
                    | First
                    | Last
                    | New
                    | GoToRecord
                    | GoToKey
                    | FindFirstField
                    | FindNextField
                    | FindPreviousField
                    | Filter
                    | Caption
                    | Editable
                    | ValidationErrorCount
                    | GetValidationError
            ),
            (true, None) => matches!(
                m,
                Visible
                    | Editable
                    | Enabled
                    | Caption
                    | ValidationErrorCount
                    | Next
                    | Previous
                    | First
                    | Last
                    | New
                    | GoToRecord
                    | GoToKey
                    | FindFirstField
                    | FindNextField
                    | Filter
            ),
            (_, Some(ControlTarget::Filter)) => {
                m == SetFilter || (!on_part && matches!(m, SetCurrentKey | GetFilter | CurrentKey | Ascending))
            }
            (_, Some(ControlTarget::BuiltIn(name))) => {
                !on_part && m == Invoke && matches!(name.as_str(), "OK" | "Cancel" | "View" | "Edit")
            }
            (_, Some(&ControlTarget::Control(idx))) => match (self.target_kind(st, target), m) {
                (Some(ir::ControlKind::Action), Invoke) => true,
                (Some(ir::ControlKind::Action), Visible | Enabled) => !on_part,
                (_, SetValue) if self.control_runs_no_validate(st, idx) => true,
                (_, SetValue) if !on_part && !self.is_list(st) => {
                    // No hint on the ListPlus host, the hint on the Card and the Document host.
                    let engine = self.engine();
                    let name = page_of(&engine, st).controls[idx].name.clone();
                    let page_type = &engine.object_facts[st.borrow().object as usize].page_type;
                    let hint = *page_type != Some(ir::PageType::ListPlus);
                    return Err(super::dirty_step::key_fields_not_valid(&name, hint));
                }
                (Some(ir::ControlKind::Field), DrillDown | Lookup | AssistEdit | ValidationErrorCount) => !on_part,
                (
                    Some(ir::ControlKind::Field),
                    Caption | Visible | Editable | Enabled | ShowMandatory | HideValue | AssertEquals | Activate,
                ) => true,
                (_, m) => Self::field_read(m),
            },
        };
        if measured {
            return Ok(());
        }
        unsupported(format!(
            "TestPage.{m} on a host (or its part) whose save at the first call on a part failed and was swallowed (not pinned)"
        ))
    }

    /// Control `idx` of `st` runs no validate trigger: none on the control, and its field has no OnValidate and no
    /// OnBeforeValidate or OnAfterValidate of a table extension.
    pub(super) fn control_runs_no_validate(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        page_of(&engine, st).controls[idx].trigger("onvalidate").is_none()
            && self.control_field(st, idx).is_some_and(|f| {
                f.on_validate.is_none() && f.ext_before_validate.is_empty() && f.ext_after_validate.is_empty()
            })
    }

    /// A call on `st` after the swallowed insert of its host (or of `st` itself): only Close of the host and Visible() or
    /// Editable() of a part are pinned. After a row New() started that a part access stored (`new_row_stored_by_part_access`,
    /// `new_host_part_access.rs`), only Close of the host is, and a read that cannot depend on the row: `static_caption`, the
    /// Caption of a control with no CaptionClass, whose source field has none either (it reads metadata alone). `name` is
    /// `None` for a control call.
    pub(super) fn refuse_after_part_insert(
        &self,
        st: &St,
        name: Option<PageMethod>,
        static_caption: bool,
    ) -> Result<(), Signal> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let is_part = host.is_some();
        let (swallowed, new_row) = {
            let h = host.as_ref().map_or_else(|| st.borrow(), |h| h.borrow());
            (h.part_insert_swallowed, h.new_row_stored_by_part_access)
        };
        let call = || name.map_or_else(|| "a control call".to_string(), |n| n.to_string());
        if new_row && !(name == Some(PageMethod::Close) && !is_part) && !static_caption {
            return unsupported(format!(
                "{} on a row New() started (or its part) that the first call on a part without a link stored (only Close and a static Caption are pinned)",
                call()
            ));
        }
        if !swallowed {
            return Ok(());
        }
        let allowed = match name {
            Some(PageMethod::Visible | PageMethod::Editable) => is_part,
            Some(PageMethod::Close) => !is_part,
            _ => false,
        };
        if allowed {
            return Ok(());
        }
        unsupported(format!(
            "{} on a new host (or its part) whose insert, tried by Visible() or Editable() of a part, failed (only Close and the part's Visible() and Editable() are pinned)",
            call()
        ))
    }

    /// Whether `m` on control `c` reads a static caption: Caption() of a control with no CaptionClass, bound to nothing or to a
    /// field that declares no CaptionClass, literal or expression (`refuse_after_part_insert`).
    pub(super) fn static_caption_read(&self, c: &ControlRef, m: PageMethod) -> bool {
        let ControlTarget::Control(idx) = c.target else {
            return false;
        };
        if m != PageMethod::Caption {
            return false;
        }
        // The field's CaptionClass as the caption reader sees it (`control_caption_plain`): a literal one can raise
        // OnResolveCaptionClass too.
        let no_class = page_of(&self.engine(), &c.page).controls[idx]
            .prop("captionclass")
            .is_none();
        no_class
            && self.control_field(&c.page, idx).is_none_or(|f| {
                f.caption_class.is_none()
                    && f.caption_class_refusal.is_none()
                    && !f.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case("captionclass"))
            })
    }
}
