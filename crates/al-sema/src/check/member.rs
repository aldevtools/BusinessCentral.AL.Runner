//! Members of a type: page controls, record fields, sections.
//!
//! Entry points: `member`, `field_of`.
use super::*;

impl<'a> Checker<'a> {
    /// AL0132 (corpus must-not-compile 2570-testpage-getrecord.al, 2571-testpart-getrecord.al; al-runner issue 6519):
    /// `TP.Name(...)` on a TestPage or TestPart of a page an app under test declares, where `Name` is no control, action or
    /// part of the page (`member` found none) and no method of TestPage or TestPart in any version of the catalog. A page
    /// that a page extension extends is not judged. alc names a TestPage by its type and a TestPart by its control.
    pub(crate) fn al_unknown_test_page_member(
        &mut self,
        sc: &Scope,
        node: &SyntaxNode,
        recv: &SyntaxNode,
        base: &Ty,
        name: &str,
    ) {
        let (Ty::TestPage(p) | Ty::TestPart(p)) = base else {
            return;
        };
        if self.ws.is_dependency(sc.oi) || !node.parent().is_some_and(|c| c.kind() == SyntaxKind::CallExpr) {
            return;
        }
        let Some(oi) = self.resolve(sc, ObjKind::Page, p) else {
            return;
        };
        let Some(r) = receiver_of(base) else { return };
        if self.ws.is_dependency(oi)
            || !self.ws.extensions_of(oi).is_empty()
            || !self.catalog.overloads(&r, name).is_empty()
            || !self.catalog.hidden(&r, name).is_empty()
        {
            return;
        }
        let shown = match base {
            Ty::TestPage(_) => format!("TestPage {}", self.ws.objects[oi].name),
            _ if recv.kind() == SyntaxKind::MemberExpr => match recv.children().last() {
                Some(n) => name_of(&n),
                None => return,
            },
            _ => return,
        };
        self.diag(
            sc,
            node,
            "AL0132",
            format!("'{shown}' does not contain a definition for '{name}'"),
        );
    }

    /// The control `name` of page (or request page) `oi`, typed as a test client handle.
    pub(crate) fn control_of_section(&self, oi: usize, name: &str) -> Option<E> {
        let sec = self.named_section(oi, name)?;
        Some(E::Val(match sec.name().to_ascii_lowercase().as_str() {
            "dataitem" => match crate::types::section_object_name(&sec, 1) {
                Some(table) => Ty::TestFilter(table.into()),
                None => Ty::Unknown,
            },
            "part" => match crate::types::section_object_name(&sec, 1) {
                Some(page) => Ty::TestPart(page.into()),
                None => Ty::Unknown,
            },
            "systempart" => Ty::Builtin("TestPart".into()),
            "action" | "actionref" | "customaction" | "systemaction" | "fileuploadaction" => {
                Ty::Builtin("TestAction".into())
            }
            _ => Ty::Builtin("TestField".into()),
        }))
    }

    /// `TP.Name` as a control of the page `TP` shows, if it has one.
    pub(crate) fn page_control_member(&mut self, sc: &Scope, t: &Ty, name: &str) -> Option<E> {
        let (Ty::TestPage(p) | Ty::TestRequestPage(p) | Ty::TestPart(p)) = t else {
            return None;
        };
        let kind = if matches!(t, Ty::TestRequestPage(_)) {
            ObjKind::Report
        } else {
            ObjKind::Page
        };
        let oi = self.resolve(sc, kind, p)?;
        self.control_of_section(oi, name)
    }

