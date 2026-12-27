//! Table element passes of an export: the row loop, key snapshots, link filters.

use super::held_row::OncePass;
use super::linked_rows::Taken;
use super::*;
use crate::records::XP_ROW_AFTER_BREAK;
use crate::records::write_call_xrec::note_buffer_read;
use al_builtins::assumptions::{Assumption, assume};
use std::ops::ControlFlow;

impl Session {
    /// One element per row of the table element, in the order of the table view (primary key
    /// order by default), after the table view and the link to the record above
    /// (corpus:"Test XmlPort Advanced"/XmlPort_NestedTableElements_ExportIncludesChildRecordsAndAttribute).
    /// The elements are pushed to `out` as they are written: an export that an error ends keeps them. `Break` tells the caller
    /// that OnPreXmlItem did that ([`break_ends_parent`]).
    pub(super) fn xp_export_table(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        out: &mut Vec<Elem>,
    ) -> Result<ControlFlow<()>, Signal> {
        let unlinked = unlinked_below_table(schema, node);
        if unlinked {
            self.xp_unlinked_pass_start(inst, schema, node)?;
        }
        self.xp_pass_start(inst, schema, node)?;
        // A linked element is filtered to its parent's row before OnPreXmlItem: it counts the parent's rows only
        // (corpus:"LT XmlPort Trigger Flow"/Export_TriggerOrder_ParentWithNestedChild `Chi.PreXmlItem count=2`, then `count=1`).
        self.xp_link_filter(inst, schema, node)?;
        // A Break in OnPreXmlItem leaves the element without rows and without the empty pass (P112_Export_Break, preItem1); a Quit
        // leaves what was written so far.
        let pre = self.xp_site(inst, schema, node, "onprexmlitem");
        if unlinked && pre.is_ok() {
            self.xp_unlinked_pre_trigger_end(inst, schema, node)?;
        }
        let flow = match pre {
            Ok(Some(Flow::Break)) => ControlFlow::Break(()),
            Err(Signal::Exit(None)) if Self::xp_quit(inst) => ControlFlow::Continue(()),
            other => {
                other?;
                self.xp_export_table_pass(inst, schema, node, out)?;
                ControlFlow::Continue(())
            }
        };
        if unlinked {
            self.xp_unlinked_pass_end(inst, schema, node)?;
        }
        Ok(flow)
    }

    /// The start of a pass of table element `node` without LinkTable right below another table element (writer TU's branch
    /// al-runtime-rs-staging-tu, corpus:"LT QR XP Container Tests" TU_NestedReal_ItemFilterFirstPass `pre item f= at=12` at the second
    /// line after the first pass set a filter, TU_NestedTemp_TwoTwoTwoFiltered; former assumption `xmlport-nested-unlinked` (pinned on corpus master since bump 1030)): a later
    /// pass starts without the filters an earlier pass left, and the record keeps its row. Pinned only when nothing changed
    /// the record's filters or key between the passes and the key is the one of the first pass; filters of a SourceTableView,
    /// a filter group or marks, and filters of the code's own at the first pass, are not pinned.
    pub(super) fn xp_unlinked_pass_start(&mut self, inst: &Inst, schema: &Schema, node: usize) -> Result<(), Signal> {
        let n = schema.node(node);
        let rec = self.xp_record(inst, n)?;
        let addr = Rc::as_ptr(inst) as usize;
        let refuse = |what: &str| unlinked_refusal(&n.name, what);
        let now = UnlinkedPass::of(&rec.borrow());
        if rec.borrow().marked_only || now.filter_group != 0 {
            return refuse("marks or a filter group");
        }
        match self
            .xp_unlinked_passes
            .iter_mut()
            .find(|(a, i, _)| *a == addr && *i == node)
        {
            None => {
                // The filters of the element's own SourceTableView are no filters of the code's own
                // (corpus:"LT Y72 XP EInvoice Shapes" TableContainer_ItemAndPrice, _BreakAndSkipInInnerTable: the
                // InvoiceLine element over Integer with `where(Number = filter(1 ..))` below the root table element, one pass).
                // A later pass with a SourceTableView starts from the view again (below).
                if rec.borrow().filters.iter().any(|f| f.group != XP_VIEW_GROUP) {
                    return refuse("filters");
                }
                self.xp_unlinked_passes.push((addr, node, now));
            }
            Some((_, _, last)) => {
                if last.filters != now.filters {
                    return refuse("filters set between two passes");
                }
                if n.source_view.is_some() {
                    // With a SourceTableView every pass starts from the view alone, as the first pass did: its filters, its key,
                    // ascending, whatever OnPreXmlItem of an earlier pass set: a filter at every pass or at the first only, a
                    // SetCurrentKey, Ascending(false) or a Reset (corpus branch al-runtime-rs-staging-r6924x, corpus PR 1144,
                    // corpus:"LT R6924x Nested View Tests" NestedView_Export_NoCode, _FilterEachPass, _FilterFirstPass,
                    // _KeyFirstPass, _DescendingFirstPass, _ResetFirstPass, IntegerView_Export_OneEachPass, _GrowEachPass: `pre h2 f=
                    // n=4 k=Kind a=Yes` at every later pass). Pinned for a view with a sorting and no ORDER, on the first export of
                    // the instance (a later export keeps the record's key, `xp_apply_source_views`).
                    let view = crate::views::view_clauses(n.source_view.as_deref().unwrap_or(""));
                    let again = inst.borrow().xp_text.iter().any(|(k, _)| *k == XP_EXPORTED);
                    // With an ORDER instead of a sorting it is measured for passes that change nothing on the record.
                    let ordered = last.start.reads_as(&rec.borrow()) && order_gives_key(schema, node, &rec.borrow());
                    if ordered {
                        assume(Assumption::GroupOneFilterFormsOtherVariable);
                    } else if !view.sorting || view.order || again {
                        return refuse(
                            "a SourceTableView without a sorting, with an ORDER, or on a later export of the instance",
                        );
                    }
                    if last.end_key.as_ref() != Some(&now.first_key) {
                        return refuse("a key or direction set between two passes");
                    }
                    last.start.clone().restore(&mut rec.borrow_mut());
                    return Ok(());
                }
                if last.first_key != now.first_key {
                    // Set in OnPreXmlItem, the cells are a database element with no table element below it.
                    let unmeasured = last.set_in_trigger && (rec.borrow().temporary || table_below(schema, node));
                    // The primary key, ascending, comes back when a trigger of an earlier pass changed it, in the rows
                    // (corpus-pr2583:"REC FG1 R9 Moved Row Tests" SecondPass_*) or in OnPreXmlItem, also with a Break there
                    // (corpus-pr2583:"REC FG1 R10 Element Row Tests" Break_*). Changed between two passes it is not measured.
                    if unmeasured || last.end_key.as_ref() != Some(&now.first_key) || !last.start.primary_ascending() {
                        return refuse("a key or direction other than at the first pass");
                    }
                    assume(Assumption::GroupOneFilterFormsOtherVariable);
                    last.start.clone().restore(&mut rec.borrow_mut());
                    last.restored = true;
                }
                // Pinned by corpus:"LT QR XP Container Tests" TU_NestedReal_ItemFilterFirstPass, TU_NestedReal_SlotNoFilter, TU_NestedTemp_TwoTwoNoneFiltered (was assumption `xmlport-nested-unlinked`).
                if n.source_view.is_some() || rec.borrow().filters.iter().any(|f| f.group == XP_VIEW_GROUP) {
                    return refuse("a SourceTableView");
                }
                rec.borrow_mut().filters.clear();
            }
        }
        Ok(())
    }

