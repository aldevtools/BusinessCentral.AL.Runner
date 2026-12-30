//! Import of table elements: record assignment, text inside a table, linked containers, save.

use super::*;
use crate::platform::assumed_value::al_write;

impl Session {
    /// One element of a table element: a fresh record, its link fields, `OnAfterInitRecord`,
    /// the attributes and children, and the save. `at`: where the element stands (`RowAt`).
    pub(super) fn xp_import_record(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        elem: &Elem,
        at: RowAt,
    ) -> Result<Row, Signal> {
        let (first_of_node, under_skipped) = (at.first_of_node, at.under_skipped);
        let n = schema.node(node);
        if n.max_unbounded == Some(false) && unlinked_below_table(schema, node) {
            return unsupported(
                "XmlPort import of a table element with MaxOccurs = Once and no LinkTable below another table element (not pinned)",
            );
        }
        // Linked with LinkFields, no MinOccurs, a real table: one element per parent imports like an unbounded one (corpus
        // corpus:"LT XOM Nested Once Tests" XOM_ImportOnce_OneChild; none and two are
        // schema errors, _NoChild and _TwoChildren). al-sema lets only that shape through on import.
        let linked_once = n.link_node.is_some() && !n.link_fields.is_empty() && !n.min_zero && !n.use_temporary;
        if n.max_unbounded == Some(false) && nested_table(schema, node) && !linked_once {
            return unsupported(
                "XmlPort import of a table element with MaxOccurs = Once below another table element (not pinned)",
            );
        }
        // A linked element whose SourceTableView filters: only the measured `const` shape runs (`linked_view`).
        let view_const = self.xp_linked_view_entry(inst, schema, node, first_of_node)?;
        let _row = after_assign::row_starts(inst, schema, node);
        if !first_of_node {
            self.xp_after_assign_second_row(inst, schema, node, elem)?;
        }
        let rec = self.xp_record(inst, n)?;
        let table = rec.borrow().table as usize;
        let sibling = link_sibling(schema, node);
        self.xp_fresh_row(schema, node, &rec, at, sibling)?;
        let mut assigned: Vec<usize> = Vec::new();
        let mut links: Vec<(usize, Value)> = Vec::new();
        // Nested table elements take their link fields from the record above
        // (corpus:"Test XmlPort Advanced"/XmlPort_NestedTableElements_ImportCreatesParentAndChildren).
        if let Some(link) = n.link_node.filter(|_| first_of_node || sibling) {
            let parent = self.xp_record(inst, schema.node(link))?;
            if sibling {
                // LinkTable naming the table element right before it: the header element's record reads blank in the line's
                // OnBeforeInsertRecord and the line's link field stays blank, on every line
                // (corpus:"LT R6924e Link Sibling Tests"/LinkSibling_Import_HeadersFirst `ins line -1|;ins line -2|;`).
                let ptable = parent.borrow().table as usize;
                let init = self.initial_fields(ptable);
                parent.borrow_mut().fields = init;
            }
            for &(own, other) in &n.link_fields {
                let v = self.assumed_value_field(&parent, other);
                let ty = self.engine.tables[table]
                    .as_ref()
                    .expect("a table element has a schema")
                    .fields[own]
                    .ty
                    .clone();
                let v = al_builtins::ops::convert(v, &ty)?;
                links.push((own, v.clone()));
                al_write(&mut rec.borrow_mut().fields, own, v);
                assigned.push(own);
            }
        }
        prefixed_import::check_row_before_init(schema, node, elem)?;
        self.xp_run_trigger(inst, schema, node, "onafterinitrecord")?;
        if self.xp_init_broke(inst, schema, node)? {
            return Ok(Row::InitBroke);
        }
        // A Skip of OnAfterInitRecord stands until the save's OnBeforeInsertRecord site answers it (`Saved::InsertSkipped`).
        let init_skip = Self::xp_flow(inst) == Some(Flow::Skip);
        // Below a row skipped as the pin's suite, a child row skipped by its OnAfterInitRecord is skipped whole (`skipped_again`).
        if init_skip && under_skipped && skipped_again::skips_whole_row(schema, node, view_const.is_some()) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportStoredAgainAssignTriggers);
            Self::xp_drop_flow(inst);
            return Ok(Row::InitSkipped);
        }
        Self::xp_linked_view_after_init(inst, &view_const)?;
        // Whether a trigger of a field attribute or field element asked for Skip, Break or BreakUnbound, which the import does
        // not act on there: read by the second save of a row stored before its linked child rows (`Save::Again`).
        let carried = Self::xp_flow(inst);
        let mut field_flow = self.xp_import_attrs(inst, schema, node, elem, Some(&mut assigned))?;
        let attr_flow_measured = skipped_again::attr_flow_measured(schema, node, elem, at.parent_measured);
        Self::xp_act_on_attr_flow(inst, carried, attr_flow_measured)?;
        // Whether every linked row below this one was skipped by its OnAfterInitRecord (`Row::InitSkipped`).
        let mut below_skipped = true;
        if sibling {
            self.xp_sibling_link_conflict(schema, node, &rec, &links)?;
        }
        let mut saved = false;
        let mut saved_before_tables = false;
        let mut first_saved = Saved::NotStored;
        let table_children: Vec<usize> = schema
            .children(node)
            .into_iter()
            .filter(|&c| schema.node(c).kind == ir::XmlNodeKind::Table)
            .collect();
        // A child that names a sibling in LinkTable is not linked to this record: the record is saved after the rows below it as
        // without a link (R6924eLinkSibling.al Nest_Import `ins hdr H1;ins hdr H2;ins line -1|;ins outer O1;`).
        let linked_children = table_children
            .iter()
            .filter(|&&c| schema.node(c).link_node.is_some() && !link_sibling(schema, c))
            .count();
        // Some linked and some not: pinned with the linked ones first in the schema and no triggers (corpus:"LT AH XmlPort Link Tests"/Mixed_Import, corpus:"LT AH XmlPort Link Tests"/Mixed_Import_MatchingLinkValues, corpus:"LT AH XmlPort Link Tests"/Mixed_Import_ParentOnly,
        // xmlport 78633): the record is stored before its first linked row, the rows below keep their own values.
        let mixed = linked_children != 0 && linked_children != table_children.len();
        if mixed {
            refuse_unmeasured_mix(schema, n, &table_children)?;
        }
        let save_first = linked_children == table_children.len() || mixed;
        let mut seq = Sequence::new(schema, node);
        let mut linked: Vec<usize> = Vec::new();
        let mut broken = None;
        for ce in elem.elements() {
            let Some(child) = seq.accept(schema, ce)? else {
                continue;
            };
            after_assign::refuse_after_break(inst, schema, broken, child)?;
            match schema.node(child).kind {
                ir::XmlNodeKind::Field => {
                    prefixed_import::check_field_content(schema, child, ce)?;
                    let (pos, flow) = self.xp_assign_field_elem(inst, schema, child, ce)?;
                    broken = after_assign::own_break(inst, schema, node, child, flow);
                    field_flow = field_flow.then(FieldFlow::of_element(flow));
                    // A field element of a table element further up assigns that record, not this one (corpus:"LT Y60 TT Tests"
                    // TextWrap_TempTable_Inner_Import `Outer.Name` inside `Inner`: `outer ins H1 name=n2`).
                    if schema.node(child).table_node != Some(node) {
                        if !schema.children(child).is_empty() {
                            return unsupported(
                                "XmlPort import of a field element of a table element further up with nodes below it (not pinned)",
                            );
                        }
                        continue;
                    }
                    assigned.push(pos);
                    // A link field the document gives another value than the record above fails the import there, before the
                    // elements below (corpus:"LT AH XmlPort Link Tests"/Mixed_Import and corpus:"LT AH XmlPort Link Tests"/Grand_Import, `ParentId` 99
                    // under `Id` 1: `P1=p1 ` stored, nothing after). Pinned for an element and fields without triggers.
                    if sibling {
                        self.xp_sibling_link_conflict(schema, node, &rec, &links)?;
                    } else if let Some((_, want)) = links.iter().find(|(own, _)| *own == pos) {
                        let same = ops::compare(&rec.borrow().fields[pos], want)? == std::cmp::Ordering::Equal;
                        if !same {
                            let quiet = n.triggers.is_empty()
                                && schema
                                    .children(node)
                                    .iter()
                                    .all(|&c| schema.node(c).triggers.is_empty());
                            if !quiet || n.name != n.xml_name {
                                return unsupported(
                                    "XmlPort import of a link field with another value than the record above, with triggers or an XmlName (not pinned)",
                                );
                            }
                            return Err(xerr(
                                format!(
                                    "The data conflicts with the LinkTable and LinkFields setup of Table {}.",
                                    n.name
                                ),
                                "XmlPortData",
                            ));
                        }
                    }
                    if !schema.children(child).is_empty() {
                        self.xp_import_field_children(inst, schema, child, ce, &mut assigned)?;
                    }
                }
                ir::XmlNodeKind::Text if schema.children(child).is_empty() => {
                    self.xp_assign_leaf_text(inst, schema, child, ce)?
                }
                ir::XmlNodeKind::Table => {
                    // The record is stored before the elements below it are read when they are linked to it by LinkTable (assumption:
                    // docs/probes-needed.md; xmlports/import/XmlPortLinkTableNoLinkFields.al:BothTemporary_Import_*,
                    // PersistentChild_Import_*, with LinkTable and no LinkFields). Without LinkTable the elements below are imported first and
                    // the record is stored after them (same file, NoLinkTable_Import_OneParentOneChild, _TwoParents).
                    if mixed && !saved && schema.node(child).link_node.is_none() {
                        return unsupported(
                            "XmlPort import of a row of an unlinked table element before any linked row, beside linked ones (when the record above is stored is not pinned)",
                        );
                    }
                    if save_first && !saved {
                        first_saved = self.xp_save_record(inst, schema, node, &assigned, Save::Once)?;
                        saved = true;
                        saved_before_tables = true;
                    }
                    let first = !linked.contains(&child);
                    linked.push(child);
                    // The child rows of a row skipped as the pin's suite are skipped whole by their OnAfterInitRecord Skip
                    // (`skips_whole_row`).
                    let skipped = skipped_again::key_attr_skipped(first_saved, field_flow, init_skip)
                        && self.xp_skip_measured(inst, schema, node)?;
                    let parent_measured = skipped_again::linked_rows_measured(
                        schema,
                        node,
                        skipped,
                        saved_before_tables && first_saved == Saved::Stored,
                        rec.borrow().temporary,
                    );
                    let row = self.xp_import_record(
                        inst,
                        schema,
                        child,
                        ce,
                        RowAt {
                            under_skipped: skipped,
                            parent_measured,
                            ..RowAt::new(first)
                        },
                    )?;
                    below_skipped &= row == Row::InitSkipped;
                    if Self::xp_import_stopped(inst) {
                        return Ok(Row::Other);
                    }
                }
                ir::XmlNodeKind::Text if text_in_table(schema, child).is_some() => {
                    self.xp_import_text_in_table(inst, schema, child, ce, &mut assigned)?;
                }
                // A text element holding only attributes, of the row's fields or its own (xmlports/shapes-properties/
                // SgXmlPortOccurs.al:114-175 SG_AttrBelowText_Import*): its attributes are read into the row as the row's own.
                // Its own text and elements below it, beside a field attribute, are not pinned.
                ir::XmlNodeKind::Text if attr_container(schema, child) => {
                    if !ce.text().is_empty() || ce.elements().next().is_some() {
                        return unsupported(
                            "XmlPort import of a text element with a field attribute and its own text or elements below a table element (not pinned)",
                        );
                    }
                    self.xp_import_attrs(inst, schema, child, ce, Some(&mut assigned))?;
                }
                // `unlinked_container`: the inner rows are stored before the outer row, whose OnBeforeInsertRecord runs after them;
                // they stay in the temporary table across outer rows (corpus:"LT QR XP Container Tests" TP_Unlinked_Import,
                // TP_Unlinked_Import_Shapes on branch al-runtime-rs-staging-pub-tp).
                // A text element that wraps one table element without LinkTable and has no triggers is read the same way (xmlport/
                // corpus:"LT Y60 TT Tests" TextWrap_TempTable_Inner_Import: `inner ins 1;inner ins 2;outer ins`).
                ir::XmlNodeKind::Text
                    if unlinked_container(schema, child, node)
                        || (table_wrap(schema, child)
                            && schema.children(child).len() == 1
                            && schema.node(child).triggers.is_empty()) =>
                {
                    let mut seq = Sequence::new(schema, child);
                    let mut seen = false;
                    for ie in ce.elements() {
                        let Some(inner) = seq.accept(schema, ie)? else {
                            continue;
                        };
                        self.xp_import_record(inst, schema, inner, ie, RowAt::new(!seen))?;
                        seen = true;
                        below_skipped = false;
                        if Self::xp_import_stopped(inst) {
                            return Ok(Row::Other);
                        }
                    }
                    seq.finish(schema)?;
                }
                ir::XmlNodeKind::Text if linked_container(schema, child, node) => {
                    // The rows below are linked to this record, which is stored first, as for a table element right below it.
                    if !saved {
                        self.xp_save_record(inst, schema, node, &assigned, Save::Once)?;
                        saved = true;
                    }
                    self.xp_import_linked_container(inst, schema, child, ce)?;
                    below_skipped = false;
                    if Self::xp_import_stopped(inst) {
                        return Ok(Row::Other);
                    }
                }
                ir::XmlNodeKind::Text if attributed_leaves(schema, child) => {
                    self.xp_import_attributed_leaves(inst, schema, child, ce, &mut assigned)?;
                }
                ir::XmlNodeKind::Text if plain_import_tree(schema, node, child) => {
                    self.xp_import_plain_tree(inst, schema, child, ce, &mut assigned)?;
                }
                ir::XmlNodeKind::Text if plain_import_leaf(schema, node, child) => {
                    self.xp_assign_leaf_text(inst, schema, child, ce)?;
                }
                _ => return unsupported("XmlPort import of a text element with content inside a table element"),
            }
        }
        broken_document::broken_end(elem)?;
        seq.finish(schema)?;
        if let Some(c) = &view_const {
            self.xp_save_view_const(inst, schema, node, c, &assigned)?;
        } else if !saved {
            self.xp_save_record(inst, schema, node, &assigned, Save::Once)?;
        } else if saved_before_tables {
            let first = FirstSave::of(first_saved, field_flow, init_skip, below_skipped);
            self.xp_save_again(inst, schema, node, &assigned, first)?;
        }
        self.xp_import_view_after_row(inst, schema, node)?;
        Ok(Row::Other)
    }

    /// The second save of a row stored before its linked child rows (`Save::Again`), after them.
    fn xp_save_again(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        assigned: &[usize],
        first: FirstSave,
    ) -> Result<Saved, Signal> {
        let n = schema.node(node);
        // A parent stored before its linked child rows is modified again after them, with its OnBefore/OnAfterModifyRecord and
        // the table's OnModify: with AutoReplace (XmlPortTriggerFlow.al:374 Import_TriggerOrder_NewRows `Par.BeforeModifyRecord=1/one`
        // after the child rows, :399 Import_TriggerOrder_ExistingRows) and without it (:452 NoAutoReplace_NewParentTwoChildren,
        // trace :462; on three levels each row after its own children, :535 ThreeLevels_NoAutoReplace). A parent without child
        // rows is not modified again (same traces). With AutoSave = false or AutoUpdate it is not pinned.
        if !n.auto_save || n.auto_update {
            return unsupported(
                "XmlPort import of a table element with AutoUpdate or AutoSave = false after its linked child rows (whether it is stored again is not pinned)",
            );
        }
        self.xp_save_record(inst, schema, node, assigned, Save::Again { first })
    }

    /// The fresh record of one element of a table element (`xp_import_record`), before its link fields and OnAfterInitRecord:
    /// initial values, the key of the row before kept as Init keeps it (`RowAt::keep_key`), and a link field of the key kept
    /// for a later row under the same parent.
    fn xp_fresh_row(
        &mut self,
        schema: &Schema,
        node: usize,
        rec: &Rec,
        at: RowAt,
        sibling: bool,
    ) -> Result<(), Signal> {
        let n = schema.node(node);
        let table = rec.borrow().table as usize;
        let mut fresh = self.initial_fields(table);
        if at.keep_key {
            // As Init: the primary key of the row before stays (see `xp_import_linked_container`).
            let t = self.table(rec)?;
            let r = rec.borrow();
            for &k in &t.keys[0] {
                fresh[k] = r.fields[k].clone();
            }
        }
        if !at.first_of_node && n.link_node.is_some() && !sibling {
            // A later row under the same parent keeps a link field of its primary key, as Init keeps the key, already in
            // OnBeforeInsertRecord (corpus:"Probe XmlPort More"/RJ_Nested_Import_LaterChildren_KeyLinkFields, attributes over 3 levels and
            // elements over 2); a link field outside the key is 0 there (same file corpus:"Probe XmlPort More"/Import_AutoReplace_ReplacesTheWholeBuffer_KeepsSystemId).
            let t = self.table(rec)?;
            let r = rec.borrow();
            for &(own, _) in &n.link_fields {
                if t.keys[0].contains(&own) {
                    fresh[own] = r.fields[own].clone();
                }
            }
        }
        rec.borrow_mut().fields = fresh;
        Ok(())
    }

    /// A text element right below a table element in a pinned shape (`text_in_table`): its attributes, then the elements below
    /// it, then its own text with its OnAfterAssignVariable (corpus:"LT QR XP Container Tests" TO_AttrItem_Trigger_Import log
    /// `init;no=R1;attr=1;item=REQ;before insert ...`, TO_TextContent_Import `kind=k1;name=N1;sub=s1;info=;`, and
    /// TO_TextContent_Import_Shapes `info=T` for `<info kind="k1">T<name>..`, on branch al-runtime-rs-staging-pub-to). An element
    /// below a text-only one fails the schema check (TO_AttrItem_Trigger_Import_Missing `child element`), pinned with every
    /// attribute present.
    pub(super) fn xp_import_text_in_table(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        elem: &Elem,
        assigned: &mut Vec<usize>,
    ) -> Result<(), Signal> {
        let shape = text_in_table(schema, node).expect("checked by the caller");
        if shape == TextInTable::Attrs
            && let Some(x) = elem.elements().next()
        {
            let declared: Vec<&str> = schema
                .children(node)
                .into_iter()
                .map(|a| schema.node(a).xml_name.as_str())
                .collect();
            let exact = elem.attrs.len() == declared.len()
                && declared.iter().all(|d| elem.attrs.iter().any(|(name, _)| name == d));
            if !exact {
                return unsupported(
                    "XmlPort import of an element below a text-only element that also lacks or adds an attribute (which error wins is not pinned)",
                );
            }
            return Err(schema_error(format!(
                "The element '{}' cannot contain child element '{}' because the parent element's content model is text only.",
                schema.node(node).xml_name,
                x.name
            )));
        }
        self.xp_import_attrs(inst, schema, node, elem, Some(assigned))?;
        // The nested shape (TP_Nested_Import, TP_Nested_Import_Shapes on branch al-runtime-rs-staging-pub-tp): the outer element's
        // attributes, then the inner element's attributes and its text with its OnAfterAssignVariable (`status=open;admission=A1
        // admcode=1;`), then the outer element's own text (`entry=T` for `<entry ..>T<admission ..`). A missing inner element or a
        // missing Required attribute of it fails the schema check. An inner attribute without Occurrence = Required that the
        // document lacks, and elements inside the inner element, are not pinned.
        if shape == TextInTable::Nested {
            let mut seq = Sequence::new(schema, node);
            for ce in elem.elements() {
                let Some(child) = seq.accept(schema, ce)? else {
                    continue;
                };
                let lacks_unpinned = schema.children(child).into_iter().any(|a| {
                    let n = schema.node(a);
                    n.required != Some(true) && !ce.attrs.iter().any(|(name, _)| *name == n.xml_name)
                });
                if lacks_unpinned || ce.elements().next().is_some() {
                    return unsupported(
                        "XmlPort import of a text element inside a text element below a table element without an attribute that is not Required, or with elements inside it (not pinned)",
                    );
                }
                self.xp_import_attrs(inst, schema, child, ce, None)?;
                // `<admission .. />` with attributes runs the trigger once (TP_Nested_Import, branch al-runtime-rs-staging-pub-tp).
                self.xp_assign_variable(inst, schema, child, ce.text())?;
            }
            seq.finish(schema)?;
        }
        if shape == TextInTable::Content {
            let mut seq = Sequence::new(schema, node);
            for ce in elem.elements() {
                let Some(child) = seq.accept(schema, ce)? else {
                    continue;
                };
                // An empty `<tier />` runs its OnAfterAssignVariable twice here (corpus:"LT QR XP Container Tests" TQ_Response_Import_Shapes
                // `optional leaves absent`, `tier=;tier=;`; TR_EmptyLeaf_Import `inner=[];inner=[];`, `<inner></inner>` once).
                match schema.node(child).kind {
                    ir::XmlNodeKind::Field => assigned.push(self.xp_assign_field_elem(inst, schema, child, ce)?.0),
                    _ => self.xp_assign_leaf_text(inst, schema, child, ce)?,
                }
            }
            seq.finish(schema)?;
        }
        self.xp_assign_variable(inst, schema, node, elem.text())
    }

    /// Break in OnAfterInitRecord of a table element right below the root ends the import before that row: the rows before
    /// it stay, OnPostXmlPort runs (AyXmlPortFlowTriggers.al:428 Import_init_Break, `...init2;post;`, rows `1=a,`). Deeper it
    /// is not pinned. Whether it did (`Row::InitBroke`).
    fn xp_init_broke(&mut self, inst: &Inst, schema: &Schema, node: usize) -> Result<bool, Signal> {
        if Self::xp_flow(inst) != Some(Flow::Break) {
            return Ok(false);
        }
        if !below_root(schema, node) {
            return unsupported(
                "Break in OnAfterInitRecord of a table element that is not right below the root (not pinned)",
            );
        }
        Self::xp_clear_flow(inst);
        Self::xp_stop_import(inst);
        Ok(true)
    }

    /// What a text attribute's OnAfterAssignVariable asked for is acted on there, not by a later trigger of the row: Quit ends
    /// the import at once, before OnBeforeInsertRecord of the row, and Break and BreakUnbound change nothing (the row is
    /// stored, the rows after it are read: corpus:"LT XmlPort AutoUpdate Assign"/FreshChild_LangTagQuit, _LangTagBreak,
    /// _LangTagBreakUnbound, XpAutoUpdateAssign.al:2386, :2334, :2438). Assumption `xmlport-stored-again-assign-triggers`.
    /// The flow `carried` into the row (an OnAfterInitRecord's Quit or BreakUnbound, the head text element's BreakUnbound:
    /// AyXmlPortFlowTriggers.al:404 Import_head_BreakUnbound, :443 Import_init_BreakUnbound, :456 Import_init_Quit) is acted on
    /// as before and rests on nothing unmeasured; only a flow a text attribute's trigger changed carries the assumption, and it
    /// is acted on only in the measured shape of the row (`measured`, `skipped_again::attr_flow_measured`); in any other row it stays
    /// as it was (main's path).
    fn xp_act_on_attr_flow(inst: &Inst, carried: Option<Flow>, measured: bool) -> Result<(), Signal> {
        let asked_by_attr = Self::xp_flow(inst) != carried;
        if asked_by_attr && !measured {
            return Ok(());
        }
        match Self::xp_flow(inst) {
            Some(Flow::Quit) => {
                if asked_by_attr {
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::XmlportStoredAgainAssignTriggers,
                    );
                }
                return Err(Signal::Exit(None));
            }
            Some(Flow::Break | Flow::Unbound) => {
                if asked_by_attr {
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::XmlportStoredAgainAssignTriggers,
                    );
                }
                Self::xp_drop_flow(inst);
            }
            _ => {}
        }
        Ok(())
    }

    /// A line whose LinkTable is the table element right before it, with a link field the document gives a value other than the
    /// blank link: "The data conflicts with the LinkTable and LinkFields setup of Table <element>." (xmlports/shapes-properties/
    /// corpus:"LT R6924e Link Sibling Tests"/LinkSibling_Import_LineWithDoc, `Doc="Z1"` as an attribute). When the error comes against the
    /// triggers of the node that assigns the link field is not pinned: such a node with triggers is refused.
    fn xp_sibling_link_conflict(
        &mut self,
        schema: &Schema,
        node: usize,
        rec: &Rec,
        links: &[(usize, Value)],
    ) -> Result<(), Signal> {
        let n = schema.node(node);
        for (own, want) in links {
            if ops::compare(&rec.borrow().fields[*own], want)? == std::cmp::Ordering::Equal {
                continue;
            }
            let triggered = schema.children(node).into_iter().any(|c| {
                let k = schema.node(c);
                k.table_node == Some(node) && k.field == Some(*own) && !k.triggers.is_empty()
            });
            if triggered || n.name != n.xml_name {
                return unsupported(
                    "XmlPort import of a link field with another value than the blank link of a LinkTable before it, with triggers on its node or an XmlName (not pinned)",
                );
            }
            return Err(xerr(
                format!(
                    "The data conflicts with the LinkTable and LinkFields setup of Table {}.",
                    n.name
                ),
                "XmlPortData",
            ));
        }
        Ok(())
    }

    /// A container text element inside a table element that holds only table elements linked to it
    /// (xmlports/shapes-properties/QrXpContainerOccurs.al:91-104, QR_Import_Present: `<lines>` in `<head>`).
    /// Every row of the container is linked to the record above: `H1/10=5;H1/20=7;H2/10=1` (QR_Import_Present). Right below a
    /// table element only the first row gets the link and a later one has 0 in a link field outside the primary key
    /// (xmlports/TestXmlPortTriggersReplaceViewContracts.al:414). Both fit a link set once and kept by Init for the fields of the
    /// primary key, which is what this does; a link field outside the primary key in a container is not pinned and is refused.
    pub(super) fn xp_import_linked_container(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        elem: &Elem,
    ) -> Result<(), Signal> {
        for c in schema.children(node) {
            let n = schema.node(c);
            let t = self.table(&self.xp_record(inst, n)?)?;
            if n.link_fields.iter().any(|(own, _)| !t.keys[0].contains(own)) {
                return unsupported(format!(
                    "XmlPort import of the table element {} in a container text element with a link field outside its primary key (not pinned)",
                    n.xml_name
                ));
            }
        }
        self.xp_import_attrs(inst, schema, node, elem, None)?;
        let mut seq = Sequence::new(schema, node);
        let mut linked: Vec<usize> = Vec::new();
        for ce in elem.elements() {
            let Some(child) = seq.accept(schema, ce)? else {
                continue;
            };
            let first = !linked.contains(&child);
            linked.push(child);
            self.xp_import_record(
                inst,
                schema,
                child,
                ce,
                RowAt {
                    keep_key: !first,
                    ..RowAt::new(first)
                },
            )?;
            if Self::xp_import_stopped(inst) {
                return Ok(());
            }
        }
        seq.finish(schema)
    }

    /// The attributes and elements below field element `node`: its own text is the field's value, the attributes and the leaf
    /// text and field elements after it fill their variables and fields (corpus:"LT AF XmlPort Attr Children"/AF_Attributes_In_FieldElement,
    /// 277-288, 306-315: `<Name Lang="de" Kind="K9">Beta</Name>`, `<Name>Gamma<Child>cc</Child></Name>`, `<Name>Delta<Lang>fr</Lang></Name>`).
    pub(super) fn xp_import_field_children(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        elem: &Elem,
        assigned: &mut Vec<usize>,
    ) -> Result<(), Signal> {
        // A field attribute of a field element that the document lacks: an Optional one stays blank, a Required one (also by
        // default) fails the schema check as on a table element (corpus:"LT Y68 XP Tests"/Q6_FieldElement_Attributes_Import
        // Q6_FieldElement_Attributes_Import `lang missing`, `req missing`; corpus master 0d01b0cc); `xp_import_attrs` raises it.
        // A text attribute Optional skips its trigger (`tag missing`); a Required one that is missing here is not pinned.
        for a in schema.children(node) {
            let n = schema.node(a);
            if n.kind == ir::XmlNodeKind::TextAttr
                && n.required == Some(true)
                && !elem.attrs.iter().any(|(name, _)| *name == n.xml_name)
            {
                return unsupported(format!(
                    "XmlPort import of the field element {} without its required text attribute {}: the error is not pinned",
                    schema.node(node).xml_name,
                    n.xml_name
                ));
            }
        }
        self.xp_import_attrs(inst, schema, node, elem, Some(assigned))?;
        let mut seq = Sequence::new(schema, node);
        for ce in elem.elements() {
            let Some(child) = seq.accept(schema, ce)? else {
                continue;
            };
            match schema.node(child).kind {
                ir::XmlNodeKind::Field => assigned.push(self.xp_assign_field_elem(inst, schema, child, ce)?.0),
                ir::XmlNodeKind::Text => {
                    Self::xp_refuse_self_closed_leaf(schema, child, ce)?;
                    self.xp_assign_variable(inst, schema, child, ce.text())?
                }
                _ => {
                    return unsupported(
                        "XmlPort import of a node below a field element other than an attribute or a leaf element",
                    );
                }
            }
        }
        seq.finish(schema)
    }

    /// Stores the buffer of table element `node`: it is inserted with its triggers and events, as
    /// `Insert(true)` does (corpus:"Probe XmlPort Contracts"/XmlPortImport_RunsTheTableInsertTriggersAndEvents).
    /// A row with the same key is modified when `AutoUpdate` or `AutoReplace` is on: `AutoReplace`
    /// replaces the whole buffer and `AutoUpdate` changes only the fields the document carries, and
    /// both keep the row's SystemId
    /// (corpus:"Probe XmlPort More"/Import_AutoReplace_ReplacesTheWholeBuffer_KeepsSystemId,
    /// :Import_AutoUpdate_ChangesOnlyTheCarriedFields_KeepsSystemId, corpus: .
    /// The `OnBefore...Record` and `OnAfter...Record` triggers bracket it, and `AutoSave = false`
    /// leaves the storing to them (xmlports/TestXmlPortAdvanced.al:XmlPort_AutoSaveFalse_...).
    /// `save`: the only save, or the second save of a row stored before its linked child rows, a Modify (see
    /// `xp_import_record`). Returns what the save did (`Saved`).
    pub(super) fn xp_save_record(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        assigned: &[usize],
        save: Save,
    ) -> Result<Saved, Signal> {
        let n = schema.node(node);
        let rec = self.xp_record(inst, n)?;
        let t = self.table(&rec)?;
        let temporary = rec.borrow().temporary;
        let again = matches!(save, Save::Again { .. });
        let has_assign_trigger = schema.children(node).iter().any(|&c| assign_trigger(schema.node(c)));
        let stored_again = stored_again_assigned(schema, node, again, temporary);
        // A row whose first save a trigger skipped is not stored again in the measured shapes (`skipped_again`).
        if let Save::Again {
            first: FirstSave::Skipped,
        } = save
            && self.xp_skipped_not_stored_again(inst, schema, node)?
        {
            return Ok(Saved::SkippedAgain);
        }
        // What follows a first save that stored nothing otherwise, or a request of a field trigger the import does not act
        // on, is not pinned where triggers assign fields.
        if let Save::Again {
            first: FirstSave::Skipped | FirstSave::Other,
        } = save
            && has_assign_trigger
            && stored_again
        {
            return unsupported(
                "XmlPort import of a table element stored again after its linked child rows, whose first save stored no row or followed a Skip, Break or BreakUnbound of a field trigger, with triggers that assign fields (not pinned)",
            );
        }
        if again {
            // The insert of a row whose key already existed fails after the row's child rows and before its second
            // OnBeforeModifyRecord, with the table's "already exists" error (corpus:"LT XmlPort Trigger Flow"/NoAutoReplace_ExistingParentWithChild
            // NoAutoReplace_ExistingParentWithChild: trace ends at `C.ai=10`, then DB:RecordExists).
            self.raise_deferred_insert_of(&t, &rec)?;
        }
        let pk = t.primary_key(&rec.borrow().fields);
        self.note_row_code_read();
        let stored = self.xp_stored_row(&rec)?;
        if again && stored.is_none() {
            return unsupported(format!(
                "XmlPort import: the row of table element {} stored before its child rows is gone after them (not pinned)",
                n.xml_name
            ));
        }
        let modify = stored.is_some() && (again || n.auto_update || n.auto_replace);
        // A temporary table element saves without the table's triggers: pinned for a nested one with AutoReplace
        // (corpus:"LT XmlPort Trigger Flow"/TempChild_AutoReplace, trace corpus:"LT XmlPort Trigger Flow"/TempChild_AutoReplace: no `tC+` or `tC~`) and for the insert of a new row
        // (format-evaluate/Y14Small.al:419, a top-level element: no OnInsert, corpus master). The modify of a row a
        // temporary table element already holds is not pinned: refused where the table has a trigger.
        let nested = n.parent.is_some_and(|p| schema.node(p).kind == ir::XmlNodeKind::Table);
        let pinned_temp = nested && n.auto_replace;
        let run_triggers = !(temporary && (pinned_temp || !modify));
        if temporary
            && n.auto_save
            && modify
            && !pinned_temp
            && (self.table_trigger(&t, "OnInsert").is_some()
                || self.table_trigger(&t, "OnModify").is_some()
                || !self.ext_triggers(&t, "OnInsert").is_empty()
                || !self.ext_triggers(&t, "OnModify").is_empty())
        {
            return unsupported(format!(
                "XmlPort import into the temporary table element {} of a row it already holds, whose table has an insert or modify trigger (whether it runs is not pinned)",
                n.xml_name
            ));
        }
        let (before, after) = if modify {
            ("onbeforemodifyrecord", "onaftermodifyrecord")
        } else {
            ("onbeforeinsertrecord", "onafterinsertrecord")
        };
        let has_init_trigger = n.trigger("onafterinitrecord").is_some();
        // A field the document does not carry; system fields keep the stored row's values on every path.
        let uncarried_skip = |p: usize| assigned.contains(&p) || t.fields[p].id >= 2_000_000_000;
        let init_differs = || {
            has_init_trigger
                && stored
                    .as_ref()
                    .is_some_and(|old| !same_fields(old, &rec.borrow().fields, uncarried_skip))
        };
        // AutoUpdate of an existing row whose triggers assign fields, or whose OnAfterInitRecord left a field the document does
        // not carry other than the stored row holds (the two shapes main refused): the save takes the stored row with the
        // fields the document carries, as the record holds them, before OnBeforeModifyRecord, which sees that row (corpus PR
        // 1550, XpAutoUpdateAssign.al KeyTrig_Existing_NameCarried, _NameAbsent, FieldTrig_Existing, TextTrig_Existing,
        // InitTrig_Existing_NameCarried, _NameAbsent: what the triggers assign to a field the document does not carry is
        // dropped). Assumption `xmlport-autoupdate-assign-triggers` until the probe is pinned.
        let merged = if modify
            && autoupdate_assigned(schema, node, again, temporary)
            && (has_assign_trigger || init_differs())
        {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportAutoupdateAssignTriggers);
            self.xp_take_stored_row(&rec, &pk, assigned)?;
            Some(rec.borrow().fields.clone())
        } else {
            None
        };
        // Skip and BreakUnbound leave this record out (no insert, no after trigger), Break leaves it out and ends the import
        // (P112_Import_Skip, _Break, _BreakUnbound at beforeIns2).
        let pending = Self::xp_flow(inst);
        match self.xp_site(inst, schema, node, before)? {
            Some(Flow::Skip) if before == "onbeforeinsertrecord" => return Ok(Saved::InsertSkipped { pending }),
            Some(Flow::Skip | Flow::Unbound) => return Ok(Saved::NotStored),
            Some(Flow::Break) => {
                Self::xp_stop_import(inst);
                return Ok(Saved::NotStored);
            }
            _ => {}
        }
        if n.auto_save {
            if let Some(row) = merged {
                // The measured OnBeforeModifyRecord only reads the row: one that changes it is not pinned.
                if !same_fields(&row, &rec.borrow().fields, |_| false) {
                    return unsupported(
                        "AutoUpdate with triggers that assign fields and an OnBeforeModifyRecord that changes the row (which values win is not pinned)",
                    );
                }
            } else if modify && !n.auto_replace {
                // AutoUpdate changes only the fields the document carries.
                if has_assign_trigger && !stored_again {
                    return unsupported("AutoUpdate with triggers that assign fields (which values win is not pinned)");
                }
                let imported = self.xp_take_stored_row(&rec, &pk, assigned)?;
                let uncarried_same = same_fields(&imported, &rec.borrow().fields, uncarried_skip);
                // A row stored again after its linked child rows, whose attribute or field triggers assign fields of it: the
                // record and the stored row hold the same value in every field the document does not carry, so the stored row
                // ends the same whichever of the two the save writes. Otherwise which value wins is not pinned.
                if has_assign_trigger {
                    if !uncarried_same {
                        return unsupported(
                            "XmlPort import of a table element stored again after its linked child rows, whose record differs from the stored row in a field the document does not carry, with triggers that assign fields (which values win is not pinned)",
                        );
                    }
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::XmlportStoredAgainAssignTriggers,
                    );
                }
                // An OnAfterInitRecord that assigns a field the document does not carry: which of its value and the stored
                // one wins is not pinned. When both are equal it does not matter (corpus:"LT XmlPort Trigger Flow"/NoAutoReplace_NewParentTwoChildren
                // NoAutoReplace_NewParentTwoChildren, corpus:"LT XmlPort Trigger Flow"/NoAutoReplace_ExistingChildUnderNewParent log only).
                if has_init_trigger && !uncarried_same {
                    return unsupported(
                        "AutoUpdate with an OnAfterInitRecord that assigns fields the document does not carry (which values win is not pinned)",
                    );
                }
            } else if modify {
                // The row keeps its system fields.
                let old = stored.expect("modify implies a stored row");
                let mut r = rec.borrow_mut();
                // System fields only: never RelationFieldNo (field 22), so no mark is at stake (`al_write`).
                for (i, f) in t.fields.iter().enumerate() {
                    if f.id >= 2_000_000_000 {
                        r.fields[i] = old[i].clone();
                    }
                }
            }
            // A duplicate key raises the table's own error, as an AL Insert does.
            self.ret_used = false;
            let method = if modify { RecordOp::Modify } else { RecordOp::Insert };
            self.tx.insert_from_import = !modify;
            self.tx.write_of_al = (!modify).then_some(crate::state::WriteOfAl::ImportInsert);
            let saved = self.record_op(method, &rec, &mut [Value::Boolean(run_triggers)]);
            self.tx.write_of_al = None;
            saved?;
        }
        // A Break after the insert ends the import with this record in (P112_Import_Break, afterIns2).
        if self.xp_site(inst, schema, node, after)? == Some(Flow::Break) {
            Self::xp_stop_import(inst);
        }
        Ok(if n.auto_save { Saved::Stored } else { Saved::NotStored })
    }

    /// Reads the stored row of `rec`'s key into `rec` and puts back the fields the document carried (`assigned`) as `rec`
    /// held them: the row an AutoUpdate save writes. Returns the record as it was before.
    fn xp_take_stored_row(
        &mut self,
        rec: &Rec,
        pk: &[Value],
        assigned: &[usize],
    ) -> Result<al_builtins::record_fields::Fields, Signal> {
        let imported = rec.borrow().fields.clone();
        self.ret_used = true;
        self.record_op(RecordOp::Get, rec, &mut pk.to_vec())?;
        let mut r = rec.borrow_mut();
        for &p in assigned {
            al_write(&mut r.fields, p, imported[p].clone());
        }
        Ok(imported)
    }

    // ------------------------------------------------- VariableText, FixedText
}