    /// Members of a value of type `t`: fields, procedures, library methods.
    pub(crate) fn member(&mut self, sc: &Scope, t: &Ty, name: &str) -> Option<E> {
        match t {
            // `CurrReport.RequestOptionsPage` is the request page, as the bare name is (the checker reports AL0161 outside the
            // request page's code: `currreport_request_options_page`; corpus:"LT Y86 Caption Tests").
            Ty::Object(ObjKind::Report, _) if name.eq_ignore_ascii_case("RequestOptionsPage") => {
                return Some(E::Val(Ty::Builtin("RequestPage".into())));
            }
            // Members of a .NET type come from reflection at run time: any name, any arity,
            // a result whose type is known only then (ADR-014).
            Ty::DotNet(alias) => {
                let decl = self.ws.resolve_dotnet(sc.file, alias);
                // The runtime answers GetPlatformVersion from Base Application's PlatformFileVersion.
                if name.eq_ignore_ascii_case("GetPlatformVersion")
                    && decl.is_some_and(|i| {
                        self.ws.dotnet[i].decl.type_name == al_builtins::dotnet_sigs::TENANT_SETTINGS_HELPER
                    })
                {
                    self.reach_platform_file_version();
                }
                // A member the runtime provides itself declares its result type (ADR-014).
                let ret = decl
                    .and_then(|i| al_builtins::dotnet_sigs::lookup(&self.ws.dotnet[i].decl.type_name, name))
                    .map_or_else(
                        || Ty::DotNet("".into()),
                        |r| match r {
                            al_builtins::dotnet_sigs::Ret::Boolean => Ty::Boolean,
                            al_builtins::dotnet_sigs::Ret::Integer => Ty::Integer,
                            al_builtins::dotnet_sigs::Ret::Text => Ty::Text(None),
                            al_builtins::dotnet_sigs::Ret::Object | al_builtins::dotnet_sigs::Ret::Void => {
                                Ty::DotNet("".into())
                            }
                        },
                    );
                return Some(E::Callable(vec![Cand {
                    min: 0,
                    max: usize::MAX,
                    ret,
                    target: Res::DotNetMember(name.to_string()),
                    param_tys: Vec::new(),
                    fields: Vec::new(),
                    rest_field: false,
                    hidden: None,
                    with_off: None,
                }]));
            }
            Ty::Unknown | Ty::Variant if receiver_of(t).is_none() => return Some(E::Val(Ty::Unknown)),
            // A RecordRef writes to a table that is known only when the code runs; the write raises
            // the platform's database events whatever the table is.
            Ty::Builtin(b) if b.eq_ignore_ascii_case("RecordRef") || b.eq_ignore_ascii_case("FieldRef") => {
                self.touch_recref_ops(demand::record_ops(name));
            }
            Ty::Record { table, .. } => {
                let Some(ti) = self.resolve(sc, ObjKind::Table, table) else {
                    return Some(E::Val(Ty::Unknown));
                };
                // Writing runs the table's triggers and the subscribers to its events.
                self.touch_ops(ti, demand::record_ops(name));
                if let Some(f) = self.members[ti].field(name) {
                    return Some(E::Val(f.ty.clone()));
                }
                // A `local` procedure of the table is not visible outside it: there a built-in Record method of its name
                // is the call (al-runner issue 6057, `local procedure Get` next to `Rec.Get(Key)`; the reporter's alc
                // compiles it). With no built-in of the name the local procedure stays the candidate, and the call is
                // AL0161 (must-not-compile 0359-local-procedure-of-table-via-record.al:1, `al_codeunit_access`).
                let outside = ti != sc.oi && ti != sc.self_obj;
                let hides_builtin = |p: &&ProcSig| {
                    outside
                        && p.local
                        && p.declared_in == ti
                        && receiver_of(t).is_some_and(|recv| !self.catalog.overloads(&recv, name).is_empty())
                };
                let mut procs: Vec<Cand> = self.members[ti]
                    .procedures_named(name)
                    .iter()
                    .filter(|p| !hides_builtin(p))
                    .map(|p| proc_cand(p))
                    .collect();
                // `Rec.BwSame()` in a third table extension of the twin extension's app runs that extension's body
                // (corpus:"LT BW Cross App Tests"/TableExt_ThirdExtensionInSameAppCallsSameName_WhichBodyRuns, see `same_app_ext_twin`); the other twin is no candidate then.
                let object_of = |c: &Cand| match c.target {
                    Res::Proc { object, .. } => Some(object),
                    _ => None,
                };
                for i in 0..procs.len() {
                    let mut objects: Vec<usize> = procs
                        .iter()
                        .filter(|p| p.param_tys == procs[i].param_tys)
                        .filter_map(object_of)
                        .collect();
                    objects.sort_unstable();
                    objects.dedup();
                    if let Some(own) = self.same_app_ext_twin(sc, &objects) {
                        let tys = procs[i].param_tys.clone();
                        procs.retain(|p| p.param_tys != tys || object_of(p) == Some(own));
                        break;
                    }
                }
                if !procs.is_empty() {
                    // A table procedure named like a built-in Record method hides it only for a call that fits the procedure:
                    // the built-in runs when the call takes another number of arguments or types the procedure cannot take,
                    // and the procedure wins a call both fit (`pick` takes the first of equals, and the procedures come
                    // first). Pinned by corpus:"LT Y36 SameArity" (Get(1, 2)
                    // next to own Get(Record; Record) and Delete(true) next to own Delete(Text) are the built-ins, Delete('why')
                    // and Get('A') next to own Get(Code[20]) the procedures, bare Insert() and Get(1) in table code the
                    // built-ins), corpus:"LT BM Builtin Names"/BM_TableProcedure_NamedLikeBuiltin, corpus:"LT BM Builtin Names"/StoredNote (own Count(), Insert(), Modify(Boolean), Get() win; Insert(true)
                    // and Get(2) reach the built-in) and corpus:"LT RcB Init"/QZ_TableInitOverload_NextToBuiltin, corpus:"LT RcB Init"/QZ_TableInitSameSignature_HidesBuiltin (own Init(A; B) next to Init()).
                    // A call no candidate fits is checked against the procedure (must-not-compile 2500: AL0133).
                    let mut procs = procs;
                    if let Some(recv) = receiver_of(t) {
                        procs.extend(self.catalog_cands(&recv, name, true, t));
                    }
                    return Some(E::Callable(procs));
                }
            }
            Ty::Object(kind, oname) => {
                let Some(oi) = self.resolve(sc, *kind, oname) else {
                    return Some(E::Val(Ty::Unknown));
                };
                if *kind == ObjKind::Codeunit && name.eq_ignore_ascii_case("Run") {
                    self.reach_run(oi);
                }
                // As for a record: a `local` procedure of the object is not visible outside it, where a built-in method of
                // its name is the call (al-runner issue 6057).
                let outside = oi != sc.oi && oi != sc.self_obj;
                let builtin_named = outside
                    && *kind != ObjKind::Interface
                    && receiver_of(t).is_some_and(|recv| !self.catalog.overloads(&recv, name).is_empty());
                let mut procs: Vec<Cand> = self.members[oi]
                    .procedures_named(name)
                    .iter()
                    .filter(|p| !(builtin_named && p.local && p.declared_in == oi))
                    .map(|p| proc_cand(p))
                    .collect();
                if outside {
                    for c in &mut procs {
                        self.qualify_ret(sc, c);
                    }
                }
                // An interface also has the procedures of the interfaces it extends
                // (corpus:"Probe Interface Contracts"/Interface_ExtendedInterface_IsAndAs).
                // A base overload of a name the derived interface declares again with other parameters is a candidate too,
                // as alc compiles it (al-runner issue 6249); one with the same parameter types is the derived one's.
                if *kind == ObjKind::Interface {
                    for b in self.ws.interface_bases(oi) {
                        for p in self.members[b].procedures_named(name) {
                            let c = proc_cand(p);
                            let same = |o: &Cand| {
                                o.param_tys.len() == c.param_tys.len()
                                    && o.param_tys
                                        .iter()
                                        .zip(&c.param_tys)
                                        .all(|(x, y)| x.eq_ignore_ascii_case(y))
                            };
                            if !procs.iter().any(same) {
                                procs.push(c);
                            }
                        }
                    }
                }
                if !procs.is_empty() {
                    // A page's own procedure of the name of a platform method (Service Lines declares `SetSelectionFilter()`
                    // and calls `CurrPage.SetSelectionFilter(ServiceLine)`): the platform overloads whose arity the
                    // page's procedures do not take are candidates too.
                    if *kind == ObjKind::Page {
                        if let Some(recv) = receiver_of(t) {
                            let platform = self.catalog_cands(&recv, name, true, t);
                            let own: Vec<(usize, usize)> = procs.iter().map(|p| (p.min, p.max)).collect();
                            procs.extend(
                                platform
                                    .into_iter()
                                    .filter(|b| !own.iter().any(|(lo, hi)| *lo <= b.max && b.min <= *hi)),
                            );
                        }
                    }
                    return Some(E::Callable(procs));
                }
                // `Rep.Run()`, `Xp.Import()`: the platform's methods of a report or XML port run its
                // triggers, so its code is reached.
                if matches!(kind, ObjKind::Report | ObjKind::XmlPort) {
                    self.touch_full(oi);
                }
                // `CurrPage.<Part>`: the part control, whose `.Page` is the page it shows.
                if *kind == ObjKind::Page {
                    // `P.Run()`, `P.RunModal()`: a platform method of a page variable opens the
                    // page, so its code is reached (a declared variable alone reaches nothing).
                    if self.named_section(oi, name).is_none() {
                        self.touch_full(oi);
                        self.reach_run_targets(oi);
                    }
                    if let Some(sec) = self.named_section(oi, name) {
                        if sec.name().eq_ignore_ascii_case("part") {
                            if let Some(page) = crate::types::section_object_name(&sec, 1) {
                                return Some(E::Val(Ty::TestPart(page.into())));
                            }
                        }
                    }
                }
                if *kind == ObjKind::Query {
                    if let Some(l) = self.query(oi) {
                        if let Some(c) = l.column(name) {
                            return Some(E::Val(l.column_tys[c].clone()));
                        }
                    }
                }
                if matches!(
                    kind,
                    ObjKind::Page | ObjKind::Query | ObjKind::Report | ObjKind::XmlPort
                ) && self.has_named_section(oi, name)
                {
                    return Some(E::Val(Ty::Unknown));
                }
            }
            Ty::TestPage(p) | Ty::TestRequestPage(p) | Ty::TestPart(p) => {
                // Built-in test page members (`OK`, `Close`, `Filter`, ...) win over
                // controls of the same name: corpus `Modal.OK().Invoke()` compiles.
                let kind = if matches!(t, Ty::TestRequestPage(_)) {
                    ObjKind::Report
                } else {
                    ObjKind::Page
                };
                let resolved = self.resolve(sc, kind, p);
                let recv = receiver_of(t).expect("test page types have a receiver");
                let mut c = self.catalog_cands(&recv, name, true, t);
                if !c.is_empty() {
                    // `TP.Filter` filters the page's source table.
                    let filter = resolved
                        .and_then(|o| self.source_table(o))
                        .map(|t| Ty::TestFilter(t.into()))
                        .unwrap_or(Ty::Unknown);
                    for cand in &mut c {
                        if cand.ret == Ty::Builtin("TestFilter".into()) {
                            cand.ret = filter.clone();
                        }
                    }
                    return Some(E::Callable(c));
                }
                if let (Ty::TestPart(part), true) = (t, name.eq_ignore_ascii_case("Page")) {
                    if resolved.is_some() {
                        return Some(E::Val(Ty::Object(ObjKind::Page, part.clone())));
                    }
                }
                if let Some(oi) = resolved {
                    if let Some(e) = self.control_of_section(oi, name) {
                        return Some(e);
                    }
                } else {
                    return Some(E::Val(Ty::Unknown));
                }
            }
            _ => {}
        }
        let recv = receiver_of(t)?;
        let c = self.catalog_cands(&recv, name, true, t);
        if !c.is_empty() {
            return Some(E::Callable(c));
        }
        // Label and TextConst values have the Text methods too.
        if matches!(t, Ty::Label) {
            let c = self.catalog_cands("Text", name, true, t);
            if !c.is_empty() {
                return Some(E::Callable(c));
            }
        }
        None
    }