    /// After OnPreXmlItem of a pass of table element `node` (`xp_unlinked_pass_start`). The cells of
    /// corpus-pr2583:"REC FG1 R10 Element Row Tests" set a key there in one pass only: set again after an earlier pass's key was
    /// taken back, it is not measured.
    fn xp_unlinked_pre_trigger_end(&mut self, inst: &Inst, schema: &Schema, node: usize) -> Result<(), Signal> {
        let n = schema.node(node);
        let rec = self.xp_record(inst, n)?;
        let addr = Rc::as_ptr(inst) as usize;
        let now = UnlinkedPass::of(&rec.borrow());
        if let Some((_, _, last)) = self
            .xp_unlinked_passes
            .iter_mut()
            .find(|(a, i, _)| *a == addr && *i == node)
        {
            last.set_in_trigger = last.first_key != now.first_key;
            if last.restored && last.set_in_trigger {
                return unlinked_refusal(&n.name, "a key or direction other than at the first pass");
            }
        }
        Ok(())
    }

    /// The end of a pass of table element `node` (`xp_unlinked_pass_start`).
    pub(super) fn xp_unlinked_pass_end(&mut self, inst: &Inst, schema: &Schema, node: usize) -> Result<(), Signal> {
        let rec = self.xp_record(inst, schema.node(node))?;
        let addr = Rc::as_ptr(inst) as usize;
        let now = UnlinkedPass::of(&rec.borrow());
        if let Some((_, _, last)) = self
            .xp_unlinked_passes
            .iter_mut()
            .find(|(a, i, _)| *a == addr && *i == node)
        {
            last.filters = now.filters;
            last.filter_group = now.filter_group;
            last.end_key = Some(now.first_key);
        }
        Ok(())
    }