/// Which save of a table element `xp_save_record` runs.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Save {
    /// The only save, or the first of a row stored before its linked child rows.
    Once,
    /// The second save of a row stored before its linked child rows, and how its first save ended.
    Again { first: FirstSave },
}

/// Where an element of a table element stands, read by `xp_import_record`.
#[derive(Clone, Copy)]
pub(super) struct RowAt {
    /// False for the second and later elements of a table element under the same parent: only the first gets the link
    /// (corpus:"Probe XmlPort More"/Nested_Export_GroupsTheChildrenUnderTheirParent_ImportLinksOnlyTheFirstChild).
    pub(super) first_of_node: bool,
    /// As Init: the primary key of the row before stays (`xp_import_linked_container`).
    pub(super) keep_key: bool,
    /// The row above it was skipped as the pin's suite: an OnAfterInitRecord Skip skips it whole (`skipped_again`).
    pub(super) under_skipped: bool,
    /// The row above is in the shape `xmlport-stored-again-assign-triggers` names (`attr_flow_measured`).
    pub(super) parent_measured: bool,
}

impl RowAt {
    pub(super) fn new(first_of_node: bool) -> RowAt {
        RowAt {
            first_of_node,
            keep_key: false,
            under_skipped: false,
            parent_measured: false,
        }
    }
}

