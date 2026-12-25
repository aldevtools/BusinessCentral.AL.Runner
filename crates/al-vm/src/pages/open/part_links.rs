use super::*;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

impl Session {
    /// The part facts shared by the OpenEdit pin and the trapped Card probe.
    pub(in crate::pages) fn measured_new_empty_part_shape(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.engine.object_facts[object].page_type_lower() == "listpart"
            && self.unextended_unsubscribed(st)
            && self.declares(st, "onaftergetcurrrecord")
            && !self.declares(st, "onnewrecord")
            && self.page_editable(st)
            && ["AutoSplitKey", "DelayedInsert"].iter().all(|name| {
                effective_prop(&self.engine(), object, name)
                    .is_ok_and(|v| v.is_none_or(|v| v.trim().eq_ignore_ascii_case("false")))
            })
    }

    pub(in crate::pages) fn measured_new_part_link(&self, host: &St, control: usize) -> bool {
        page_of(&self.engine, host).controls[control]
            .part_link
            .as_ref()
            .is_some_and(|link| {
                link.provider.is_none() && matches!(link.entries.as_slice(), [ir::LinkEntry::Field(_, _)])
            })
    }

    /// The blank line of a part that shows no row of an editable host, as the host opens or the part is linked afresh: the
    /// client runs the part's OnNewRecord three times, the link field validated before the first and the third
    /// (pages/parts/PartLineBeforeHostKey.al:672 PYB_OpenNew_Document_LogOnly `L.OnValidate(Document No.): |
    /// LP.OnNewRecord: | LP.OnNewRecord: | L.OnValidate(Document No.): | LP.OnNewRecord:`, :688 a host without OnNewRecord, :704
    /// an unlinked part (three runs, no validation), :738 without AutoSplitKey, :754 two linked parts one after the other, :770 a
    /// Card host, :809 OpenEdit of a host without lines, :603 after the host key is typed). OnAfterGetCurrRecord runs right
    /// after each OnNewRecord run (:1349 QH_EmptyPart_OpenNew_CurrRecordOrder `CP.OnNewRecord: below=Yes |
    /// CP.OnAfterGetCurrRecord:/0`, three times; :1381 OpenEdit, :1418 after the host key is typed, :1495 host Next; :1439 and
    /// :1455 a part that declares only OnAfterGetCurrRecord runs it three times). A host's New() runs only the host's
    /// OnNewRecord, never the part's (:827 PYB_OpenEdit_HostWithoutLines `host_new`, :879 PYB_OpenEdit_ThenHostNew, :861
    /// PYB_OpenNew_ThenHostNew); whether its OnAfterGetCurrRecord runs then is not pinned, so a part that can observe it is refused.
    pub(super) fn land_on_part_open_line(&mut self, st: &St) -> Result<(), Signal> {
        self.land_on_part_open_line_runs(st, 3)
    }

    /// [`Self::land_on_part_open_line`] with `runs` of the three runs (the first one or two for a part turning visible, see
    /// `provider_hidden.rs`). A part linked through a Provider whose page shows no row reads its blank line once, not three times
    /// (corpus:"LT PV Provider Matrix" Provider_PageRun_OnRowWithoutLines `lines-row(0) | lines-row(0) | detail-row() |
    /// ...`, one `detail-row()`).
    pub(in crate::pages) fn land_on_part_open_line_runs(&mut self, st: &St, runs: usize) -> Result<(), Signal> {
        let runs = self.blank_line_runs(st, runs);
        if self.part_takes_no_line(st) {
            return self.blank_runs_of_part(st, runs);
        }
        self.part_blank_line(st, runs)
    }