    /// The rows of a pass of table element `node`, after its OnPreXmlItem (`xp_export_table`).
    fn xp_export_table_pass(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        out: &mut Vec<Elem>,
    ) -> Result<(), Signal> {
        let n = schema.node(node);
        let mut rows = Vec::new();
        // MaxOccurs = Once keeps the first row and below tells two, three and more rows apart: four are enough to read, which
        // also ends the read of an Integer root over `Number = filter(1 ..)` (xmlports/shapes-properties/Y17XmlPortNamespaces.al).
        // The Integer table holds two billion rows, and its element ends at a Break of OnAfterGetRecord (corpus:"LT Y72 XP EInvoice Shapes"
        // `subloop`, `Number = filter(1 ..)`): its rows are read one at a time, as the loop below needs them.
        let lazy = n.max_unbounded != Some(false) && self.xp_integer_table(inst, n)?;
        let cap = if n.max_unbounded == Some(false) {
            4
        } else if lazy {
            1
        } else {
            usize::MAX
        };
        self.xp_rows_upto(inst, schema, node, &mut rows, cap)?;
        // The table element of a `value_then_table_root` (plain_tree.rs) is pinned with one row (XpTextValueNestedTable.al:1535
        // XTT_RootTableValue_Export, :1559 XTT_RowDirect_Export, :1571 XTT_RootTableAfterOnly_Export).
        if rows.len() != 1 && n.parent.is_some_and(|p| value_then_table_root(schema, p)) {
            return unsupported(format!(
                "XmlPort export of table element {} after a text element right below the root table element, with no row or more than one (not pinned)",
                n.name
            ));
        }
        // LinkTable naming the table element right before it: the lines of the header element's record as its loop left it (the
        // last header) are written, and none without a header row (corpus:"LT R6924e Link Sibling Tests"/LinkSibling_Export_TwoHeaders
        // LinkSibling_Export_TwoHeaders, corpus:"LT R6924e Link Sibling Tests"/LinkSibling_Export_NoHeader). A header record whose link fields hold their initial
        // values cannot tell a header row with blank link values from no header row; with lines that match those values it is not
        // pinned.
        if !rows.is_empty() && link_sibling(schema, node) && self.xp_link_values_initial(inst, schema, node)? {
            return unsupported(format!(
                "XmlPort export of table element {} whose LinkTable is the table element before it, with that record's link fields blank and lines that match them (not pinned)",
                n.name
            ));
        }
        // MaxOccurs = Once writes the first row only (xmlports/shapes-properties/SgXmlPortOccurs.al:259 SG_OnceTemp_Export_TwoRowsEach,
        // :390 SG_OnceReal_Export `two`), with one OnAfterGetRecord (corpus:"LT QR XP Container Tests" TR_Booking_TwoReplyRows,
        // TS_Again_TrMember, TT_Confirm_Export_NoPreFilter), and reads the row after it (`held_row`).
        let rows_read = rows.len();
        let once = OncePass::of(schema, node, rows_read);
        let once_zero_root = once_zero_root(schema, node);
        root_lines::assume_min_once_line_source(schema, node)?;
        let mut flowed = false;
        let rec = self.xp_record(inst, n)?;
        if rows.is_empty() && !n.min_zero {
            if rec.borrow().unpinned_buffer == Some(XP_ROW_AFTER_BREAK) {
                return unsupported(format!(
                    "XmlPort export of a table element without rows that writes its record as it is: {XP_ROW_AFTER_BREAK}"
                ));
            }
            note_buffer_read(&rec, None);
        }
        // A table element without rows still passes its fields once, without a row: OnBeforePassField runs and no
        // OnAfterGetRecord (corpus:"LT P94 Xp Path"/Export_PathsNoRows). Unless it is optional, the element is written once with the
        // values of the record as it stands (corpus:"LT XpT Export Basic"/Export_StaticWithRecordNoRows,
        // Export_EmptyTable: 462 bytes, a row of `0`, empty text, `0.00`, `No`).
        if rows.is_empty() && !n.min_zero {
            let mut e = Elem::new(&doc_name(schema, node));
            let r = self.xp_export_content(inst, schema, node, &mut e);
            out.push(e);
            match r {
                Err(Signal::Exit(None)) if Self::xp_quit(inst) => return Ok(()),
                other => other?,
            }
        } else if rows.is_empty() && n.link_node.is_some() {
            // An optional linked element without rows passes no field (corpus:"LT XmlPort Trigger Flow"/Export_TriggerOrder_EmptyTables:
            // `Chi.PreXmlItem count=0` and no `Chi.Id.BeforePassField`).
        } else if rows.is_empty() && !n.parent.is_some_and(|p| schema.node(p).kind == ir::XmlNodeKind::Table) {
            // An optional element that is not linked and not below another table element runs no trigger of its nodes without rows:
            // only its OnPreXmlItem ran (corpus writer TT's branch al-runtime-rs-staging-tt, corpus:"LT QR XP Container Tests"
            // TT_Optional_Unlinked_NoRows: `pre opt;` and no `pass opt no;`; former assumption `xmlport-optional-no-rows` (pinned on corpus master since bump 1030)).
            // Pinned by corpus:"LT QR XP Container Tests" TT_Optional_Unlinked_NoRows (was assumption `xmlport-optional-no-rows`).
        } else if rows.is_empty() {
            // corpus:"LT P94 Xp Path"/Export_PathsNoRows pins the empty pass for an element that is not optional only; for an optional
            // element below another table element that is not linked, whether its fields are passed is not pinned.
            let passes = schema.children(node).into_iter().any(|c| {
                let k = schema.node(c);
                matches!(k.kind, ir::XmlNodeKind::Field | ir::XmlNodeKind::FieldAttr)
                    && k.trigger("onbeforepassfield").is_some()
            });
            if passes {
                return unsupported(
                    "XmlPort export of an optional table element without rows whose fields have OnBeforePassField (not pinned)",
                );
            }
        }
        let mut walk = self.xp_walk(&rec, rows, lazy)?;
        while let Some(rows) = &mut walk {
            self.xp_walk_at(&rec, rows)?;
            self.xp_calc_listed_fields(schema, node, &rec)?;
            // Skip leaves the row out, Break ends the rows; BreakUnbound ends the trigger and the row goes on (P112_Export_Skip,
            // _Break, _BreakUnbound at getRec2).
            let skipped = match self.xp_site(inst, schema, node, "onaftergetrecord") {
                Ok(Some(Flow::Break)) => {
                    flowed = true;
                    if let Some(pass) = once.as_ref().filter(|_| !once_zero_root) {
                        pass.broken(&rec)?;
                    }
                    break;
                }
                Ok(Some(Flow::Skip)) => true,
                // XpRootTableOnceZeroRows.al ROR_Quit_FirstRow: a Quit leaves the declaration alone, no OnPostXmlPort, no error.
                Err(Signal::Exit(None)) if Self::xp_quit(inst) => {
                    if once_zero_root {
                        assume_once_zero_rows(schema, node, rows_read, true);
                    }
                    return Ok(());
                }
                Err(e) => return Err(e),
                Ok(_) => false,
            };
            flowed |= skipped;
            if !skipped {
                let mut e = Elem::new(&doc_name(schema, node));
                let r = self.xp_export_content(inst, schema, node, &mut e);
                out.push(e);
                match r {
                    Err(Signal::Exit(None)) if Self::xp_quit(inst) => return Ok(()),
                    other => other?,
                }
                if Self::xp_quit(inst) {
                    return Ok(());
                }
            }
            if let Some(pass) = &once {
                // The root with MinOccurs = Zero has an assumption of its own (`assume_once_zero_rows`). It reads ahead the same way,
                // and sees the table and the record as the body left them (corpus PR 2016, XpRootTableOnceZeroRows.al
                // ROR_NoTrigger_ZeroToThreeRows, ROR_Skip_FirstRow, ROR_Write_*). A Break ends the read at the first row
                // (ROR_Break_FirstRow).
                if once_zero_root {
                    self.xp_step(&rec)?;
                } else {
                    self.xp_read_ahead(&rec, rows, pass, skipped)?;
                }
                break;
            }
            if !self.xp_walk_on(&rec, rows)? {
                break;
            }
        }
        if once_zero_root {
            assume_once_zero_rows(schema, node, rows_read, flowed);
        }
        Ok(())
    }