/// The save of `xp_save_record` in which triggers that assign fields of the row may run: a table element right below the
/// root text element, AutoSave without AutoUpdate or AutoReplace, a real table, stored before its linked child rows and
/// stored again after them (`again`), whose children are field attributes, text attributes, table elements and field
/// elements of its own without nodes below them. Measured with an OnAfterAssignField of the key attribute and an
/// OnAfterAssignVariable of a text attribute, child and grandchild rows (corpus PR 1550, XpAutoUpdateAssign.al Suite_Fresh),
/// and with an OnAfterAssignField of the key field element (same file, Again_FieldElementTrigger); assumption
/// `xmlport-stored-again-assign-triggers` until the probe is pinned.
pub(super) fn stored_again_assigned(schema: &Schema, node: usize, again: bool, temporary: bool) -> bool {
    let n = schema.node(node);
    // The children the import reads a field trigger's Skip, Break or BreakUnbound from (`FieldFlow`), and table elements.
    let measured_children = schema.children(node).iter().all(|&c| {
        let cn = schema.node(c);
        matches!(
            cn.kind,
            ir::XmlNodeKind::FieldAttr | ir::XmlNodeKind::TextAttr | ir::XmlNodeKind::Table
        ) || (cn.kind == ir::XmlNodeKind::Field && schema.children(c).is_empty())
    });
    again && below_root(schema, node) && measured_children && plain_autosave(n) && !temporary
}

