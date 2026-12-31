//! Import of a Format = Xml port: the document, containers, attributes and fields.

use super::*;

impl Session {
    pub(super) fn xp_import(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        guarded: bool,
        static_form: bool,
    ) -> Result<Value, Signal> {
        // An import ignores the SourceTableView of an element that is not linked (corpus:xmlport:"LT AG XP Source Table View");
        // a filter on a linked one is not pinned on import. An XML import refuses it when it reaches an element of that table element
        // (`xp_import_record`): an import never touches the record of a table element the document has no element of.
        if let Some(n) = schema.xp().nodes.iter().find(|n| {
            schema.xp().format != ir::XmlFormat::Xml
                && n.link_node.is_some()
                && n.source_view
                    .as_deref()
                    .is_some_and(|v| crate::views::view_clauses(v).filters)
        }) {
            return unsupported(format!(
                "XmlPort import: sourcetableview with a filter on the linked tableelement {} is not pinned",
                n.name
            ));
        }
        // A second Import on an instance that imported reads nothing and stores nothing: only OnPreXmlPort and OnPostXmlPort run
        // again, also after SetSource on the same or a new stream, with or without Codeunit.Run (corpus:"LT XpT Static And Instance"/Instance_ImportTwiceSameSource:
        // nothing stored again; corpus:"LT QR XP Container Tests"
        // TT_ImportTwice_SameSource, _SameStreamAgain, _NewSourceOtherRows, _NewSourceSameRows, _Direct on corpus writer TT's
        // branch al-runtime-rs-staging-tt; former assumption `xmlport-import-again` (pinned on corpus master since bump 1030)). Pinned for an unguarded XML import after one that
        // succeeded; the rest is refused.
        if inst.borrow().xp_text.iter().any(|(k, _)| *k == XP_IMPORTED) {
            if guarded || schema.xp().format != ir::XmlFormat::Xml {
                return unsupported(
                    "a second Import on the same XmlPort instance, guarded or of a Format other than Xml (not pinned)",
                );
            }
            if inst.borrow().xp_text.iter().any(|(k, _)| *k == XP_IMPORT_FAILED) {
                return unsupported(
                    "a second Import on the same XmlPort instance after an Import that failed (not pinned)",
                );
            }
            // Pinned by corpus:"LT QR XP Container Tests" TT_ImportTwice_SameSource, TT_ImportTwice_SameStreamAgain, TT_ImportTwice_NewSourceOtherRows, TT_ImportTwice_NewSourceSameRows, TT_ImportTwice_Direct (was assumption `xmlport-import-again`).
            // A schema without a table element reads the new source again, its globals kept (al-runner issue 6657;
            // corpus:"LT Y66 XmlPort Var Members"/Y66_XmlPortVar_Twice `got = a;a;`).
            if schema.xp().nodes.iter().any(|n| n.table.is_some()) {
                return Ok(Value::Null);
            }
        }
        if guarded {
            // A guarded import needs a transaction world of its own, which BC refuses to open
            // while the caller holds an uncommitted write; the static form turns the refusal
            // into false, the instance form raises it
            // (corpus:"Test XmlPort Import Write Tx"/StaticGuardedImport_WithUncommittedWrite_ReturnsFalse_AndImportsNothing,
            // :InstanceGuardedImport_WithUncommittedWrite_IsRefused_AndImportsNothing).
            if static_form && self.xp_static_import_blocked()? {
                return Ok(Value::Boolean(false));
            }
            if self.in_write_transaction()? {
                if self.tx_model == TxModel::AutoRollback {
                    return unsupported("guarded XmlPort.Import with a pending write under AutoRollback (not pinned)");
                }
                return Err(self.transaction_stopped());
            }
            if self.tx.try_depth > 0 && !(static_form && self.import_in_try_measured()) {
                return unsupported("guarded XmlPort.Import inside a TryFunction (not pinned)");
            }
        }
        let writes = self.store.writes();
        // Import begins a transaction of its own, so a write is allowed inside it even under
        // TransactionModel::None, and the transaction ends with the import
        // (codeunits/TestWriteTxTestBoundary.al:WriteTx_Test12_AnXmlPortImportMayWriteUnderNone).
        let began_world = self.no_transaction();
        self.tx.tx_world += 1;
        let result = self
            .xp_import_view_keys(inst, schema)
            .and_then(|()| self.xp_import_unsupported_types(inst, schema))
            .and_then(|()| self.xp_import_document(inst, schema));
        self.tx.tx_world -= 1;
        if result.is_err() && inst.borrow().xp_text.iter().any(|(k, _)| *k == XP_IMPORTED) {
            inst.borrow_mut().xp_text.push((XP_IMPORT_FAILED, String::new()));
        }
        // A Quit ends the import with the records stored so far kept (P112_Import_Quit); `xp_run` reads the request.
        let result = match result {
            Err(Signal::Exit(None)) if Self::xp_flow(inst) == Some(Flow::Quit) => Ok(()),
            other => other,
        };
        // Measured in a TryFunction: an import that succeeds and stores nothing (`import_in_try_measured`).
        if guarded
            && self.tx.try_depth > 0
            && (self.store.writes() != writes || matches!(result, Err(Signal::Error(_))))
        {
            return unsupported(
                "guarded XmlPort.Import inside a TryFunction, one that writes rows or fails (not pinned)",
            );
        }
        match result {
            Ok(()) if guarded => {
                // The import's own transaction ends with it, so a second guarded import is not
                // blocked by the first one's rows
                // (corpus:"Test XmlPort Import Write Tx"/GuardedImport_LeavingImportedRows_DoesNotBlockTheNextGuardedImport).
                if self.tx_model != TxModel::AutoRollback {
                    self.commit_world();
                }
                Ok(Value::Boolean(true))
            }
            Ok(()) => {
                if began_world {
                    self.commit_world();
                }
                Ok(Value::Null)
            }
            // A guarded import that fails returns false and loses its writes; the error stays
            // readable (corpus:"Test XmlPort Import Write Tx"/StaticGuardedImport_FailingSecondElement_ReturnsFalse_AndRollsBackTheFirstRow).
            Err(Signal::Error(e)) if guarded => {
                self.rollback_failed_run();
                self.hold_error(*e)?;
                Ok(Value::Boolean(false))
            }
            Err(other) => Err(other),
        }
    }