    /// The key each table element with LinkTable and no LinkFields below another table element has once the SourceTableViews are
    /// applied, before the first row of the export is read (`xp_pass_start`). Only the view's sorting (ascending; a later export on
    /// the same instance keeps the record's key, pinned only while it is the view's) or the primary key ascending without a
    /// sorting in the view is pinned (writer TU's branch
    /// al-runtime-rs-staging-tu, corpus:"LT QR XP Container Tests" TU_LinkedKey_NoChange `pre c1 [VERSION(1) SORTING(Field2)]` with
    /// `sorting(A)`, `pre d1 [VERSION(1) SORTING(Field1)]` without a view).
    pub(super) fn xp_pass_key_snapshots(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        view_keys: &[(usize, ViewKey)],
        linked: &[(usize, ViewStart)],
    ) -> Result<(), Signal> {
        let addr = Rc::as_ptr(inst) as usize;
        for (node, before) in linked {
            let view = self.xp_linked_start(inst, schema, *node, before)?;
            self.xp_pass_views.push((
                addr,
                *node,
                PassView {
                    view,
                    pinned_key: true,
                    started: true,
                    link: Vec::new(),
                },
            ));
        }
        for node in 0..schema.xp().nodes.len() {
            let n = schema.node(node);
            if !nested_table(schema, node) || n.link_node.is_none() || !n.link_fields.is_empty() {
                continue;
            }
            let view = crate::views::view_clauses(n.source_view.as_deref().unwrap_or(""));
            let rec = self.xp_record(inst, n)?;
            let r = rec.borrow();
            // A later export on the same instance keeps the record's key (`xp_apply_source_views`): pinned only while it is still the
            // view's own.
            let ascending = r.ascending && r.field_descending == 0;
            let by_view = view.sorting
                && ascending
                && view_keys
                    .iter()
                    .any(|(i, (k, a))| *i == node && *k == r.key && *a == r.adhoc);
            let primary = !view.sorting && r.key == 0 && r.adhoc.is_none() && ascending;
            let ordered = order_gives_key(schema, node, &r);
            if ordered {
                assume(Assumption::GroupOneFilterFormsOtherVariable);
            }
            let v = PassView {
                view: ViewStart::of(&r),
                pinned_key: ordered || (!view.order && (by_view || primary)),
                started: false,
                link: Vec::new(),
            };
            drop(r);
            self.xp_pass_views.push((addr, node, v));
        }
        Ok(())
    }

    /// The view of each linked nested table element's record as SetTableView left it ([`linked_below`]), read before OnPreXmlPort.
    /// A later export of the instance starts from what the export before left, and without a SourceTableView from that and the view
    /// the export before started from ([`ViewStart::after_export`]).
    pub(super) fn xp_linked_views(&mut self, inst: &Inst, schema: &Schema) -> Result<Vec<(usize, ViewStart)>, Signal> {
        let again = inst.borrow().xp_text.iter().any(|(k, _)| *k == XP_EXPORTED);
        self.xp_last_starts.retain(|(w, _)| w.strong_count() > 0);
        let mut views = Vec::new();
        for node in (0..schema.xp().nodes.len()).filter(|&node| linked_below(schema, node)) {
            let Ok(rec) = self.xp_record(inst, schema.node(node)) else {
                continue;
            };
            let mut view = ViewStart::of(&rec.borrow());
            if schema.node(node).source_view.is_none() {
                let own = |(w, _): &(std::rc::Weak<_>, _)| std::ptr::eq(w.as_ptr(), Rc::as_ptr(&rec));
                match self.xp_last_starts.iter().position(own) {
                    Some(i) => {
                        if again {
                            let table = self.table(&rec)?;
                            let same_text = |a: &_, b: &_| self.same_filter_text(&table, a, b);
                            view = self.xp_last_starts[i].1.after_export(view, same_text);
                        }
                        self.xp_last_starts[i].1 = view.clone();
                    }
                    None => self.xp_last_starts.push((Rc::downgrade(&rec), view.clone())),
                }
            }
            views.push((node, view));
        }
        Ok(views)
    }

    /// The view every pass of linked nested element `node` starts from: `before` ([`Session::xp_linked_views`]) with its
    /// SourceTableView. What OnPreXmlPort did to the record stays on it until the first pass.
    fn xp_linked_start(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        before: &ViewStart,
    ) -> Result<ViewStart, Signal> {
        if schema.node(node).source_view.is_none() {
            return Ok(before.clone());
        }
        let rec = self.xp_record(inst, schema.node(node))?;
        let left = ViewStart::of(&rec.borrow());
        let note = std::mem::take(&mut rec.borrow_mut().filters.xport);
        before.clone().restore(&mut rec.borrow_mut());
        self.xp_apply_source_view(inst, schema, node)?;
        let start = ViewStart::of(&rec.borrow());
        left.restore(&mut rec.borrow_mut());
        rec.borrow_mut().filters.xport = note;
        Ok(start)
    }

