//! Lowering of expressions, places and constants.
//!
//! Expressions, constants, operands, controls. Entry points: `expr`, `constant`.
use super::*;
use al_syntax::ast::NodeText;

impl Lowerer<'_> {
    /// The page or report that the page or report extension being lowered extends, with the noun
    /// for messages and whether it is a report (ADR-023).
    pub(crate) fn base_object(&self) -> Option<(usize, &'static str, bool)> {
        let (noun, report) = match self.ws.objects[self.oi].kind {
            ObjKind::PageExtension => ("page", false),
            ObjKind::ReportExtension => ("report", true),
            _ => return None,
        };
        Some((self.ws.extension_target(self.oi)?, noun, report))
    }

    /// Variable `name` (lower case) of the base object, seen from the extension being lowered
    /// (ADR-023): its slot among the base object's globals, and its type. Refused until the probes
    /// of ADR-023 pin the access. A table extension's use of a base table variable is pinned by
    /// corpus:"LT P146 TableExt Protected".
    pub(crate) fn base_var(&self, name: &str) -> L<(usize, Ty, Option<String>)> {
        // A table extension sees the protected variables of its base table, on the globals of the same record
        // (ADR-021 per-record instances). Not pinned by a corpus test; Microsoft's own tableextension 906 "Asm.
        // Requisition Line" reads Requisition Line's `protected var` (Item, TempPlanningErrorLog, PlanningResiliency,
        // MissingFieldValueErr) and about 600 tests of the Planning bucket run it (assumption `table-extension-base-vars`).
        let table = (self.ws.objects[self.oi].kind == ObjKind::TableExtension)
            .then(|| self.ws.extension_target(self.oi))
            .flatten();
        let (base, noun, report) = match (table, self.base_object()) {
            (Some(b), None) => (b, "table", false),
            (_, Some(x)) => x,
            _ => return Err("a base variable outside an extension".into()),
        };
        let is_table = noun == "table";
        let probe = if report { "R1" } else { "P1/P2" };
        if !is_table
            && !(if report {
                crate::base_access::pinned("R1")
            } else {
                crate::base_access::pinned("P1") && crate::base_access::pinned("P2")
            })
        {
            return Err(crate::base_access::unpinned_reason(&format!("`{name}`"), probe, noun));
        }
        let ast = self.ws.object_ast(base);
        let (_, decl) = crate::base_access::visible_vars(&ast)
            .into_iter()
            .find(|(n, _)| n.eq_ignore_ascii_case(name))
            .ok_or_else(|| format!("`{name}` is no protected variable of the {noun} it extends"))?;
        let ty = decl.type_ref().map(|t| Ty::from_type_ref(&t)).unwrap_or(Ty::Unknown);
        // Reference-like values (a record, a list, a dialog) are probe P5 (page) or R3 (report).
        let simple = matches!(
            ty,
            Ty::Integer
                | Ty::BigInteger
                | Ty::Decimal
                | Ty::Boolean
                | Ty::Char
                | Ty::Byte
                | Ty::Text(_)
                | Ty::Code(_)
                | Ty::Date
                | Ty::Time
                | Ty::DateTime
                | Ty::Duration
                | Ty::Guid
                | Ty::Option(_)
                | Ty::Enum(_)
                | Ty::Label
        );
        let kind_probe = if report { "R3" } else { "P5" };
        if !is_table && !simple && !crate::base_access::pinned(kind_probe) {
            return Err(crate::base_access::unpinned_reason(
                &format!("`{name}` (a {ty} variable)"),
                kind_probe,
                noun,
            ));
        }
        // A control's source expression is probe P9.
        if !report && !is_table && !crate::base_access::pinned("P9") && self.in_synthetic_routine() {
            return Err(crate::base_access::unpinned_reason(
                &format!("`{name}` in a control's source expression"),
                "P9",
                noun,
            ));
        }
        let items = if report {
            let l = self.layouts.report(base).ok_or("the base report has no layout")?;
            let mut seen = std::collections::HashSet::new();
            Some(l.items.iter().filter(|i| seen.insert(i.name.to_lowercase())).count())
        } else {
            None
        };
        let slot = crate::base_access::slot_of(&ast, items, name)
            .ok_or_else(|| format!("`{name}` has no slot in the {noun} it extends"))?;
        if decl.type_ref().as_ref().and_then(textconst_languages).is_some() {
            return Err(format!(
                "`{name}`: a TextConst of the {noun} it extends with texts in several languages (not lowered)"
            ));
        }
        let label = decl.type_ref().as_ref().and_then(label_text);
        Ok((slot, ty, label))
    }

    /// The global slot of `name`, a protected variable of page extension `ext` that another extension of the same page names
    /// (al-runner issue 6159). Pinned in one app (corpus:"LT UE Protected Var Tests", awaiting the corpus pin);
    /// across apps (the extension's app depends on the declaring one) the writer observed the same on real BC but it is not in
    /// the corpus. A variable of a simple type only, outside a control's source expression: the other forms are not pinned.
    pub(crate) fn ext_var(&mut self, ext: usize, name: &str) -> L<usize> {
        let ast = self.ws.object_ast(ext);
        let (_, decl) = crate::base_access::visible_vars(&ast)
            .into_iter()
            .find(|(n, _)| n.eq_ignore_ascii_case(name))
            .ok_or_else(|| format!("`{name}` is no protected variable of the page extension that declares it"))?;
        let ty = decl.type_ref().map(|t| Ty::from_type_ref(&t)).unwrap_or(Ty::Unknown);
        let simple = matches!(
            ty,
            Ty::Integer
                | Ty::BigInteger
                | Ty::Decimal
                | Ty::Boolean
                | Ty::Text(_)
                | Ty::Code(_)
                | Ty::Date
                | Ty::Time
                | Ty::DateTime
                | Ty::Option(_)
                | Ty::Enum(_)
        );
        // A table extension's sibling: an Integer and a Record are pinned (al-runner issue 6485,
        // corpus:"LT Y20 TableExt Sib Globals"); a Record is allowed there too.
        let table_ext = self.ws.objects[ext].kind == crate::workspace::ObjKind::TableExtension;
        if table_ext && !simple && !matches!(ty, Ty::Record { .. }) {
            return Err(format!(
                "`{name}` (a {ty} protected variable of another extension of the table; only simple types and records are pinned)"
            ));
        } else if !table_ext && !simple {
            return Err(format!(
                "`{name}` (a {ty} protected variable of another page extension of the page; only simple types are pinned)"
            ));
        }
        let in_source = self
            .routine_nodes
            .get(self.oi)
            .get(self.routine_idx)
            .is_some_and(|r| r.name().starts_with("__source"));
        if in_source {
            return Err(format!(
                "`{name}`, a protected variable of another page extension of the page, in a control's source expression (not pinned)"
            ));
        }
        let tr = decl.type_ref();
        if tr.as_ref().and_then(textconst_languages).is_some() || tr.as_ref().and_then(label_text).is_some() {
            return Err(format!(
                "`{name}`: a Label or TextConst of another page extension of the page (not pinned)"
            ));
        }
        let slot = crate::base_access::slot_of(&ast, None, name)
            .ok_or_else(|| format!("`{name}` has no slot in the page extension that declares it"))?;
        // Pinned by corpus:"LT UE Protected Var Tests" (was assumption `pageext-sibling-protected-var`). A table extension's
        // sibling in another app is pinned by corpus PR 1126 (branch al-runtime-rs-staging-r6983,
        // corpus:"TBL ProtVar Cross App" ProtVar_OtherAppExtensionVar_ReadAndWrite; al-runner issue 6983).
        if !table_ext && self.ws.objects[ext].app != self.ws.objects[self.oi].app {
            self.assume(al_builtins::assumptions::Assumption::PageExtSiblingProtectedVarCrossApp);
        }
        Ok(slot)
    }

    /// A procedure of the extension with the name of a callable procedure of its base is compile
    /// error AL0440 in BC (corpus the file header of corpus:"Probe Page Ext Base Access"), so it is
    /// refused: BC never runs such code.
    pub(crate) fn declared_in_both_proc(&mut self, object: usize, offset: usize) -> L<()> {
        self.twin_call_refusal(object, offset)?;
        if !crate::base_access::scope_enabled() {
            return Ok(());
        }
        let Some((base, noun, _)) = self.base_object() else {
            return Ok(());
        };
        let Some(name) = self.members[object]
            .procedures
            .iter()
            .find(|p| p.offset == offset)
            .map(|p| p.name.clone())
        else {
            return Ok(());
        };
        // Only the same parameter types are AL0440; a different signature is an overload (corpus
        // corpus:"PO Overload Probe" on the staging branch).
        let mine = ast::routines_in(self.ws.object_ast(object).syntax())
            .into_iter()
            .find(|r| usize::from(r.syntax().text_range().start()) == offset);
        let same_signature = |b: &ast::Routine| {
            mine.as_ref()
                .is_none_or(|m| crate::alcodes::signature(m) == crate::alcodes::signature(b))
        };
        if crate::base_access::visible_procs(&self.ws.object_ast(base), &name).any(|b| same_signature(&b)) {
            // A local procedure of an extension of another app's page or report next to a public or protected base
            // procedure with the same parameter types compiles (al-runner issue 6043), and a bare call in the
            // extension's code runs the extension's own procedure; the base's own calls and a call on a page variable run
            // the base's (corpus:"LT TI Same Name Tests"/TI_PageExt_LocalSameName_OpenPage, corpus:"LT TI Same Name Tests"/TI_PageExt_LocalSameName_BaseOwnCalls). Pinned for a page extension
            // only: a report extension stays assumed. In the base's app the same call does not compile (alc: AL0196,
            // the call is ambiguous): refused below.
            let local = mine.as_ref().is_some_and(|m| m.is_local());
            if local && self.ws.objects[object].app != self.ws.objects[base].app {
                if self.ws.objects[object].kind != ObjKind::PageExtension {
                    self.assume(al_builtins::assumptions::Assumption::ExtLocalProcNamedLikeBase);
                }
                return Ok(());
            }
            // An internal procedure of an extension of another app's page next to a public or protected page procedure
            // compiles, and the extension's own bare call runs its own procedure (corpus:"LT WD PageExt Internal Twin"
            // WD_PageExtInternal_ExtensionCodeCallsTheName `ext internal public-twin;ext internal protected-twin`; corpus
            // branch al-runtime-rs-staging-1030c, al-runner issue 6294). The base's own calls: `twin_call_refusal`.
            // (Reached only inside the `any` above: at least one base procedure has the same signature.)
            let internal = mine.as_ref().is_some_and(|m| m.is_internal());
            let twins: Vec<ast::Routine> = crate::base_access::visible_procs(&self.ws.object_ast(base), &name)
                .filter(|b| same_signature(b))
                .collect();
            if internal
                && !twins.is_empty()
                && self.ws.objects[object].kind == ObjKind::PageExtension
                && self.ws.objects[object].app != self.ws.objects[base].app
                && twins.iter().all(|b| !b.is_internal())
            {
                return Ok(());
            }
            if local {
                return Err(format!(
                    "AL0196: the {noun} extension's local method `{name}` and the method of the {noun} it extends, in the same app, make the call ambiguous (BC does not compile it)"
                ));
            }
            return Err(format!(
                "AL0440: the {noun} extension declares a method `{name}` that the {noun} it extends already defines (BC does not compile it)"
            ));
        }
        Ok(())
    }

    /// A call of procedure `offset` of `object` where a page or report and an extension of it both declare that name
    /// with the same parameter types, in a shape alc compiles ([`crate::alcodes::Twin::Compiles`]: a page extension of
    /// another app with both public or protected, or `internal` on either side). No corpus test pins which body runs,
    /// from the base's code, the extension's code or a variable of the object elsewhere, so the call is refused
    /// (al-runner issue 6043). A `local` extension procedure (`ext-local-proc-named-like-base`) and the shapes alc
    /// rejects (AL0440) are not handled here.
    pub(crate) fn twin_call_refusal(&self, object: usize, offset: usize) -> L<()> {
        use crate::alcodes::{Twin, signature, twin};
        let ws = self.ws;
        let is_base = |o: usize| matches!(ws.objects[o].kind, ObjKind::Page | ObjKind::Report);
        let pairs: Vec<(usize, usize)> = match ws.objects[object].kind {
            ObjKind::PageExtension | ObjKind::ReportExtension => ws
                .extension_target(object)
                .filter(|&b| is_base(b))
                .map(|b| (object, b))
                .into_iter()
                .collect(),
            ObjKind::Page | ObjKind::Report => ws
                .extensions_of(object)
                .iter()
                .filter(|&&e| matches!(ws.objects[e].kind, ObjKind::PageExtension | ObjKind::ReportExtension))
                .map(|&e| (e, object))
                .collect(),
            _ => return Ok(()),
        };
        if pairs.is_empty() {
            return Ok(());
        }
        let Some(mine) = ast::routines_in(ws.object_ast(object).syntax())
            .into_iter()
            .find(|r| usize::from(r.syntax().text_range().start()) == offset)
        else {
            return Ok(());
        };
        let name = mine.name();
        if crate::pages::is_synthetic(&name) {
            return Ok(());
        }
        let sig = signature(&mine);
        for (e, b) in pairs {
            let same_app = ws.objects[e].app == ws.objects[b].app;
            let report = ws.objects[b].kind == ObjKind::Report;
            let exts: Vec<ast::Routine> = if e == object {
                vec![mine.clone()]
            } else {
                ws.object_ast(e)
                    .routines()
                    .filter(|r| r.name().eq_ignore_ascii_case(&name) && signature(r) == sig)
                    .collect()
            };
            let bases: Vec<ast::Routine> = if b == object {
                if mine.is_local() {
                    Vec::new()
                } else {
                    vec![mine.clone()]
                }
            } else {
                crate::base_access::visible_procs(&ws.object_ast(b), &name)
                    .filter(|r| signature(r) == sig)
                    .collect()
            };
            // An internal procedure of a page extension in another app with the name and parameter types of a public or
            // protected procedure of the page: the page's own code and a Page variable's call from another object run the
            // page's procedure, the extension's own code runs the extension's (corpus:"LT WD PageExt Internal Twin" with
            // xapp-a corpus:table:"LT WD XA Entry", corpus:"LT WD XA Log", corpus:page:"LT WD XA Apply" and xapp-b corpus:pageextension:"LT WD XB Apply Ext": `base public;base protected`, `ext internal public-twin;ext internal
            // protected-twin`, `base public`; corpus branch al-runtime-rs-staging-1030c, al-runner issue 6294). Only the call
            // that resolves that way is pinned (a Page variable call from an app other than the extension's); the other
            // combinations stay refused. The outside call the corpus pins comes from one third app (the corpus test app);
            // a call from another object of the page's app or from any other third app is not pinned: it is taken to
            // run the page's procedure too, because the extension's internal procedure is not visible there.
            let caller = self.oi;
            let pinned_internal_twin = !report
                && !same_app
                && !exts.is_empty()
                && !bases.is_empty()
                && exts.iter().all(|x| x.is_internal() && !x.is_local())
                && bases.iter().all(|y| !y.is_internal() && !y.is_local())
                && ((object == b && (caller == b || ws.objects[caller].app != ws.objects[e].app))
                    || (object == e && caller == e));
            if !pinned_internal_twin
                && exts
                    .iter()
                    .any(|x| bases.iter().any(|y| twin(x, y, same_app, report) == Twin::Compiles))
            {
                let noun = if report { "report" } else { "page" };
                return Err(format!(
                    "`{name}` is declared with the same parameter types by the {noun} `{}` and by its extension `{}`, which alc compiles: which of the two a call runs is not pinned (al-runner issue 6043)",
                    ws.objects[b].name, ws.objects[e].name
                ));
            }
        }
        Ok(())
    }

    /// Whether extension code may call routine `routine` of its base object (ADR-023).
    pub(crate) fn base_call_allowed(&self, object: usize, routine: usize) -> L<()> {
        let (_, noun, report) = self.base_object().ok_or("a base call outside an extension")?;
        let (probe, ok) = if report {
            ("R1", crate::base_access::pinned("R1"))
        } else {
            ("P4", crate::base_access::pinned("P4"))
        };
        let node = self
            .routine_nodes
            .get(object)
            .get(routine)
            .ok_or("base procedure not found")?;
        let name = node.name();
        if !ok {
            return Err(crate::base_access::unpinned_reason(&format!("`{name}`"), probe, noun));
        }
        if !report && !crate::base_access::pinned("P10") && self.in_synthetic_routine() {
            return Err(crate::base_access::unpinned_reason(
                &format!("`{name}` in a control's source expression"),
                "P9/P10",
                noun,
            ));
        }
        for a in node.attributes() {
            let attr = a.name();
            if attr.eq_ignore_ascii_case("tryfunction") || attr.to_ascii_lowercase().ends_with("event") {
                return Err(format!(
                    "`{name}` is a [{attr}] procedure of the {noun} it extends: calling it from {noun} extension code is not lowered (ADR-023, refusals)"
                ));
            }
        }
        Ok(())
    }

    /// Whether the routine being lowered was made from a property expression (a control's source).
    /// The kind of object `Kw::Name` names when it is an object literal (`Database::"X"`, `Report::"X"`, ...) and
    /// neither the file's app nor an app it sees declares that object (al-runner issues 8101, 8099).
    fn names_no_loaded_object(&self, kw: &str, name: &str) -> Option<ObjKind> {
        let kind = match kw.trim().to_ascii_lowercase().as_str() {
            "database" => ObjKind::Table,
            "report" => ObjKind::Report,
            "page" => ObjKind::Page,
            "codeunit" => ObjKind::Codeunit,
            "query" => ObjKind::Query,
            "xmlport" => ObjKind::XmlPort,
            _ => return None,
        };
        let parts = crate::types::qualified_parts(name.trim());
        matches!(
            self.ws.resolve_ref(self.file, kind, &parts),
            crate::workspace::Resolution::Missing
        )
        .then_some(kind)
    }

    /// Why `text`, an object literal of `kind` that [`Self::names_no_loaded_object`] found, is refused. It names a cause
    /// only when the workspace shows it: a dependency of the app or of an app it sees that is not loaded, or, when the
    /// app sees Base Application, another country's Base Application.
    fn no_declared_object_reason(&self, text: &str, kind: ObjKind) -> String {
        let app = self.ws.files[self.file].app;
        let mut reason = format!(
            "`{text}` names no {} that this app or its dependencies declare",
            kind.label()
        );
        if self.ws.has_unloaded_dependency(app) {
            reason.push_str("; a dependency was skipped as not found");
        }
        if self.ws.sees_base_application(app) {
            reason.push_str("; an object of another country's Base Application needs --country");
        }
        reason
    }

    /// Whether routine `routine` of `object` carries one of the attributes `names` (any case).
    pub(crate) fn routine_has_attribute(&self, object: usize, routine: usize, names: &[&str]) -> bool {
        self.routine_nodes.get(object).get(routine).is_some_and(|r| {
            r.attributes()
                .any(|a| names.iter().any(|n| a.name().eq_ignore_ascii_case(n)))
        })
    }

    pub(crate) fn in_synthetic_routine(&self) -> bool {
        self.routine_nodes
            .get(self.oi)
            .get(self.routine_idx)
            .is_some_and(|r| crate::pages::is_synthetic(&r.name()))
    }

    /// `CurrPage.Chart` where `Chart` is a `usercontrol` of this page: a control add-in, which the runtime
    /// does not model as a value (Base Application's chart pages pass theirs to a `var` parameter).
    pub(crate) fn control_add_in(&self, n: &SyntaxNode) -> Option<String> {
        let name = self.usercontrol_name(n)?;
        Some(format!(
            "`CurrPage.{name}` is a control add-in (usercontrol): control add-ins are not modelled"
        ))
    }

    /// The name, as its `usercontrol` declares it, of the usercontrol `n` names (`CurrPage.Chart`), when it is one of the
    /// object being lowered.
    pub(crate) fn usercontrol_name(&self, n: &SyntaxNode) -> Option<String> {
        // Only a node whose text starts with `CurrPage.` can name one: look at its first token before the text of the whole
        // node is built (this runs for every argument of every call).
        // Comments are trivia too, but a comment before `CurrPage` would also make the text check below fail.
        let first = al_syntax::ast::first_significant_green_token(n)?;
        if first.text != "CurrPage" {
            return None;
        }
        let text = n.text_string();
        let name = text
            .trim()
            .strip_prefix("CurrPage.")?
            .trim()
            .trim_matches('"')
            .to_string();
        if name.is_empty() || !name.chars().all(|c| c.is_alphanumeric() || c == '_' || c == ' ') {
            return None;
        }
        let object = self.ws.object_ast(self.oi).syntax().text_string();
        let lower_object = object.to_ascii_lowercase();
        let lower = name.to_ascii_lowercase();
        let (at, quoted) = match lower_object.find(&format!("usercontrol({lower};")) {
            Some(at) => (at, false),
            None => (lower_object.find(&format!("usercontrol(\"{lower}\";"))?, true),
        };
        let start = at + "usercontrol(".len() + usize::from(quoted);
        Some(object.get(start..start + name.len())?.to_string())
    }

    /// The call `node` of procedure `method` of the add-in of usercontrol `control` (ADR-027 section 3 row 18): it raises
    /// the add-in's not-instantiated error when it runs (al-vm `control_add_in.rs`, pinned by corpus:"LT AC ControlAddIn").
    /// The error names the page; only pages without a caption are pinned (the TZ fixtures, LT AO Addin Card, LT F3 Addin
    /// Page), so the call on a page with a caption refuses when it runs. The arguments are not evaluated; whether BC
    /// evaluates one that calls a procedure before the error is not pinned, so such a call refuses when it runs too.
    pub(crate) fn control_add_in_call(&self, node: &SyntaxNode, control: String, args: &[SyntaxNode]) -> ir::Expr {
        let refused = |why: &str| ir::Expr::Refused(format!("call `{}`: {why}", node.text()));
        let page = match self.ws.objects[self.oi].kind {
            ObjKind::Page => Some(self.oi),
            ObjKind::PageExtension => self.ws.extension_target(self.oi),
            _ => None,
        };
        let Some(page) = page else {
            return refused("a control add-in call outside a page (not pinned)");
        };
        if self.ws.sets_caption(page) {
            return refused(
                "a control add-in call on a page with a caption (which name its error shows is not pinned)",
            );
        }
        if args
            .iter()
            .any(|a| al_syntax::ast::contains_kind(a, SyntaxKind::CallExpr))
        {
            return refused(
                "a control add-in call with an argument that calls a procedure (whether BC evaluates it before the error is not pinned)",
            );
        }
        ir::Expr::ControlAddInCall {
            control,
            page: self.ws.objects[page].name.clone(),
        }
    }

    /// Why a name cannot be lowered in a page or report extension: it is a variable or procedure of
    /// the object the extension extends. Extension code runs on its own object, which holds none of
    /// the base object's variables or procedures (a bare control name binds to a base variable
    /// through `Binding::BaseVar`, corpus:"RPN Request Page Control Name"). A report
    /// extension reaches the `protected` ones of its base report (Microsoft's "Mfg. Adjust Add. Rep.
    /// Currency" calls `Window.Open(..)` and `ExchangeAmtLCYToFCY(..)`).
    pub(crate) fn base_member(&self, n: &SyntaxNode) -> Option<String> {
        let noun = match self.ws.objects[self.oi].kind {
            ObjKind::PageExtension => "page",
            ObjKind::ReportExtension => "report",
            _ => return None,
        };
        let base = self.ws.extension_target(self.oi)?;
        let root = n
            .descendants_with_tokens()
            .filter_map(|e| e.into_token())
            .find(|t| matches!(t.kind(), SyntaxKind::Ident | SyntaxKind::QuotedIdent))?;
        let name = ast::ident_text(&root);
        let obj = self.ws.object_ast(base);
        let declared = obj
            .var_decls()
            .any(|v| v.names().iter().any(|x| x.eq_ignore_ascii_case(&name)))
            || obj.routines().any(|r| r.name().eq_ignore_ascii_case(&name));
        declared.then(|| {
            if crate::base_access::scope_enabled() {
                // The checker already resolves what extension code may name (ADR-023), so this one
                // is `local`, or a variable that is not `protected`.
                // AL0161 in BC (corpus:"Probe Page Ext Base Access", header; the text
                // is the compiler's): BC never runs such code.
                let is_proc = obj.routines().any(|r| r.name().eq_ignore_ascii_case(&name))
                    && !obj.var_decls().any(|v| v.names().iter().any(|x| x.eq_ignore_ascii_case(&name)));
                let shown = if is_proc { format!("{name}()") } else { name.clone() };
                return format!(
                    "'{shown}' is inaccessible due to its protection level (a variable of the {noun} it extends that is not `protected`, or a `local` procedure; AL0161)"
                );
            }
            format!("`{name}` is a variable or procedure of the {noun} it extends: {noun} extension code on base {noun} members is not lowered yet (ADR-023: built, off until its probes ran)")
        })
    }

    /// A read of a Label of object `object`: its text, through `System.TranslatedText#1` when a translation file of the
    /// object's app could change it (`translatable`: not a `TextConst` and not `Locked = true`), which refuses the read in a
    /// language other than 1033 when the app ships one (ADR-053 step 1, al-runner issue 5772).
    pub(crate) fn label_read(&self, text: String, translatable: bool, object: usize) -> L<ir::Expr> {
        self.label_read_xliff(text, translatable, object, None, None)
    }

    /// The XLIFF unit id of the local (or `global`) Label `name`, where it is known, and its `MaxLength` when it declares one
    /// (al-builtins `label_within_max_length` cuts a longer translation to it).
    fn label_unit(&self, name: &str, global: bool) -> (Option<String>, Option<u32>) {
        match global {
            true => (
                self.global_label_xliff.get(name).cloned(),
                self.global_maxlength_labels.get(name).copied(),
            ),
            false => (
                self.local_label_xliff.get(name).cloned(),
                self.local_maxlength_labels.get(name).copied(),
            ),
        }
    }

    /// [`Self::label_read`] of a Label whose XLIFF unit id is `xliff` when it is known: the read takes the text a translation
    /// file of the app gives in the language in force (ADR-053 step 2). The Label's `MaxLength`, when it declares one, goes
    /// along after the id (al-builtins `System.TranslatedText#1` cuts a longer translation to it).
    pub(crate) fn label_read_xliff(
        &self,
        text: String,
        translatable: bool,
        object: usize,
        xliff: Option<String>,
        max_length: Option<u32>,
    ) -> L<ir::Expr> {
        let value = ir::Expr::Const(ir::Const::Text(text.clone()));
        if !translatable {
            return Ok(value);
        }
        let mut read = self.translated_text(value, object, format!("the Label '{text}'"))?;
        if let (Some(id), ir::Expr::Builtin { args, .. }) = (xliff, &mut read) {
            args.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Text(id))));
            if let Some(max) = max_length.and_then(|m| i32::try_from(m).ok()) {
                args.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(max))));
            }
        }
        Ok(read)
    }

    /// The XLIFF unit id of Label `name` declared in the object being lowered (`routine`: in that routine), as the compiler
    /// writes it into the generated `.g.xlf` (`Codeunit <hash> - NamedType <hash>`, `... - Method <hash> - NamedType <hash>`;
    /// al-runner issue 5772's file, Microsoft's `.g.xlf` files). `None` where the shape is not known: a routine that is not
    /// declared directly in the object (a field, control or action trigger), an event-handler trigger, or an object kind
    /// with no XLIFF name. Such a Label keeps the step 1 refusal.
    pub(crate) fn label_xliff_id(&self, routine: Option<&ast::Routine>, name: &str) -> Option<String> {
        let o = &self.ws.objects[self.oi];
        // The unit of a Label an extension of a table, page or report declares starts with the word and the hash of the name of
        // the object it extends (its note names `TableExtension <extension> - NamedType <label>`): corpus
        // Translations/AL Language Coverage Tests.da-DK.xlf:246-250 (`Table 2805606060` is the hash of `LOC LabelGen Row`),
        // LabelMaxLengthGeneralDa.al:104 (LabelGen_TableExtensionGlobal).
        let (kind, owner) = match o.kind {
            ObjKind::TableExtension | ObjKind::PageExtension | ObjKind::ReportExtension => {
                let target = self.ws.extension_target(self.oi)?;
                let word = match o.kind {
                    ObjKind::TableExtension => "Table",
                    ObjKind::PageExtension => "Page",
                    _ => "Report",
                };
                (word, &self.ws.objects[target].name)
            }
            other => (al_ir::xliff_object_kind(other)?, &o.name),
        };
        let mut id = al_ir::xliff_part(kind, owner);
        if let Some(r) = routine {
            let top = r.syntax().parent().is_some_and(|p| p.kind() == SyntaxKind::ObjectBody);
            let routine_name = r.name();
            if !top || routine_name.is_empty() || routine_name.contains("::") {
                return None;
            }
            id = format!("{id} - {}", al_ir::xliff_part("Method", &routine_name));
        }
        Some(format!("{id} - {}", al_ir::xliff_part("NamedType", name)))
    }

    /// `value` through `System.TranslatedText#1` for the OptionCaption of field `owner.field` (table number, field number,
    /// source caption list): an Option value takes the captions a translation file gives in the language in force; with
    /// `members` (the field's member names), `value` is the text an Evaluate reads, and a translated caption becomes its
    /// member's name (al-builtins `translated_option`, al-vm `option_caption_translation`). Without a table number the read is
    /// refused in a language other than 1033 when the app of object `owner.object` ships a translation file (ADR-053 step 1).
    pub(crate) fn translated_option_text(
        &self,
        value: ir::Expr,
        owner: OptionCaptionOwner,
        members: Option<&[String]>,
    ) -> L<ir::Expr> {
        let mut read = self.translated_text(value, owner.object, owner.what)?;
        if let (Some((table, field, source)), ir::Expr::Builtin { args, .. }) = (owner.field, &mut read) {
            let int = |n: u32| ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(n as i32)));
            args.push(int(table));
            args.push(int(field));
            args.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Text(source))));
            args.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Boolean(true))));
            if let Some(members) = members {
                args.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Text(members.join(",")))));
            }
        }
        Ok(read)
    }

    /// The member names of the Option field `arg` names.
    pub(crate) fn option_field_members(&mut self, arg: &SyntaxNode) -> Option<Vec<String>> {
        let node = if arg.kind() == SyntaxKind::ScopeExpr {
            arg.children().next()?
        } else {
            arg.clone()
        };
        let Some(Res::Field { table, id: field }) = self.res(&node).cloned() else {
            return None;
        };
        match &self.members[table].fields.iter().find(|f| f.id == field)?.ty {
            Ty::Option(names) => Some(names.to_vec()),
            _ => None,
        }
    }

    pub(crate) fn translated_text(&self, value: ir::Expr, object: usize, what: String) -> L<ir::Expr> {
        let app = self.ws.apps[self.ws.objects[object].app].id.clone();
        Ok(ir::Expr::Builtin {
            id: super::call::builtin_id("System.TranslatedText#1")?,
            receiver: None,
            args: vec![
                ir::Arg::Value(value),
                ir::Arg::Value(ir::Expr::Const(ir::Const::Text(app))),
                ir::Arg::Value(ir::Expr::Const(ir::Const::Text(what))),
            ],
            ret_used: true,
        })
    }

    /// For an Option field with an `OptionCaption` or `OptionCaptionML`: the object that declares it and what a read of its
    /// captions is called, for [`Self::translated_text`].
    pub(crate) fn option_caption_owner(&mut self, arg: &SyntaxNode) -> Option<OptionCaptionOwner> {
        let node = if arg.kind() == SyntaxKind::ScopeExpr {
            arg.children().next()?
        } else {
            arg.clone()
        };
        let Some(Res::Field { table, id: field }) = self.res(&node).cloned() else {
            return None;
        };
        let f = self.members[table].fields.iter().find(|f| f.id == field)?;
        let captioned = matches!(f.ty, Ty::Option(_))
            && f.properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case("OptionCaption") || k.eq_ignore_ascii_case("OptionCaptionML"));
        captioned.then(|| {
            let owner = f.declared_in.unwrap_or(table);
            // The run decides which unit gives the captions (al-vm `option_caption_translation`, the one owner); the source
            // captions let it check a member name read by Evaluate.
            let source = f
                .properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case("OptionCaption"))
                .and_then(|(_, v)| crate::members::first_string_literal(v))
                .unwrap_or_default();
            OptionCaptionOwner {
                object: owner,
                what: format!(
                    "the OptionCaption of field {} of table {}",
                    f.name, self.ws.objects[table].name
                ),
                field: self.ws.objects[table].id.map(|t| (t, field, source)),
            }
        })
    }

    /// The read of the Label (or TextConst with one text) variable `name` of this object (a global with `global`): its text,
    /// translatable unless it is a TextConst or Locked.
    fn label_var_read(&self, name: &str, global: bool) -> L<ir::Expr> {
        let (labels, textconsts, locked) = if global {
            (&self.global_labels, &self.global_textconsts, &self.global_locked_labels)
        } else {
            (&self.local_labels, &self.local_textconsts, &self.local_locked_labels)
        };
        let plain = textconsts.contains(name) || locked.contains(name);
        let (xliff, max) = self.label_unit(name, global);
        self.label_read_xliff(labels[name].clone(), !plain, self.oi, xliff, max)
    }

    pub(crate) fn constant(&self, n: &SyntaxNode) -> L<ir::Const> {
        let t = sig_tokens(n).into_iter().next().ok_or("empty literal")?;
        let text = t.text();
        let bad = || format!("literal `{text}` is not lowered yet");
        Ok(match t.kind() {
            SyntaxKind::Integer => match text.parse::<i32>() {
                Ok(i) => ir::Const::Integer(i),
                Err(_) => return Err(bad()),
            },
            SyntaxKind::Decimal => ir::Const::Decimal(text.to_string()),
            SyntaxKind::StringLit => {
                // A `@'...'` of more characters is a Text (language/PLiteralExpressions.al:152-173); one of one character or
                // none is typed as its plain counterpart (text/verbatim-literals/VerbatimLiteralCharConversions.al:18-101).
                ir::Const::Text(al_syntax::ast::string_lit_text(text))
            }
            SyntaxKind::BigIntLit => ir::Const::BigInteger(text[..text.len() - 1].parse().map_err(|_| bad())?),
            SyntaxKind::Ident if text.eq_ignore_ascii_case("true") => ir::Const::Boolean(true),
            SyntaxKind::Ident if text.eq_ignore_ascii_case("false") => ir::Const::Boolean(false),
            SyntaxKind::DateLit => {
                let d = &text[..text.len() - 1];
                if d.chars().all(|c| c == '0') {
                    ir::Const::Date(0)
                } else if d.len() == 8 {
                    let (y, m, dd) = (
                        d[..4].parse().map_err(|_| bad())?,
                        d[4..6].parse().map_err(|_| bad())?,
                        d[6..].parse().map_err(|_| bad())?,
                    );
                    ir::Const::Date(al_builtins::format::day_from_civil(y, m, dd))
                } else {
                    return Err(bad());
                }
            }
            SyntaxKind::TimeLit => {
                let d = &text[..text.len() - 1];
                // `0T` is the blank time, `000000T` is midnight
                // (corpus:"Probe Format Eval Text"/Format_Time_StandardFormats).
                if d.chars().all(|c| c == '0') && d.len() < 6 {
                    ir::Const::Time(0)
                } else {
                    let (hms, frac) = d.split_once('.').unwrap_or((d, "0"));
                    if hms.len() != 6 {
                        return Err(bad());
                    }
                    let h: i64 = hms[..2].parse().map_err(|_| bad())?;
                    let m: i64 = hms[2..4].parse().map_err(|_| bad())?;
                    let s: i64 = hms[4..].parse().map_err(|_| bad())?;
                    let ms: i64 = format!("{frac:0<3}")[..3].parse().map_err(|_| bad())?;
                    ir::Const::Time(((h * 60 + m) * 60 + s) * 1000 + ms + 1)
                }
            }
            SyntaxKind::DateTimeLit if text[..text.len() - 2].chars().all(|c| c == '0') => ir::Const::DateTime(0),
            _ => return Err(bad()),
        })
    }

    // Corpus PR 2344, language/operators/general/ProbePredicateTests.Codeunit.al:60-266.
    // The subscriber and its publisher must both declare exactly (var Row; var Ref: RecordRef).
    fn membership_subscriber(&self, table: usize, receiver: &str) -> bool {
        let object = &self.ws.objects[self.oi];
        if object.kind != ObjKind::Codeunit
            || object.manual_subscribers
            || self.ws.objects[table].app != object.app
            || self.locals.get(receiver) != Some(&0)
        {
            return false;
        }
        let signature = |routine: &ast::Routine, file| {
            let mut params = routine.params();
            let (Some(row), Some(reference), None) = (params.next(), params.next(), params.next()) else {
                return false;
            };
            row.is_var() && reference.is_var() && routine.return_type().is_none()
                && reference.type_ref().is_some_and(|ty|ty.type_name().eq_ignore_ascii_case("recordref"))
                && row.type_ref().is_some_and(|ty|ty.type_name().eq_ignore_ascii_case("record") && !ty.is_temporary() &&
                   matches!(self.ws.resolve_ref(file,ObjKind::Table,&ty.object_name_parts()),Resolution::Found(i) if i==table))
        };
        let Some(routine) = self.routine_nodes.get(self.oi).get(self.routine_idx) else {
            return false;
        };
        signature(routine, self.file)
            && routine.attributes().any(|attr| {
                if !matches!(self.subscriber_publisher(&attr), ir::PublisherRef::Only(id) if id as usize == table) {
                    return false;
                }
                let Some(name) = attr.args().and_then(|args| args.children().nth(2)) else {
                    return false;
                };
                let text = name.text_string();
                let event = text.trim().trim_matches(['\'', '"']);
                self.routine_nodes.get(table).iter().any(|publisher| {
                    publisher.name().eq_ignore_ascii_case(event)
                        && publisher
                            .attributes()
                            .any(|a| a.name().eq_ignore_ascii_case("IntegrationEvent"))
                        && signature(publisher, self.ws.objects[table].file)
                })
            })
    }

    fn membership_table_id(&self, entry: &SyntaxNode) -> Option<i32> {
        let Res::ObjectId(id) = self.res(entry)? else {
            return None;
        };
        let base = entry.children().next()?;
        if entry.kind() != SyntaxKind::ScopeExpr
            || base.kind() != SyntaxKind::NameRef
            || !base.text_string().trim().eq_ignore_ascii_case("database")
        {
            return None;
        }
        let app = self.ws.objects[self.oi].app;
        let table = self.ws.lookup(Some(app), ObjKind::Table, &id.to_string())?;
        (self.ws.objects[table].app == app).then_some(*id)
    }

    fn membership_blank_enum(&self, receiver: &str, rhs: &SyntaxNode) -> bool {
        if rhs.kind() != SyntaxKind::ParenExpr {
            return false;
        }
        let Some(eq) = rhs.children().next() else { return false };
        if eq.kind() != SyntaxKind::BinExpr || sig_tokens(&eq).first().is_none_or(|op| op.text() != "=") {
            return false;
        }
        let mut sides = eq.children();
        let (Some(field), Some(value)) = (sides.next(), sides.next()) else {
            return false;
        };
        let Some(Res::EnumValue { object, value: 0 }) = self.res(&value) else {
            return false;
        };
        let same_record = |node: &SyntaxNode| {
            node.kind() == SyntaxKind::MemberExpr
                && node.children().next().is_some_and(|base| {
                    base.kind() == SyntaxKind::NameRef
                        && matches!(self.res(&base), Some(Res::Local(name)) if name == receiver)
                })
        };
        matches!(self.ty_ref(&field), Ty::Enum(_))
            && matches!(self.res(&field), Some(Res::Field { .. }))
            && same_record(&field)
            && value.kind() == SyntaxKind::ScopeExpr
            && value
                .children()
                .next()
                .is_some_and(|base| same_record(&base) && self.res(&base) == self.res(&field))
            && self.members[*object]
                .enum_values
                .iter()
                .any(|(ordinal, name)| *ordinal == 0 && name == " ")
    }

    fn guard_numeric_in_followed_by_boolean(&mut self, op: &str, lhs: &SyntaxNode, rhs: &SyntaxNode) -> L<()> {
        let is_membership = |node: &SyntaxNode| {
            node.kind() == SyntaxKind::BinExpr
                && sig_tokens(node)
                    .first()
                    .is_some_and(|t| t.text().eq_ignore_ascii_case("in"))
        };
        if !matches!(op, "and" | "or" | "xor") || !is_membership(lhs) || is_membership(rhs) {
            return Ok(());
        }
        let mut operands = lhs.children();
        let Some(subject) = operands.next() else { return Ok(()) };
        let subject_type = self.ty_ref(&subject);
        if !matches!(subject_type, Ty::Integer | Ty::BigInteger | Ty::Decimal) {
            return Ok(());
        }
        // The measured shapes (corpus:"Probe Predicate Tests"/RecordFieldFollowedByBoolean, eager right side corpus:"Probe Predicate Tests"/RecordFieldFollowedByBoolean): an Integer field
        // of a local Record variable `in` a set of two Integer literals, `and` a Boolean field of the same variable (corpus:"Probe Predicate Tests"/RecordFieldFollowedByBoolean)
        // or an unqualified call of a procedure of the same object (corpus:"Probe Predicate Tests"/RecordFieldFollowedByBoolean). The table-ID case below has its own guard.
        let local_record = |node: &SyntaxNode| {
            node.children()
                .next()
                .filter(|receiver| {
                    receiver.kind() == SyntaxKind::NameRef && matches!(self.ty_ref(receiver), Ty::Record { .. })
                })
                .and_then(|receiver| match self.res(&receiver) {
                    Some(Res::Local(name)) => Some(name.clone()),
                    _ => None,
                })
        };
        let field_of = |node: &SyntaxNode, ty: Ty| {
            node.kind() == SyntaxKind::MemberExpr
                && matches!(self.res(node), Some(Res::Field { .. }))
                && *self.ty_ref(node) == ty
        };
        let subject_record = field_of(&subject, Ty::Integer)
            .then(|| local_record(&subject))
            .flatten();
        let same_record_boolean =
            || field_of(rhs, Ty::Boolean) && subject_record.is_some() && local_record(rhs) == subject_record;
        let bare_procedure_call = || {
            rhs.kind() == SyntaxKind::CallExpr
                && rhs
                    .children()
                    .next()
                    .is_some_and(|callee| callee.kind() == SyntaxKind::NameRef)
                && matches!(self.res(rhs), Some(Res::Proc { .. }))
        };
        // Read the same two-entry Integer field membership once for both measured forms.
        if op == "and"
            && let Some(receiver) = subject_record.as_deref()
            && let Some(set) = operands.next().filter(|set| set.kind() == SyntaxKind::SetExpr)
        {
            let mut entries = set.children();
            if let (Some(first), Some(second), None) = (entries.next(), entries.next(), entries.next()) {
                let literal =
                    |node: &SyntaxNode| node.kind() == SyntaxKind::Literal && matches!(self.ty_ref(node), Ty::Integer);
                if literal(&first) && literal(&second) && (same_record_boolean() || bare_procedure_call()) {
                    return Ok(());
                }
                if let Some(condition) = lhs.parent()
                    && condition.parent().is_some_and(|stmt| {
                        stmt.kind() == SyntaxKind::IfStmt && stmt.children().next().as_ref() == Some(&condition)
                    })
                    && let Some(Res::Field { table, .. }) = self.res(&subject)
                    && self.membership_subscriber(*table, receiver)
                    && let (Some(a), Some(b)) = (self.membership_table_id(&first), self.membership_table_id(&second))
                    && a != b
                    && self.membership_blank_enum(receiver, rhs)
                {
                    self.assume(al_builtins::assumptions::Assumption::TableIdMembershipBlankEnum);
                    return Ok(());
                }
            }
        }
        Err(
                "an Integer `in` set followed by and, or or xor with a Boolean: BC answers `1 in [1, 2] and false` with Yes (corpus P143Prec_InAnd_Int), which no reading of the precedence explains (docs/probes-needed.md)"
                    .into(),
        )
    }

    pub(crate) fn expr(&mut self, n: &SyntaxNode) -> L<ir::Expr> {
        // Parentheses are the expression inside, with its records.
        if !self.tys_on || n.kind() == SyntaxKind::ParenExpr {
            return self.expr_raw(n);
        }
        let mark = self.tys.len();
        match self.expr_raw(n) {
            Ok(e) => {
                self.seal_expr(mark, n, &e);
                Ok(e)
            }
            Err(m) => {
                self.tys.truncate(mark);
                Err(m)
            }
        }
    }

    fn expr_raw(&mut self, n: &SyntaxNode) -> L<ir::Expr> {
        use SyntaxKind::*;
        // A literal and a bare name read no child node here (the `NameRef` arms below read `kids` only for a
        // `MemberExpr`): walking their children was most of the cost of this list (about 1% of a cold compile).
        let kids: Vec<SyntaxNode> = match n.kind() {
            Literal | NameRef => Vec::new(),
            _ => n.children().collect(),
        };
        match n.kind() {
            Literal => Ok(ir::Expr::Const(self.constant(n)?)),
            // `this` in a codeunit is the running instance (corpus:"Probe Event Order Tests":
            // `BindSubscription(this)`).
            NameRef if crate::check::is_this_keyword(n) && self.ws.objects[self.oi].kind == ObjKind::Codeunit => {
                Ok(ir::Expr::ThisInstance)
            }
            // `this` in a report is the report being run, as the instance a Report variable holds (the way
            // `this.BaseProc()` is in a report extension: corpus:"PY This Probe":
            // ReportExtension_ThisAndPublicProcedure_BeforeAndAfterRun). That it can be passed on, to an event for
            // instance, is not pinned; Microsoft's "Whse.-Source - Create Document" does it
            // (`OnAfterPostReport(..., this)`, about 960 tests of the Tests-SCM buckets), docs/probes-needed.md.
            NameRef if crate::check::is_this_keyword(n) && self.ws.objects[self.oi].kind == ObjKind::Report => {
                Ok(ir::Expr::ThisInstance)
            }
            // The parser recovers from `Do();` (alc: AL0104) with an empty `()`: refuse it, never index into it
            // (al-runner issue 7957).
            ParenExpr => self.expr(kids.first().ok_or("parenthesized expression without an operand")?),
            PrefixExpr => {
                let op = match sig_tokens(n)[0].text().to_ascii_lowercase().as_str() {
                    "not" => ir::UnOp::Not,
                    "-" => ir::UnOp::Neg,
                    _ => ir::UnOp::Plus,
                };
                let operand = self.operand(&kids[0], ir::OperandUse::Value)?;
                // `not V` of a Variant: V as a condition (`variant_condition`).
                let operand = if op == ir::UnOp::Not && matches!(self.ty_of(&kids[0]), Ty::Variant) {
                    self.variant_condition(operand)?
                } else {
                    operand
                };
                Ok(ir::Expr::Unary(op, Box::new(operand)))
            }
            BinExpr if matches!(sig_tokens(n)[0].text().to_ascii_lowercase().as_str(), "is" | "as") => {
                self.interface_test(n, &kids)
            }
            // The parser recovered from text it did not accept and left one operand.
            BinExpr if kids.len() < 2 => {
                Err("binary expression with a missing operand (the parser did not accept it)".into())
            }
            BinExpr => {
                let op = sig_tokens(n)[0].text().to_ascii_lowercase();
                // `xor` below `and` is pinned (corpus:"LT P Binary Unary Expressions"/PBinary_Precedence); how `xor` ranks against `or` is not: an expression that mixes them
                // without parentheses is refused. (Microsoft's operator table puts `xor` with `and`, which the corpus contradicts.)
                if matches!(op.as_str(), "or" | "xor") {
                    let other = if op == "or" { "xor" } else { "or" };
                    if kids.iter().any(|k| {
                        k.kind() == BinExpr
                            && sig_tokens(k)
                                .first()
                                .is_some_and(|t| t.text().eq_ignore_ascii_case(other))
                    }) {
                        return Err(
                            "`xor` mixed with `or` without parentheses (their precedence is not pinned)".into(),
                        );
                    }
                }
                // `a and b in [..]` is `a and (b in [..])` and `a in [..] and b` is `(a in [..]) and b`: `in` binds tighter than
                // `and`, `or` and `xor` (grammar/expressions.rs; corpus types/lt-in-precedence-date-guid-filters/P143Prec_*.al).
                // `<Integer> in [..] and|or|xor <Boolean>`: the corpus has BC answer `1 in [1, 2] and false` with Yes
                // (P143Prec_InAnd_Int), which neither reading of the precedence explains, while the Boolean and enum forms follow
                // `(a in [..]) and b`. The guard admits only the measured Integer record-field form.
                self.guard_numeric_in_followed_by_boolean(&op, &kids[0], &kids[1])?;
                // How a settled DotNet operand may be used depends on the operator (ADR-024).
                let operand_use = match op.as_str() {
                    "+" | "=" | "<>" => ir::OperandUse::Enum,
                    "<" | "<=" | ">" | ">=" => ir::OperandUse::Order,
                    _ => ir::OperandUse::Value,
                };
                if op == "in" && matches!(self.ty_of(&kids[0]), Ty::DotNet(_)) {
                    return self.dotnet_in(&kids[0], &kids[1]);
                }
                let l = if op == "in" {
                    self.expr(&kids[0])?
                } else {
                    self.operand(&kids[0], operand_use)?
                };
                if op == "in" {
                    let set = &kids[1];
                    if set.kind() != SetExpr {
                        return Err("`in` with a non-literal set is not lowered yet".into());
                    }
                    let mut elems = self.in_set_elems(&kids[0], set)?;
                    let mut l = l;
                    // A text literal on the left of a range: the ends of the range compare in the culture order when the value is a
                    // Text (corpus:"LT AX Code Compare"/InRange_CodeAndTextMixedCase), but a one-character literal in a range of
                    // one-character literals compares as a Char (`'K' in ['a' .. 'z']` is No:
                    // corpus:"LT Binary Operators"/P195_Binary_InOperatorOverTypes). Another literal on the left of a
                    // range is not pinned.
                    // A BigInteger on the left of a set of Integers converts to an Integer, so one beyond the Integer range raises
                    // the conversion error (types/operators-expressions/P79BigOption.al:401, 511-529 Compare_InSet,
                    // `Big in [0, 1, 2]`). A set with other elements is compared as it is.
                    if matches!(self.ty_of(&kids[0]), Ty::BigInteger)
                        && set.children().count() > 0
                        && set
                            .children()
                            .all(|e| e.kind() != SyntaxKind::RangeExpr && matches!(self.ty_of(&e), Ty::Integer))
                    {
                        l = self.convert_to(&Ty::Integer, &Ty::BigInteger, l)?;
                    }
                    let ranged = set.children().any(|e| e.kind() == SyntaxKind::RangeExpr);
                    if ranged && is_string_literal(&kids[0]) {
                        let ends: Vec<SyntaxNode> = set
                            .children()
                            .flat_map(|e| {
                                if e.kind() == SyntaxKind::RangeExpr {
                                    e.children().collect::<Vec<_>>()
                                } else {
                                    vec![e]
                                }
                            })
                            .collect();
                        if !crate::check::one_char_literal(&kids[0]) || !ends.iter().all(crate::check::one_char_literal)
                        {
                            return Err("a text literal on the left of `in` with a range: the order of the range ends is not pinned (docs/probes-needed.md)".into());
                        }
                        let text = Ty::Text(None);
                        l = self.convert_to(&Ty::Char, &text, l)?;
                        for e in &mut elems {
                            match e {
                                ir::SetElem::One(x) => {
                                    *x = self.convert_to(
                                        &Ty::Char,
                                        &text,
                                        std::mem::replace(x, ir::Expr::Const(ir::Const::Boolean(false))),
                                    )?
                                }
                                ir::SetElem::Range(lo, hi) => {
                                    for x in [lo, hi].into_iter().flatten() {
                                        *x = self.convert_to(
                                            &Ty::Char,
                                            &text,
                                            std::mem::replace(x, ir::Expr::Const(ir::Const::Boolean(false))),
                                        )?;
                                    }
                                }
                            }
                        }
                    }
                    return Ok(ir::Expr::In(Box::new(l), elems));
                }
                let r = self.operand(&kids[1], operand_use)?;
                // A one-character literal next to a Char under `+` or `-` is a Char, so the two add or subtract as numbers
                // (corpus:"LT AF Char Literal Arithmetic"/AF_Char_Literal_Arithmetic, corpus:"LT AT Text Char Literal";
                // check::char_and_one_char_literal).
                let (l, r) = if crate::check::char_and_one_char_literal(
                    &op,
                    &kids,
                    self.ty_ref(&kids[0]),
                    self.ty_ref(&kids[1]),
                    &|n| Some(self.ty_of(n)),
                ) || crate::check::integer_and_one_char_literal(
                    &op,
                    &kids,
                    self.ty_ref(&kids[0]),
                    self.ty_ref(&kids[1]),
                ) {
                    let text = Ty::Text(None);
                    if crate::check::one_char_literal(&kids[0]) {
                        (self.convert_to(&Ty::Char, &text, l)?, r)
                    } else {
                        (l, self.convert_to(&Ty::Char, &text, r)?)
                    }
                } else {
                    self.char_literal_comparison(&op, &kids, l, r)?
                };
                let dotnet =
                    matches!(self.ty_ref(&kids[0]), Ty::DotNet(_)) || matches!(self.ty_ref(&kids[1]), Ty::DotNet(_));
                let op = match op.as_str() {
                    "=" if dotnet => ir::BinOp::DotNetEq,
                    "<>" if dotnet => ir::BinOp::DotNetNe,
                    "<" if dotnet => ir::BinOp::DotNetLt,
                    "<=" if dotnet => ir::BinOp::DotNetLe,
                    ">" if dotnet => ir::BinOp::DotNetGt,
                    ">=" if dotnet => ir::BinOp::DotNetGe,
                    "+" => ir::BinOp::Add,
                    "-" => ir::BinOp::Sub,
                    "*" => ir::BinOp::Mul,
                    "/" => ir::BinOp::Div,
                    "div" => ir::BinOp::IntDiv,
                    "mod" => ir::BinOp::Mod,
                    "and" => ir::BinOp::And,
                    "or" => ir::BinOp::Or,
                    "xor" => ir::BinOp::Xor,
                    "=" => ir::BinOp::Eq,
                    "<>" => ir::BinOp::Ne,
                    "<" => ir::BinOp::Lt,
                    "<=" => ir::BinOp::Le,
                    ">" => ir::BinOp::Gt,
                    ">=" => ir::BinOp::Ge,
                    other => return Err(format!("operator `{other}`")),
                };
                Ok(ir::Expr::Binary(op, Box::new(l), Box::new(r)))
            }
            TernaryExpr if kids.iter().any(|k| matches!(self.ty_ref(k), Ty::DotNet(_))) => {
                Err("a DotNet value in a conditional expression: its type is only known at run time".into())
            }
            // `Text[i]` read: the character at i. The base is any text, a call result included
            // (corpus:"Test Json Xml Deep Contracts"/JsonObject_EscapeChars_RoundTrip `Format(10, 0, '<Integer>')[1]`).
            IndexExpr
                if matches!(kids.first().map(|k| self.ty_ref(k)), Some(Ty::Text(_) | Ty::Code(_)))
                    && kids.len() == 2 =>
            {
                let (base, index) = (self.expr(&kids[0])?, self.operand(&kids[1], ir::OperandUse::Value)?);
                Ok(char_at_expr(base, index))
            }
            IndexExpr if matches!(kids.first().map(|k| self.ty_ref(k)), Some(Ty::DotNet(_))) => {
                Err("indexing a DotNet value is not lowered yet (call get_Item / GetValue instead)".into())
            }
            IndexExpr if self.returned_array_element(n).is_some() => self.returned_element_expr(n),
            TernaryExpr => {
                let cond = self.expr(&kids[0])?;
                let yes = self.expr(&kids[1])?;
                let no = self.expr(&kids[2])?;
                let (t, f) = (self.ty_of(&kids[1]), self.ty_of(&kids[2]));
                let no = if t != f && (matches!(t, Ty::Label) || matches!(f, Ty::Label)) {
                    self.ternary_label_pair(&t, &f, (&kids[1], &yes), (&kids[2], no))?
                } else {
                    self.ternary_false_branch(&t, &f, no)?
                };
                Ok(ir::Expr::Ternary(Box::new(cond), Box::new(yes), Box::new(no)))
            }
            CallExpr => {
                let args: Vec<SyntaxNode> = kids.get(1).map(|a| a.children().collect()).unwrap_or_default();
                self.call(n, &kids[0], &args)
            }
            ScopeExpr => match self.res(n).cloned() {
                // `--tdd`: a stub field or enum value is declared by the compile that follows; here it is refused.
                Some(Res::TddStub(site)) if site.kind != crate::check::tdd::TddKind::Proc => {
                    Err(crate::check::tdd_decl::site_reason(&site))
                }
                // `Mode::Decompress` with `Mode: DotNet CompressionMode`: the type's static member.
                // `Graphics.SmoothingMode::AntiAlias`: the member of the .NET enum a property holds (System Application,
                // ImageImpl.Codeunit.al:97 and :129; passes on real BC: the reporter's run of Image.Resize). BC's
                // compiler knows the property's type; here the property is read for the type of its value and the
                // member is read on that value's type. Both reads go without the declared type, so on an unassigned
                // variable the read is refused, never sent as a static read BC does not make.
                Some(Res::DotNetMember(name)) if matches!(self.ty_of(n), Ty::DotNet(a) if a.is_empty()) => {
                    let prop: Vec<SyntaxNode> = kids[0].children().collect();
                    let (Some(owner), Some(Res::DotNetMember(pname))) = (prop.first(), self.res(&kids[0]).cloned())
                    else {
                        return Err(format!("`{}` is not lowered yet", n.text()));
                    };
                    self.assume(al_builtins::assumptions::Assumption::DotNetEnumMemberThroughProperty);
                    let owner = self.expr(owner)?;
                    let read = ir::Expr::DotNet {
                        ty: None,
                        receiver: Some(Box::new(owner)),
                        op: ir::DotNetOp::Get(pname),
                        args: Vec::new(),
                    };
                    Ok(ir::Expr::DotNet {
                        ty: None,
                        receiver: Some(Box::new(read)),
                        op: ir::DotNetOp::Get(name),
                        args: Vec::new(),
                    })
                }
                Some(Res::DotNetMember(name)) => {
                    let Ty::DotNet(alias) = self.ty_of(n) else {
                        return Err(format!("`{name}` is not a member of a DotNet value"));
                    };
                    let ty = self.ws.resolve_dotnet(self.file, &alias).ok_or_else(|| {
                        format!(
                            "DotNet '{}' has no dotnet {{ }} declaration in this app or its dependencies",
                            crate::types::display_name(&alias)
                        )
                    })?;
                    Ok(ir::Expr::DotNet {
                        ty: Some(ty),
                        receiver: Some(Box::new(self.expr(&kids[0])?)),
                        op: ir::DotNetOp::Get(name),
                        args: Vec::new(),
                    })
                }
                Some(Res::EnumValue { object, value }) => {
                    // Pinned by corpus:"LT UB Enum Type Test" (was assumption `enum-type-before-rec-field`).
                    Ok(ir::Expr::Const(ir::Const::Enum(object as u32, value)))
                }
                Some(Res::OptionValue(i)) => match self.ty_of(n) {
                    Ty::Option(m) => Ok(ir::Expr::Const(ir::Const::Option(i, m))),
                    Ty::Builtin(b) if al_builtins::sysenum::members(&b).is_some() => Ok(ir::Expr::Const(
                        ir::Const::Option(i, al_builtins::sysenum::option_members(&b).expect("checked")),
                    )),
                    // A member named on an array of options is an Integer (infer.rs, `Kinds::Purchase`).
                    Ty::Integer => Ok(ir::Expr::Const(ir::Const::Integer(i))),
                    _ => Err("option value without its option type".into()),
                },
                Some(Res::ObjectId(id)) => Ok(ir::Expr::Const(ir::Const::Integer(id))),
                _ => {
                    // `Enum::Member` of a system enum whose member list has no such member.
                    let text = n.text_string();
                    match text.split_once("::") {
                        Some((e, m)) if al_builtins::sysenum::members(e.trim()).is_some() => Err(format!(
                            "`{}::{}` is not a member of the system enum {} in the member list this runtime holds, which only holds the members a corpus probe lists: its ordinal is not pinned (docs/probes-needed.md)",
                            e.trim(),
                            m.trim().trim_matches('"'),
                            e.trim()
                        )),
                        Some((kw, name)) => match self.names_no_loaded_object(kw, name) {
                            Some(kind) => Err(self.no_declared_object_reason(&text, kind)),
                            None => Err(format!("`{text}` is not lowered yet")),
                        },
                        None => Err(format!("`{text}` is not lowered yet")),
                    }
                }
            },
            MemberExpr if self.is_control_access(n) => self.control(n),
            // `CurrPage.<Part>.Page`: the page the part shows.
            MemberExpr if self.is_curr_page_part_page(n) => {
                let part = n.children().next().ok_or("part page without a part")?;
                self.control(&part)
            }
            NameRef | MemberExpr | IndexExpr => match self.res(n).cloned() {
                // `--tdd`: a stub field or enum value is declared by the compile that follows; here it is refused.
                Some(Res::TddStub(site)) if site.kind != crate::check::tdd::TddKind::Proc => {
                    Err(crate::check::tdd_decl::site_reason(&site))
                }
                Some(Res::Proc { .. }) | Some(Res::Builtin(_)) | Some(Res::DotNetMember(_)) => self.call(n, n, &[]),
                // `Q.Amount`: the current row's value of a query column.
                Some(Res::QueryColumn { query, column })
                    if n.kind() == MemberExpr
                        && query == self.oi
                        && kids[0].kind() == NameRef
                        && kids[0].text_string().trim().eq_ignore_ascii_case("this") =>
                {
                    // `this.Id` (corpus:"PR Query Probe" `PeekThis`).
                    let layout = self.checked.queries[query].as_ref().ok_or("query layout")?;
                    if layout.query.columns[column].filter_element {
                        return Err("reading a filter element of a query (not pinned)".into());
                    }
                    let slot = *self.globals.get("currquery").ok_or("the running query")?;
                    Ok(ir::Expr::QueryColumn {
                        query: Box::new(ir::Expr::Load(ir::Place::Global(slot))),
                        column: self.field_ref(query, column as u32),
                    })
                }
                // `Q.<FilterElement>` reads like a column: the VM raises without a row and refuses with one
                // (al-runner issue 6173; `Session::query_column`).
                Some(Res::QueryColumn { query, column }) if n.kind() == MemberExpr => Ok(ir::Expr::QueryColumn {
                    query: Box::new(self.expr(&kids[0])?),
                    column: self.field_ref(query, column as u32),
                }),
                // A bare column name in the query's own code reads the running query's current row
                // (Base Application's "Summarized Stock By Item Trkg." does `X := Serial_No_;`; no corpus test
                // does, docs/probes-needed.md).
                Some(Res::QueryColumn { query, column }) if n.kind() == NameRef && query == self.oi => {
                    let layout = self.checked.queries[query].as_ref().ok_or("query layout")?;
                    if layout.query.columns[column].filter_element {
                        return Err("reading a filter element of a query (not pinned)".into());
                    }
                    let slot = *self.globals.get("currquery").ok_or("the running query")?;
                    Ok(ir::Expr::QueryColumn {
                        query: Box::new(ir::Expr::Load(ir::Place::Global(slot))),
                        column: self.field_ref(query, column as u32),
                    })
                }
                // `Database::A.B."Name"`: a namespace-qualified object id.
                Some(Res::ObjectId(id)) => Ok(ir::Expr::Const(ir::Const::Integer(id))),
                // `this.BaseVar` in a reportextension compiles and raises when it runs (corpus:"PY This Probe":
                // ReportExtension_ThisBaseVariable_ReadInATrigger, BC 27.5 and 29.0). For a page extension BC aborts the
                // page with a text this corpus does not pin.
                Some(Res::ThisBaseGlobal(_)) => match (self.ws.objects[self.oi].kind, self.ws.objects[self.oi].id) {
                    (ObjKind::ReportExtension, Some(id)) => Ok(ir::Expr::Fail {
                        message: format!(
                            "The another object refers to a global variable on ReportExtension with ID {id} that no longer seems to exists. Try to recompile dependent extensions."
                        ),
                        code: "GlobalVariableNotFound".into(),
                    }),
                    _ => Err("`this.<variable of the base>` in this extension (what BC raises is not pinned)".into()),
                },
                Some(Res::Local(name)) if self.local_textconst_languages.contains_key(&name) => {
                    textconst_read(&self.local_textconst_languages[&name])
                }
                Some(Res::Global(name)) if self.global_textconst_languages.contains_key(&name) => {
                    textconst_read(&self.global_textconst_languages[&name])
                }
                Some(Res::Local(name)) if self.local_labels.contains_key(&name) => self.label_var_read(&name, false),
                Some(Res::Global(name)) if self.global_labels.contains_key(&name) => self.label_var_read(&name, true),
                // A Label of the base object is its text. Whether it is Locked is not looked up: it is read as translatable.
                Some(Res::BaseGlobal(name)) if self.base_var(&name)?.2.is_some() => {
                    let text = self.base_var(&name)?.2.unwrap_or_default();
                    let base = self.base_object().map_or(self.oi, |(b, ..)| b);
                    self.label_read(text, true, base)
                }
                // `CurrPage.<protected var>` read in a page extension: the base page's variable (pages/extensions/UpPageExt.al:62
                // with :143-152, corpus PR 808 at branch commit 910da83e; al-runner issue 6219). Runs on the assumption
                // `pageext-currpage-protected-var` until PR 808 is in the pinned corpus.
                // `Other.<protected var>` read in a table extension (al-runner issue 6984; see `rec_global_place`).
                Some(Res::RecGlobal { object, name }) => Ok(ir::Expr::Load(self.rec_global_place(n, object, &name)?)),
                Some(Res::BaseGlobal(name)) if n.kind() == MemberExpr => {
                    let (slot, _, _) = self.base_var(&name)?;
                    // Pinned by corpus:"LT UP Page Ext Tests" (was assumption `pageext-currpage-protected-var`).
                    Ok(ir::Expr::Load(ir::Place::BaseGlobal(slot)))
                }
                // `CurrXmlPort` in an xmlport is the running instance (corpus:xmlport:"LT P94 Xml Filename"/OnPostXmlPort `currXMLport.Filename()`).
                Some(Res::Global(name))
                    if name == "currxmlport"
                        && !self.globals.contains_key(&name)
                        && self.ws.objects[self.oi].kind == ObjKind::XmlPort =>
                {
                    Ok(ir::Expr::ThisInstance)
                }
                // `CurrFieldNo` in table code: a property of the implicit `Rec` the VM reads.
                Some(Res::Global(name)) if name == "currfieldno" && !self.globals.contains_key(&name) => {
                    let rec = self
                        .rec_slot
                        .ok_or("CurrFieldNo outside code that has an implicit Rec")?;
                    Ok(ir::Expr::Builtin {
                        id: ir::BuiltinId::of("Record.CurrFieldNo#1")
                            .ok_or("Record.CurrFieldNo#1 has no builtin id")?,
                        receiver: Some(Box::new(ir::Arg::Ref(ir::Place::Global(rec)))),
                        args: Vec::new(),
                        ret_used: true,
                    })
                }
                // `GetLocation(Code)."Bin Mandatory"`: a field of what a procedure returns. A call result is not a
                // place, so the base is evaluated and the field read off the record it gives. No corpus test
                // reads a field of a returned record (docs/probes-needed.md).
                Some(Res::Field { table, id })
                    if n.kind() == MemberExpr && kids.first().is_some_and(|b| b.kind() == SyntaxKind::CallExpr) =>
                {
                    self.readable_field_pos(table, id)?;
                    if self.is_coverage_test_id(table, id) {
                        return Err(al_builtins::platform::coverage_test_id_refusal(
                            "the Test ID of a record a procedure returns",
                        ));
                    }
                    let field = self.field_ref(table, id);
                    Ok(ir::Expr::FieldOf(Box::new(self.expr(&kids[0])?), field))
                }
                _ => {
                    let place = self.place(n)?;
                    if let Some((l, flag)) = self.qcp_ret {
                        if place == ir::Place::Local(l) {
                            // The named return value of an OnQueryClosePage read before it has one reads as Yes, in a Format
                            // and as a condition (corpus:page:"LT QCR Named ReadFirst"/OnQueryClosePage, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedReadsResultFirstHandlerOk_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedReadsResultFirstHandlerCancel_Observed `read=Yes;branch=true`).
                            return Ok(ir::Expr::Ternary(
                                Box::new(ir::Expr::Load(ir::Place::Local(flag))),
                                Box::new(ir::Expr::Load(place)),
                                Box::new(ir::Expr::Const(ir::Const::Boolean(true))),
                            ));
                        }
                    }
                    Ok(ir::Expr::Load(place))
                }
            },
            other => Err(format!("expression {other:?} `{}` is not lowered yet", n.text())),
        }
    }

    /// The lowering of `Call()[i]` for a shape `returned_array_element` accepts: the call, then each index in order, and the
    /// assumption when the shape is not one of the two pinned cells.
    fn returned_element_expr(&mut self, n: &SyntaxNode) -> L<ir::Expr> {
        let Some((call, indexes, pinned)) = self.returned_array_element(n) else {
            return Err("an element of a returned array: not a measured shape".into());
        };
        if !pinned {
            self.assume(al_builtins::assumptions::Assumption::ReturnedArrayElement);
        }
        let Ty::Array(dims, _) = self.ty_ref(&call) else {
            return Err("an element of a returned array: the call returns no array".into());
        };
        let dims = dims.clone();
        let base = self.expr(&call)?;
        let idx = indexes.iter().map(|k| self.expr(k)).collect::<L<Vec<_>>>()?;
        Ok(ir::Expr::IndexOf(Box::new(base), dims, idx))
    }

    /// `Call()[i]`, `Call()[i, j]` and `Call()[i][j]`: an element of the array a procedure returns (al-runner issue 9890). A call
    /// result is not a place, so the array is evaluated and the element read off it. What BC does is measured by corpus
    /// pull request 2367 (`ReturnedArrayElement.al`); two cells are pinned (`is_pinned_returned_element`), the rest runs through
    /// the assumption `returned-array-element`. The shape, each fact by equality with the cells:
    /// - the call is a call of a procedure of a codeunit, an interface or a table (a variable, a parameter, an array element,
    ///   `this`, the object's own call, a call result and a record method are all measured, so the receiver is not read);
    /// - the result is one-dimensional with one index, or two-dimensional with both indexes (`[i, j]` and `[i][j]`);
    ///   a row (fewer indexes than dimensions) is not measured as a value and stays refused;
    /// - the element is an Integer, Guid, Text[n], Decimal, Boolean or Date; every other element type stays refused;
    /// - every index is an Integer expression; it may call a procedure, written with or without parentheses: the receiver call
    ///   runs first, then the index, then the element is read off the array as it is then (a view of the global or `var`
    ///   array an `exit` returns, a copy made at return for a named result or a by-value parameter; the runtime holds the
    ///   same array in the first case and a copy in the second). A Decimal or Text index stays refused;
    /// - any number of dimensions: each is checked on its own, 3 and 10 dimensions measured the same as 2.
    ///
    /// Returns the call and the indexes in order, and whether the shape is one of the two pinned cells.
    fn returned_array_element(&self, n: &SyntaxNode) -> Option<(SyntaxNode, Vec<SyntaxNode>, bool)> {
        let mut base = n.clone();
        let mut indexes = Vec::new();
        while base.kind() == SyntaxKind::IndexExpr {
            let kids: Vec<SyntaxNode> = base.children().collect();
            let (first, rest) = kids.split_first()?;
            indexes.splice(0..0, rest.iter().cloned());
            base = first.clone();
        }
        let Ty::Array(dims, element) = self.ty_ref(&base) else {
            return None;
        };
        let measured_element = matches!(
            **element,
            Ty::Integer | Ty::Guid | Ty::Text(Some(_)) | Ty::Decimal | Ty::Boolean | Ty::Date
        );
        let measured_callee = base.kind() == SyntaxKind::CallExpr
            && matches!(
                base.children().next().and_then(|c| self.res(&c).or_else(|| self.res(&base))),
                Some(Res::Proc { object, .. })
                    if matches!(self.ws.objects[*object].kind, ObjKind::Codeunit | ObjKind::Interface | ObjKind::Table)
            );
        let integer_indexes = indexes.iter().all(|i| matches!(self.ty_ref(i), Ty::Integer));
        (measured_callee && measured_element && integer_indexes && indexes.len() == dims.len()).then(|| {
            let pinned = self.is_pinned_returned_element(&base, &indexes);
            (base, indexes, pinned)
        })
    }

    /// The two cells of `Call()[i]` the pinned corpus holds: the element 2 of the Integer array of three that
    /// `MyProvider.GetInts()` returns (corpus:"LT Y66 CopyArray Fn Result"/Y66_CopyArray_FnResult_SourceKinds#'element read',
    /// Y66CopyArrayFnResult.al:207) and the element 1 of the Guid array of two that `MyProvider.GetMyGuids()` returns
    /// (corpus:"LT Y66 CopyArray Fn Result"/Y66_CopyArray_ReporterShape#'provider after target change', Y66CopyArrayFnResult.al:90).
    /// Both: a call with no argument of a procedure of a local variable of a codeunit type (not `this`), the index an Integer
    /// literal. Every other shape runs through the assumption.
    fn is_pinned_returned_element(&self, call: &SyntaxNode, indexes: &[SyntaxNode]) -> bool {
        let [index] = indexes else { return false };
        let mut parts = call.children();
        let (Some(callee), args) = (parts.next(), parts.next()) else {
            return false;
        };
        let on_local_codeunit_var = callee.kind() == SyntaxKind::MemberExpr
            && args.is_none_or(|a| a.children().next().is_none())
            && callee.children().next().is_some_and(|r| {
                r.kind() == SyntaxKind::NameRef
                    && !r.text_string().trim().eq_ignore_ascii_case("this")
                    && matches!(self.ty_ref(&r), Ty::Object(ObjKind::Codeunit, _))
                    && matches!(self.res(&r), Some(Res::Local(name)) if self.local_var_section_names.contains(name.as_str()))
            });
        let position = (index.kind() == SyntaxKind::Literal)
            .then(|| index.text_string().trim().parse::<usize>().ok())
            .flatten();
        let (integer, guid, len) = match self.ty_ref(call) {
            Ty::Array(d, el) if d.len() == 1 => (matches!(**el, Ty::Integer), matches!(**el, Ty::Guid), d[0]),
            _ => return false,
        };
        on_local_codeunit_var
            && matches!(
                (integer, guid, len, position),
                (true, _, 3, Some(2)) | (_, true, 2, Some(1))
            )
    }

    /// `TP.Ctl`: a member access on a test page or part that names a control.
    pub(crate) fn is_control_access(&self, n: &SyntaxNode) -> bool {
        let Some(recv) = n.children().next() else { return false };
        let request = matches!(self.ty_ref(&recv), Ty::TestRequestPage(_));
        (matches!(self.ty_ref(&recv), Ty::TestPage(_) | Ty::TestPart(_)) || request)
            && (matches!(self.ty_ref(n), Ty::TestPart(_))
                || matches!(self.ty_ref(n), Ty::Builtin(b) if &**b == "TestField" || &**b == "TestAction")
                // A data item of a request page.
                || (request && matches!(self.ty_ref(n), Ty::TestFilter(_))))
    }

    /// `CurrPage.<Part>.Page`
    pub(crate) fn is_curr_page_part_page(&self, n: &SyntaxNode) -> bool {
        let mut kids = n.children();
        let (Some(part), Some(_)) = (kids.next(), kids.next()) else {
            return false;
        };
        let last_is_page = n
            .children()
            .last()
            .and_then(|m| {
                al_syntax::ast::significant_green_tokens(&m)
                    .find(|t| matches!(t.kind(), SyntaxKind::Ident | SyntaxKind::QuotedIdent))
                    .map(|t| ast::unquote_ident(t.text()))
            })
            .is_some_and(|t| t.eq_ignore_ascii_case("Page"));
        last_is_page
            && matches!(self.ty_ref(&part), Ty::TestPart(_))
            && part.kind() == SyntaxKind::MemberExpr
            && part
                .children()
                .next()
                .is_some_and(|r| matches!(self.ty_ref(&r), Ty::Object(ObjKind::Page, _)))
    }

    pub(crate) fn control(&mut self, n: &SyntaxNode) -> L<ir::Expr> {
        let recv = n.children().next().ok_or("control access without a receiver")?;
        let name = n
            .children()
            .last()
            .and_then(|m| {
                al_syntax::ast::significant_green_tokens(&m)
                    .find(|t| matches!(t.kind(), SyntaxKind::Ident | SyntaxKind::QuotedIdent))
                    .map(|t| ast::unquote_ident(t.text()))
            })
            .ok_or("control name")?;
        self.control_named(&recv, &name)
    }

    /// The control `name` of the test page (or part, or request page) that `recv` evaluates to.
    pub(crate) fn control_named(&mut self, recv: &SyntaxNode, name: &str) -> L<ir::Expr> {
        let (Ty::TestPage(page) | Ty::TestPart(page) | Ty::Object(ObjKind::Page, page) | Ty::TestRequestPage(page)) =
            self.ty_of(recv)
        else {
            return Err("control of a non-page".into());
        };
        let kind = if matches!(self.ty_ref(recv), Ty::TestRequestPage(_)) {
            ObjKind::Report
        } else {
            ObjKind::Page
        };
        let page = self.resolve_obj(kind, &page)?;
        self.embeds.borrow_mut().insert(page);
        let layout = self.layouts.page_layout(page).ok_or("page layout")?;
        let found = layout.controls.iter().position(|c| c.name.eq_ignore_ascii_case(name));
        // A parameterless TestPage method that returns a TestAction, written without parentheses (`P.OK.Invoke()`), is the
        // method when no control has its name: a parameterless method reads the same without parentheses
        // (corpus:"LT CA TestPage Tests"/Ca07_CaptionWithoutParentheses, corpus:"Assert"/RecordCount RecRef.Count).
        // A control of that name wins (corpus:"Keyword Action Name Tests"/NonKeywordActionDeleteInvokeRunsItsTrigger).
        if found.is_none() && matches!(self.ty_ref(recv), Ty::TestPage(_)) {
            if let Some(m) = ["OK", "Cancel", "Yes", "No", "Edit", "View"]
                .iter()
                .find(|m| m.eq_ignore_ascii_case(name))
            {
                let receiver = match self.place(recv) {
                    Ok(p) => ir::Arg::Ref(p),
                    Err(_) => ir::Arg::Value(self.expr(recv)?),
                };
                return Ok(ir::Expr::Builtin {
                    id: super::call::builtin_id(&format!("TestPage.{m}#1"))?,
                    receiver: Some(Box::new(receiver)),
                    args: Vec::new(),
                    ret_used: true,
                });
            }
        }
        let control = found.ok_or_else(|| format!("control `{name}` is not in the page layout"))?;
        let runtime = matches!(self.ty_ref(recv), Ty::Object(ObjKind::Page, _));
        let control = self.control_ref(page, &layout.controls[control].name, control);
        Ok(ir::Expr::Control {
            page: Box::new(self.expr(recv)?),
            control,
            runtime,
        })
    }

    /// An expression used as an operand. A `DotNet` value has no static type: it is settled when
    /// the code runs, from the kind the host returned (ADR-024). A variable declared `DotNet String` holds a text
    /// or nothing, and nothing reads as the empty text
    /// (corpus:"LT DotNetOp StringEq": `Nothing = ''` is Yes,
    /// `Nothing + 'x'` is `x`).
    pub(crate) fn operand(&mut self, n: &SyntaxNode, how: ir::OperandUse) -> L<ir::Expr> {
        let e = self.expr(n)?;
        Ok(match self.ty_of(n) {
            Ty::DotNet(alias) => {
                let e = if self.declared_clr_type(&alias).as_deref() == Some("System.String") {
                    ir::Expr::Convert(RtType::Text(None), Box::new(e))
                } else {
                    e
                };
                ir::Expr::DotNetOperand(Box::new(e), how)
            }
            _ => e,
        })
    }

    /// The CLR type a `DotNet` alias is declared as (`None` for a result whose type is only known at run time).
    pub(crate) fn declared_clr_type(&self, alias: &str) -> Option<String> {
        if alias.is_empty() {
            return None;
        }
        let i = self.ws.resolve_dotnet(self.file, alias)?;
        Some(self.ws.dotnet[i].decl.type_name.clone())
    }

    /// `x in [..]` where `x` is a `DotNet` variable: each element is `=` (a .NET text compares by case), each range
    /// `>= lo and <= hi` (corpus:"LT DotNetOp StringIn",
    /// corpus:"LT DotNetOp Int32In", corpus:"LT DotNetOp DecimalIn", corpus:"LT DotNetOp DateTimeIn", corpus:"LT XmlNodeType Order":`InSet`).
    /// The subject is read once per element, so it must be a plain variable: a member call stays refused.
    fn dotnet_in(&mut self, subject: &SyntaxNode, set: &SyntaxNode) -> L<ir::Expr> {
        use ir::BinOp as B;
        if subject.kind() != SyntaxKind::NameRef {
            return Err(format!(
                "`{}` is a DotNet value used as an operand of `in`: only a variable is lowered (a member would run once per element)",
                subject.text_string().trim()
            ));
        }
        if set.kind() != SyntaxKind::SetExpr {
            return Err("`in` with a non-literal set is not lowered yet".into());
        }
        let bin = |op, a, b| ir::Expr::Binary(op, Box::new(a), Box::new(b));
        let mut any: Option<ir::Expr> = None;
        for elem in set.children() {
            let test = if elem.kind() == SyntaxKind::RangeExpr {
                let dotdot = sig_tokens(&elem)
                    .into_iter()
                    .find(|t| t.kind() == SyntaxKind::DotDot)
                    .ok_or("range without ..")?
                    .text_range()
                    .start();
                let mut lo = None;
                let mut hi = None;
                for c in elem.children() {
                    let e = self.operand(&c, ir::OperandUse::Order)?;
                    if c.text_range().start() < dotdot {
                        lo = Some(e);
                    } else {
                        hi = Some(e);
                    }
                }
                let mut test: Option<ir::Expr> = None;
                if let Some(lo) = lo {
                    test = Some(bin(B::DotNetGe, self.operand(subject, ir::OperandUse::Order)?, lo));
                }
                if let Some(hi) = hi {
                    let upper = bin(B::DotNetLe, self.operand(subject, ir::OperandUse::Order)?, hi);
                    test = Some(match test {
                        Some(t) => bin(B::And, t, upper),
                        None => upper,
                    });
                }
                test.ok_or("a range without bounds")?
            } else {
                bin(
                    B::DotNetEq,
                    self.operand(subject, ir::OperandUse::Enum)?,
                    self.operand(&elem, ir::OperandUse::Enum)?,
                )
            };
            any = Some(match any {
                Some(a) => bin(B::Or, a, test),
                None => test,
            });
        }
        Ok(any.unwrap_or(ir::Expr::Const(ir::Const::Boolean(false))))
    }

    /// A condition: a DotNet result must be a Boolean.
    pub(crate) fn condition(&mut self, n: &SyntaxNode) -> L<ir::Expr> {
        let e = self.expr(n)?;
        Ok(match self.ty_of(n) {
            Ty::DotNet(a) if a.is_empty() => ir::Expr::DotNetCoerce(RtType::Boolean, Box::new(e)),
            // A Variant as a condition (`variant_condition`).
            Ty::Variant => self.variant_condition(e)?,
            _ => e,
        })
    }
}