    /// The record a procedure returns is named in the namespace of the object that declares it: a caller in another
    /// namespace whose own reading of the name finds another table reads the members of the declaring file's table
    /// (assumption `return-type-declaring-namespace`). The name is then made fully qualified. Other return types, and a
    /// caller that finds no table by the name, keep the caller's reading of it.
    fn qualify_ret(&self, sc: &Scope, c: &mut Cand) {
        let Res::Proc { object, .. } = c.target else { return };
        let Ty::Record { table: name, .. } = &c.ret else { return };
        let file = self.ws.objects[object].file;
        let crate::workspace::Resolution::Found(ti) =
            self.ws
                .resolve_ref(file, ObjKind::Table, &crate::types::qualified_parts(name))
        else {
            return;
        };
        // Only when the caller finds another table by the name; else the name is kept as written (overloads compare the
        // names, `fits`).
        if self.resolve(sc, ObjKind::Table, name).is_none_or(|o| o == ti) {
            return;
        }
        let t = &self.ws.objects[ti];
        let Some(ns) = &t.namespace else { return };
        let q: crate::types::Name = ns
            .split('.')
            .chain(std::iter::once(t.name.as_str()))
            .collect::<Vec<_>>()
            .join(crate::types::QUAL_SEP)
            .into();
        if let Ty::Record { table, .. } = &mut c.ret {
            *table = q;
        }
    }