    /// The start of a pass of table element `node` with LinkTable and no LinkFields below another table element: LinkTable adds no
    /// filter, and every pass after the first starts from the filters the record had at the first, its SourceTableView included,
    /// whatever OnPreXmlItem of an earlier pass set or reset (writer TT's branch al-runtime-rs-staging-tt, corpus:"LT QR XP Container Tests"
    /// TT_Confirm_Export_NpFilters `pre detail a2 filters= count=5` after a1's Reset and filters, TT_Confirm_Export_TwoReplies
    /// `pre ticket filters=` at reply 2; former assumption `xmlport-link-pass-reset` (pinned on corpus master since bump 1030)), and from the SourceTableView's key, or the primary
    /// key without a sorting in the view, ascending, whatever key or direction OnPreXmlItem of an earlier pass set (writer TU's
    /// branch al-runtime-rs-staging-tu, corpus:"LT QR XP Container Tests" TU_LinkedKey_KeyAtFirstPass, _KeyDescendingAtFirstPass,
    /// _DescendingAtFirstPass, _ResetAtFirstPass, _KeyAtSecondPass, _KeyAtEveryPass). Filters, marks, a key or a direction of the
    /// code's own on the record at the first pass are not pinned.
    ///
    /// Every pass of an element with LinkFields ([`linked_below`]), the first included, starts from the one view fixed before
    /// OnPreXmlPort: what SetTableView left and the SourceTableView. No key, direction, filter, filter group or MarkedOnly a trigger
    /// set reaches a later pass (corpus-pr2678:"LT XTN View Tests", assumption `xmlport-linked-pass-view`: only a pass that uses a part of
    /// that view which the record did not hold is assumed, `al_builtins::xport_view`).
    pub(super) fn xp_pass_start(&mut self, inst: &Inst, schema: &Schema, node: usize) -> Result<(), Signal> {
        let n = schema.node(node);
        let with_fields = linked_below(schema, node);
        if !with_fields && (!nested_table(schema, node) || n.link_node.is_none() || !n.link_fields.is_empty()) {
            return Ok(());
        }
        let rec = self.xp_record(inst, n)?;
        let addr = Rc::as_ptr(inst) as usize;
        let Some(pos) = self.xp_pass_views.iter().position(|(a, i, _)| *a == addr && *i == node) else {
            return unsupported(format!(
                "XmlPort export of table element {} (LinkTable without LinkFields below another table element) outside an XML export (not pinned)",
                n.name
            ));
        };
        let v = self.xp_pass_views[pos].2.clone();
        if v.started {
            // Pinned by corpus:"LT QR XP Container Tests" TT_Confirm_Export_NpFilters, TT_Confirm_Export_NoKindFilter, TT_Confirm_Export_TwoReplies, TU_LinkedKey_KeyAtFirstPass, TU_LinkedKey_DescendingAtFirstPass (was assumption `xmlport-link-pass-reset`).
            let mut r = rec.borrow_mut();
            let links: Vec<usize> = n.link_fields.iter().map(|(own, _)| *own).collect();
            let without = xport_view::without_link_group(&r, &links);
            let restored = with_fields
                .then(|| Restored::over(&v.view, &r, links.clone()))
                .flatten();
            v.view.restore(&mut r);
            r.filters.xport.restored = restored.map(Rc::new);
            xport_view::note_without_link_group(&mut r, &links, &without);
            return Ok(());
        }
        let r = rec.borrow();
        if !v.pinned_key
            || r.key != v.view.key
            || r.adhoc != v.view.adhoc
            || r.ascending != v.view.ascending
            || r.field_descending != v.view.field_descending
        {
            return unsupported(format!(
                "XmlPort export of table element {} (LinkTable without LinkFields below another table element) whose record has a key or direction other than its SourceTableView's sorting or the primary key ascending at the first pass (not pinned)",
                n.name
            ));
        }
        if r.marked_only || r.filters.iter().any(|f| f.group != XP_VIEW_GROUP) {
            return unsupported(format!(
                "XmlPort export of table element {} (LinkTable without LinkFields below another table element) whose record has filters or marks of the code's own (not pinned)",
                n.name
            ));
        }
        let (filters, filter_group) = (r.filters.to_vec(), r.filter_group);
        drop(r);
        let e = &mut self.xp_pass_views[pos].2;
        (e.view.filters, e.view.filter_group) = (filters, filter_group);
        e.started = true;
        Ok(())
    }

    /// Filters linked table element `node` to the row its LinkTable holds.
    pub(super) fn xp_link_filter(&mut self, inst: &Inst, schema: &Schema, node: usize) -> Result<(), Signal> {
        let n = schema.node(node);
        let Some(link) = n.link_node else { return Ok(()) };
        let rec = self.xp_record(inst, n)?;
        let parent = self.xp_record(inst, schema.node(link))?;
        // The link of a nested element is ANDed with the passed record's filter on a link field (corpus PR 2361, XpRtFilters.al:33
        // Filter_*_LineRecord; corpus-pr2678:"LT XTN View Tests") and with the line's SourceTableView filter on it (XpRtLink.al), and GetFilters does
        // not show it: it has a filter group of its own. Every other link keeps the replacing SetRange.
        let anded = linked_below(schema, node).then_some(XP_LINK_GROUP);
        let links: Vec<usize> = n.link_fields.iter().map(|(own, _)| *own).collect();
        let without = xport_view::without_link_group(&rec.borrow(), &links);
        let link_of_pass = self.xp_set_link(n, &rec, &parent, anded)?;
        if anded.is_some() {
            // Without a group of its own the link of an Xml export would stand in the current group here, that of a text export only
            // when the rows are read.
            let xml = schema.xp().format == ir::XmlFormat::Xml;
            let link: &[_] = if xml { &link_of_pass } else { &[] };
            Self::xp_note_link(schema, n, &mut rec.borrow_mut(), without, link);
            let addr = Rc::as_ptr(inst) as usize;
            let pass = (self.xp_pass_views.iter_mut()).find(|(a, i, _)| *a == addr && *i == node);
            if let Some((_, _, pass)) = pass {
                pass.link = link_of_pass;
            }
        }
        Ok(())
    }

    /// Sets the link of element `n` on `rec` from the record `parent` of its LinkTable, in filter group `group` or else the current one.
    /// Gives the parent's value and the filter for each LinkFields pair of a link with a group.
    fn xp_set_link(
        &mut self,
        n: &ir::XmlNode,
        rec: &Rec,
        parent: &Rec,
        group: Option<i32>,
    ) -> Result<Vec<(Value, FieldFilter)>, Signal> {
        let mut link = Vec::new();
        for &(own, other) in &n.link_fields {
            note_buffer_read(parent, Some(other));
            let v = self.assumed_value_field(parent, other);
            let value = v.clone();
            self.ret_used = false;
            let current = rec.borrow().filter_group;
            rec.borrow_mut().filter_group = group.unwrap_or(current);
            let set = self.record_op(RecordOp::SetRange, rec, &mut [Value::Integer(own as i32), v]);
            rec.borrow_mut().filter_group = current;
            set?;
            let r = rec.borrow();
            let set = r.filters.iter().find(|f| Some(f.group) == group && f.field == own);
            link.extend(set.map(|f| (value, f.clone())));
        }
        Ok(link)
    }

    /// Notes on the record of linked nested element `n` that `without`, with `link` in the group it would stand in, are its filters
    /// on the link fields without a group of its own for the link (`al_builtins::xport_view`).
    fn xp_note_link(
        schema: &Schema,
        n: &ir::XmlNode,
        r: &mut al_builtins::value::RecordState,
        mut without: Vec<FieldFilter>,
        link: &[(Value, FieldFilter)],
    ) {
        let left = r.filters.xport.restored.as_ref().map(|v| v.left.filter_group);
        let group = link_in_measured_root(schema, n).or(left).unwrap_or(r.filter_group);
        for (_, f) in link {
            without.retain(|w| (w.field, w.group) != (f.field, group));
            without.push(FieldFilter { group, ..f.clone() });
        }
        let links: Vec<usize> = n.link_fields.iter().map(|(own, _)| *own).collect();
        xport_view::note_without_link_group(r, &links, &without);
    }