    /// The runs of [`Self::land_on_part_open_line_runs`], leaving the part on its blank line.
    pub(in crate::pages) fn part_blank_line(&mut self, st: &St, runs: usize) -> Result<(), Signal> {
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
            s.left_opened_shape = true;
            s.new_line_entry = NewLineEntry::Moved;
            s.typed_before_key = false;
        }
        self.failed_step_arrives_on_new_line(st)?;
        let object = st.borrow().object as usize;
        let observes_curr = self.declares(st, "onaftergetcurrrecord")
            || self.engine().events.is_subscribed(object, "onaftergetcurrrecordevent");
        if let Some(from_row) = self.host_new_running {
            // Whether and how often the part's OnAfterGetCurrRecord runs then is not pinned (the PYB pages declare none).
            if observes_curr {
                // corpus:"PAG CardNewEmptyPartR Tests"/HostNewWithEmptyPartTrace: an empty linked ListPart skips OnAfterGetCurrRecord when
                // its editable Card host, opened by the test's OpenEdit onto a stored row, moves to New() (host and part:
                // corpus:page:"Document Repro With Part", one field link).
                let host = st
                    .borrow()
                    .host
                    .clone()
                    .and_then(|(host, control)| host.upgrade().map(|host| (host, control)));
                let measured_part = from_row
                    && self.measured_new_empty_part_shape(st)
                    && host.as_ref().is_some_and(|(host, control)| {
                        self.page_editable(host)
                            && self.unextended_unsubscribed(host)
                            && self.measured_new_part_link(host, *control)
                    });
                let measured = measured_part
                    && host.as_ref().is_some_and(|(host, _)| {
                        self.engine.object_facts[host.borrow().object as usize].page_type_lower() == "card"
                            && host.borrow().test_open_edit()
                    });
                let local_trapped =
                    host.filter(|(host, _)| measured_part && !measured && self.trapped_card_with_linked_parts(host));
                if let Some((host, _)) = local_trapped {
                    host.borrow_mut().trapped_empty_part_skipped = true;
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LocalTrappedCardEmptyPart);
                } else if !measured {
                    return unsupported(
                        "OnAfterGetCurrRecord of an empty part while its host runs New() (whether and how often BC runs it is not pinned)",
                    );
                }
            }
            self.set_xrec(st);
            return Ok(());
        }
        // A link value the part's table relation refuses: the client stamps it without validating (no OnBeforeValidate, no
        // OnValidate), runs the part's OnNewRecord and OnAfterGetCurrRecord once, then the open fails with code TestWrapped and the
        // relation's text (PartLineBeforeHostKey.al:1819-1899 QH_ConstLink_Missing_OpenNew_Trace `[CP.OnOpenPage |
        // CP.OnNewRecord:D9 below=Yes | CP.OnAfterGetCurrRecord:D9/0]`, QH_ConstLink_Missing_OpenNew_Events `[LP.OnNewRecord:D9]`,
        // QH_ConstLink_Missing_OpenEdit; :776 PYB_OpenNew_ConstLinkedPart).
        if let Some(e) = self.part_link_relation_error(st)? {
            self.stamp_from_filters(st, false)?;
            self.page_trigger(st, "onnewrecord", vec![Value::Boolean(true)])?;
            self.page_event(st, "onnewrecordevent", None, Some(true))?;
            self.set_xrec(st);
            self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
            self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
            return Err(error_code(e.message.clone(), "TestWrapped"));
        }
        // OnNewRecord sees the xRec the part held before its first and third run, a blank one before the second, after any move
        // of the host: GoToKey (pages/parts/QjPartPropagation.al QL_PartLastNew_NoLines `log-open`: `S.NEW(x=3
        // x.ln=30000) S.AGCR(0 r=0 x=0) S.NEW(x=0 x.ln=0) S.AGCR(0 r=0 x=0) S.NEW(x=3 x.ln=30000)`), Next (:2468 QN_EmptyPart_HostNext),
        // Previous (:2499), First (:2530), Last (:2561); a part that held no row before (OpenNew :2591 QN_EmptyPart_HostOpenNew,
        // OpenEdit onto an empty first host :2441) sees a blank xRec all three times. The part's Last() and New() see it again
        // (`PageState::empty_part_xrec`).
        let held = self.page_xrec_fields(st);
        st.borrow_mut().empty_part_xrec = Some(held.clone());
        // A value typed on this blank line without New() is stored with the first AutoSplitKey number, 10000
        // (corpus:"LT New Line Stamps Filters" QP_TwoKeyLink_TypeFirst_BlankLine `db.first =
        // Order|H1|10000|...`); a line New() starts from it burns one interval (20000: QP_TwoKeyLink_TypeFirst_NewLine,
        // PartLineBeforeHostKey.al:1119 PartLine_EnteredAfterHostKey_Baseline). `auto_split_key` reads it on the placeholder line only.
        st.borrow_mut().split_starts_low = true;
        let blank_held = self.blank_held_xrec(st, &held);
        let table_blank = self.initial_fields(table);
        // A host opened for edit over an empty table shows no row and is not editable (`runs_on_blank_record`): its part stamps
        // the link value without validating it (pages/parts/PartLineBeforeHostKey.al:2720 R6920_DocAfterGet_BlankRows_OpenEdit_VisibleFirst,
        // :3868 R6920_CardIssue_NoRows_OpenEdit_VisibleFirst and the other R6920_*_OpenEdit_* tests
        // `open=[] fired at least once: LP.OnNewRecord`, no `L.OnValidate(Document No.)`, with and
        // without rows of the blank key). The corpus pins two runs or more; the three runs are kept from the editable host.
        let host_blank_on_open = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, _)| h.upgrade())
            .is_some_and(|h| {
                h.borrow().no_row() != crate::pages::blank_record::NoRow::Off && h.borrow().host.is_none()
            })
            && !rec.borrow().temporary;
        for (n, validate) in [true, false, true].into_iter().take(runs).enumerate() {
            let first = n == 0;
            if validate {
                self.set_xrec_fields(st, held.clone());
            } else {
                // The second run sees the table's blank record as xRec, not the line as stamped (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last
                // QT_ValPartSplit_Empty_Last `log-openedit`: the second `V.NEW(H1 0 x= 0 below=Yes)`).
                self.set_xrec_fields(st, table_blank.to_vec());
            }
            if validate {
                // Each run starts from a fresh record: an OnValidate of a link field that appends to another field leaves
                // one entry, not two (corpus:"LT New Line Stamps Filters" QP_TwoKeyLink_TypeFirst_BlankLine
                // `draft = Order|H1|type:no=[H1];no:type=[Order];` after the host's GoToKey).
                let rec = self.page_rec(st);
                let table = rec.borrow().table as usize;
                let fresh = self.initial_fields(table);
                rec.borrow_mut().fields = fresh;
                let stamped = match blank_held.clone() {
                    _ if host_blank_on_open => self.stamp_from_filters(st, false),
                    Some(before) => self.stamp_from_filters_seen_as(st, before),
                    None => self.stamp_from_filters(st, true),
                };
                if let Err(Signal::Error(e)) = stamped {
                    return self.part_open_link_validate_failed(st, e, first);
                }
                stamped?;
            }
            self.page_trigger(st, "onnewrecord", vec![Value::Boolean(true)])?;
            self.page_event(st, "onnewrecordevent", None, Some(true))?;
            self.set_xrec(st);
            self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
            self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        }
        Ok(())
    }

    /// The error of the table relation of the first link value `stamp_from_filters` would validate on the part's new line, when
    /// the related table lacks it; the line is left as it was.
    pub(super) fn part_link_relation_error(
        &mut self,
        st: &St,
    ) -> Result<Option<Box<al_builtins::native::AlError>>, Signal> {
        // Pinned for a const link (`SubPageLink = "Document No." = const(D9)`); a field link keeps the validation in its turn.
        let Some((host, idx)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return Ok(None);
        };
        let const_link = page_of(&self.engine(), &host).controls[idx]
            .part_link
            .as_ref()
            .is_some_and(|l| !l.entries.is_empty() && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Filter(..))));
        if !const_link || !self.has_source(st) {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let before = rec.borrow().fields.clone();
        self.stamp_from_filters(st, false)?;
        let stamped = rec.borrow().fields.clone();
        rec.borrow_mut().fields = before.clone();
        let table = self.table(&rec)?;
        for (pos, (was, now)) in before.iter().zip(&stamped).enumerate() {
            if Self::same_values(std::slice::from_ref(was), std::slice::from_ref(now)) {
                continue;
            }
            match self.validate_relation(&rec, &table, pos, now.clone(), None) {
                Err(Signal::Error(e)) => return Ok(Some(e)),
                other => other?,
            }
        }
        Ok(None)
    }

    /// Remembers the stored row the cursor stands on as the lower neighbour of the row about to
    /// start, for AutoSplitKey.
    pub(in crate::pages) fn note_lower_key(&mut self, st: &St) -> Result<(), Signal> {
        let lower = if st.borrow().cursor == Cursor::Row && !st.borrow().draft {
            let rec = self.page_rec(st);
            Some(self.row_key(&rec)?)
        } else {
            None
        };
        st.borrow_mut().lower_key = lower;
        Ok(())
    }

    /// The values `stamp_from_filters` puts on a fresh buffer of page `st`, in field order, and whether the page sets
    /// PopulateAllFields: each field whose combined filter is a single value, when the field is part of the primary key or
    /// the page sets PopulateAllFields.
    pub(in crate::pages) fn filter_stamps(&mut self, st: &St) -> Result<(bool, Vec<(usize, Value)>), Signal> {
        let object = st.borrow().object as usize;
        let populate_all = self.engine().program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("PopulateAllFields") && is_true(v));
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let mut stamped: Vec<(usize, Value)> = Vec::new();
        for pos in 0..table.fields.len() {
            if !(populate_all || table.keys[0].contains(&pos)) {
                continue;
            }
            let single: Vec<Option<Value>> = rec
                .borrow()
                .filters
                .iter()
                .filter(|f| f.field == pos)
                .map(|f| match &f.expr {
                    al_builtins::filter::FilterExpr::Eq(v) => Some(v.clone()),
                    al_builtins::filter::FilterExpr::Range(Some(a), Some(b))
                        if ops::compare(a, b).is_ok_and(|o| o.is_eq()) =>
                    {
                        Some(a.clone())
                    }
                    _ => None,
                })
                .collect();
            // The combined filter of a field is the intersection of its filters, in every filter group: several
            // that all name the same value are that single value (Payment Journal: the record the page was run
            // with carries the batch in group 0 and `OpenJnl` sets it again in group 2; Microsoft's Incom. Doc.
            // Attach. FactBox tests, unprobed, docs/probes-needed.md).
            let Some(Some(v)) = single.first() else { continue };
            if single
                .iter()
                .any(|o| !o.as_ref().is_some_and(|w| ops::compare(v, w).is_ok_and(|c| c.is_eq())))
            {
                continue;
            }
            if single.len() > 1 {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewRowEqualFiltersSeveralGroups);
            }
            stamped.push((pos, v.clone()));
        }
        Ok((populate_all, stamped))
    }

    /// What the client's NewRecord copies onto a fresh buffer of a part: a field whose combined
    /// filter is a single value, when the field is part of the primary key or the page sets
    /// PopulateAllFields; then the table's OnValidate runs for each (corpus
    /// corpus:"PKFL Tests", corpus:"TSPL Tests",
    /// corpus:"NRB Tests"/New_StampsTheLinkedFieldAndValidatesIt).
    pub(in crate::pages) fn stamp_from_filters(&mut self, st: &St, validate: bool) -> Result<(), Signal> {
        self.stamp_from_filters_in(st, validate, StampOrder::FieldNo)
    }

    /// `stamp_from_filters`, the values validated in `order`.
    fn stamp_from_filters_in(&mut self, st: &St, validate: bool, order: StampOrder) -> Result<(), Signal> {
        if !self.has_source(st) {
            return Ok(());
        }
        let engine = self.engine();
        let (populate_all, mut stamped) = match order {
            StampOrder::PrimaryKey => self.filter_stamps_with_handed_or_group(st)?,
            StampOrder::FieldNo => self.filter_stamps(st)?,
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        // One validated value is pinned: the link field's OnValidate and table relation see the rest of the line as it
        // was, a SourceTableView value of a field outside the key is not stamped (pages/triggers/
        // corpus:"LT New Line Stamps Filters"/PartB_ExistingHeaderTypeA_NewLine, corpus:"LT New Line Stamps Filters"/PartPlain_ExistingHeaderTypeA_NewLine). With two or more validated values, whether the later ones are on
        // the record while the first validates is not pinned. Every value goes on first; when code can see the order (an
        // OnValidate, a table relation, a table extension's validate trigger or a subscriber to the validate events of a
        // stamped field) that runs under Assumption::NewLineStampsAllBeforeValidating (kept, not pinned: refusing it costs
        // 7 baseline cases, testpage/TestPageActionRunPageView.al and corpus:"LT PnG Refresh").
        //
        // Pinned since: two primary key fields linked by a part, each with an OnValidate (one with a TableRelation whose
        // where() names the other): both are on the record before either validates, and they validate in field order,
        // which is the key order there, whatever order the SubPageLink names them in (corpus:"LT New Line Stamps Filters":
        // QP_TwoKeyLink_TypeFirst_NewLine, _TypeFirst_BlankLine, _NoFirst_NewLine, _WithRelation_NewLine, tables 87149 and
        // 87150). A key field from SourceTableView next to one from the link is pinned too (corpus:"LT New Line Stamps Filters" SF_TwoKeyValues_HeaderTypeB_BlankLine,
        // SF_TwoKeyValues_Relation_HeaderTypeB_NewLine). More values, PopulateAllFields, a key order that differs from the field
        // order, a table extension's validate trigger or a validate event subscriber keep the mark.
        if validate && stamped.len() > 1 {
            let mut seen = false;
            let mut beyond_pin = stamped.len() > 2 || populate_all;
            if let [(a, _), (b, _)] = stamped.as_slice() {
                let key = &table.keys[0];
                let (ia, ib) = (key.iter().position(|k| k == a), key.iter().position(|k| k == b));
                beyond_pin |= !matches!((ia, ib), (Some(x), Some(y)) if x < y);
            }
            let schema = engine.program.objects[table.object as usize]
                .table
                .as_ref()
                .expect("table");
            for (pos, _) in &stamped {
                let f = &schema.fields[*pos];
                let extra = !f.ext_before_validate.is_empty()
                    || !f.ext_after_validate.is_empty()
                    || self.listened(&table, "onbeforevalidateevent", Some(&f.name))?
                    || self.listened(&table, "onaftervalidateevent", Some(&f.name))?;
                beyond_pin |= extra;
                seen |= f.on_validate.is_some() || f.relation || extra;
            }
            if seen && beyond_pin {
                al_builtins::assumptions::assume(
                    al_builtins::assumptions::Assumption::NewLineStampsAllBeforeValidating,
                );
            }
        }
        if order == StampOrder::PrimaryKey {
            let key = &table.keys[0];
            stamped.sort_by_key(|(pos, _)| key.iter().position(|k| k == pos).unwrap_or(usize::MAX));
        }
        for (pos, v) in &stamped {
            rec.borrow_mut().fields[*pos] = v.clone();
        }
        if validate {
            let top_level = st.borrow().host.is_none();
            for (pos, v) in stamped {
                // A list that opens on its new line with a filter value its table relation does not find raises nothing on BC (a
                // where(field()) relation to a two-field key whose row is there for another template only: pages/lt-y72-page-probes/
                // corpus:"LT Y72 Caption Relation Where" Caption_WhereField_BatchNotInTemplate, `line` blank); whether the relation is checked
                // without its where() or not at all is not pinned.
                if top_level
                    && matches!(
                        self.validate_relation(&rec, &table, pos, v.clone(), None),
                        Err(Signal::Error(_))
                    )
                {
                    return unsupported(
                        "the new line of a list whose filter value its table relation does not find (whether the relation is checked is not pinned)",
                    );
                }
                self.ret_used = false;
                self.platform_validate(crate::records::ValidateSite::PartLink, &rec, pos, v)?;
            }
        }
        Ok(())
    }

    /// The first validation of a part's link value raised an error as the host opened. An `Error(...)` is swallowed: the line is put
    /// back as stamped, OnNewRecord and OnAfterGetCurrRecord run once on it and the open goes on
    /// (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_KeyValidateErrors `open = ok`,
    /// `log-open = T.Doc.V(H1 x= ln=0) V.NEW(H1 0 x= 0 below=Yes)
    /// V.AGCR(H1 0 a=0 x=H1 0)`; corpus:"LT QJ Part Propagation Tests"/QT_ValPartPlain_Empty_Last_KeyValidateErrors;
    /// corpus:"PGA LV Link Validate Hosts"/CardBoth_EmptyLines_LinkValidateFails and the CardSplit_, CardDelayed_ and
    /// ListPlusBoth_ tests beside it). The part then shows no row (`part_call_after_link_validate_failed`).
    ///
    /// Every answer is marked: the pins hold for a few hosts and calls, the other shapes are the cells of
    /// `Assumption::PartLinkErrorSwallowed`. The shapes BC answers in another way, or that no cell measures, are refused; the
    /// text names the fact.
    pub(super) fn part_open_link_validate_failed(
        &mut self,
        st: &St,
        e: Box<al_builtins::native::AlError>,
        first: bool,
    ) -> Result<(), Signal> {
        if !first || !self.part_open_running {
            return Err(Signal::Error(e));
        }
        let Some((host, control)) = st.borrow().host.as_ref().and_then(|(h, c)| Some((h.upgrade()?, *c))) else {
            return Err(Signal::Error(e));
        };
        if let Some(fact) = self.unmeasured_link_error(&host, control, &e) {
            return unsupported(format!(
                "a part's link value failed its validation as the host opened, {fact} (not pinned)"
            ));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PartLinkErrorSwallowed);
        // What an earlier link value's OnValidate assigned is gone too: only the stamp is left.
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        rec.borrow_mut().fields = self.initial_fields(table);
        self.stamp_from_filters(st, false)?;
        let went_on = self.part_trigger_and_event(st, "onnewrecord", "onnewrecordevent", Some(true))?;
        if went_on {
            self.set_xrec(st);
            self.part_trigger_and_event(st, "onaftergetcurrrecord", "onaftergetcurrrecordevent", None)?;
        }
        // What GetLastErrorText reads after the swallowed error is not pinned.
        self.last_error = al_builtins::native::unpinned_error();
        st.borrow_mut().link_failed_on = Some(self.row_key(&self.page_rec(&host))?);
        Ok(())
    }

    /// The fact of the open of `host` and of the link error `e` that keeps BC from swallowing the error, or that no cell measures
    /// (`part_open_link_validate_failed`).
    fn unmeasured_link_error(
        &self,
        host: &St,
        control: usize,
        e: &al_builtins::native::AlError,
    ) -> Option<&'static str> {
        use al_ir::PageType::{Card, Document, List, ListPlus, StandardDialog, Worksheet};
        let engine = self.engine();
        let controls = &page_of(&engine, host).controls;
        let h = host.borrow();
        let page_type = engine.object_facts[h.object as usize].page_type.as_ref();
        if !matches!(
            page_type,
            Some(Card | Document | List | ListPlus | StandardDialog | Worksheet)
        ) {
            Some("on a host of a page type whose sequence differs or is not measured")
        } else if h.lookup {
            // BC raises the error to the caller of RunModal.
            Some("on a host opened for lookup")
        } else if controls[control].factbox {
            // BC does not validate the link value of an empty part there.
            Some("in the FactBoxes area")
        } else if (controls.iter().enumerate()).any(|(i, c)| i != control && c.kind == ir::ControlKind::Part) {
            // BC runs the new line of an empty part beside it less often, and that part takes no new line either.
            Some("beside another part")
        } else if h.cursor != Cursor::Row || h.draft {
            Some("on a host that shows no stored row")
        } else if !raised_by_error_statement(e) {
            Some("with an error other than Error(...)")
        } else {
            None
        }
    }

    /// Runs trigger `name` of a part whose link value failed and then its page event. `false`: one of them raised an `Error(...)`,
    /// which BC swallows too; nothing runs after it.
    fn part_trigger_and_event(
        &mut self,
        st: &St,
        name: &str,
        event: &str,
        below: Option<bool>,
    ) -> Result<bool, Signal> {
        let args = below.map(Value::Boolean).into_iter().collect();
        let ran = self.page_trigger(st, name, args);
        if !Self::part_trigger_went_on(ran)? {
            return Ok(false);
        }
        let heard = self.page_event(st, event, None, below);
        Self::part_trigger_went_on(heard)
    }

    /// Reads part `child`, whose link value failed its validation as `host` opened, again. BC runs and reads nothing while the
    /// host stays on its row and the link values stay the same, also for CurrPage.Update, CurrPage.SaveRecord and an update of
    /// the part itself (`Assumption::PartLinkErrorSwallowed`, marked at the open); anything else is refused.
    pub(in crate::pages) fn read_part_after_link_validate_failed(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
    ) -> Result<(), Signal> {
        let on_row = host.borrow().cursor == Cursor::Row && !host.borrow().draft;
        let key = self.row_key(&self.page_rec(host))?;
        let same_row = (child.borrow().link_failed_on.as_deref()).is_some_and(|failed| Self::same_values(failed, &key));
        if on_row && same_row {
            let engine = self.engine();
            if let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() {
                let (fresh, fields) = self.link_filters(host, control, child, link)?;
                if Self::holds_link_filters(&self.page_rec(child), &fresh, &fields) {
                    return Ok(());
                }
            }
        }
        unsupported(
            "a part read again for another row of the host or another link value after its link value failed its validation as the host opened (not pinned)",
        )
    }

    /// Whether a trigger or a page event subscriber of a part whose link value failed ran to its end.
    fn part_trigger_went_on<T>(ran: Result<T, Signal>) -> Result<bool, Signal> {
        match ran {
            Ok(_) => Ok(true),
            Err(Signal::Error(e)) if raised_by_error_statement(&e) => Ok(false),
            Err(Signal::Error(_)) => unsupported(
                "a trigger of a part failed with an error other than Error(...) after the part's link value failed its validation as the host opened (not pinned)",
            ),
            Err(other) => Err(other),
        }
    }

    /// `stamp_from_filters` with validation, the validate triggers seeing `before` as xRec: a part's blank line that held no row
    /// validates its link value with a blank xRec, not with the line as stamped (pages/parts/
    /// corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last `log-openedit` and `log-last`: `T.Doc.V(H1 x= ln=0)`, corpus:"LT QJ Part Propagation Tests"/QT_ValPartDelayed_Empty_Last
    /// QT_ValPartDelayed_, corpus:"LT QJ Part Propagation Tests"/QT_ValPartPlain_Empty_Last QT_ValPartPlain_; corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_New_ThenType `log-new`). Callers use it only when
    /// `before` is the table's blank record; with another held row the xRec is not pinned and the line as stamped stays.
    pub(in crate::pages) fn stamp_from_filters_seen_as(&mut self, st: &St, before: Vec<Value>) -> Result<(), Signal> {
        self.stamp_from_filters_seen_as_in(st, before, StampOrder::FieldNo)
    }

    /// `stamp_from_filters_seen_as`, the values validated in `order`.
    pub(in crate::pages) fn stamp_from_filters_seen_as_in(
        &mut self,
        st: &St,
        before: Vec<Value>,
        order: StampOrder,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let handle = Rc::as_ptr(&rec) as usize;
        if self.validating.iter().any(|(h, _)| *h == handle) {
            return self.stamp_from_filters_in(st, true, order);
        }
        self.validating.push((handle, (before, None)));
        self.stamp_validating.push(handle);
        let r = self.stamp_from_filters_in(st, true, order);
        self.stamp_validating.retain(|h| *h != handle);
        self.validating.retain(|(h, _)| *h != handle);
        r
    }

    /// The xRec a part's blank line validates its link value with: `held` when it is the table's blank record (the part held
    /// no row), else `None` (see `stamp_from_filters_seen_as`).
    pub(in crate::pages) fn blank_held_xrec(&mut self, st: &St, held: &[Value]) -> Option<Vec<Value>> {
        let table = self.page_rec(st).borrow().table as usize;
        let fresh = self.initial_fields(table);
        Self::same_values(held, &fresh).then_some(fresh.into_vec())
    }

    /// AutoSplitKey: the last field of the primary key of a new line is numbered from its
    /// neighbours when it is saved (corpus:"ASK Tests",
    /// corpus:"ASK Range Tests"). Only the shapes the corpus pins are numbered; any
    /// other raises Signal::Unsupported.
    pub(in crate::pages) fn auto_split_key(&mut self, st: &St) -> Result<(), Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let on = engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("AutoSplitKey") && is_true(v));
        if !on {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let Some(&last) = table.keys[0].last() else {
            return Ok(());
        };
        let ty = table.fields[last].ty.clone();
        if !matches!(ty, RtType::Integer | RtType::BigInteger | RtType::Decimal) {
            return unsupported(format!("AutoSplitKey on a key field of type {}", ty.describe()));
        }
        let dec = |v: &Value| match v {
            Value::Integer(i) => Some(rust_decimal::Decimal::from(*i)),
            Value::BigInteger(i) => Some(rust_decimal::Decimal::from(*i)),
            Value::Decimal(d) => Some(*d),
            _ => None,
        };
        // A key the test typed stays; the number is assigned to an unset one.
        let current = rec.borrow().fields[last].clone();
        if dec(&current).is_none_or(|d| !d.is_zero()) {
            return Ok(());
        }
        // A part read in another order: `split_key_view.rs` owns the pinned shapes.
        let in_view = Self::reads_in_view_order(&rec);
        if in_view && !self.auto_split_part_pinned(st, &rec)? {
            return unsupported("AutoSplitKey on a part that is not read in primary key order");
        }
        let burned = st.borrow().split_burned;
        let lower = st
            .borrow()
            .lower_key
            .as_ref()
            .and_then(|k| k.get(table.keys[0].len() - 1))
            .and_then(dec);
        // The next line after the lower one in the part's view, within the same leading key.
        let upper = match lower {
            None => None,
            Some(_) if in_view => {
                let key = st.borrow().lower_key.clone().unwrap_or_default();
                self.split_view_upper(st, &rec, &key)?
            }
            Some(l) => {
                let probe = Rc::new(RefCell::new(rec.borrow().clone()));
                {
                    let fields = rec.borrow().fields.clone();
                    let mut p = probe.borrow_mut();
                    for &k in &table.keys[0][..table.keys[0].len() - 1] {
                        p.filters.push(al_builtins::filter::FieldFilter {
                            typed_equal_ends: false,
                            lang: al_builtins::filter::filter_language(),
                            field: k,
                            expr: al_builtins::filter::FilterExpr::Range(
                                Some(fields[k].clone()),
                                Some(fields[k].clone()),
                            ),
                            group: 99,
                        });
                    }
                    let lv = ops::convert(Value::Decimal(l), &ty)?;
                    p.filters.push(al_builtins::filter::FieldFilter {
                        typed_equal_ends: false,
                        lang: al_builtins::filter::filter_language(),
                        field: last,
                        expr: al_builtins::filter::FilterExpr::Gt(lv),
                        group: 99,
                    });
                }
                self.ret_used = true;
                if matches!(
                    self.record_op(RecordOp::FindFirst, &probe, &mut [])?,
                    Value::Boolean(true)
                ) {
                    dec(&probe.borrow().fields[last])
                } else {
                    None
                }
            }
        };
        use rust_decimal::Decimal as D;
        let step = D::from(10000);
        let is_decimal = matches!(ty, RtType::Decimal);
        let starts_low = {
            let s = st.borrow();
            s.split_starts_low && (s.host.is_none() || s.placeholder_line)
        };
        if in_view {
            return self.split_in_view_number(st, &rec, &ty, lower, upper, burned || starts_low);
        }
        let number = match (lower, upper) {
            // The blank line of a top-level list that took key filter values, typed without New(), starts at 10000
            // (corpus:"LT PnG Refresh"/QL_Jnl_SheetFG2_DeleteNoUpdate_OnlyRow, corpus:"LT PnG Refresh"/QL_Jnl_SheetFG2_OpenOnNoRow),
            // and so does the placeholder line of an empty part (corpus:"LT New Line Stamps Filters" QP_TwoKeyLink_TypeFirst_BlankLine).
            (None, _) if starts_low && !burned => step,
            // An empty grid burns one interval on the blank placeholder row.
            (None, _) => D::from(20000),
            // Appended after the last line
            // (corpus:"Probe ASK More Shapes"/TestPage_New_AppendAfterASingleLine_NegativeZeroAndPositive,
            // corpus:"ASK Range Tests"): last + 10000. After a negative
            // line the corpus pins exactly these values; the rule behind them is not known, so
            // any other negative last line is refused.
            (Some(l), None) if l >= D::ZERO && burned => l + step + step,
            (Some(_), _) if burned => {
                return unsupported(
                    "AutoSplitKey of a line started from the placeholder line below a negative line or above another line (not pinned)",
                );
            }
            (Some(l), None) if l >= D::ZERO => l + step,
            (Some(l), None)
                if !is_decimal && [-30000, -20000, -10000, -5, -1].contains(&ToPrimitive::to_i64(&l).unwrap_or(0)) =>
            {
                D::from(match ToPrimitive::to_i64(&l).unwrap_or(0) {
                    -30000 => -22500,
                    -20000 => -15000,
                    -10000 => -6667,
                    -5 => -4,
                    _ => 1,
                })
            }
            // Between two lines (testpage/TestPageAutoSplitKeyMoreShapes.al:119-166 and
            // :186-205 for Decimal; corpus:"ASK Range Tests" for the cap): the
            // lower line plus half the gap, at most 10000. A gap that crosses zero gives one less
            // (the number zero is reserved: -10000 and 10000 give -1, -1 and 1 give -0.5), and a
            // result that lands on zero by the cap goes to 1. No whole number between two adjacent
            // lines raises "The line cannot be split." (code TestWrapped).
            (Some(l), Some(u)) if u > l => {
                let crossing = l < D::ZERO && u > D::ZERO;
                let gap = if crossing { u - l - D::ONE } else { u - l };
                let mut half = gap / D::from(2);
                if !is_decimal {
                    half = half.trunc();
                    if half < D::ONE {
                        return Err(error_code("The line cannot be split.", "TestWrapped"));
                    }
                }
                let mut n = l + half.min(step);
                if n.is_zero() {
                    if is_decimal {
                        return unsupported("AutoSplitKey landing on zero in a Decimal key (not pinned)");
                    }
                    n = D::ONE;
                }
                n
            }
            (l, u) => {
                return unsupported(format!(
                    "AutoSplitKey between {l} and {u} (the corpus does not pin it)",
                    l = l.describe(),
                    u = u.describe()
                ));
            }
        };
        rec.borrow_mut().fields[last] = ops::convert(Value::Decimal(number), &ty)?;
        Ok(())
    }
}

