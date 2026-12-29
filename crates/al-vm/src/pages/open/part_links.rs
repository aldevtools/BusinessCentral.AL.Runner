use super::super::part_held_row::HeldXRec;
use super::*;
use al_builtins::page_op::PageMethod;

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
        self.split_lines_at_landing(st)?;
        let fresh = self.initial_fields(table);
        rec.borrow_mut().fields = fresh;
        {
            let mut s = st.borrow_mut();
            s.placeholder_line = true;
            s.cursor = Cursor::NewLine;
            s.draft = true;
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
        let held = self.held_row_on_blank_landing(st)?;
        st.borrow_mut().empty_part_xrec = Some(held.clone());
        // A value typed on this blank line without New() is stored with the first AutoSplitKey number, 10000
        // (corpus:"LT New Line Stamps Filters" QP_TwoKeyLink_TypeFirst_BlankLine `db.first =
        // Order|H1|10000|...`); a line New() starts from it burns one interval (20000: QP_TwoKeyLink_TypeFirst_NewLine,
        // PartLineBeforeHostKey.al:1119 PartLine_EnteredAfterHostKey_Baseline). `auto_split_key` reads it on the placeholder line only.
        st.borrow_mut().split.pin_blank_of_empty_list();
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
                self.held_into_xrec(st, &held);
            } else {
                // The second run sees the table's blank record as xRec, not the line as stamped (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last
                // QT_ValPartSplit_Empty_Last `log-openedit`: the second `V.NEW(H1 0 x= 0 below=Yes)`).
                self.held_into_xrec(st, &HeldXRec::read(table_blank.to_vec()));
            }
            if validate {
                // Each run starts from a fresh record: an OnValidate of a link field that appends to another field leaves
                // one entry, not two (corpus:"LT New Line Stamps Filters" QP_TwoKeyLink_TypeFirst_BlankLine
                // `draft = Order|H1|type:no=[H1];no:type=[Order];` after the host's GoToKey).
                let rec = self.page_rec(st);
                let table = rec.borrow().table as usize;
                let fresh = self.initial_fields(table);
                rec.borrow_mut().fields = fresh;
                let stamped = if host_blank_on_open {
                    self.stamp_from_filters(st, false)
                } else {
                    self.stamp_links_on_blank_line(st, Some(&held))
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

    /// The values `stamp_from_filters` puts on a fresh buffer of page `st`, in field order, and whether the page sets
    /// PopulateAllFields: each field whose combined filter is a single value, when the field is part of the primary key or
    /// the page sets PopulateAllFields.
    pub(in crate::pages) fn filter_stamps(&mut self, st: &St) -> Result<(bool, Vec<(usize, Value)>), Signal> {
        let rec = self.page_rec(st);
        self.filter_stamps_on(st, &rec)
    }

    /// `filter_stamps` from the filters of `rec`: the record of page `st`, or a copy of it with only the filters that count.
    pub(in crate::pages) fn filter_stamps_on(
        &mut self,
        st: &St,
        rec: &Rec,
    ) -> Result<(bool, Vec<(usize, Value)>), Signal> {
        let object = st.borrow().object as usize;
        let populate_all = self.engine().program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("PopulateAllFields") && is_true(v));
        Self::mark_handed_view_read(&self.page_rec(st));
        let table = self.table(rec)?;
        let mut stamped: Vec<(usize, Value)> = Vec::new();
        for pos in 0..table.fields.len() {
            if !(populate_all || table.keys[0].contains(&pos)) {
                continue;
            }
            let Some((v, several)) = Self::single_filter_value(rec, pos) else {
                continue;
            };
            if several {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewRowEqualFiltersSeveralGroups);
            }
            stamped.push((pos, v));
        }
        Ok((populate_all, stamped))
    }

    /// The single value the combined filter of field `pos` of `rec` names, and whether several filters name it.
    /// The combined filter of a field is the intersection of its filters, in every filter group: several
    /// that all name the same value are that single value (Payment Journal: the record the page was run
    /// with carries the batch in group 0 and `OpenJnl` sets it again in group 2; Microsoft's Incom. Doc.
    /// Attach. FactBox tests, unprobed, docs/probes-needed.md).
    pub(in crate::pages) fn single_filter_value(rec: &Rec, pos: usize) -> Option<(Value, bool)> {
        let rec = rec.borrow();
        let mut values = rec.filters.iter().filter(|f| f.field == pos).map(|f| match &f.expr {
            al_builtins::filter::FilterExpr::Eq(v) => Some(v),
            al_builtins::filter::FilterExpr::Range(Some(a), Some(b)) if ops::compare(a, b).is_ok_and(|o| o.is_eq()) => {
                Some(a)
            }
            _ => None,
        });
        let first = values.next()??;
        let mut several = false;
        for v in values {
            if !v.is_some_and(|w| ops::compare(first, w).is_ok_and(|c| c.is_eq())) {
                return None;
            }
            several = true;
        }
        Some((first.clone(), several))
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

    /// The first validation of a part's link value raised an error as the host opened: the error is swallowed, OnNewRecord and
    /// OnAfterGetCurrRecord run once on the line as stamped and the part runs nothing more; the open goes on (pages/
    /// corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_KeyValidateErrors `open = ok`, `log-open =
    /// T.Doc.V(H1 x= ln=0) V.NEW(H1 0 x= 0 below=Yes) V.AGCR(H1 0 a=0 x=H1 0)`; corpus:"LT QJ Part Propagation Tests"/QT_ValPartPlain_Empty_Last_KeyValidateErrors QT_ValPartPlain_). The part then answers
    /// Last() with No and runs nothing, and a write raises TestRowNotFound (`last = ok No`, `log-last` empty, `type|code =
    /// TestRowNotFound`). Pinned for a part with AutoSplitKey and DelayedInsert and for one with neither, on the first validation
    /// of a host's open; an error elsewhere, or on another part shape, is raised as before.
    pub(super) fn part_open_link_validate_failed(
        &mut self,
        st: &St,
        e: Box<al_builtins::native::AlError>,
        first: bool,
    ) -> Result<(), Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let on = |name: &str| {
            engine.program.objects[object]
                .properties
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case(name) && is_true(v))
        };
        let shape_pinned = on("AutoSplitKey") == on("DelayedInsert");
        let host_document = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, _)| h.upgrade())
            .is_some_and(|h| {
                self.engine.object_facts[h.borrow().object as usize].page_type == Some(al_ir::PageType::Document)
            });
        if !first || !self.part_open_running || !shape_pinned || !host_document {
            if !first || !self.part_open_running {
                return Err(Signal::Error(e));
            }
            return unsupported(
                "a part's link value failed its validation as the host opened, on a part with only one of AutoSplitKey and DelayedInsert or another host than a Document page (not pinned)",
            );
        }
        self.page_trigger(st, "onnewrecord", vec![Value::Boolean(true)])?;
        self.page_event(st, "onnewrecordevent", None, Some(true))?;
        self.set_xrec(st);
        self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
        self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        // What GetLastErrorText reads after the swallowed error is not pinned.
        self.last_error = al_builtins::native::unpinned_error();
        st.borrow_mut().link_validate_failed = true;
        Ok(())
    }

    /// `stamp_from_filters` with validation, the validate triggers seeing `before` as xRec: a part's blank line that held no row
    /// validates its link value with a blank xRec, not with the line as stamped (pages/parts/
    /// corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last `log-openedit` and `log-last`: `T.Doc.V(H1 x= ln=0)`, corpus:"LT QJ Part Propagation Tests"/QT_ValPartDelayed_Empty_Last
    /// QT_ValPartDelayed_, corpus:"LT QJ Part Propagation Tests"/QT_ValPartPlain_Empty_Last QT_ValPartPlain_; corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_New_ThenType `log-new`). Callers use it only when
    /// `before` is the table's blank record; `stamp_links_on_blank_line` (`part_held_row.rs`) says when a part's line takes another held row,
    /// `assumed`.
    pub(in crate::pages) fn stamp_from_filters_seen_as(
        &mut self,
        st: &St,
        before: Vec<Value>,
        assumed: bool,
    ) -> Result<(), Signal> {
        self.stamp_from_filters_seen_as_in(st, before, StampOrder::FieldNo, assumed)
    }

    /// `stamp_from_filters_seen_as`, the values validated in `order`.
    pub(in crate::pages) fn stamp_from_filters_seen_as_in(
        &mut self,
        st: &St,
        before: Vec<Value>,
        order: StampOrder,
        assumed: bool,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let handle = Rc::as_ptr(&rec) as usize;
        if self.validating.iter().any(|(h, _)| *h == handle) {
            return self.stamp_from_filters_in(st, true, order);
        }
        self.validating.push((handle, (before, None)));
        self.stamp_validating.push((handle, assumed));
        let r = self.stamp_from_filters_in(st, true, order);
        self.stamp_validating.retain(|(h, _)| *h != handle);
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

/// A call `name` on a part whose link value failed its validation as the host opened (`part_open_link_validate_failed`):
/// Last() answers No and runs nothing (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_KeyValidateErrors
/// `last = ok No`, `log-last` empty); any other call is refused.
pub(in crate::pages) fn part_call_after_link_validate_failed(name: PageMethod) -> Result<Value, Signal> {
    if name == PageMethod::Last {
        return Ok(Value::Boolean(false));
    }
    unsupported(format!(
        "TestPart.{name} on a part whose link value failed its validation as the host opened (not pinned)"
    ))
}