    /// At most `upto` rows of linked nested element `node` are read with the link as OnPreXmlItem left it, set from the parent's
    /// record as it was before (corpus-pr2678:"LT XTN View Tests"): assumed where the link set again now gives other rows. Takes the
    /// note off the record for that read.
    fn xp_link_as_left(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        rec: &Rec,
        upto: usize,
    ) -> Result<Option<XportNote>, Signal> {
        let n = schema.node(node);
        let addr = Rc::as_ptr(inst) as usize;
        let pass = self.xp_pass_views.iter().find(|(a, i, _)| *a == addr && *i == node);
        let mut link = pass.map(|(_, _, p)| p.link.clone()).unwrap_or_default();
        if let Some(l) = n.link_node {
            let parent = self.xp_record(inst, schema.node(l))?;
            let changed = {
                let now = &parent.borrow().fields;
                (n.link_fields.iter().zip(&link)).any(|(&(_, other), (then, _))| !now[other].identical(then))
            };
            if changed {
                let probe = Rc::new(RefCell::new(rec.borrow().clone()));
                link = self.xp_set_link(n, &probe, &parent, Some(XP_LINK_GROUP))?;
            }
        }
        let mut r = rec.borrow_mut();
        let links: Vec<usize> = n.link_fields.iter().map(|(own, _)| *own).collect();
        let without = xport_view::without_link_group(&r, &links);
        Self::xp_note_link(schema, n, &mut r, without, &link);
        drop(r);
        self.xp_rows_read(rec, Taken::first(upto));
        let mut r = rec.borrow_mut();
        xport_view::pass_read(&mut r);
        Ok(Some(std::mem::take(&mut r.filters.xport)))
    }