    /// Whether a guarded static `Xmlport.Import` is turned into false because the caller holds an uncommitted write: a guarded
    /// import needs a transaction world of its own, which BC refuses to open then
    /// (corpus:"Test XmlPort Import Write Tx"/StaticGuardedImport_WithUncommittedWrite_ReturnsFalse_AndImportsNothing). No
    /// object trigger runs (corpus:"LT XRT Root Table No Children"/RootTableNoChildren_Import_MinZeroTriggersAttribute `triggers import log` empty, a port with
    /// OnPreXmlPort and OnPostXmlPort): `xp_run_body` asks before OnPreXmlPort.
    pub(super) fn xp_static_import_blocked(&mut self) -> Result<bool, Signal> {
        if !self.in_write_transaction()? {
            return Ok(false);
        }
        if self.tx_model == TxModel::AutoRollback {
            return unsupported("guarded XmlPort.Import with a pending write under AutoRollback (not pinned)");
        }
        // Whether the trapped refusal becomes the last error, and with what text, is not pinned: reading it is refused.
        // While the company opens it is the stopped transaction's error (corpus-pr2655:"LT COS Tests", assumption
        // `company-open-pending-transaction`).
        self.last_error = al_builtins::native::unpinned_error();
        if self.opening_company {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::CompanyOpenPendingTransaction);
            if let Signal::Error(e) = self.transaction_stopped() {
                self.last_error = *e;
            }
        }
        Ok(true)
    }

    pub(super) fn xp_import_document(&mut self, inst: &Inst, schema: &Schema) -> Result<(), Signal> {
        let xp = schema.xp();
        let stashed = {
            let mut i = inst.borrow_mut();
            let at = i.xp_text.iter().position(|(k, _)| *k == 12);
            at.map(|a| i.xp_text.remove(a).1)
        };
        let text = match stashed {
            Some(t) => t,
            None => match super::import_encoding::take_raw_decoded(inst, xp)? {
                Some(t) => t,
                None => self.xp_read_source(inst, xp)?,
            },
        };
        // `xp_import` answers a second Import before it gets here.
        inst.borrow_mut().xp_text.push((XP_IMPORTED, String::new()));
        if namespace_rule::applies(xp) {
            if let Some(done) = self.xp_import_by_rule(inst, schema, &text) {
                return done;
            }
            schema.without_rule.set(true);
            schema.refuse_unpinned(super::Dir::Import)?;
            schema.assume(super::Dir::Import);
        }
        let xp = schema.xp();
        // corpus:"Probe XmlPort Contracts"/XmlPortImport_MalformedXml_Throws
        if text.is_empty() {
            return Err(empty_source_error());
        }
        let tops: Vec<usize> = (0..xp.nodes.len()).filter(|&i| xp.nodes[i].parent.is_none()).collect();
        let [top] = tops[..] else {
            return unsupported("XmlPort import with more than one top-level element (not pinned)");
        };
        // With Namespaces and UseDefaultNamespace = true BC fails every import, whatever the document and the root of the port: the
        // rows stay (corpus:"LT XUD Namespace Tests" XUD_*_Import; with a DefaultNamespace
        // corpus:"LT XDN Namespace Tests" XDN_TextLeaf_Import, XDN_Item_Import, XDN_TableRoot_Import, XDN_AttrDefault_Import,
        // XDN_AttrNoDefault_Import; BC 27.5, 28.5 and 29.0 alike).
        if xp.udn_root_prefix {
            return Err(prefixed_import::empty_prefix_error());
        }
        if xp.text_encoding.as_deref() == Some("msdos") {
            return unsupported("XmlPort import into a VariableText port with TextEncoding = MSDOS (not pinned)");
        }
        // An import of a text port whose root is a table element is refused by BC, an export is not
        // (corpus:"LT XpT Variable Text"/Csv_ImportBasic and the other Csv_Import tests).
        if xp.format != ir::XmlFormat::Xml && xp.nodes[top].kind == ir::XmlNodeKind::Table {
            return Err(root_type_error());
        }
        // The root error above is pinned for WINDOWS and UTF16 (corpus:"LT XpT Encoding"/Encoding_ImportCsvWindows, corpus:"LT XpT Encoding"/Encoding_ImportCsvUtf16, corpus:"LT XpT Encoding"/Encoding_ImportCsvUtf8IntoWindowsXmlport); an import that gets further is pinned for
        // WINDOWS into a VariableText port (`import_encoding`, corpus:"XP VTW Tests"), not for UTF16.
        if let Some(enc) = xp
            .text_encoding
            .as_ref()
            .filter(|e| !(e.as_str() == "windows" && xp.format == ir::XmlFormat::VariableText))
        {
            return unsupported(format!(
                "XmlPort import into a VariableText port with TextEncoding = {} (not pinned)",
                enc.to_ascii_uppercase()
            ));
        }
        let table_root = Self::xp_import_root(schema, top)?;
        // A table view (Xmlport.SetTableView, a record with filters) does not stop an import: the rows are inserted as without it,
        // also one the filter does not match (corpus:"LT Y83 Misc Tests"/RequestFilterFields_Import `import
        // with view`, a filter on the key of the first table element; needs the corpus bump).
        if xp.format != ir::XmlFormat::Xml {
            return self.xp_import_text(inst, schema, top, &text);
        }

        if let Some(layout) = prefixed_import::layout(xp) {
            if let Some(result) = self.xp_import_prefixed(inst, schema, top, &text, layout) {
                return result;
            }
        }
        self.xp_import_plain(inst, schema, top, table_root, &text)
    }

    /// The import of a port with the measured namespace rule: `None` for a document that rule does not decide, for which the port
    /// is the one without the rule (`ir::XmlPort::without_rule`), with its answers, refusals and assumptions.
    fn xp_import_by_rule(&mut self, inst: &Inst, schema: &Schema, text: &str) -> Option<Result<(), Signal>> {
        let xp = schema.xp();
        let mut tops = (0..xp.nodes.len()).filter(|&i| xp.nodes[i].parent.is_none());
        let (Some(top), None) = (tops.next(), tops.next()) else {
            return None;
        };
        if text.is_empty() || Self::xp_import_root(schema, top).is_err() {
            return None;
        }
        let root = super::namespace_import::document(xp, top, text).transpose()?;
        al_builtins::assumptions::assume(namespace_rule::ASSUMPTION);
        Some(root.and_then(|root| self.xp_import_read(inst, schema, top, &root)))
    }

    /// Whether the root is a table element, or why an import into this root is not pinned.
    fn xp_import_root(schema: &Schema, top: usize) -> Result<bool, Signal> {
        let xp = schema.xp();
        // A root table element with a leaf text element and a table element is pinned for the export only
        // (`value_then_table_root`, plain_tree.rs; corpus:"LT X63 Tests"/XTT_RootTextAfterOnly_Export, corpus:"LT X63 Tests"/XTT_RootTableAfterOnly_Export, corpus:"LT X63 Tests"/XTT_RootValueOnly_Export).
        // What its import assigns and inserts nothing pins: the nearest import, corpus:"LT XNT Table Root Tests"/XNT_TextTbl_Import
        // XNT_TextTbl_Import, has the text and the table inside a text element.
        if value_then_table_root(schema, top) {
            return unsupported(
                "XmlPort import of a root table element with a leaf text element and a table element right below it (not pinned)",
            );
        }
        let nested_root = root_holding_table(schema, top);
        let table_root = nested_root || root_table_element(schema, top) || plain_tree_root(schema, top);
        if table_root && !nested_root && !root_table_element(schema, top) && !plain_import_root(schema, top) {
            return unsupported(
                "XmlPort import of a root table element with a field element beside a text element, or without MaxOccurs = Once (not pinned)",
            );
        }
        Self::xp_root_triggers_pinned(schema, top)?;
        if !table_root
            && xp.nodes[top].kind == ir::XmlNodeKind::Table
            && schema
                .children(top)
                .iter()
                .any(|&c| xp.nodes[c].kind == ir::XmlNodeKind::Table)
        {
            return unsupported(
                "XmlPort import of a root table element holding a table element, in a shape other than the measured one (not pinned)",
            );
        }
        if !table_root && (xp.nodes[top].kind != ir::XmlNodeKind::Text || schema.children(top).is_empty()) {
            return unsupported("XmlPort import whose root is not a text element with content (not pinned)");
        }
        Ok(table_root)
    }

    /// The import of an Xml document that neither the namespace rule nor `xp_import_prefixed` reads.
    fn xp_import_plain(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        top: usize,
        table_root: bool,
        text: &str,
    ) -> Result<(), Signal> {
        let xp = schema.xp();
        // PreserveWhiteSpace with a default namespace imports as without one (corpus PR 896, corpus:"LT NP4 XmlPort Tests"
        // Y9_XmlPort_Import_PreserveWhiteSpace_WithNamespace).
        let parsed = match &xp.default_ns {
            None if unused_prefix_port(xp)
                && !al_builtins::xmlport::unused_prefix_document_measured(text, &xp.namespaces) =>
            {
                return unsupported(al_builtins::xmlport::UNUSED_PREFIX_DOCUMENT_OTHER);
            }
            None => al_builtins::xmlport::parse(text),
            Some(ns) => self.xp_parse_in_namespace(schema, top, table_root, text, ns)?,
        };
        let root = match parsed {
            Ok(r) => r,
            // A port without namespaces does not find a root element that is in one, by a default namespace or a prefix
            // (corpus:"LT XpT Namespaces"/Import_NoNamespaceXmlportWithNamespacedInput and, for a
            // port whose DefaultNamespace is not used, Import_DefaultNsMatching, _DefaultNsWrong, _DefaultNsViaPrefixDeclaration;
            // corpus:"BD XmlPort Tests"/BdDefaultNamespace_OnRoot, strict and lax; pages/properties/
            // corpus:"LT P121 XP DefNsFalse Test"/P121_ExportImport). Pinned for a text element root of the document's local name.
            Err(ReadFailure::RootInNamespace { prefix, local, ns }) => {
                if prefixed_import::empty_prefix_port(xp, top) {
                    return Err(prefixed_import::empty_prefix_error());
                }
                if let Some(e) = prefixed_import::fields_only_root(xp, top, &prefix, &local, &ns) {
                    return Err(e);
                }
                // Named prefixes on field elements do not change it (corpus:"LT Y83 Namespace Tests"/Ns_DnNsprefix,
                // Ns_PwsPrefix `import dn`, needs the corpus bump).
                if xp.namespaces.iter().all(|(p, _)| !p.is_empty())
                    && xp.nodes.iter().all(|n| {
                        n.ns_prefix.is_none() || matches!(n.kind, ir::XmlNodeKind::Field | ir::XmlNodeKind::FieldAttr)
                    })
                    && xp.nodes[top].kind == ir::XmlNodeKind::Text
                    && local == xp.nodes[top].xml_name
                {
                    return Err(element_not_found(&local));
                }
                return Err(read_failure(ReadFailure::RootInNamespace { prefix, local, ns }));
            }
            Err(failure) => return Err(read_failure(failure)),
        };
        // InlineSchema changes nothing for an import of a document without a schema element (corpus:"LT Y83 Namespace Tests"/Ns_DnInline,
        // Ns_UdnInline `import plain`, `import own ns`, needs the corpus bump). A document that carries a schema element is not
        // pinned.
        fn has_schema(e: &Elem) -> bool {
            e.name.rsplit(':').next() == Some("schema") || e.elements().any(has_schema)
        }
        if xp.inline_schema && has_schema(&root) {
            return unsupported(
                "XmlPort import into a port with InlineSchema = true of a document that holds a schema element (not pinned)",
            );
        }
        // XmlVersionNo = V11 imports as V10 does: a `1.1` declaration is refused by the reader, a control character reference
        // under `1.0` is imported (corpus:"LT Y83 Misc Tests"/Xml_ControlChar_Declarations, Ns_DnV11, Ns_UdnV11, needs the corpus bump;
        // YXmlPortProps.al:621).
        // With PreserveWhiteSpace, white space between elements is passed over (corpus PR 896, corpus:"LT NP4 XmlPort Tests"
        // Y9_XmlPort_Import_PreserveWhiteSpace_NoNamespace: indented rows import as `rows=3`); other text between them is not
        // pinned.
        if xp.preserve_whitespace {
            fn spaced(e: &Elem) -> bool {
                (e.elements().next().is_some()
                    && e.children
                        .iter()
                        .any(|c| matches!(c, Node::Text(t) if !t.trim().is_empty())))
                    || e.elements().any(spaced)
            }
            if spaced(&root) {
                return unsupported(
                    "XmlPort import with PreserveWhiteSpace of white space between elements (not pinned)",
                );
            }
        }
        // An import port with the empty prefix `""` among its Namespaces fails on BC with a schema error that names an element
        // (corpus:"LT Y17 Xp Ns Tests"/XpNs_EmptyPrefixAmongSeveral_Import, `The 'urn:lt-d:Name' element is not declared.`); which
        // element it names is not modelled.
        // With UseDefaultNamespace and DefaultNamespace the default namespace takes its place (corpus:"LT Y83 Namespace Tests"/Ns_UdnDnEprefixUtf8,
        // needs the corpus bump).
        if xp.default_ns.is_none() && xp.namespaces.iter().any(|(p, _)| p.is_empty()) {
            return unsupported("XmlPort import with the empty prefix \"\" among its Namespaces (not modelled)");
        }
        // A prefix on both the root text element and a table element fails every import with an empty prefix in the text
        // (corpus:"LT XpT Namespaces"/Import_PrefixedMatching, corpus:"LT XpT Namespaces"/Import_PrefixedDifferentPrefix, corpus:"LT XpT Namespaces"/Import_PrefixedNoNamespace, corpus:"LT XpT Namespaces"/Import_PrefixedWrongNamespace Import_Prefixed*, corpus:"LT XpT Namespaces"/Import_PrefixedAsExported); other layouts are pinned for the export only
        // (corpus:"LT Y17 Xp Ns Tests"/XpNs_EmptyPrefixAmongSeveral_Export).
        if prefixed_import::empty_prefix_port(xp, top) {
            return Err(prefixed_import::empty_prefix_error());
        }
        if xp
            .nodes
            .iter()
            .any(|n| n.ns_prefix.is_some() && matches!(n.kind, ir::XmlNodeKind::Text | ir::XmlNodeKind::Table))
        {
            return unsupported("XmlPort import with a NamespacePrefix on a text or table element (not pinned)");
        }
        // A port without namespaces ignores a prefix that the root declares and no element uses
        // (corpus:"LT XpT Namespaces"/Import_NoNamespaceXmlportWithUnusedPrefixDecl, `xmlns:z` on the root: imported).
        let mut root = prefixed_import::fields_only_rows(xp, root);
        if xp.namespaces.is_empty() {
            fn uses_prefix(e: &Elem, p: &str) -> bool {
                e.name.split_once(':').is_some_and(|(q, _)| q == p) || e.elements().any(|c| uses_prefix(c, p))
            }
            let unused: Vec<String> = root
                .attrs
                .iter()
                .filter_map(|(n, _)| n.strip_prefix("xmlns:"))
                .filter(|p| !uses_prefix(&root, p))
                .map(|p| format!("xmlns:{p}"))
                .collect();
            root.attrs.retain(|(n, _)| !unused.contains(n));
        }
        if foreign_prefix(&root, &xp.namespaces) {
            return unsupported("XmlPort import of a document with namespaces the port does not declare (not pinned)");
        }
        // An element that carries a prefix of the port needs the port's declaration on the root; other layouts are not pinned.
        for (prefix, uri) in &xp.namespaces {
            fn uses(e: &Elem, p: &str) -> bool {
                e.name.starts_with(p)
                    || e.attrs.iter().any(|(n, _)| n.starts_with(p))
                    || e.elements().any(|c| uses(c, p))
            }
            let marker = format!("{prefix}:");
            if uses(&root, &marker) && root.attr(&format!("xmlns:{prefix}")) != Some(uri.as_str()) {
                return unsupported(format!(
                    "XmlPort import of a document that uses the prefix {prefix} without declaring it on the root (not pinned)"
                ));
            }
        }
        // A root of another name in the port's namespace is not measured for such a port (corpus PR 2280 cells W1 to W3).
        if unused_prefix_port(xp) && root.name != xp.nodes[top].xml_name {
            return unsupported(
                "XmlPort import of a root element of another name, for a port whose Namespaces no element uses (not pinned)",
            );
        }
        if root.name != xp.nodes[top].xml_name {
            return Err(schema_error(format!("The '{}' element is not declared.", root.name)));
        }
        self.xp_import_read(inst, schema, top, &root)
    }

    /// Imports a read document whose root is the port's: a table element as the root is one row (its fields are validated and
    /// the row is inserted, an empty element fails the schema check, corpus:"LT AG XP Import"/QX_RootTableElement_Import), else
    /// the root's children in order.
    fn xp_import_read(&mut self, inst: &Inst, schema: &Schema, top: usize, root: &Elem) -> Result<(), Signal> {
        let xp = schema.xp();
        if root_holding_table(schema, top) {
            return self.xp_import_root_holding_table(inst, schema, top, root);
        }
        if root_table_element(schema, top) || plain_tree_root(schema, top) {
            return self
                .xp_import_record(inst, schema, top, root, RowAt::new(true))
                .map(|_| ());
        }
        let root_triggers = Self::xp_root_triggers_pinned(schema, top)?;
        let walked = self.xp_import_container(inst, schema, top, root);
        if unused_prefix_port(xp) && matches!(walked, Err(Signal::Error(_))) {
            return unsupported("XmlPort import error in a port whose Namespaces no element uses (not pinned)");
        }
        walked?;
        // The root's OnAfterAssignVariable runs after everything (corpus:"LT Y83 Misc Tests"
        // ContainerTriggers_Nested 'import full': `...hdr-aav;root-aav;`). After a Break or Quit it is not pinned.
        if root_triggers {
            if Self::xp_import_stopped(inst) || Self::xp_flow(inst).is_some() {
                return unsupported(
                    "Break or Quit in an import with an OnAfterAssignVariable on the root text element (not pinned)",
                );
            }
            self.xp_container_assigned(inst, schema, top, root)?;
        }
        Ok(())
    }

    /// The root element of an import into a port with `UseDefaultNamespace = true` and no `DefaultNamespace`, whose elements
    /// are all in BC's namespace of the port (corpus:"BD XmlPort Tests"/SqUseDefaultNamespace_NoDefaultNamespace,
    /// xmlport 89580): a root in that namespace, by default or by a prefix, is read with local names; a root in another
    /// namespace or in none is not found; a first child in no namespace below a root with one child fails the schema check.
    /// Pinned for a text element root whose name the document's root has.
    pub(super) fn xp_parse_in_namespace(
        &self,
        schema: &Schema,
        top: usize,
        table_root: bool,
        text: &str,
        ns: &str,
    ) -> Result<Result<Elem, ReadFailure>, Signal> {
        use al_builtins::xmlport::InNamespace;
        let xp = schema.xp();
        let root_node = &xp.nodes[top];
        if table_root || root_node.kind != ir::XmlNodeKind::Text {
            return unsupported(
                "XmlPort import with UseDefaultNamespace into a port whose root is not a text element (not pinned)",
            );
        }
        let root_decls: &[(String, String)] = if unused_prefix_port(xp) { &xp.namespaces } else { &[] };
        match al_builtins::xmlport::parse_in_namespace(text, ns, root_decls) {
            Ok(InNamespace::Tree(e)) => Ok(Ok(e)),
            // The namespace of an unused prefix of the port (XpBlankNsImportPorts.al 69280 to 69283; XpBlankNsBodyPorts.al 69360 to
            // 69368 for Direction = Both and for table and field elements, 69369 for each of two prefixes).
            Ok(InNamespace::RootElsewhere { local, ns })
                if local == root_node.xml_name && root_decls.iter().any(|(_, uri)| *uri == ns) =>
            {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportEmptyNamespacePrefix);
                Err(prefixed_import::not_declared(&ns, &local))
            }
            Ok(InNamespace::RootElsewhere { local, .. }) if local == root_node.xml_name => {
                Err(element_not_found(&local))
            }
            Ok(InNamespace::FirstChildInNone { root, child })
                if root == root_node.xml_name
                    && matches!(schema.children(top)[..], [only] if xp.nodes[only].xml_name == child) =>
            {
                Err(schema_error(format!(
                    "The element '{root}' in namespace '{ns}' has invalid child element '{child}'. List of possible elements expected: '{child}' in namespace '{ns}'."
                )))
            }
            // An attribute of the root prefixed into the port's namespace is not the port's attribute, which is in no namespace:
            // the schema check fails before anything is imported (writer TF's branch al-runtime-rs-staging-pub-tf,
            // corpus:"LT SG XP Occurs Tests" TF_NsAttr_Import_Qualified `prefixed attributes`, a declared
            // text attribute of the root). Pinned for a port without DefaultNamespace (BC's own namespace), the case
            // `xmlport-udn-text-attribute` registers.
            Ok(InNamespace::RootAttributeInNamespace(attr))
                if xp
                    .default_ns
                    .as_deref()
                    .is_some_and(|d| d.starts_with("urn:microsoft-dynamics-nav/xmlports/x"))
                    && schema
                        .children(top)
                        .iter()
                        .any(|&c| xp.nodes[c].kind == ir::XmlNodeKind::TextAttr && xp.nodes[c].xml_name == attr) =>
            {
                Err(attribute_not_declared(&format!("{ns}:{attr}")))
            }
            Ok(_) => {
                unsupported("XmlPort import with UseDefaultNamespace of a document of a shape the corpus does not pin")
            }
            Err(e) => Ok(Err(e)),
        }
    }

    /// The text of the source stream from its read position, which moves to the end. A byte order
    /// mark decides the encoding, else the text is UTF-8; the stream's own encoding does not matter.
    pub(super) fn xp_read_source(&mut self, inst: &Inst, xp: &ir::XmlPort) -> Result<String, Signal> {
        let text_encoding = super::import_encoding::text_import_encoding(inst, xp)?;
        let bytes = self.xp_read_source_bytes(inst, xp)?;
        if text_encoding == Some(al_builtins::stream::Encoding::Windows) {
            return super::import_encoding::decode_windows_source(&bytes);
        }
        Self::xp_decode_source(bytes, text_encoding)
    }

    /// The bytes of the source stream an import reads (see `xp_read_source`).
    pub(super) fn xp_read_source_bytes(&mut self, inst: &Inst, xp: &ir::XmlPort) -> Result<Vec<u8>, Signal> {
        let Value::Library(_, h) = inst.borrow().globals[xp.source_slot].clone() else {
            return unsupported("XmlPort import without SetSource (a file dialog is not supported)");
        };
        let mut g = h.borrow_mut();
        let LibraryValue::InStream(st) = &mut *g else {
            return unsupported("XmlPort import without SetSource (a file dialog is not supported)");
        };
        al_builtins::stream_live_view::follow_for_read(st)?;
        // An XML import reads the whole stream, also one read to its end before SetSource, and leaves its read position where it
        // was (corpus:"LT QR XP Container Tests" TT_Import_SourceReadBefore, TT_ImportTwice_SameSource `source at end` No; former
        // assumption `xmlport-import-whole-source`, pinned on corpus master since bump 1030). From a position inside the stream:
        // `Assumption::XmlPortXmlImportInsideSource`. A text-format import takes the bytes from the read position on.
        let bytes = if xp.format == ir::XmlFormat::Xml {
            let pos = st.pos.get();
            if pos != 0 && pos < st.len() {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlPortXmlImportInsideSource);
            }
            st.with_data(<[u8]>::to_vec)
        } else {
            st.drain()
        };
        al_builtins::stream_borrowed::left_in(st);
        Ok(bytes)
    }

    /// The text of source `bytes`: a byte order mark decides the encoding, else UTF-8 (`text_encoding` UTF-8: a VariableText port
    /// read under UTF-8, see the arm below).
    pub(super) fn xp_decode_source(
        bytes: Vec<u8>,
        text_encoding: Option<al_builtins::stream::Encoding>,
    ) -> Result<String, Signal> {
        if let Some(rest) = bytes.strip_prefix(&[0xFF, 0xFE]) {
            let units: Vec<u16> = rest.chunks_exact(2).map(|p| u16::from_le_bytes([p[0], p[1]])).collect();
            return utf16_declared_utf8(String::from_utf16_lossy(&units));
        }
        // A UTF-16 little endian document without a byte order mark that starts with `<` is read as UTF-16 (a TextEncoding::UTF16
        // OutStream writes no byte order mark and the document declares encoding="UTF-16": xmlports/import/
        // corpus:"LT XLT Tests", Import runner at line 395 and BothTemporary_Import_OneParentOneChild).
        if bytes.len() >= 2 && bytes[0] == b'<' && bytes[1] == 0 {
            let units: Vec<u16> = bytes
                .chunks_exact(2)
                .map(|p| u16::from_le_bytes([p[0], p[1]]))
                .collect();
            return utf16_declared_utf8(String::from_utf16_lossy(&units));
        }
        // A UTF-16 big endian document, with the byte order mark FE FF or without one when it starts with `<`, is read as UTF-16
        // when it declares utf-16 or (without a mark) nothing; one without a mark that declares utf-8 fails at the first NUL after
        // the declaration (corpus:"LT AH XmlPort Utf16 Tests", BigEndian_*: `'.', hexadecimal value 0x00, is an invalid
        // character. Line 1, position 39.` after the 38 characters of the declaration). Other declarations are not pinned.
        let bom_be = bytes.starts_with(&[0xFE, 0xFF]);
        if bom_be || (bytes.len() >= 2 && bytes[0] == 0 && bytes[1] == b'<') {
            let body = if bom_be { &bytes[2..] } else { &bytes[..] };
            let units: Vec<u16> = body.chunks_exact(2).map(|p| u16::from_be_bytes([p[0], p[1]])).collect();
            let text = String::from_utf16_lossy(&units);
            let declared = text
                .strip_prefix("<?xml")
                .and_then(|_| text.split_once("?>"))
                .map(|(decl, rest)| {
                    (
                        decl.to_ascii_lowercase(),
                        decl.chars().count() + 2,
                        rest.starts_with('<'),
                    )
                });
            let says = |d: &str, enc: &str| {
                d.contains(&format!("encoding=\"{enc}\"")) || d.contains(&format!("encoding='{enc}'"))
            };
            return match declared {
                Some((d, _, _)) if says(&d, "utf-16") => Ok(text),
                None if !bom_be => Ok(text),
                Some((d, len, true)) if !bom_be && says(&d, "utf-8") && !d.contains('\n') && !d.contains('\r') => {
                    Err(xerr(
                        format!(
                            "'.', hexadecimal value 0x00, is an invalid character. Line 1, position {}.",
                            len + 1
                        ),
                        "XmlPortImport:Xml",
                    ))
                }
                _ => unsupported("XmlPort import of a UTF-16 big endian document with this declaration (not pinned)"),
            };
        }
        let rest = bytes.strip_prefix(&[0xEF, 0xBB, 0xBF]).unwrap_or(&bytes);
        match std::str::from_utf8(rest) {
            // A document that declares utf-16 in bytes without a UTF-16 byte order mark cannot be read
            // (corpus:"LT XpT Import Basic"/Import_PrologUtf16Declared).
            Ok(t)
                if t.starts_with("<?xml")
                    && t.split_once("?>").is_some_and(|(decl, _)| {
                        let d = decl.to_ascii_lowercase();
                        d.contains("encoding=\"utf-16\"") || d.contains("encoding='utf-16'")
                    }) =>
            {
                Err(xerr(
                    "There is no Unicode byte order mark. Cannot switch to Unicode.",
                    "XmlPortImport:Xml",
                ))
            }
            Ok(t) => Ok(t.to_string()),
            // A document that declares iso-8859-1 is read as Latin-1 (corpus:"LT XpT Encoding"/Encoding_ImportXmlDeclaredLatin1: a Windows
            // stream with `Mü` imports as `Mü`). Other declarations are not pinned.
            // A VariableText import under UTF-8 (declared, or set over a declared WINDOWS) reads each byte that is not UTF-8 as
            // U+FFFD (corpus:"XP VTW Tests"/VTW_Columns_WindowsFile_SetUtf8_Semicolon_Import, corpus:"XP VTW Tests"/VTW_Fields_Utf8_WindowsFile_Import
            // VTW_Fields_Utf8_WindowsFile_Import: `caf� M�ller �5` for the Windows-1252 bytes E9, FC, 80).
            Err(_) if text_encoding == Some(al_builtins::stream::Encoding::Utf8) => {
                Ok(String::from_utf8_lossy(rest).into_owned())
            }
            Err(_) if declares_latin1(rest) => Ok(rest.iter().map(|&b| char::from(b)).collect()),
            Err(_) => unsupported("XmlPort import of a source that is not UTF-8 or UTF-16 (not pinned)"),
        }
    }

    /// Runs an object trigger (OnInitXmlPort) as a trigger the flow builtins may end.
    pub(super) fn xp_run_object_trigger(&mut self, inst: &Inst, routine: usize) -> Result<(), Signal> {
        let object = inst.borrow().object as usize;
        {
            let mut s = inst.borrow_mut();
            s.xp_text.retain(|(k, _)| *k != 9);
            s.xp_text.push((9, self.depth.to_string()));
        }
        let result = self.call(object, routine, inst.clone(), Vec::new()).map(|_| ());
        self.report.flow_unwind = None;
        inst.borrow_mut().xp_text.retain(|(k, _)| *k != 9);
        result
    }

    pub(super) fn xp_run_trigger(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        name: &str,
    ) -> Result<(), Signal> {
        match schema.node(node).trigger(name) {
            Some(r) => {
                // `CurrentPath` in a trigger of an export is the path of the element; in an import and outside the triggers it
                // is empty (metadata/session-system/P94XpPathFlow.al: Export_PathsInTriggers,
                // Import_PathsInTriggers).
                let exporting = inst.borrow().xp_text.iter().any(|(k, _)| *k == 6);
                if exporting {
                    let path = Self::xp_node_path(schema, node);
                    let mut s = inst.borrow_mut();
                    s.xp_text.retain(|(k, _)| *k != 7);
                    s.xp_text.push((7, path));
                }
                {
                    let mut s = inst.borrow_mut();
                    s.xp_text.retain(|(k, _)| *k != 9);
                    s.xp_text.push((9, self.depth.to_string()));
                }
                let run = |me: &mut Self| me.call(schema.object, r, inst.clone(), Vec::new()).map(|_| ());
                let result = if exporting && name == "onaftergetrecord" {
                    self.xp_run_lines_trigger(inst, schema, node, run)
                } else {
                    run(self)
                };
                self.report.flow_unwind = None;
                inst.borrow_mut().xp_text.retain(|(k, _)| *k != 7 && *k != 9);
                after_assign::note_trigger(inst, name);
                result
            }
            None => Ok(()),
        }
    }

    /// What the trigger that just ended asked for with Break, BreakUnbound or Quit.
    pub(super) fn xp_flow(inst: &Inst) -> Option<Flow> {
        let s = inst.borrow();
        match s.xp_text.iter().find(|(k, _)| *k == 8).map(|(_, v)| v.as_str()) {
            Some("1") => Some(Flow::Break),
            Some("2") => Some(Flow::Unbound),
            Some("3") => Some(Flow::Quit),
            Some("4") => Some(Flow::Skip),
            _ => None,
        }
    }

    /// Sets what a trigger asked for (read back by `xp_flow`).
    pub(super) fn xp_set_flow(inst: &Inst, flow: Flow) {
        let kind = match flow {
            Flow::Break => "1",
            Flow::Unbound => "2",
            Flow::Quit => "3",
            Flow::Skip => "4",
        };
        Self::xp_drop_flow(inst);
        inst.borrow_mut().xp_text.push((8, kind.to_string()));
    }

    /// Drops what a trigger asked for (`xp_flow`), keeping a stop of the import.
    pub(super) fn xp_drop_flow(inst: &Inst) {
        inst.borrow_mut().xp_text.retain(|(k, _)| *k != 8);
    }

    pub(super) fn xp_clear_flow(inst: &Inst) {
        inst.borrow_mut().xp_text.retain(|(k, _)| *k != 8 && *k != 10);
    }

    /// Runs the trigger `name` of `node` and answers what it asked for with Skip, Break or BreakUnbound. Quit ends the run: the
    /// request stays set and the error unwinds to `xp_run` (corpus:"LT P112 Xml Tests":
    /// P112_Export_Quit, P112_Import_Quit).
    pub(super) fn xp_site(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        name: &str,
    ) -> Result<Option<Flow>, Signal> {
        self.xp_run_trigger(inst, schema, node, name)?;
        match Self::xp_flow(inst) {
            Some(Flow::Quit) => Err(Signal::Exit(None)),
            Some(other) => {
                Self::xp_drop_flow(inst);
                Ok(Some(other))
            }
            None => Ok(None),
        }
    }

    /// Whether a Quit was requested: the export hands back the document written so far (P112_Export_Quit: the stream is not
    /// empty) and `xp_run` ends the run without OnPostXmlPort.
    pub(super) fn xp_quit(inst: &Inst) -> bool {
        Self::xp_flow(inst) == Some(Flow::Quit)
    }

    /// An import stops after the record it is on: a Break in a trigger of that record (P112_Import_Break).
    pub(super) fn xp_stop_import(inst: &Inst) {
        inst.borrow_mut().xp_text.push((10, String::new()));
    }

    pub(super) fn xp_import_stopped(inst: &Inst) -> bool {
        inst.borrow().xp_text.iter().any(|(k, _)| *k == 10)
    }

    /// `/Root/Item`, `/Root/Item/Id` and `/Root/Item[@Qty]`: the names of the elements above the node, an attribute last in brackets.
    pub(super) fn xp_node_path(schema: &Schema, node: usize) -> String {
        let mut names = Vec::new();
        let mut at = Some(node);
        while let Some(n) = at {
            let nd = schema.node(n);
            let attr = matches!(nd.kind, ir::XmlNodeKind::TextAttr | ir::XmlNodeKind::FieldAttr);
            names.push((nd.xml_name.clone(), attr));
            at = nd.parent;
        }
        names.reverse();
        let mut out = String::new();
        for (name, attr) in names {
            if attr {
                out.push_str(&format!("[@{name}]"));
            } else {
                out.push('/');
                out.push_str(&name);
            }
        }
        out
    }

    /// The child of schema node `parent` that reads element `name` (`want_attr`: attribute).
    pub(super) fn xp_child_named(schema: &Schema, parent: usize, name: &str, attr: bool) -> Option<usize> {
        schema.children(parent).into_iter().find(|&c| {
            let n = schema.node(c);
            let is_attr = matches!(n.kind, ir::XmlNodeKind::TextAttr | ir::XmlNodeKind::FieldAttr);
            is_attr == attr && n.xml_name == name
        })
    }

    pub(super) fn xp_import_container(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        elem: &Elem,
    ) -> Result<(), Signal> {
        self.xp_import_attrs(inst, schema, node, elem, None)?;
        let mut seq = Sequence::new(schema, node);
        let mut linked: Vec<usize> = Vec::new();
        let mut rest = elem.elements();
        while let Some(ce) = rest.next() {
            // A row after a duplicate key failure of an earlier row of a UseLax import: BC leaves out the OnAfterInsert subscriber
            // call of the row, which the row step here calls (XpDefaultNsMatrix.al `B_L3_dup_pre1_tp_gap2`, `B_L3_dup_pre1_f2_gap2`;
            // al-runner issue 10858). Not measured for the namespace shape: the rest of the document goes main's way (elements
            // by their written name), as for a document `xp_import_prefixed` declined.
            if schema.resolves() && schema.xp().use_lax && self.deferred_insert_is_duplicate_key() {
                schema.walked.set(false);
            }
            let Some(child) = seq.accept(schema, ce)? else {
                continue;
            };
            match schema.node(child).kind {
                ir::XmlNodeKind::Table => {
                    let first = !linked.contains(&child);
                    linked.push(child);
                    let row = self.xp_import_record(inst, schema, child, ce, RowAt::new(first))?;
                    if Self::xp_import_stopped(inst) {
                        // BC keeps reading the document and checks every later sibling against the schema: the element by its
                        // namespace and written name, the elements below it by their namespace alone (corpus PR 2281,
                        // XpDefaultNsMatrix.al `H_brk1_*`, `D_T3_tp_r2_brk1`, `D_T3_f2_r2_brk1`; no trigger runs, no
                        // end-of-content check).
                        if row == Row::InitBroke && prefixed_import::break_measured(schema) {
                            for ce in rest {
                                if let Some(row) = seq.accept(schema, ce)? {
                                    let mut fields = Sequence::new(schema, row).without_spelling();
                                    for field in ce.elements() {
                                        fields.accept(schema, field)?;
                                    }
                                }
                            }
                        }
                        return Ok(());
                    }
                }
                ir::XmlNodeKind::Text if !schema.children(child).is_empty() => {
                    self.xp_import_container(inst, schema, child, ce)?;
                    self.xp_container_assigned(inst, schema, child, ce)?;
                }
                ir::XmlNodeKind::Text => {
                    self.xp_assign_leaf_text(inst, schema, child, ce)?;
                    // Break in OnAfterAssignVariable of a text element right below the root ends the import there and
                    // OnPostXmlPort runs; Quit ends it without OnPostXmlPort (xmlports/shapes-properties/AyXmlPortFlowTriggers.al:391
                    // Import_head_Break `pre1;head1;post;`, :417 Import_head_Quit `pre1;head1;`, no rows). Deeper it is not pinned.
                    if let Some(f @ (Flow::Break | Flow::Quit)) = Self::xp_flow(inst) {
                        if schema.node(node).parent.is_some() {
                            return unsupported(
                                "Break or Quit in OnAfterAssignVariable of a text element below the root's children (not pinned)",
                            );
                        }
                        if f == Flow::Break {
                            Self::xp_clear_flow(inst);
                        }
                        return Ok(());
                    }
                }
                _ => return unsupported("XmlPort import of a field element outside a table element"),
            }
        }
        broken_document::broken_end(elem)?;
        seq.finish(schema)
    }

    /// Reads the attributes of `elem` into the schema's attribute nodes under `node`.
    /// `assigned` collects the table fields they set. Returns what the field attributes' triggers asked for with Skip, Break or
    /// BreakUnbound (`FieldFlow`).
    pub(super) fn xp_import_attrs(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        elem: &Elem,
        mut assigned: Option<&mut Vec<usize>>,
    ) -> Result<FieldFlow, Signal> {
        // A field attribute of the schema has to be there (corpus:"LT XpT Import Options":
        // Import_AttributesMissing, Import_AttributesAsElements); the first one the element lacks is named. So has a text
        // attribute declared `Occurrence = Required`, also when its value is empty (xmlports/shapes-properties/
        // corpus:"LT QR XP Container Tests"/QS_TextAttr_Import_Root, QS_TextAttr_Import_Rows; corpus:"LT U Property Tests"/XmlPort_Import_MissingAndInvalid).
        // A text attribute without `Occurrence` may be missing, as before these pins. A field attribute declared
        // `Occurrence = Optional` may be missing and leaves its field as it is, one declared Required may not
        // (metadata/platform-tables/AgXmlPortImport.al:248 FieldAttribute_Occurrence_RequiredAndOptional_Import).
        // A text attribute of the root text element without `Occurrence` is required too
        // (corpus:"LT XpT Import Options"/Import_TextElementsMissingAttribute, xmlport 73421).
        // So is a text attribute without `Occurrence` of a text element right below a table element in a pinned shape
        // (`text_in_table`; corpus:"LT QR XP Container Tests" TO_AttrItem_Trigger_Import `attribute missing`, TO_TextContent_Import
        // `no kind`, on branch al-runtime-rs-staging-pub-to); beside a field attribute it is pinned only in the nested shape
        // (`TextInTable::Nested`; TP_Nested_Import_Shapes `status missing`, on branch al-runtime-rs-staging-pub-tp).
        let root_text = root_text(schema, node);
        let in_table = text_in_table(schema, node).is_some();
        // Also a text attribute without `Occurrence` of a text element that holds only text attributes and stands below text elements
        // alone (an e-document `Endpoint` below the root): corpus:"LT Y83 Misc Tests"/ContainerTriggers_AttributeOnly
        // ContainerTriggers_AttributeOnly `import no scheme`. How many attributes, how deep, and with a table element elsewhere in the
        // port are not pinned beyond that shape.
        let outside_table = attributed_outside_table(schema, node);
        let lacks = |n: &ir::XmlNode| !elem.attrs.iter().any(|(name, _)| *name == n.xml_name);
        let below_table = schema.node(node).kind == ir::XmlNodeKind::Text
            && schema
                .node(node)
                .parent
                .is_some_and(|p| schema.node(p).kind == ir::XmlNodeKind::Table);
        if below_table && !in_table {
            let unpinned = schema.children(node).into_iter().any(|a| {
                let n = schema.node(a);
                n.kind == ir::XmlNodeKind::TextAttr && n.required.is_none() && lacks(n)
            });
            if unpinned {
                return unsupported(
                    "XmlPort import of a text element below a table element without a text attribute that has no Occurrence, beside a field attribute (not pinned)",
                );
            }
        }
        let missing = schema.children(node).into_iter().find(|&a| {
            let n = schema.node(a);
            ((n.kind == ir::XmlNodeKind::FieldAttr && n.required != Some(false))
                || (n.kind == ir::XmlNodeKind::TextAttr
                    && (n.required == Some(true)
                        || (n.required.is_none() && (root_text || in_table || outside_table)))))
                && lacks(n)
        });
        // A declaration of a namespace of the port is no attribute (corpus:"LT Y XmlPort Tests"/NodeProperties_Import_NamesPrefixes).
        let declares_ns = |name: &str, value: &str| {
            name.strip_prefix("xmlns:")
                .is_some_and(|p| schema.xp().namespaces.iter().any(|(q, u)| q == p && u == value))
        };
        // An attribute the schema lacks on the root or on a table element fails the schema check (xmlport/
        // corpus:"LT XpT Import Basic"/Import_AttributeOnRootIgnored, corpus:"LT XpT Import Basic"/Import_AttributeOnItem;
        // corpus:"LT QR XP Container Tests"/QS_TextAttr_Import_Root, an element with text attributes of its own). Not pinned: a prefixed
        // name, below a field element, with UseLax, and an element that also lacks a required attribute (which error wins).
        let unknown = elem.attrs.iter().find(|(name, value)| {
            !declares_ns(name, value) && Self::xp_child_named(schema, node, name, true).is_none()
        });
        if let Some((name, _)) = unknown {
            if let Some(e) = prefixed_import::undeclared_attribute(schema, node, name) {
                return Err(e);
            }
            // An attribute written with the prefix of the port's namespace is not the port's attribute, which is in no namespace,
            // when a field attribute of that prefix and name is declared (corpus:"LT Y83 Namespace Tests":
            // Ns_PrefixAttrOnly `import prefixed`, needs the corpus bump; it wins over the missing required attribute); the declaration on the
            // root was checked above.
            if let Some((prefix, local)) = name.split_once(':') {
                let uri = schema
                    .xp()
                    .namespaces
                    .iter()
                    .find(|(q, _)| q == prefix)
                    .map(|(_, u)| u.clone());
                let declared = schema.children(node).into_iter().any(|a| {
                    let n = schema.node(a);
                    n.kind == ir::XmlNodeKind::FieldAttr
                        && n.xml_name == local
                        && n.ns_prefix.as_deref() == Some(prefix)
                });
                if let (Some(uri), true) = (uri, declared) {
                    return Err(attribute_not_declared(&format!("{uri}:{local}")));
                }
            }
            let pinned = !name.contains(':')
                && name != "xmlns"
                && missing.is_none()
                && matches!(schema.node(node).kind, ir::XmlNodeKind::Text | ir::XmlNodeKind::Table);
            if !pinned {
                return unsupported(format!(
                    "XmlPort import of an attribute {name} the schema does not have (error not pinned)"
                ));
            }
            return Err(attribute_not_declared(name));
        }
        if let Some(a) = missing {
            return Err(schema_error(format!(
                "The required attribute '{}' is missing.",
                schema.node(a).xml_name
            )));
        }
        let mut field_flow = FieldFlow::None;
        let mut broken = None;
        for (name, value) in &elem.attrs {
            if declares_ns(name, value) {
                continue;
            }
            let Some(a) = Self::xp_child_named(schema, node, name, true) else {
                return unsupported(format!(
                    "XmlPort import of an attribute {name} the schema does not have (error not pinned)"
                ));
            };
            after_assign::refuse_after_break(inst, schema, broken, a)?;
            match schema.node(a).kind {
                // A text attribute is trimmed without PreserveWhiteSpace (`" "` is empty, `"  p  "` is `p`: xmlport/
                // corpus:"LT Y91 Empty Forms Tests"/Y91_Empty_Default_2 `att_space`, `att_padded`) and kept with it (corpus:"LT Y91 Empty Forms Tests"/Y91_Empty_Preserve_2).
                ir::XmlNodeKind::TextAttr if !schema.xp().preserve_whitespace => {
                    self.xp_assign_variable(inst, schema, a, value.trim_matches(XML_SPACE).to_string())?
                }
                ir::XmlNodeKind::TextAttr => self.xp_assign_variable(inst, schema, a, value.clone())?,
                _ => {
                    let (pos, flow) = self.xp_assign_field(inst, schema, a, value)?;
                    broken = after_assign::own_break(inst, schema, node, a, flow);
                    field_flow = field_flow.then(self.xp_attr_flow(inst, schema, node, a, pos, flow)?);
                    if let Some(list) = assigned.as_deref_mut() {
                        list.push(pos);
                    }
                }
            }
        }
        Ok(field_flow)
    }

    /// Text element or attribute: the text goes into its variable, then `OnAfterAssignVariable`
    /// (corpus:"Test XmlPort Advanced"/XmlPort_TextVariableTriggers_ImportMutatesAssignedValues).
    pub(super) fn xp_assign_variable(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        text: String,
    ) -> Result<(), Signal> {
        let slot = schema.node(node).slot.expect("text nodes have a slot");
        // A BigText element gets the whole text, past 2048 characters (corpus:"LT XmlPort BigText"/Import_BigText_LongValues_Length).
        inst.borrow_mut().globals[slot] = if schema.node(node).big_text {
            Value::Library(
                al_builtins::library_kind::LibraryKind::BigText,
                std::rc::Rc::new(std::cell::RefCell::new(al_builtins::value::LibraryValue::Text(
                    text.into(),
                ))),
            )
        } else {
            Value::Text(text.into())
        };
        self.xp_run_trigger(inst, schema, node, "onafterassignvariable")
    }

    /// A leaf text element (no attributes or elements in the schema) read from `ce`: `<x />` runs its OnAfterAssignVariable
    /// twice, `<x></x>`, `<x> </x>` and `<x>v</x>` once, below the root, below a table element and inside a text element below a
    /// table element (corpus:"LT QR XP Container Tests" TR_EmptyLeaf_Import; deeper text elements run on the assumption
    /// `xmlport-self-closed-leaf-assign-twice`). The variable is set to the empty text again before the second run (the corpus
    /// triggers only read it). A Break or Quit in the first run ends the import before the second run would come: not pinned.
    pub(super) fn xp_assign_leaf_text(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        ce: &Elem,
    ) -> Result<(), Signal> {
        // `<x> </x>` gives the empty text (TR_EmptyLeaf_Import `space`: `top=[];`).
        // Other white space: kept with PreserveWhiteSpace, each run made one space and the ends trimmed without it (corpus PR
        // 896, corpus:"LT NP4 XmlPort Tests" Y9_XmlPort_Import_PreserveWhiteSpace_NoNamespace `note=[  lead  inner\n gap\t ]`,
        // Y9_XmlPort_Import_DefaultWhiteSpace_NoNamespace `note=[lead inner gap]`, with a default namespace the same).
        let text = ce.text();
        let text = if schema.xp().preserve_whitespace
            && !text.is_empty()
            && text.trim().is_empty()
            && Self::xp_blank_cdata(ce)?
        {
            text
        } else if !text.is_empty() && text.trim().is_empty() {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportSelfClosedLeafAssignTwice);
            String::new()
        } else if !schema.xp().preserve_whitespace && text.contains(XML_SPACE) {
            collapse_white_space(&text)
        } else {
            text
        };
        // `<x />` does not assign the variable: it keeps the value it had, and the trigger sees that value both times
        // (corpus:"LT Y83 Misc Tests"/ContainerTriggers_Nested 'import empty leaf':
        // `hcode-aav(hc);hcode-aav(hc);` after OnPreXmlPort set `hc`; with an empty variable this reads `top=[];top=[];` as before).
        // `<x></x>` and `<x> </x>` with a non-empty old value are not pinned and assign the empty text as they did.
        if ce.self_closed {
            if schema.node(node).trigger("onafterassignvariable").is_none() {
                return Ok(());
            }
            self.xp_run_trigger(inst, schema, node, "onafterassignvariable")?;
            if Self::xp_import_stopped(inst) {
                return unsupported(
                    "XmlPort import of `<x />` whose OnAfterAssignVariable ended the import on its first run (whether it runs again is not pinned)",
                );
            }
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportSelfClosedLeafAssignTwice);
            return self.xp_run_trigger(inst, schema, node, "onafterassignvariable");
        }
        self.xp_assign_variable(inst, schema, node, text)
    }

    /// `<x />` for a text element with an OnAfterAssignVariable below a field element, a place TR_EmptyLeaf_Import does not
    /// cover: how often the trigger runs is not pinned.
    pub(super) fn xp_refuse_self_closed_leaf(schema: &Schema, node: usize, ce: &Elem) -> Result<(), Signal> {
        if ce.self_closed && schema.node(node).trigger("onafterassignvariable").is_some() {
            return unsupported(
                "XmlPort import of `<x />` for a text element with an OnAfterAssignVariable trigger below a field element (how often the trigger runs is not pinned)",
            );
        }
        Ok(())
    }

    /// Field attribute: the text becomes the field's value, then `OnAfterAssignField`.
    /// Returns the field's position and what the trigger asked for.
    fn xp_assign_field(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        text: &str,
    ) -> Result<(usize, Option<Flow>), Signal> {
        self.xp_assign_field_flow_in(inst, schema, node, text, false, Written::Attribute)
    }

    /// `xp_assign_field` for the text of the element `ce`: with PreserveWhiteSpace a CDATA section of white space only is kept.
    /// Returns the field's position and what `OnAfterAssignField` asked for.
    pub(super) fn xp_assign_field_elem(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        ce: &Elem,
    ) -> Result<(usize, Option<Flow>), Signal> {
        let text = ce.text();
        let keep_blank =
            schema.xp().preserve_whitespace && !text.is_empty() && text.trim().is_empty() && Self::xp_blank_cdata(ce)?;
        let written = Written::Element {
            self_closed: ce.self_closed,
        };
        self.xp_assign_field_flow_in(inst, schema, node, &text, keep_blank, written)
    }

    /// Whether the white space only text of `ce` is a CDATA section, which an import with PreserveWhiteSpace keeps
    /// (corpus:"LT Y91 Empty Forms Tests"/Y91_Empty_Preserve_1#'cdata_space' `cdata_space`, corpus:"LT Y91 Empty Forms Tests"/Y91_Empty_Preserve_3#'n_cdata_space' `n_cdata_space`). White space of plain text and of
    /// both kinds together: plain is dropped (corpus:"LT Y91 Empty Forms Tests"/Y91_Empty_Preserve_1 `space`); the mix is not pinned.
    pub(super) fn xp_blank_cdata(ce: &Elem) -> Result<bool, Signal> {
        match ce.text_source {
            al_builtins::xmlport::TextSource::CData => Ok(true),
            al_builtins::xmlport::TextSource::Mixed => unsupported(
                "XmlPort import with PreserveWhiteSpace of white space made of plain text and a CDATA section (not pinned)",
            ),
            _ => Ok(false),
        }
    }

    /// `xp_assign_field` for a value of a line of a text format (`quoted`: it stood in the field delimiter), and what
    /// `OnAfterAssignField` asked for.
    pub(super) fn xp_assign_field_flow(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        text: &str,
        quoted: bool,
    ) -> Result<(usize, Option<Flow>), Signal> {
        self.xp_assign_field_flow_in(inst, schema, node, text, false, Written::Value { quoted })
    }

    /// The text becomes the field's value, then `OnAfterAssignField`; the result is the field's position and what the trigger
    /// asked for. `keep_blank` keeps a value of white space only (a CDATA section, with PreserveWhiteSpace); `written` says how
    /// the text stood in the source (read by the Guid import without FormatEvaluate only, `xp_legacy_guid`).
    fn xp_assign_field_flow_in(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        node: usize,
        text: &str,
        keep_blank: bool,
        written: Written,
    ) -> Result<(usize, Option<Flow>), Signal> {
        // White space around a value is dropped, for text too (corpus:"LT XpT Import Basic":
        // Import_WhitespaceAroundValues).
        let raw = text;
        let text = text.trim();
        let n = schema.node(node);
        let table_node = schema.node(n.table_node.expect("field nodes have a table node"));
        let pos = n.field.expect("field nodes have a field");
        let rec = self.xp_record(inst, table_node)?;
        let (ty, calc, flow_filter) = {
            let r = rec.borrow();
            let field = self.engine.program.objects[r.table as usize]
                .table
                .as_ref()
                .and_then(|s| s.fields.get(pos));
            let calc = field
                .filter(|f| !f.stored && !f.flow_filter)
                .map(|f| f.calc.as_ref().map(|c| c.method));
            let flow_filter = field.is_some_and(|f| f.flow_filter);
            match &self.engine.tables[r.table as usize] {
                Some(t) => (t.fields[pos].ty.clone(), calc, flow_filter),
                None => return unsupported("XmlPort import into a table without a schema"),
            }
        };
        // With PreserveWhiteSpace a Text field element keeps it (corpus:"LT XpT Import Options"/Import_PreserveWhitespace, `  a  b  `);
        // around another value or in an attribute that is not pinned.
        // A value of white space only is the empty text with and without it (corpus PR 896, corpus:"LT NP4 XmlPort Tests"
        // Y9_XmlPort_Import_PreserveWhiteSpace_NoNamespace `[]`). Without it an Xml import makes each run of white space inside a
        // Text field element one space (Y9_XmlPort_Import_DefaultWhiteSpace_NoNamespace, _WithNamespace `[a b]`).
        let collapsed;
        let text = if keep_blank {
            if n.kind != ir::XmlNodeKind::Field || !matches!(ty, RtType::Text(_)) {
                return unsupported(
                    "XmlPort import with PreserveWhiteSpace of a CDATA section of white space that is no Text field element (not pinned)",
                );
            }
            raw
        } else if schema.xp().preserve_whitespace && text != raw && !text.is_empty() {
            if n.kind != ir::XmlNodeKind::Field || !matches!(ty, RtType::Text(_)) {
                return unsupported(
                    "XmlPort import with PreserveWhiteSpace of white space around a value that is no Text field element (not pinned)",
                );
            }
            raw
        } else if !schema.xp().preserve_whitespace
            && schema.xp().format == ir::XmlFormat::Xml
            && n.kind == ir::XmlNodeKind::Field
            && matches!(ty, RtType::Text(_))
            && text.contains(XML_SPACE)
        {
            collapsed = collapse_white_space(text);
            collapsed.as_str()
        } else {
            text
        };
        // A field element bound to a FlowFilter is skipped by an Xml import: its OnAfterAssignField does not run and the import
        // goes on (xmlports/shapes-properties/XmlPortFlowFilterElement.al:224 Import_FlowFilterElement_AssignedWithoutSave,
        // `log` empty; corpus:"LT XpFS FlowField"/Import_Xml_FlowFieldElementNoSave_Result `no error`). The other formats and
        // a text that is no value of the type are not pinned.
        if flow_filter {
            if schema.xp().format != al_ir::XmlFormat::Xml {
                return unsupported(format!(
                    "XmlPort import of field element {} bound to a FlowFilter in a text format (not pinned)",
                    n.name
                ));
            }
            if !text.is_empty() && self.xp_value(text, &ty, false).is_err() {
                return unsupported(format!(
                    "XmlPort import of field element {} bound to a FlowFilter with a text that is no value of its type (not pinned)",
                    n.name
                ));
            }
            return Ok((pos, None));
        }
        // A field element bound to a FlowField is skipped by an import: the field keeps its value and OnAfterAssignField
        // does not run. Xml: every method, with the trigger or without (corpus:"LT AY Lk FlowField Tests":
        // Import_AutoCalc and Import_NoAutoCalc for Lookup, `before-insert=;`; corpus:"LT AY Lk FlowField Tests"/PYD_Import_Xml_ExistMinMaxAverage for Exist,
        // Min, Max, Average, Lookup and Count with triggers; xmlports/shapes-properties/XmlPortFlowFieldSumCount.al:
        // 326-372 for Sum and Count). VariableText: Lookup, Count and Min (:415); FixedText: Lookup and Count (:439). A text that
        // is no value of the type is skipped too for a Decimal or Boolean element (:389, :402); for an Integer one the schema
        // check fails (:377 `many`). The other methods of the text formats and the other wrong texts are not pinned.
        if let Some(method) = calc {
            use al_ir::CalcMethod;
            let pinned = match (schema.xp().format, method) {
                (_, None) => false,
                (al_ir::XmlFormat::Xml, Some(_)) => true,
                (al_ir::XmlFormat::VariableText, Some(m)) => {
                    matches!(m, CalcMethod::Lookup | CalcMethod::Count | CalcMethod::Min)
                }
                (al_ir::XmlFormat::FixedText, Some(m)) => matches!(m, CalcMethod::Lookup | CalcMethod::Count),
            };
            if !pinned {
                return unsupported(format!(
                    "XmlPort import of field element {} bound to a FlowField of this kind (not pinned)",
                    n.name
                ));
            }
            if !text.is_empty() && self.xp_value(text, &ty, false).is_err() {
                let xml = schema.xp().format == al_ir::XmlFormat::Xml;
                match ty {
                    RtType::Decimal | RtType::Boolean if xml => {}
                    RtType::Integer if xml && text.chars().all(|c| c.is_ascii_alphabetic()) => {
                        return Err(schema_error(format!(
                            "The '{}' element is invalid - The value '{text}' is invalid according to its datatype \
                             'http://www.w3.org/2001/XMLSchema:int' - The string '{text}' is not a valid Int32 value.",
                            n.xml_name
                        )));
                    }
                    _ => {
                        return unsupported(format!(
                            "XmlPort import of field element {} bound to a FlowField with a text that is no value of its type (not pinned)",
                            n.name
                        ));
                    }
                }
            }
            return Ok((pos, None));
        }
        let value = if schema.xp().format_evaluate_xml {
            let members = {
                let r = rec.borrow();
                match &self.engine.tables[r.table as usize] {
                    Some(t) => self.members_of_field(t, pos)?,
                    None => None,
                }
            };
            let blank_time = after_assign::blank_time_element(schema, node, raw, &ty);
            match blank_time.unwrap_or_else(|| self.xp_value_xml(text, &ty, members.map(|(_, m)| m))) {
                Err(Signal::Error(_)) if ty == RtType::Date && prefixed_import::long_date_error(schema.xp()) => {
                    return Err(self.xp_date_format_error(text));
                }
                other => other?,
            }
        } else if !schema.xp().format_evaluate_declared && ty == RtType::Guid {
            self.xp_legacy_guid(inst, schema, n.kind, written, raw)?
        } else if !schema.xp().format_evaluate_declared {
            if matches!(&ty, RtType::Library(k) if *k == al_builtins::library_kind::LibraryKind::RecordId) {
                return unsupported("XmlPort import into a RecordId field without FormatEvaluate (not pinned)");
            }
            // Without a FormatEvaluate the display text is read and, when that is no value, the XML form.
            match self.xp_value(text, &ty, false) {
                Ok(v) => v,
                Err(Signal::Error(first)) => match self.xp_value_xml(text, &ty, None) {
                    Ok(v) => v,
                    // The caption of an Enum or Option member, which this port's export writes, reads back as that member
                    // (corpus:"XP EOR Tests"; al-runner issue 7781). The shapes that file does not
                    // measure keep the error (`xp_caption_import_pinned`, `xp_value_by_caption`).
                    Err(Signal::Error(_)) if self.xp_caption_import_pinned(schema, &ty) => {
                        match self.xp_value_by_caption(&rec, pos, text, &ty) {
                            Some(v) => v,
                            None => return Err(Signal::Error(first)),
                        }
                    }
                    // A Date that neither reads gives the long text with the code Evaluate (corpus:"LT XpT Import Basic": Import_BadDate,
                    // Import_DateWrongFormat).
                    Err(Signal::Error(_)) if matches!(ty, RtType::Date) => return Err(self.xp_date_format_error(text)),
                    Err(Signal::Error(_)) => return Err(Signal::Error(first)),
                    Err(other) => return Err(other),
                },
                Err(other) => return Err(other),
            }
        } else {
            // NotSupportedType for a RecordId is pinned for a Format = Xml port only (Import_Xml_RecordId); a text format is not.
            if matches!(&ty, RtType::Library(k) if *k == al_builtins::library_kind::LibraryKind::RecordId)
                && schema.xp().format != ir::XmlFormat::Xml
            {
                return unsupported(
                    "XmlPort import into a RecordId field of a text format with FormatEvaluate = Legacy (not pinned)",
                );
            }
            // A BigInteger element with digit groups passes Evaluate and fails the schema's `long` check
            // (corpus:"LT AI XmlPort Types"/Import_Legacy_BigInteger `big_thousands`, corpus:"LT AI XmlPort Types"/Import_Legacy_BigInteger#'big_thousands').
            if ty == RtType::BigInteger && super::value_forms::legacy_big_thousands(text) {
                if n.kind != ir::XmlNodeKind::Field {
                    return unsupported(
                        "XmlPort import of digit groups into a BigInteger attribute under Legacy (not pinned)",
                    );
                }
                return Err(schema_error(format!(
                    "The '{x}' element is invalid - The value '{text}' is invalid according to its datatype \
                     'http://www.w3.org/2001/XMLSchema:long' - The string '{text}' is not a valid Int64 value.",
                    x = n.xml_name
                )));
            }
            match self.xp_value(text, &ty, false) {
                // FormatEvaluate = Legacy reads a Date in the form yyyy-mm-dd too (xmlports/import/
                // corpus:"LT XpT Import Options"/Import_FormatEvaluateLegacy_XmlValues, `2024-01-15`). Other XML forms are not pinned
                // here (corpus:"Probe XmlPort FormatEvaluate"/Import_LegacyXmlPort_TakesTheDisplayText_AndRefusesTheXmlDate refuses the document as a whole).
                Err(Signal::Error(e))
                    if matches!(ty, RtType::Date)
                        && text.len() == 10
                        && text
                            .char_indices()
                            .all(|(i, c)| if i == 4 || i == 7 { c == '-' } else { c.is_ascii_digit() }) =>
                {
                    match self.xp_value_xml(text, &ty, None) {
                        Ok(v) => v,
                        Err(_) => return Err(Signal::Error(e)),
                    }
                }
                // A DateTime in the XML form without a zone fails with this text (corpus:"Probe XmlPort FormatEvaluate"/Import_LegacyXmlPort_TakesTheDisplayText_AndRefusesTheXmlDate,
                // `2024-03-05T12:34:56` beside a Date the line above reads); its code is not pinned.
                Err(Signal::Unsupported(_) | Signal::Error(_))
                    if matches!(ty, RtType::DateTime)
                        && text.len() == 19
                        && text.char_indices().all(|(i, c)| match i {
                            4 | 7 => c == '-',
                            10 => c == 'T',
                            13 | 16 => c == ':',
                            _ => c.is_ascii_digit(),
                        }) =>
                {
                    return Err(Signal::Error(Box::new(al_builtins::native::AlError {
                        message: "The date is not valid.".into(),
                        code: al_builtins::native::UNPINNED_ERROR.into(),
                        call_stack: String::new(),
                        ..Default::default()
                    })));
                }
                other => other?,
            }
        };
        crate::platform::assumed_value::al_write(&mut rec.borrow_mut().fields, pos, value.clone());
        after_assign::note_request(inst, schema, node);
        // One blank names member 0 of an Enum or Option as the empty text does (corpus:"LT Y72 XP TextType Enum"/BlankAttribute_Import_Literal `one blank attributes`).
        let blank = text.is_empty() || (matches!(ty, RtType::Enum(_) | RtType::Option(_)) && text.trim().is_empty());
        if let Some(shape) = self.xp_after_assign_shape(schema, node, &rec, pos)? {
            return self.xp_after_assign_then_validate(inst, schema, node, &rec, pos, shape, blank);
        }
        if self.xp_plain_temporary_shape(schema, node, &rec, pos)? {
            return Ok((pos, None));
        }
        if let Some(steps) = self.xp_import_steps(inst, schema, node, &rec, pos, blank)? {
            return self.xp_run_import_steps(inst, schema, node, &rec, pos, steps);
        }
        self.xp_validate_field(schema, node, &rec, pos, value, blank)?;
        let flow = self.xp_site(inst, schema, node, "onafterassignfield")?;
        Ok((pos, flow))
    }

    /// The validation of an imported field (xmlports/import/BjXmlPortDefaultValidation.al:255-334):
    /// on a Format = Xml port a field element is validated unless it says `FieldValidate = No`, or, with
    /// `DefaultFieldsValidation = false`, when it says `FieldValidate = Yes`. Validated, its OnValidate runs with xRec
    /// already holding the new value and a TableRelation is checked, per field in document order before the insert; not
    /// validated, the value is stored as it is. Where validation can be seen (an OnValidate, a table extension's validate
    /// trigger, a checked TableRelation, a subscriber to the validate events), these are refused as not pinned: another
    /// format, and, outside the shapes `after_assign.rs` runs first, a blank field attribute into a field without a
    /// TableRelation and a validated element with an OnAfterAssignField trigger. A field
    /// attribute follows the same rule as an element, except that a blank one is not validated.
    pub(super) fn xp_validate_field(
        &mut self,
        schema: &Schema,
        node: usize,
        rec: &Rec,
        pos: usize,
        value: Value,
        blank: bool,
    ) -> Result<(), Signal> {
        let n = schema.node(node);
        let t = self.table(rec)?;
        let engine = self.engine.clone();
        let Some(field) = engine.program.objects[t.object as usize]
            .table
            .as_ref()
            .and_then(|s| s.fields.get(pos))
        else {
            return Ok(());
        };
        let mut seen = field.on_validate.is_some()
            || !field.ext_before_validate.is_empty()
            || !field.ext_after_validate.is_empty()
            || (field.relation && engine.field_facts[t.object as usize][pos].validate_relation);
        if !seen {
            seen = self.listened(&t, "onbeforevalidateevent", Some(&field.name))?
                || self.listened(&t, "onaftervalidateevent", Some(&field.name))?;
        }
        if !seen {
            return Ok(());
        }
        let xp = schema.xp();
        // A VariableText port with `DefaultFieldsValidation = false` does not validate a field element that does not say
        // FieldValidate (corpus:"LT AG XP Import"/QX_VariableText_TextElementEvaluateAndShortLines, xmlport 87567: the Iso field's OnValidate never runs).
        if xp.format == al_ir::XmlFormat::VariableText
            && xp.no_default_fields_validation
            && n.kind == al_ir::XmlNodeKind::Field
            && n.field_validate.is_none()
        {
            return Ok(());
        }
        if xp.format != al_ir::XmlFormat::Xml {
            return unsupported(format!(
                "XmlPort import of {} into {}.{}, which has validation code: whether a port of a Format other than Xml validates it is not pinned",
                n.name, t.name, field.name
            ));
        }
        // A field attribute is validated as a field element is: FieldValidate = Yes always, No never, left out when
        // DefaultFieldsValidation is true or left out (corpus:"LT P121 XP FieldValAttr Test"/P121_Import;
        // corpus:"LT BJ Xv Tests"/RG_FieldAttribute_Relation_DfvTrue_AutoSaveOn, corpus:"LT BJ Xv Tests"/RG_FieldAttribute_Relation_DfvFalse_AutoSaveOn, corpus:"LT BJ Xv Tests"/RG_FieldAttribute_Relation_DfvTrue_AutoSaveOff, corpus:"LT BJ Xv Tests"/RG_FieldAttribute_Relation_DfvFalse_AutoSaveOff: OnValidate runs with
        // xRec already holding the new value, a value the related table lacks fails the import).
        if !matches!(n.kind, al_ir::XmlNodeKind::Field | al_ir::XmlNodeKind::FieldAttr) {
            return unsupported(format!(
                "XmlPort import of {} into {}.{}, which has validation code: whether it is validated is not pinned",
                n.name, t.name, field.name
            ));
        }
        // A blank field attribute runs no OnAfterAssignField where the port validates by default
        // (corpus:"XP AAR Tests"/AAR_FieldAttribute_TableRelation_AfterAssign, corpus:"XP AAR Tests"/AAR_FieldAttribute_FieldValidateNo_AfterAssign); with DefaultFieldsValidation = false it is not
        // measured.
        if xp.no_default_fields_validation
            && n.kind == al_ir::XmlNodeKind::FieldAttr
            && blank
            && n.trigger("onafterassignfield").is_some()
        {
            return unsupported(format!(
                "XmlPort import of a blank field attribute {} with OnAfterAssignField on a port with DefaultFieldsValidation = false: whether the trigger runs is not pinned",
                n.name
            ));
        }
        if !after_assign::node_validated(schema, node) {
            return Ok(());
        }
        // A blank field attribute is not validated, even with FieldValidate = Yes, where a blank field element is
        // (BjXmlPortDefaultValidation.al:625 'AttrDef blank'/'AttrYes blank' against :641 'ElDef blank'). Pinned for a field
        // with a TableRelation, and for an Enum or Option field with OnValidate, an empty or one-blank attribute giving member 0
        // (corpus:"LT Y72 XP TextType Enum"/BlankAttribute_Import_Literal `ins 5 res=0 plain=0 opt=0`,
        // corpus:"LT Y72 XP TextType Enum"/BlankAttribute_Import_Literal_ValidateYes_And_Off with FieldValidate = Yes and DefaultFieldsValidation = false).
        if n.kind == al_ir::XmlNodeKind::FieldAttr && blank {
            if field.relation || matches!(t.fields[pos].ty, RtType::Enum(_) | RtType::Option(_)) {
                return Ok(());
            }
            return unsupported(format!(
                "XmlPort import of a blank field attribute {} into {}.{}, which has validation code and no TableRelation: whether it is validated is not pinned",
                n.name, t.name, field.name
            ));
        }
        if n.trigger("onafterassignfield").is_some() {
            return unsupported(format!(
                "XmlPort import of field element {} with OnAfterAssignField into a validated field: which runs first is not pinned",
                n.name
            ));
        }
        self.platform_validate(crate::records::ValidateSite::XmlPortField, rec, pos, value)?;
        Ok(())
    }
}