    /// The type of field `name` of the table behind `t` (a record, a test
    /// page's filter, or a query's column).
    pub(crate) fn field_of(&self, sc: &Scope, t: &Ty, name: &str) -> Option<Ty> {
        match t {
            Ty::Record { table, .. } => match self.resolve(sc, ObjKind::Table, table) {
                Some(ti) => self.members[ti].field(name).map(|f| f.ty.clone()),
                // The table is outside the workspace (already reported); do not guess.
                None => Some(Ty::Unknown),
            },
            Ty::Unknown => Some(Ty::Unknown),
            Ty::TestFilter(table) => self.field_of(
                sc,
                &Ty::Record {
                    table: table.clone(),
                    temporary: false,
                },
                name,
            ),
            Ty::TestPage(page) | Ty::TestPart(page) => {
                let Some(pi) = self.resolve(sc, ObjKind::Page, page) else {
                    return Some(Ty::Unknown);
                };
                let table = self.source_table(pi)?;
                self.field_of(
                    sc,
                    &Ty::Record {
                        table: table.into(),
                        temporary: false,
                    },
                    name,
                )
            }
            Ty::Object(ObjKind::Query, q) => {
                let qi = self.resolve(sc, ObjKind::Query, q)?;
                if let Some(c) = self.query(qi).and_then(|l| l.column(name).map(|c| (l, c))) {
                    return Some(c.0.column_tys[c.1].clone());
                }
                self.has_named_section(qi, name).then_some(Ty::Unknown)
            }
            _ => None,
        }
    }

    /// A named control/data item/column of object `oi` or of one of its extensions.
    pub(crate) fn named_section(&self, oi: usize, name: &str) -> Option<ast::Section> {
        std::iter::once(oi)
            .chain(self.ws.extensions_of(oi).iter().copied())
            .find_map(|o| {
                self.sections
                    .borrow_mut()
                    .entry(o)
                    .or_insert_with(|| {
                        ast::sections_in(self.ws.object_ast(o).syntax())
                            .into_iter()
                            .map(|s| (s.args().into_iter().next(), s))
                            .collect()
                    })
                    .iter()
                    .find(|(first, _)| first.as_ref().is_some_and(|a| a.eq_ignore_ascii_case(name)))
                    .map(|(_, s)| s.clone())
            })
    }

    pub(crate) fn source_table(&self, page: usize) -> Option<String> {
        let v = self
            .ws
            .object_ast(page)
            .properties()
            .find(|p| p.name().eq_ignore_ascii_case("SourceTable"))?
            .value_text();
        Some(crate::types::property_object_name(&v))
    }

    pub(crate) fn has_named_section(&self, oi: usize, name: &str) -> bool {
        self.named_section(oi, name).is_some()
    }
}