/// The order the stamped filter values are validated in.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(in crate::pages) enum StampOrder {
    /// Field number order: a part's link values (`stamp_from_filters`).
    FieldNo,
    /// Primary key order: the open of a top-level page over an empty view (`empty_view_open.rs`; corpus PR 1873,
    /// EmptyLookupValidate.al:1432 RunModal0_Rev_Empty_DocTypeThenNoFg0, key "No.", "Doc Type": `T.RVNo` before `T.RVDT`;
    /// :1539 RunModal0_Rev_Empty_Both_NoFails: a failing "No." validates no later key field).
    PrimaryKey,
}

/// Whether `e` was raised by an `Error(...)` statement, in any of its forms and at any depth.
fn raised_by_error_statement(e: &al_builtins::native::AlError) -> bool {
    e.raised_by.call.is_some_and(|id| id.name().starts_with("Dialog.Error"))
}

/// A call `name` on a part whose link value failed its validation as the host opened (`part_open_link_validate_failed`):
/// Last() answers No and runs nothing (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_KeyValidateErrors
/// `last = ok No`, `log-last` empty), and so do First, Next and Previous (`Assumption::PartLinkErrorSwallowed`, marked at the
/// open); any other call is refused.
pub(in crate::pages) fn part_call_after_link_validate_failed(name: PageMethod) -> Result<Value, Signal> {
    if matches!(
        name,
        PageMethod::Last | PageMethod::First | PageMethod::Next | PageMethod::Previous
    ) {
        return Ok(Value::Boolean(false));
    }
    unsupported(format!(
        "TestPart.{name} on a part whose link value failed its validation as the host opened (not pinned)"
    ))
}