/// A document read as UTF-16 whose declaration says `utf-8`: the reader switches to UTF-8 after the declaration and meets the
/// zero byte that follows the next `<`: `Name cannot begin with the '.' character, hexadecimal value 0x00. Line 1, position N.`
/// with N two past the end of the declaration (corpus:"LT AF XmlPort Encoding":
/// AF_Encoding_Import_Utf8Property_Utf16DocDeclaredUtf8, a declaration followed at once by the root element). Any other
/// shape after the declaration is not pinned.
pub(super) fn utf16_declared_utf8(text: String) -> Result<String, Signal> {
    let Some((decl, rest)) = text.strip_prefix('\u{feff}').unwrap_or(&text).split_once("?>") else {
        return Ok(text);
    };
    let lower = decl.to_ascii_lowercase();
    if !lower.starts_with("<?xml") || !(lower.contains("encoding=\"utf-8\"") || lower.contains("encoding='utf-8'")) {
        return Ok(text);
    }
    if decl.contains('\n') || decl.contains('\r') || !rest.starts_with('<') {
        return unsupported(
            "XmlPort import of a UTF-16 document that declares utf-8 with a different layout (error text not pinned)",
        );
    }
    let position = decl.chars().count() + 2 + 2;
    Err(xerr(
        format!("Name cannot begin with the '.' character, hexadecimal value 0x00. Line 1, position {position}."),
        "XmlPortImport:Xml",
    ))
}