/// A string literal (`'K'`, `'abc'`).
pub(crate) fn is_string_literal(node: &SyntaxNode) -> bool {
    node.kind() == SyntaxKind::Literal
        && al_syntax::ast::significant_green_tokens(node).any(|t| t.kind() == SyntaxKind::StringLit)
}

/// A read of a TextConst whose text depends on the language in force: `System.TextConstText#1` with its language codes and
/// texts in declaration order, which picks the text when it runs (corpus:"LT P140 TextConst Lang").
fn textconst_read(texts: &[(String, String)]) -> L<ir::Expr> {
    Ok(ir::Expr::Builtin {
        id: super::call::builtin_id("System.TextConstText#1")?,
        receiver: None,
        args: texts
            .iter()
            .flat_map(|(lang, text)| {
                [
                    ir::Arg::Value(ir::Expr::Const(ir::Const::Text(lang.clone()))),
                    ir::Arg::Value(ir::Expr::Const(ir::Const::Text(text.clone()))),
                ]
            })
            .collect(),
        ret_used: true,
    })
}

/// `Text[i]` read: a position outside a text literal raises the .NET error, where a variable reads the character 0 past its end
/// (corpus:"LT TxA Index 1" Index_Read_Literal: `'hello'[6]`, `'hello'[0]`, `''[1]`).
fn char_at_expr(base: ir::Expr, index: ir::Expr) -> ir::Expr {
    if let (ir::Expr::Const(ir::Const::Text(t)), ir::Expr::Const(ir::Const::Integer(i))) = (&base, &index)
        && !(1..=t.encode_utf16().count() as i64).contains(&i64::from(*i))
    {
        return ir::Expr::Fail {
            message: "Index was outside the bounds of the array.".into(),
            code: "AL:IndexOutOfRange".into(),
        };
    }
    ir::Expr::CharAt(Box::new(base), Box::new(index))
}

/// An Option field whose `OptionCaption` or `OptionCaptionML` a read uses (`option_caption_owner`).
pub(crate) struct OptionCaptionOwner {
    /// The table or table extension that declares the field.
    pub object: usize,
    /// What the read is called in a refusal.
    pub what: String,
    /// The table's number, the field's number and its `OptionCaption` list as written; `None` without a table number.
    pub field: Option<(u32, u32, String)>,
}