/// A test call `name` on a control of `page` while its link value, or the one of a part on it, failed its validation as the host
/// opened. A write to the part raises TestRowNotFound (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_KeyValidateErrors
/// `type|text = The row does not exist on the TestPage.`, `type|code = TestRowNotFound`, nothing logged or stored;
/// corpus:"LT QJ Part Propagation Tests"/QT_ValPartPlain_Empty_Last_KeyValidateErrors); any other call on it is refused, and so is
/// Editable of a field of the host, which BC answers with No (the probe of `Assumption::PartLinkErrorSwallowed`).
pub(in crate::pages) fn control_call_after_link_validate_failed(page: &St, name: PageMethod) -> Result<(), Signal> {
    let page = page.borrow();
    if page.link_failed_on.is_some() {
        if name == PageMethod::SetValue {
            return Err(row_not_found());
        }
        return unsupported(format!(
            "TestField.{name} on a part whose link value failed its validation as the host opened (not pinned)"
        ));
    }
    if name == PageMethod::Editable
        && page
            .parts
            .iter()
            .any(|(_, part)| part.borrow().link_failed_on.is_some())
    {
        return unsupported(
            "TestField.Editable on a host after the link value of its part failed its validation as the host opened (not pinned)",
        );
    }
    Ok(())
}