/// Only the prefixes the port declares are pinned (corpus:"LT Y XmlPort Tests"/NodeProperties_Import_NamesPrefixes): whether an
/// element or a declaration of the tree uses another.
fn foreign_prefix(e: &Elem, declared: &[(String, String)]) -> bool {
    e.name
        .split_once(':')
        .is_some_and(|(p, _)| !declared.iter().any(|(q, _)| q == p))
        || e.attrs.iter().any(|(n, _)| {
            n.strip_prefix("xmlns:")
                .is_some_and(|p| !declared.iter().any(|(q, _)| q == p))
        })
        || e.elements().any(|c| foreign_prefix(c, declared))
}

/// The error of a document whose root element the port does not find (corpus:"LT XpT Namespaces"/Import_NoNamespaceXmlportWithNamespacedInput).
pub(super) fn element_not_found(name: &str) -> Signal {
    xerr(
        format!("The element <{name}> cannot be found in the object description."),
        "XmlPortElementNotFound",
    )
}

/// The error of an import whose source holds nothing (corpus:"Probe XmlPort Contracts"/XmlPortImport_MalformedXml_Throws).
pub(super) fn empty_source_error() -> Signal {
    xerr(
        "Cannot import the specified XML document because the file is empty.",
        "XmlPortData",
    )
}