    /// Whether every link field of the LinkTable record of table element `node` holds its initial value.
    fn xp_link_values_initial(&mut self, inst: &Inst, schema: &Schema, node: usize) -> Result<bool, Signal> {
        let n = schema.node(node);
        let Some(link) = n.link_node else { return Ok(false) };
        let parent = self.xp_record(inst, schema.node(link))?;
        let table = parent.borrow().table as usize;
        let initial = self.initial_fields(table);
        for &(_, other) in &n.link_fields {
            if ops::compare(&self.assumed_value_field(&parent, other), &initial[other])? != std::cmp::Ordering::Equal {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// Whether the record of table element `n` is the Integer table (2000000026).
    fn xp_integer_table(&mut self, inst: &Inst, n: &ir::XmlNode) -> Result<bool, Signal> {
        let rec = self.xp_record(inst, n)?;
        let table = rec.borrow().table as usize;
        Ok(self.engine.program.objects[table].id == Some(2_000_000_026))
    }

    /// The rows of table element `node` in export order, at most `cap` of them.
    pub(super) fn xp_rows_upto(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        rows: &mut Vec<Vec<Value>>,
        cap: usize,
    ) -> Result<(), Signal> {
        let n = schema.node(node);
        let rec = self.xp_record(inst, n)?;
        let t = self.table(&rec)?;
        let note = if linked_below(schema, node) {
            self.xp_link_as_left(inst, schema, node, &rec, cap)?
        } else {
            self.xp_link_filter(inst, schema, node)?;
            None
        };
        self.xp_group1_now(&rec)?;
        let asc = rec.borrow().ascending;
        self.xp_scan_rows(&rec, &t, asc, None, cap, rows)?;
        Self::xp_noted_read_end(&rec, note);
        Ok(())
    }

    /// Adds the rows of `rec`'s view after position `after` to `rows`, until it has `cap` of them.
    pub(super) fn xp_scan_rows(
        &mut self,
        rec: &Rec,
        t: &al_data::TableDef,
        ascending: bool,
        mut after: Option<Vec<Value>>,
        cap: usize,
        rows: &mut Vec<Vec<Value>>,
    ) -> Result<(), Signal> {
        let key = rec.borrow().key;
        while rows.len() < cap
            && let Some(row) = self.scan(rec, t, ascending, after.take())?
        {
            after = Some(position(t, key, &row));
            rows.push(row);
        }
        Ok(())
    }
}

/// The filters of a table element record at the end of its last pass and its key at the start of the first
/// (`Session::xp_unlinked_pass_start`).
pub(crate) struct UnlinkedPass {
    pub(super) filters: String,
    pub(super) filter_group: i32,
    /// The key and direction at the start of the first pass.
    pub(super) first_key: String,
    /// The record's filters, key and direction at the start of the first pass; with a SourceTableView the view alone.
    pub(super) start: ViewStart,
    /// The key and direction at the end of the last pass.
    pub(super) end_key: Option<String>,
    /// Whether the start of a later pass took back the key of the first.
    pub(super) restored: bool,
    /// Whether OnPreXmlItem of the last pass left another key or direction than the first.
    pub(super) set_in_trigger: bool,
}

impl UnlinkedPass {
    pub(super) fn of(r: &al_builtins::value::RecordState) -> UnlinkedPass {
        UnlinkedPass {
            filters: if r.filters.is_empty() {
                String::new()
            } else {
                format!("{:?}", r.filters)
            },
            filter_group: r.filter_group,
            first_key: format!("{:?}", (r.key, &r.adhoc, r.ascending, r.field_descending)),
            start: ViewStart::of(r),
            end_key: None,
            restored: false,
            set_in_trigger: false,
        }
    }
}

fn unlinked_refusal<T>(name: &str, what: &str) -> Result<T, Signal> {
    unsupported(format!(
        "XmlPort export of table element {name} (no LinkTable, below another table element): {what} at the start of a pass (not pinned)"
    ))
}

fn table_below(schema: &Schema, node: usize) -> bool {
    schema
        .children(node)
        .iter()
        .any(|&c| schema.node(c).kind == ir::XmlNodeKind::Table || table_below(schema, c))
}

/// Whether node `node` is a table element without LinkTable right below another table element.
pub(super) fn unlinked_below_table(schema: &Schema, node: usize) -> bool {
    let n = schema.node(node);
    n.kind == ir::XmlNodeKind::Table
        && n.link_node.is_none()
        && n.parent.is_some_and(|p| schema.node(p).kind == ir::XmlNodeKind::Table)
}

/// Whether a Break in OnPreXmlItem of table element `node` also ends the content of its parent. None of the siblings after it, of
/// any kind, runs a trigger or is written; the next row of the parent passes them again. Below the root text element the document
/// ends there, and OnPostXmlPort still runs (corpus-pr2583:"REC FG1 R10 Element Row Tests" Break_SetKey, Break_NextPass_After_SetKey).
/// Measured for an element without LinkTable, on a database table other than Integer, right below a table element or the root text
/// element; every other element's siblings are passed (issue 12245).
pub(super) fn break_ends_parent(schema: &Schema, node: usize) -> bool {
    let n = schema.node(node);
    let Some(parent) = n.parent else {
        return false;
    };
    let integer = n
        .table
        .is_some_and(|t| schema.engine.program.objects[t].id == Some(crate::reports::INTEGER_TABLE));
    let database = n.link_node.is_none() && !n.use_temporary && !integer;
    let measured = database && (nested_table(schema, node) || below_root_text(schema, node));
    if measured && schema.children(parent).last() != Some(&node) {
        assume(Assumption::GroupOneFilterFormsOtherVariable);
    }
    measured
}

/// Whether node `node` stands right below a root text element.
fn below_root_text(schema: &Schema, node: usize) -> bool {
    let parent = schema.node(node).parent.map(|p| schema.node(p));
    parent.is_some_and(|p| p.kind == ir::XmlNodeKind::Text && p.parent.is_none())
}

/// Whether the SourceTableView of table element `node`, just applied to its record `r`, has an ORDER without a sorting that gives
/// the record its key: the primary key in that direction, whatever key and direction SetTableView left, at every pass of an Xml
/// export, the only format that applies a view (corpus-pr2583:"REC FG1 R10 Element Row Tests" Linked_DescV_None). Measured with
/// `order(descending)` on a database table right below the root text element or a table element, there with LinkFields, with
/// LinkTable alone and without; right below the root text element without LinkTable also on a temporary table and with
/// `order(ascending)`. Elsewhere the ORDER changes nothing.
pub(super) fn order_gives_key(schema: &Schema, node: usize, r: &al_builtins::value::RecordState) -> bool {
    let n = schema.node(node);
    let view = crate::views::property_view(n.source_view.as_deref().unwrap_or(""));
    let view = crate::views::view_clauses(&view);
    let system_table = schema.engine.program.objects[r.table as usize].id >= Some(2_000_000_000);
    let nested = nested_table(schema, node) && (n.link_node.is_none() || n.link_node == n.parent);
    view.order
        && !view.sorting
        && !system_table
        && ((below_root_text(schema, node) && n.link_node.is_none()) || (nested && !n.use_temporary && !r.ascending))
}

/// Whether table element `node` names in LinkTable a table element that is not above it: the one right before it under the same
/// text element (al-sema `link_sibling_named`, xmlports/shapes-properties/R6924eLinkSibling.al).
pub(super) fn link_sibling(schema: &Schema, node: usize) -> bool {
    let Some(link) = schema.node(node).link_node else {
        return false;
    };
    let mut cur = schema.node(node).parent;
    while let Some(p) = cur {
        if p == link {
            return false;
        }
        cur = schema.node(p).parent;
    }
    true
}

/// Runs `body` once for every row of table element `node`, with the row loaded.
/// The key and ad hoc key a SourceTableView's sorting gives a table element record.
pub(super) type ViewKey = (usize, Option<(usize, Vec<usize>)>);

/// The view of a table element record at its first pass of an export (`Session::xp_pass_start`).
#[derive(Clone)]
pub(crate) struct PassView {
    view: ViewStart,
    /// Whether the key at the export's start is one TU pinned (the view's sorting or the primary key, ascending).
    pinned_key: bool,
    /// Whether `view` is the one each pass starts from: from the first pass on, and at once for an element with LinkFields.
    started: bool,
    /// The link of the pass: the parent's value and the filter for each LinkFields pair.
    link: Vec<(Value, FieldFilter)>,
}

/// Whether node `node` is a table element right below another table element.
pub(super) fn nested_table(schema: &Schema, node: usize) -> bool {
    let n = schema.node(node);
    n.kind == ir::XmlNodeKind::Table && n.parent.is_some_and(|p| schema.node(p).kind == ir::XmlNodeKind::Table)
}

/// Whether `node` is a table element linked by LinkFields to a table element above it, right above or with a text element or another
/// table element between (`Session::xp_pass_start`, `Session::xp_link_filter`; corpus-pr2678:"LT XTN View Tests").
pub(super) fn linked_below(schema: &Schema, node: usize) -> bool {
    let n = schema.node(node);
    n.kind == ir::XmlNodeKind::Table
        && n.link_node.is_some()
        && !n.link_fields.is_empty()
        && !link_sibling(schema, node)
}

/// The filter group the link of element `n` stood in before every nested link had one ([`linked_below`]): the port of
/// `zero_once_root_with_lines` (corpus PR 2361 XpRtFilters.al:33). `None`: the current group of the record.
pub(super) fn link_in_measured_root(schema: &Schema, n: &ir::XmlNode) -> Option<i32> {
    let root = n.link_node.filter(|&l| zero_once_root_with_lines(schema, l));
    root.map(|_| XP_LINK_GROUP)
}

/// What the field of a text export gives.
pub(super) enum FieldPass {
    Value(String),
    Omit,
    Stop,
}

/// How `for_each_row` left a table element.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum RowsRead {
    /// A Break in OnPreXmlItem.
    NotStarted,
    /// No record was found.
    NoRecord,
    /// A Break in OnAfterGetRecord.
    Broken,
    /// A Quit in a trigger (`Session::xp_text_rows` tells it from an error).
    Quit,
    /// The element ran to its last record, or to the one record of `MaxOccurs = Once`.
    Read,
}

impl RowsRead {
    /// An element that ran to its last record ends with a table separator, also without a record; one that a Break or a Quit ended
    /// does not (assumption `xmlport-text-table-without-record`).
    pub(super) fn ends_with_separator(self) -> bool {
        matches!(self, RowsRead::NoRecord | RowsRead::Read)
    }
}

/// Runs `body` on each row of a text-format export's table element `node`.
///
/// The element reads its next record after OnAfterGetRecord and the body, from the record as they left it (`xp_step`), also after
/// a Skip; a Break ends the reading. With `MaxOccurs = Once` it stops after that first step, so it holds the second record
/// afterwards (assumption `xmlport-text-once-element`, corpus-pr2678:"LT XTM Once Tests").
pub(super) fn for_each_row(
    me: &mut Session,
    inst: &Inst,
    schema: &Schema,
    node: usize,
    mut body: impl FnMut(&mut Session, &Inst, &Schema) -> Result<(), Signal>,
) -> Result<RowsRead, Signal> {
    if linked_below(schema, node) {
        me.xp_pass_start(inst, schema, node)?;
        me.xp_link_filter(inst, schema, node)?;
    }
    if me.xp_site(inst, schema, node, "onprexmlitem")? == Some(Flow::Break) {
        return Ok(RowsRead::NotStarted);
    }
    let once = schema.node(node).max_unbounded == Some(false);
    // The rows as the table holds them now: a row a trigger changed since is told from them. A Once element needs two, which also
    // ends the read of an Integer element over `Number = filter(1 ..)`.
    let mut rows = Vec::new();
    me.xp_rows_upto(inst, schema, node, &mut rows, if once { 2 } else { usize::MAX })?;
    let rec = me.xp_record(inst, schema.node(node))?;
    let mut rows = rows.into_iter();
    let Some(first) = rows.next() else {
        return Ok(RowsRead::NoRecord);
    };
    me.load(&rec, first)?;
    let mut read = me.xp_read_with(&rec);
    loop {
        let at = rec.borrow().position.clone();
        let skipped = match me.xp_site(inst, schema, node, "onaftergetrecord")? {
            Some(Flow::Break) => return Ok(RowsRead::Broken),
            flow => flow == Some(Flow::Skip),
        };
        if !skipped {
            body(me, inst, schema)?;
        }
        let left = me.xp_left(&rec, &read, at.as_deref())?;
        // The step is compared with the row read before the triggers, not with a Next() in the other view (`xport_view`).
        let note = std::mem::take(&mut rec.borrow_mut().filters.xport);
        let more = me.xp_step(&rec);
        Session::xp_noted_read_end(&rec, Some(note));
        let more = more?;
        if left.is_some_and(|left| left.only_set_changed(&rec)) {
            // The step is the read of the next row in the set as it is now, and the rows after that one are others.
            if once && more {
                assume(Assumption::XmlportTextOnceElement);
            }
            if once || !more {
                return Ok(RowsRead::Read);
            }
            rows = me.xp_rows_after(&rec)?.into_iter();
            read = me.xp_read_with(&rec);
            continue;
        }
        let as_before = rows.next();
        let changed = match &as_before {
            Some(then) => !me.xp_same_stored_values(&rec, then)?,
            None => false,
        };
        if once && more || more != as_before.is_some() || changed {
            assume(Assumption::XmlportTextOnceElement);
            if xport_view::view_differs(&rec.borrow()) {
                assume(Assumption::XmlportLinkedPassView);
            }
        }
        if once || !more {
            return Ok(RowsRead::Read);
        }
    }
}

/// Whether node `node` or a node below it has a trigger an export runs.
pub(super) fn export_triggers_below(schema: &Schema, node: usize) -> bool {
    let n = schema.node(node);
    ["onaftergetrecord", "onbeforepassfield", "onbeforepassvariable"]
        .iter()
        .any(|t| n.trigger(t).is_some())
        || schema
            .children(node)
            .into_iter()
            .any(|c| export_triggers_below(schema, c))
}

impl Session {
    /// One step of an export's table element after a record: the port calls Next() on its record as the triggers left it
    /// (XpRootTableOnceZeroRows.al ROR_Write_W6b: Next in the body, then the read ahead, gives post C3; W3, W5: it reads the table as
    /// the body left it). The filters, key, direction, key values and Rename of the body are record states Next() serves through its
    /// own owner (`RecordOp::Next`), not a second copy here. Whether there was a record to step to.
    pub(super) fn xp_step(&mut self, rec: &Rec) -> Result<bool, Signal> {
        self.xp_group1_now(rec)?;
        let next = self.record_op(RecordOp::Next, rec, &mut [])?;
        Ok(!matches!(next, Value::Integer(0)))
    }

    /// Whether `rec` holds what the table row `row` holds. A FlowField has no stored value, and a read hands out its own
    /// unloaded copy of each Blob (`Session::load`), so a Blob is the same when its bytes are.
    pub(super) fn xp_same_stored_values(&self, rec: &Rec, row: &[Value]) -> Result<bool, Signal> {
        let t = self.table(rec)?;
        let r = rec.borrow();
        Ok(r.fields.iter().zip(row).enumerate().all(|(pos, (now, then))| {
            self.is_flowfield(&t, pos)
                || match (now, then) {
                    (Value::Blob(a), Value::Blob(b)) => a.borrow().bytes == b.borrow().bytes,
                    _ => now.identical(then),
                }
        }))
    }

    /// The FlowFields a table element's `CalcFields` lists, calculated on the row an export just read, before its
    /// OnAfterGetRecord (corpus:"LT Y68 XP Tests"/Q4_CalcFields_Export_RealTable, corpus:"LT Y68 XP Tests"/Q4_CalcFields_Export_NestedLinkedTableElement, corpus:"LT Y68 XP Tests"/Q4_CalcFields_Export_TemporaryTableElement, corpus:"LT Y68 XP Tests"/Q4_CalcFields_Export_TemporaryTableElement_NoProperty: `CalcFields = Total` gives `total=3.5
    /// cnt=0` there, also on a temporary table element whose rows OnPreXmlItem copied).
    fn xp_calc_listed_fields(&mut self, schema: &Schema, node: usize, rec: &Rec) -> Result<(), Signal> {
        let listed = &schema.node(node).calc_fields;
        if listed.is_empty() {
            return Ok(());
        }
        let listed = listed.clone();
        self.calc_fields(rec, &listed)
    }
}