/// The AutoUpdate save in which triggers that assign fields of an existing row may run: a table element right below the root
/// text element of a Format = Xml port, AutoSave and AutoUpdate without AutoReplace, a real table, saved once (not `again`),
/// whose children are all field elements of its own and text elements without nodes below them. Measured with an
/// OnAfterAssignField of the key field element and of a carried field element, an OnAfterAssignVariable of a text element
/// and an OnAfterInitRecord (corpus PR 1550, XpAutoUpdateAssign.al KeyTrig_*, FieldTrig_Existing, TextTrig_Existing,
/// InitTrig_*); assumption `xmlport-autoupdate-assign-triggers` until it is pinned.
fn autoupdate_assigned(schema: &Schema, node: usize, again: bool, temporary: bool) -> bool {
    let n = schema.node(node);
    let leaf_elements = schema.children(node).iter().all(|&c| {
        let cn = schema.node(c);
        schema.children(c).is_empty() && matches!(cn.kind, ir::XmlNodeKind::Field | ir::XmlNodeKind::Text)
    });
    schema.xp().format == ir::XmlFormat::Xml
        && leaf_elements
        && !again
        && below_root(schema, node)
        && n.auto_save
        && n.auto_update
        && !n.auto_replace
        && !n.use_temporary
        && !temporary
}

/// Whether `a` and `b` hold the same value in every field position `skip` does not exclude.
fn same_fields(a: &[Value], b: &[Value], skip: impl Fn(usize) -> bool) -> bool {
    (0..a.len()).all(|p| {
        skip(p)
            || matches!(
                al_builtins::ops::compare_order(&a[p], &b[p]),
                Ok(std::cmp::Ordering::Equal)
            )
    })
}

/// A table element with linked and unlinked table elements below it runs only in the pinned shape: the linked ones first in
/// the schema and no triggers.
fn refuse_unmeasured_mix(schema: &Schema, n: &ir::XmlNode, table_children: &[usize]) -> Result<(), Signal> {
    let linked = |c: usize| schema.node(c).link_node.is_some() && !link_sibling(schema, c);
    let linked_first = table_children.iter().skip_while(|&&c| linked(c)).all(|&c| !linked(c));
    let quiet = n.triggers.is_empty() && table_children.iter().all(|&c| schema.node(c).triggers.is_empty());
    if linked_first && quiet {
        return Ok(());
    }
    unsupported(
        "XmlPort import of a table element with table elements below it of which only some name a LinkTable (not pinned)",
    )
}