/// The signal of a document the import cannot read: the .NET message of a malformed one
/// (corpus:"Probe XmlPort Contracts"/XmlPortImport_MalformedXml_Throws), else a refusal.
pub(super) fn read_failure(failure: ReadFailure) -> Signal {
    match failure {
        ReadFailure::Malformed(Some(message)) => xerr(message, "XmlPortImport:Xml"),
        ReadFailure::Malformed(None) => {
            Signal::unsupported("XmlPort import of a malformed document whose error text is not pinned")
        }
        ReadFailure::Unsupported(why) => Signal::unsupported(format!("XmlPort import of {why}")),
        ReadFailure::RootInNamespace { .. } => {
            Signal::unsupported("XmlPort import of a document whose root element is in a namespace (not pinned)")
        }
    }
}

impl Session {
    /// The error of a Date text that the import does not read: the long text with the code Evaluate (corpus:"LT XpT Import Basic":
    /// Import_BadDate, Import_DateWrongFormat, without FormatEvaluate; with FormatEvaluate = Xml in a `Prefixed` port,
    /// `prefixed_import::long_date_error`). In German the same text
    /// in German (corpus:"LT Y83 Misc Tests"/DateDecimal_XML_German, needs the corpus bump; the text as
    /// Evaluate gives it, corpus:"LT SyT Evaluate"/BT_Evaluate_DottedDate_Language1031).
    pub(super) fn xp_date_format_error(&self, text: &str) -> Signal {
        let message = if self.global_language() == 1031 {
            format!(
                "Das Format Date \u{201e}{text}\u{201c} stimmt nicht mit den Datumseinstellungen Ihres Ger\u{e4}ts \u{fc}berein.\\\\Stellen Sie sicher, dass Tag, Monat und Jahr die richtige Reihenfolge aufweisen und das richtige Trennzeichen verwendet wird (z. b. - oder /). Alternativ k\u{f6}nnen Sie das Format \u{201e}jjjj-mm-tt\u{201c} verwenden."
            )
        } else {
            format!(
                "The format of the Date '{text}' does not match your device's date settings.\\\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format 'yyyy-mm-dd'."
            )
        };
        Signal::Error(Box::new(al_builtins::native::AlError {
            message,
            code: "Evaluate".into(),
            call_stack: String::new(),
            ..Default::default()
        }))
    }
}

pub(super) fn root_type_error() -> Signal {
    xerr(
        "If you choose XMLport format Fixed Text or Variable Text, then the root element must have source type Text.",
        "XmlPortInvalidNodeType",
    )
}

/// A VariableText or FixedText port whose one top-level element is a table element.
pub(super) fn text_port_with_table_root(xp: &ir::XmlPort) -> bool {
    let mut tops = xp.nodes.iter().filter(|n| n.parent.is_none());
    xp.format != ir::XmlFormat::Xml
        && matches!((tops.next(), tops.next()), (Some(n), None) if n.kind == ir::XmlNodeKind::Table)
}

/// Whether the bytes open with an XML declaration that names the encoding iso-8859-1.
fn declares_latin1(bytes: &[u8]) -> bool {
    let head: String = bytes
        .iter()
        .take(200)
        .map(|&b| char::from(b).to_ascii_lowercase())
        .collect();
    head.starts_with("<?xml")
        && head
            .split_once("?>")
            .is_some_and(|(decl, _)| decl.contains("encoding=\"iso-8859-1\"") || decl.contains("encoding='iso-8859-1'"))
}

/// A port whose Namespaces no element uses, in a layout the assumption `xmlport-unused-namespace-prefix` measures (corpus PR 1663 and
/// 2280; al-sema xmlports/namespaces.rs gives the port this assumption): its import reads only the documents
/// XpUnusedNsPrefix.al XUP_Both_ExportImport :486 measures (`xml::read_tree_in`) and refuses every error after the root.
fn unused_prefix_port(xp: &ir::XmlPort) -> bool {
    xp.assumes
        .contains(&al_builtins::assumptions::Assumption::XmlportUnusedNamespacePrefix)
}
