//! Name resolution helpers, runtime types and the conversion of a value to a target type.
//!
//! Name resolution helpers, runtime types, conversion of a value to a target type. Entry points:
//! `rt`, `convert_to`.
use super::*;

impl<'a> Lowerer<'a> {
    /// What `n` resolved to; a name a `with` statement supplied is read as the member it names.
    pub(crate) fn res(&self, n: &SyntaxNode) -> Option<&Res> {
        let raw = self.checked.resolutions.get(&key(self.file, n));
        if let Some(a) = raw.and_then(Res::assumption) {
            self.assume(a);
        }
        let r = raw.map(Res::inner);
        if let (Some(d), Some(r)) = (&self.checked.tdd_decls, r) {
            if !d.is_empty() {
                self.tdd_note(d, r);
            }
        }
        r
    }

    /// `--tdd` (ADR-051 decision 10): a use of a stub field or enum value, or of a global whose type is a stub object,
    /// marks the statement being lowered.
    fn tdd_note(&self, d: &crate::check::tdd_decl::TddDecls, r: &Res) {
        let sig = match r {
            Res::Field { table, id } => d.fields.get(&(*table, *id)),
            Res::EnumValue { object, value } => d.values.get(&(*object, *value)),
            Res::Global(n) => self.tdd_globals.get(n),
            _ => None,
        };
        if let Some(sig) = sig {
            if let Some(frame) = self.tdd_marked.borrow_mut().last_mut() {
                if !frame.contains(sig) {
                    frame.push(sig.clone());
                }
            }
        }
    }

    /// The record `n` is a member of, when a `with` statement supplied the name; else the implicit `Rec`.
    pub(crate) fn implicit_rec(&self, n: &SyntaxNode) -> L<ir::Place> {
        match self
            .checked
            .resolutions
            .get(&key(self.file, n))
            .and_then(Res::with_stmt)
        {
            Some(w) => self
                .with_places
                .get(&w)
                .cloned()
                .ok_or_else(|| "a name of a with statement outside its statement".to_string()),
            None => Ok(ir::Place::Global(
                self.rec_slot.ok_or("implicit Rec is not lowered for this object yet")?,
            )),
        }
    }

    /// Whether `n` is `this.<member>` in a table or table extension, where `this` is the current record and the member
    /// resolves as the bare name does (al-runner issue 6211).
    pub(crate) fn this_is_current_record(&self, n: &SyntaxNode) -> bool {
        n.kind() == SyntaxKind::MemberExpr
            && matches!(self.ws.objects[self.oi].kind, ObjKind::Table | ObjKind::TableExtension)
            && n.children().next().is_some_and(|b| crate::check::is_this_keyword(&b))
    }

    /// Whether `n` is a bare `this` in a table or table extension (the current record, resolved as `Rec`).
    pub(crate) fn bare_this_of_record(&self, n: &SyntaxNode) -> bool {
        crate::check::is_this_keyword(n)
            && matches!(self.ws.objects[self.oi].kind, ObjKind::Table | ObjKind::TableExtension)
    }

    /// Whether a `with` statement supplied the name `n`.
    pub(crate) fn supplied_by_with(&self, n: &SyntaxNode) -> bool {
        self.checked
            .resolutions
            .get(&key(self.file, n))
            .is_some_and(|r| r.with_stmt().is_some())
    }

    /// [`ty_of`](Self::ty_of) without the copy.
    pub(crate) fn ty_ref(&self, n: &SyntaxNode) -> &'a Ty {
        static UNKNOWN: Ty = Ty::Unknown;
        let checked: &'a CheckResult = self.checked;
        checked.types.get(&key(self.file, n)).unwrap_or(&UNKNOWN)
    }

    pub(crate) fn ty_of(&self, n: &SyntaxNode) -> Ty {
        self.checked
            .types
            .get(&key(self.file, n))
            .cloned()
            .unwrap_or(Ty::Unknown)
    }

    pub(crate) fn resolve_obj(&self, kind: ObjKind, name: &str) -> L<usize> {
        self.resolve_obj_in(self.file, kind, name)
    }

    /// Object `name` as the file `file` sees it.
    pub(crate) fn resolve_obj_in(&self, file: usize, kind: ObjKind, name: &str) -> L<usize> {
        match self.ws.resolve_ref(file, kind, &crate::types::qualified_parts(name)) {
            Resolution::Found(i) => Ok(i),
            _ => Err(self.ws.outside_workspace(kind, &crate::types::display_name(name))),
        }
    }

    /// The `TableType` properties of table `table`, trimmed, in source order.
    pub(crate) fn table_types(&self, table: usize) -> std::rc::Rc<Vec<String>> {
        if let Some(hit) = self.memo.table_type.borrow().get(&table) {
            return hit.clone();
        }
        let kinds: std::rc::Rc<Vec<String>> = std::rc::Rc::new(
            self.ws
                .object_ast(table)
                .properties()
                .filter(|p| p.name().eq_ignore_ascii_case("TableType"))
                .map(|p| p.value_text().trim().to_string())
                .collect(),
        );
        self.memo.table_type.borrow_mut().insert(table, kinds.clone());
        kinds
    }

    pub(crate) fn is_temporary_table(&self, table: usize) -> bool {
        self.table_types(table)
            .iter()
            .any(|k| k.eq_ignore_ascii_case("temporary"))
    }

    /// The codeunits that implement `iface` (or an interface that extends it), in object order.
    pub(crate) fn implementers(&self, iface: usize) -> std::rc::Rc<Vec<usize>> {
        self.embeds.borrow_mut().insert(iface);
        if let Some(hit) = self.memo.implementers.borrow().get(&iface) {
            return hit.clone();
        }
        let found: std::rc::Rc<Vec<usize>> = std::rc::Rc::new(
            (0..self.ws.objects.len())
                .filter(|&cu| self.ws.objects[cu].kind == ObjKind::Codeunit && self.implements(cu, iface))
                .collect(),
        );
        self.memo.implementers.borrow_mut().insert(iface, found.clone());
        found
    }

    pub(crate) fn rt(&self, t: &Ty) -> L<RtType> {
        if let Some(r) = scalar_rt(self.ws, self.file, t) {
            return r;
        }
        Ok(match t {
            Ty::Object(ObjKind::Codeunit, n) => RtType::Codeunit(self.resolve_obj(ObjKind::Codeunit, n)? as u32),
            // An xmlport variable is an instance with its own globals, like a codeunit's.
            Ty::Object(ObjKind::XmlPort, n) => {
                let x = self.resolve_obj(ObjKind::XmlPort, n)?;
                self.embeds.borrow_mut().insert(x);
                match self.xml_reasons[x].as_ref() {
                    None => RtType::Codeunit(x as u32),
                    Some(why) => return Err(format!("XmlPort \"{}\": {why}", crate::types::display_name(n))),
                }
            }
            // A report variable is an instance with its own globals, like a codeunit's.
            Ty::Object(ObjKind::Report, n) => {
                let r = self.resolve_obj(ObjKind::Report, n)?;
                self.embeds.borrow_mut().insert(r);
                match self.report_reasons[r].as_ref() {
                    None => RtType::Codeunit(r as u32),
                    Some(why) => return Err(format!("Report \"{}\": {why}", crate::types::display_name(n))),
                }
            }
            Ty::Object(ObjKind::Page, n) => {
                let p = self.resolve_obj(ObjKind::Page, n)?;
                self.embeds.borrow_mut().insert(p);
                match self.page_reasons[p].first() {
                    None => RtType::Page(p as u32),
                    Some(why) => return Err(format!("Page \"{n}\": {why}")),
                }
            }
            Ty::Object(ObjKind::Query, n) => {
                let q = self.resolve_obj(ObjKind::Query, n)?;
                match self.checked.queries[q].as_ref().and_then(|l| l.reasons.first()) {
                    None => RtType::Query(q as u32),
                    Some(why) => return Err(format!("Query \"{}\": {why}", crate::types::display_name(n))),
                }
            }
            Ty::TestPage(n) => {
                let p = self.resolve_obj(ObjKind::Page, n)?;
                self.embeds.borrow_mut().insert(p);
                match self.page_reasons[p].first() {
                    None => RtType::TestPage(p as u32),
                    Some(why) => return Err(format!("TestPage \"{}\": {why}", crate::types::display_name(n))),
                }
            }
            // A request page is the page of a report; the handler's variable is typed by the report.
            Ty::TestRequestPage(n) => {
                let r = self.resolve_obj(ObjKind::Report, n)?;
                self.embeds.borrow_mut().insert(r);
                match self.page_reasons[r].first() {
                    None => RtType::TestPage(r as u32),
                    Some(why) => {
                        return Err(format!("TestRequestPage \"{}\": {why}", crate::types::display_name(n)));
                    }
                }
            }
            Ty::Object(ObjKind::Interface, n) => {
                let i = self.resolve_obj(ObjKind::Interface, n)?;
                RtType::Interface(i as u32)
            }
            Ty::List(t) => RtType::List(Box::new(self.rt(t)?)),
            Ty::Dictionary(k, v) => RtType::Dictionary(Box::new(self.rt(k)?), Box::new(self.rt(v)?)),
            Ty::Array(d, t) => RtType::Array(d.clone(), Box::new(self.rt(t)?)),
            Ty::Builtin(n) if al_builtins::sysenum::members(n).is_some() => {
                RtType::Option(al_builtins::sysenum::option_members(n).expect("checked").into())
            }
            Ty::Builtin(n) => RtType::Library((&**n).into()),
            Ty::DotNet(alias) if alias.is_empty() => {
                return Err("a DotNet value whose type is only known at run time cannot be stored as such".into());
            }
            Ty::DotNet(alias) => match self.ws.resolve_dotnet(self.file, alias) {
                Some(i) => RtType::DotNet(i as u32),
                None => {
                    return Err(format!(
                        "DotNet '{}' has no dotnet {{ }} declaration in this app or its dependencies",
                        crate::types::display_name(alias)
                    ));
                }
            },
            Ty::Record { table, temporary } => {
                let t = self.resolve_obj(ObjKind::Table, table)?;
                // A name that binds a Moved stub (`Workspace::binds_moved_stub`) is a Record of the live table at run
                // time: BC reads and writes the live table's rows with it (corpus PR 1939, MvMovedStubShapes.al
                // StubOnlyAppNsRecord_InsertThenCount_LiveTableHoldsRows, _GetRowOfLiveTable_Found; assumption
                // `moved-table-stub-of-dependency`). Its fields are mapped by `Checker::moved_stub_field`, its methods
                // gated by `Lowerer::moved_stub_method`.
                let t = self.ws.moved_table_of_dependency(t).unwrap_or(t);
                // A table of another type (CRM, ExternalSQL, ...) is served by a table connection.
                let kind = self.table_types(t).first().cloned();
                // A CRM table is lowered: the VM refuses its first use (`Session::connection_check`).
                if let Some(k) = kind.filter(|k| {
                    !k.eq_ignore_ascii_case("normal")
                        && !k.eq_ignore_ascii_case("temporary")
                        && !k.eq_ignore_ascii_case("crm")
                }) {
                    return Err(format!(
                        "table \"{}\" has TableType = {k}: it is served by a table connection, which the runtime does not model",
                        crate::types::display_name(table)
                    ));
                }
                // `TableType = Temporary` makes every record of the table temporary (corpus
                // corpus:"Test Temp Table Contracts"/TempOnly_IsTemporary_AlwaysTrue).
                RtType::Record(t as u32, *temporary || self.is_temporary_table(t))
            }
            other => return Err(format!("type {other} is not lowered yet")),
        })
    }

    /// Whether codeunit `cu` implements interface `iface`: it lists `iface`, or an interface that
    /// extends it, after `implements` (corpus:"Probe Interface Contracts":
    /// Interface_ExtendedInterface_IsAndAs: a codeunit that implements `Probe IBar` answers a call
    /// through a `Probe IFoo` variable, and `is "Probe IFoo"` holds).
    pub(crate) fn implements(&self, cu: usize, iface: usize) -> bool {
        let file = self.ws.objects[cu].file;
        let family = self.ws.interface_family(iface);
        self.ws.objects[cu].implements.iter().any(
            |p| matches!(self.ws.resolve_ref(file, ObjKind::Interface, p), Resolution::Found(i) if family.contains(&i)),
        )
    }

    /// Whether a Label or TextConst variable `node` going into a Variant at `site` makes the Variant hold a TextConstant
    /// (`Variant.FromTextConstant#1`): it answers IsTextConstant and no other Is... test; what every other reader gets is
    /// `al_builtins::conv::text_constant::read`. Pinned, for the forms `shared::plain_text_constant` names:
    /// - assigned to a local Variant: a local Label (corpus:"LT VaT TextConst"/PW_TextConst_In_Variant_OtherIsTests; corpus:"Test Ternary Contracts"/QW_Ternary_LabelIntoVariant,
    ///   corpus:"Test Ternary Contracts"/QW_Ternary_LabelIntoVariant), a global Label (corpus:"LT VaM Is Matrix"/Simple_Kinds), a local TextConst (corpus:"Test Ternary Contracts"/QW_Ternary_LabelIntoVariant,
    ///   corpus:"Test Ternary Contracts"/QW_Ternary_LabelIntoVariant), a global TextConst (corpus:"LT VaT TextConst"/TextConst_In_Variant, corpus:"LT VaT TextConst"/PW_TextConst_In_Variant_OtherIsTests; corpus:"LT VaM Is Matrix"/Simple_Kinds);
    /// - a global TextConst handed to a by-value Variant parameter of a `local procedure` of the same object with no
    ///   attribute, called bare (corpus:"LT VaT TextConst"/VariantArg, corpus:"LT VaT TextConst"/PW_TextConst_In_Variant_OtherIsTests).
    ///
    /// Each pinned site is in a `[Test]` procedure of a codeunit with `Subtype = Test` (`in_text_constant_routine`).
    /// - a global empty Label or TextConst of the forms `shared::empty_text_constant` names, assigned to a local Variant
    ///   (text/verbatim-literals/VerbatimLiteralDeclarations.al:109, :144).
    ///
    /// Any other TextConst into a Variant is refused. Any other Label keeps the runtime's earlier answer, a Text.
    /// `Some(true)` for a TextConst, `Some(false)` for a Label that goes in as a TextConstant.
    pub(crate) fn text_constant_into_variant(
        &self,
        target: &Ty,
        node: &SyntaxNode,
        site: TextConstantSite,
    ) -> L<Option<bool>> {
        if !matches!(target, Ty::Variant) {
            return Ok(None);
        }
        // Every site that puts a value into a Variant comes here: an interface of a list family refuses.
        self.multi_extends_into_variant(target, node)?;
        let (global, textconst, plain, empty) = match self.res(node) {
            Some(Res::Local(n)) => (
                false,
                self.local_textconsts.contains(n),
                self.local_plain_text_constants.contains(n),
                false,
            ),
            Some(Res::Global(n)) => (
                true,
                self.global_textconsts.contains(n),
                self.global_plain_text_constants.contains(n),
                self.global_empty_text_constants.contains(n),
            ),
            _ => return Ok(None),
        };
        let pinned = self.in_text_constant_routine()
            && match site {
                TextConstantSite::AssignToLocalVariant => plain,
                TextConstantSite::ArgumentOfSameObjectProcedure => plain && textconst && global,
                TextConstantSite::Other => false,
            };
        if pinned {
            return Ok(Some(textconst));
        }
        // An empty Label or TextConst (`shared::empty_text_constant`): a global assigned to a local Variant in a test routine
        // (VerbatimLiteralDeclarations.al:109, :144).
        if empty && site == TextConstantSite::AssignToLocalVariant && self.in_text_constant_routine() {
            return Ok(Some(textconst));
        }
        if textconst {
            return Err("a TextConst in a Variant at a place or of a form the corpus does not pin".into());
        }
        Ok(None)
    }

    /// The routine being lowered is a procedure whose only attribute is `[Test]`, of a codeunit with `Subtype = Test`:
    /// the routines of every site `text_constant_into_variant` names (corpus:"LT VaT TextConst"/PW_TextConst_In_Variant_OtherIsTests;
    /// corpus:"Test Ternary Contracts"; corpus:"LT VaM Is Matrix").
    fn in_text_constant_routine(&self) -> bool {
        let obj = &self.ws.objects[self.oi];
        let test_codeunit = obj.kind == ObjKind::Codeunit
            && self
                .ws
                .object_ast(self.oi)
                .properties()
                .any(|p| p.name().eq_ignore_ascii_case("Subtype") && p.value_text().eq_ignore_ascii_case("Test"));
        let test_procedure = self.routine_nodes.get(self.oi).get(self.routine_idx).is_some_and(|r| {
            let attrs: Vec<_> = r.attributes().map(|a| a.name()).collect();
            r.syntax().kind() == SyntaxKind::Procedure && attrs.len() == 1 && attrs[0].eq_ignore_ascii_case("Test")
        });
        test_codeunit && test_procedure
    }

    /// `target := source` (`kids`) with `value` the lowered source: the TextConstant a Variant then holds
    /// (`text_constant_into_variant`), or `None` for every other assignment.
    pub(crate) fn text_constant_assigned(
        &self,
        op: Option<SyntaxKind>,
        kids: &[SyntaxNode],
        target: &Ty,
        value: &ir::Expr,
    ) -> L<Option<ir::Expr>> {
        let site = if op == Some(SyntaxKind::Assign)
            && kids[0].kind() == SyntaxKind::NameRef
            && matches!(self.res(&kids[0]), Some(Res::Local(n)) if self.local_variant_vars.contains(n))
        {
            TextConstantSite::AssignToLocalVariant
        } else {
            TextConstantSite::Other
        };
        match self.text_constant_into_variant(target, &kids[1], site)? {
            Some(textconst) => Ok(Some(self.text_constant(value.clone(), textconst)?)),
            None => Ok(None),
        }
    }

    /// `value`, the text of a Label or TextConst (`textconst`), as the TextConstant a Variant holds.
    pub(crate) fn text_constant(&self, value: ir::Expr, textconst: bool) -> L<ir::Expr> {
        Ok(ir::Expr::Builtin {
            id: super::call::builtin_id("Variant.FromTextConstant#1")?,
            receiver: None,
            args: vec![
                ir::Arg::Value(value),
                ir::Arg::Value(ir::Expr::Const(ir::Const::Boolean(textconst))),
            ],
            ret_used: true,
        })
    }

    /// `value` (of type `src`) converted for a slot of type `target`. An interface slot takes a
    /// codeunit that implements it (corpus:"Test Codeunit Interface"/Interface_Assign_DoubleImpl_ComputesDouble) or an enum
    /// that implements it (corpus:"EDI Default Impl Tests"/EnumInterface_ValueWithoutOwnImplementation_UsesDefaultImplementation); everything else
    /// is refused.
    /// [`Self::convert_to`] for the right side of `Target := Value`: a Variant takes the rules measured only at an assignment
    /// first (`variant_into_assigned`).
    pub(crate) fn convert_assigned(&mut self, target: &Ty, src: &Ty, value: ir::Expr) -> L<ir::Expr> {
        let value = if matches!(src, Ty::Variant) {
            self.variant_into_assigned(target, value)?
        } else {
            value
        };
        self.convert_to(target, src, value)
    }

    /// Where an assignment puts its value, for the measured destinations only: a table field checks the length, a local
    /// variable and an element of a local array do not (`Session::dotnet_coerce`, which refuses any other destination).
    /// A parameter assigned in the routine, a global and the rest are not measured.
    pub(super) fn assigned_store(&self, place: &ir::Place) -> Option<ir::OperandUse> {
        let params = self.var_params.len();
        match place {
            ir::Place::Field(..) => Some(ir::OperandUse::StoreChecked),
            ir::Place::Local(i) if *i >= params => Some(ir::OperandUse::StoreUnchecked),
            ir::Place::Index(base, _) if matches!(**base, ir::Place::Local(i) if i >= params) => {
                Some(ir::OperandUse::StoreUncheckedRechecked)
            }
            _ => None,
        }
    }

    /// Notes that a local variable or array takes `SkuInfo.SkuId` with no length check. BC then answers `MaxStrLen` 2048
    /// for it, not its declared length (corpus PR 3056, codeunit "LT Y58 Sku Id Destinations"); a value does not carry
    /// that, so that `MaxStrLen` is refused when it is reached. A routine that reads it ahead of the assignment in its
    /// text is not run, as a loop would reach it again.
    pub(super) fn note_sku_id_local(&mut self, place: &ir::Place, rhs: &SyntaxNode) -> L<()> {
        let text = rhs.text().to_string();
        let member = text
            .trim()
            .trim_end_matches("()")
            .rsplit('.')
            .next()
            .unwrap_or_default();
        let base = match place {
            ir::Place::Index(base, _) => base,
            other => other,
        };
        if let (ir::Place::Local(i), true) = (base, member.eq_ignore_ascii_case("SkuId")) {
            if self.max_len_locals.contains(i) {
                return Err(MAX_LEN_OF_SKU_ID.into());
            }
            self.sku_id_locals.push(*i);
        }
        Ok(())
    }

    /// `MaxStrLen` of the variable or array element `arg`, which has the length `n`.
    pub(super) fn max_len_of(&mut self, arg: &SyntaxNode, n: i32) -> ir::Expr {
        let base = match arg.kind() {
            SyntaxKind::IndexExpr => arg.children().next(),
            SyntaxKind::NameRef => Some(arg.clone()),
            _ => None,
        };
        if let Some(Ok(ir::Place::Local(i))) = base.map(|b| self.place(&b)) {
            if self.sku_id_locals.contains(&i) {
                return ir::Expr::Refused(MAX_LEN_OF_SKU_ID.into());
            }
            self.max_len_locals.push(i);
        }
        ir::Expr::Const(ir::Const::Integer(n))
    }

    pub(crate) fn convert_to(&mut self, target: &Ty, src: &Ty, value: ir::Expr) -> L<ir::Expr> {
        // A Variant into an Integer anywhere (`:=`, a by-value argument, `exit`): a BigInteger beyond Integer raises
        // TypeConversion:Overflow (corpus:"LT Y31 Cv Variant"/Variant_To_Integer, a big value in all
        // three; corpus:"LT VaT Convert Errors"/BigIntegerVariant_To_Integer).
        if matches!(src, Ty::Variant) && matches!(target, Ty::Integer) && !is_builtin(&value, "Variant.IntoInteger#1") {
            return Ok(ir::Expr::Builtin {
                id: super::call::builtin_id("Variant.IntoInteger#1")?,
                receiver: None,
                args: vec![ir::Arg::Value(self.variant_into(target, value)?)],
                ret_used: true,
            });
        }
        // The other cells the matrix pins for a Variant (`Variant.Into#1`).
        let value = if matches!(src, Ty::Variant) && !is_builtin(&value, "Variant.Into#1") {
            self.variant_into(target, value)?
        } else {
            value
        };
        // A text literal of one character is a Char once it goes into a Variant (types/lt-variant/VaTIs*.al:Is_Text_Code_Char_Byte
        // `V := 'a'` is IsChar and not IsText; `V := 'ab'` and `V := ''` are Text; a Text variable holding 'a' stays Text).
        // Handed to a Variant parameter it stays a Text (`convert_arg`).
        if self.char_literal_into_variant(target, &value) {
            let ch = self.convert_to(&Ty::Char, src, value)?;
            return self.convert_to(target, &Ty::Char, ch);
        }
        self.convert_after_char_literal(target, src, value)
    }

    /// The start and end of a `for` loop. A one-character literal bound is read as that Char in the shapes
    /// language/ForCharBounds.al measured (`crate::check::for_one_char_literal_bounds`; open corpus PR 1525, assumption
    /// `for-char-literal-bounds`, al-runner issue 7872). Any other bound keeps main's lowering, which refuses a text bound.
    pub(crate) fn for_bounds(&mut self, kids: &[SyntaxNode], down: bool) -> (L<ir::Expr>, L<ir::Expr>) {
        let mut from = self.operand(&kids[1], ir::OperandUse::Value);
        let mut to = self.operand(&kids[2], ir::OperandUse::Value);
        let local = |n: &SyntaxNode| matches!(self.res(n), Some(Res::Local(name)) if self.local_var_section_names.contains(name.as_str()));
        let measured = crate::check::for_one_char_literal_bounds(kids, down, &|n| self.ty_of(n), &local);
        if measured {
            for (k, b) in [(&kids[1], &mut from), (&kids[2], &mut to)] {
                if crate::check::one_char_literal(k) {
                    if let Ok(x) = b.clone() {
                        *b = self.convert_to(&Ty::Char, &Ty::Text(None), x);
                    }
                }
            }
            self.assume(al_builtins::assumptions::Assumption::ForCharLiteralBounds);
        }
        (from, to)
    }

    /// Whether `value` is a text literal of one character going into a Variant.
    fn char_literal_into_variant(&self, target: &Ty, value: &ir::Expr) -> bool {
        matches!(self.rt(target), Ok(RtType::Variant))
            && matches!(value, ir::Expr::Const(ir::Const::Text(s)) if s.encode_utf16().count() == 1)
    }

    /// [`convert_to`](Self::convert_to) for a by-value argument: a text literal of one character handed to a Variant
    /// parameter is a Text there, not a Char (`','`, `'x'`: IsText; `V := ','` is IsChar), and a JSON helper that switches on
    /// IsChar adds it as the text "," (al-runner issue 6924; corpus:"LT VaT Is Scalars"/Is_OneCharacter_PassedToVariantParameter,
    /// json/JsonObjectBasics.al:485, :489).
    pub(crate) fn convert_arg(&mut self, target: &Ty, src: &Ty, value: ir::Expr) -> L<ir::Expr> {
        if self.char_literal_into_variant(target, &value) {
            return self.convert_after_char_literal(target, src, value);
        }
        self.convert_to(target, src, value)
    }

    /// The rest of [`convert_to`](Self::convert_to), after the rule for a one-character literal going into a Variant.
    fn convert_after_char_literal(&mut self, target: &Ty, src: &Ty, value: ir::Expr) -> L<ir::Expr> {
        // Into a number it is a Char too: `I := 'a'` is 97 (types/operators-expressions/Y31ConvCv.al, LT Y31 Cv Literals
        // `LitChar1_To_Integer`, `_BigInteger`, `_Decimal`, `_Byte`, `_Option`, `_Duration`).
        if matches!(
            self.rt(target),
            Ok(RtType::Integer
                | RtType::BigInteger
                | RtType::Decimal
                | RtType::Byte
                | RtType::Option(_)
                | RtType::Duration)
        ) && matches!(&value, ir::Expr::Const(ir::Const::Text(s)) if s.encode_utf16().count() == 1)
        {
            let ch = self.convert_to(&Ty::Char, src, value)?;
            return self.convert_to(target, &Ty::Char, ch);
        }
        // A value whose declared type is TransactionType (a variable, `TransactionType::X`, `CurrentTransactionType()`) carries
        // its type into a Variant, where IsTransactionType is true and IsOption false (tests/al-language/types/variant/
        // corpus:"LT VaM Is Matrix"/TransactionType_AllValues; corpus:"Test Variant Extended"/Variant_IsTransactionType_ReturnsTrue_WhenAssignedTransactionType pins the default value). An
        // Option with the same members stays an Option.
        let value = if matches!(src, Ty::Builtin(n) if n.eq_ignore_ascii_case("TransactionType"))
            && matches!(self.rt(target), Ok(RtType::Variant))
        {
            ir::Expr::Builtin {
                id: super::call::builtin_id("Variant.FromTransactionType#1")?,
                receiver: None,
                args: vec![ir::Arg::Value(value)],
                ret_used: true,
            }
        } else {
            value
        };
        // The literal of an option member (`O::B`) is an Integer in a Variant; a platform enum's member keeps its type
        // (corpus:"LT P89 Is Misc"/NearTypes_TextVsCode_IntegerVsBigInteger `option_literal`, corpus:"LT P89 Is Enums A" `literal`).
        if matches!(self.rt(target), Ok(RtType::Variant)) {
            if let ir::Expr::Const(ir::Const::Option(i, members)) = &value {
                if !al_builtins::sysenum::is_platform(members) {
                    return self.convert_to(target, &Ty::Integer, ir::Expr::Const(ir::Const::Integer(*i)));
                }
            }
        }
        // A Media or MediaSet value in a Variant answers no Is... test (not even IsGuid) and formats as its media id
        // (corpus:"LT VM Tests"/Variant_HoldingEmptyMediaField, corpus:"LT VM Tests"/Variant_HoldingImportedMediaField;
        // corpus:"LT VUK Variant Kinds"/Variant_BlobAndMediaFieldValues).
        if matches!(self.rt(target), Ok(RtType::Variant))
            && matches!(src, Ty::Builtin(n) if n.eq_ignore_ascii_case("Media") || n.eq_ignore_ascii_case("MediaSet"))
        {
            return Ok(ir::Expr::Builtin {
                id: super::call::builtin_id("Media.ToVariant#1")?,
                receiver: None,
                args: vec![ir::Arg::Value(value)],
                ret_used: true,
            });
        }
        if !self.tys_on {
            return self.convert_raw(target, src, value);
        }
        let inner = al_ir::types::kind_of(&value);
        let e = self.convert_raw(target, src, value)?;
        // A wrapper made here is one more node above the records of `value`.
        if let ir::Expr::Convert(t, x) | ir::Expr::DotNetCoerce(t, x) = &e {
            if let Some(top) = self.tys.last().copied() {
                if al_ir::types::kind_of(x) == inner
                    && top.kind == inner
                    && top.size as usize == al_ir::types::count_expr(x)
                {
                    let ty = if matches!(e, ir::Expr::Convert(..)) {
                        self.exact_ty(t)
                    } else {
                        al_ir::types::ExprTy::Unknown
                    };
                    self.tys.push(tys::TyRec {
                        ty,
                        kind: al_ir::types::kind_of(&e),
                        arity: 1,
                        size: top.size + 1,
                    });
                }
            }
        }
        Ok(e)
    }

    /// The false branch `value` (of type `f`) of a conditional expression whose true branch has type `t`. The true branch sets
    /// the type of the expression and the false branch is converted to it when it is taken (corpus:"Test Ternary Contracts"/BN_Ternary_IntegerAndDecimalBranches,
    /// an Integer true branch makes a Decimal 0.25 overflow; corpus:"Test Ternary Contracts"/BN_Ternary_Code20TrueBranch,
    /// a Code[20] true branch makes a 30-character Text fail StringLengthExceeded, a Text true branch takes a Code as it is;
    /// corpus:"Test Ternary Contracts"/BN_Ternary_VariantBranch, a Text true branch makes a Variant holding an Integer fail TypeConversion, a Variant true
    /// branch keeps the Text). Other pairs of different types are refused: their conversion is not pinned.
    ///
    /// `target` is the type of the plain assignment's target when the expression is its whole right side. A Text or Code
    /// longer than a Text true branch, assigned to a target of exactly the true branch's type, is taken as it is when it fits
    /// and fails StringLengthExceeded with the target's length when it does not (corpus:"LT QX Tern Sized"/QX_Ternary_SizedTextTarget `T80 := Cond ? T80 : T100`): whether BC converts it to the true branch's type first or not, the
    /// result is the same there. Into another target the two differ, which no test pins: refused.
    /// The false branch of a conditional expression whose branches have different types, one of them a Label (al-runner issue
    /// 6047). The true branch decides the result type, as for the other pairs: a Code[N] true branch makes the Label false
    /// branch a Code (upper case, StringLengthExceeded past N), a Text[N] true branch limits it to N, and a Label true branch
    /// is a Text that takes a Code[N] or Text[N] false branch as it is.
    /// Pinned on corpus master: a Label true branch against a text literal, MaxLength label included (corpus:"Test Ternary Contracts"/LabelForms,
    /// corpus:"Test Ternary Contracts"/QW_Ternary_LabelMaxLengthAndTextConst), and an empty literal true branch against a Label
    /// (corpus:"Test Ternary Contracts"/LabelForms). The same file's TI_Ternary_*
    /// tests pin Code[20] and Text[10] against a Label either way and a literal true branch against a Label; corpus:"LT Y66 Ternary Label"
    /// pins Text[100], Text[3], Code[3], Code[10] and Code[250]; another length N of the Code or Text branch runs on the
    /// assumption `ternary-label-branch`.
    /// A TextConst branch (BC does not publish the app, corpus:"Test Ternary Contracts"/TextConstForms), a MaxLength label in any other pair and every other pair are
    /// refused.
    pub(crate) fn ternary_label_pair(
        &mut self,
        t: &Ty,
        f: &Ty,
        yes: (&SyntaxNode, &ir::Expr),
        no: (&SyntaxNode, ir::Expr),
    ) -> L<ir::Expr> {
        let (no_node, value) = no;
        let form = |lw: &Self, node: &SyntaxNode| -> (bool, bool) {
            match lw.res(node) {
                Some(Res::Local(n)) => (
                    lw.local_textconsts.contains(n),
                    lw.local_maxlength_labels.contains_key(n),
                ),
                Some(Res::Global(n)) => (
                    lw.global_textconsts.contains(n),
                    lw.global_maxlength_labels.contains_key(n),
                ),
                _ => (false, false),
            }
        };
        let label_node = if matches!(t, Ty::Label) { yes.0 } else { no_node };
        let (textconst, maxlength) = form(self, label_node);
        if textconst {
            return Err(format!(
                "a conditional expression with a TextConst branch ({t} and {f}): BC does not publish it, so its conversion is not pinned"
            ));
        }
        let literal = |e: &ir::Expr| match e {
            ir::Expr::Const(ir::Const::Text(s)) => Some(s.clone()),
            _ => None,
        };
        let unpinned = || {
            Err(format!(
                "a conditional expression whose branches have different types ({t} and {f}): the conversion of the false branch is not pinned"
            ))
        };
        // A MaxLength label against a Text or Code branch, sized or not, either way, is as a label without MaxLength (al-runner
        // issue 6659; corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_1, corpus:"LT Y66 Ternary Label"/Pair1, corpus:"LT Y66 Ternary Label"/Pair1Variant, corpus:"LT Y66 Ternary Label"/Pair1Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_2, corpus:"LT Y66 Ternary Label"/Pair2, corpus:"LT Y66 Ternary Label"/Pair2Variant, corpus:"LT Y66 Ternary Label"/Pair2Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_3, corpus:"LT Y66 Ternary Label"/Pair3, corpus:"LT Y66 Ternary Label"/Pair3Variant, corpus:"LT Y66 Ternary Label"/Pair3Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_4, corpus:"LT Y66 Ternary Label"/Pair4, corpus:"LT Y66 Ternary Label"/Pair4Variant, corpus:"LT Y66 Ternary Label"/Pair4Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_5, corpus:"LT Y66 Ternary Label"/Pair5, corpus:"LT Y66 Ternary Label"/Pair5Variant, corpus:"LT Y66 Ternary Label"/Pair5Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_6, corpus:"LT Y66 Ternary Label"/Pair6, corpus:"LT Y66 Ternary Label"/Pair6Variant, corpus:"LT Y66 Ternary Label"/Pair6Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_7, corpus:"LT Y66 Ternary Label"/Pair7, corpus:"LT Y66 Ternary Label"/Pair7Variant, corpus:"LT Y66 Ternary Label"/Pair7Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_8, corpus:"LT Y66 Ternary Label"/Pair8, corpus:"LT Y66 Ternary Label"/Pair8Variant, corpus:"LT Y66 Ternary Label"/Pair8Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_9, corpus:"LT Y66 Ternary Label"/Pair9, corpus:"LT Y66 Ternary Label"/Pair9Variant, corpus:"LT Y66 Ternary Label"/Pair9Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_10, corpus:"LT Y66 Ternary Label"/Pair10, corpus:"LT Y66 Ternary Label"/Pair10Variant, corpus:"LT Y66 Ternary Label"/Pair10Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_11, corpus:"LT Y66 Ternary Label"/Pair11, corpus:"LT Y66 Ternary Label"/Pair11Variant, corpus:"LT Y66 Ternary Label"/Pair11Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_12, corpus:"LT Y66 Ternary Label"/Pair12, corpus:"LT Y66 Ternary Label"/Pair12Variant, corpus:"LT Y66 Ternary Label"/Pair12Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_13, corpus:"LT Y66 Ternary Label"/Pair13, corpus:"LT Y66 Ternary Label"/Pair13Variant, corpus:"LT Y66 Ternary Label"/Pair13Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_14, corpus:"LT Y66 Ternary Label"/Pair14, corpus:"LT Y66 Ternary Label"/Pair14Variant, corpus:"LT Y66 Ternary Label"/Pair14Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_15, corpus:"LT Y66 Ternary Label"/Pair15, corpus:"LT Y66 Ternary Label"/Pair15Variant, corpus:"LT Y66 Ternary Label"/Pair15Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_16, corpus:"LT Y66 Ternary Label"/Pair16, corpus:"LT Y66 Ternary Label"/Pair16Variant, corpus:"LT Y66 Ternary Label"/Pair16Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_17, corpus:"LT Y66 Ternary Label"/Pair17, corpus:"LT Y66 Ternary Label"/Pair17Variant, corpus:"LT Y66 Ternary Label"/Pair17Into, corpus:"LT Y66 Ternary Label"/Seed).
        let other = if matches!(t, Ty::Label) { f } else { t };
        if maxlength
            && !(matches!(t, Ty::Label) && literal(&value).is_some())
            && !matches!(other, Ty::Text(_) | Ty::Code(_))
        {
            return unpinned();
        }
        match (t, f) {
            // Pinned on master (:464, :504-516): a Label true branch, MaxLength or not, takes a literal false branch as it is.
            (Ty::Label, Ty::Text(_)) if literal(&value).is_some() => {}
            // Pinned on master (:466): an empty literal true branch takes a Label false branch as it is.
            (Ty::Text(_), Ty::Label) if !maxlength && literal(yes.1).is_some_and(|s| s.is_empty()) => {}
            // A Guid true branch makes the Label a Guid (a text that is no GUID fails InvalidGuidFormat when that branch is taken);
            // a Label true branch makes the Guid a Text in braces (types/guid/UfTernaryGuidLabel.al:24-55, :61-75,
            // :78-104, :153-180; al-runner issue 6160).
            // Pinned by corpus:"LT UF Tern Guid Label" (was assumption `ternary-guid-branch`).
            (Ty::Guid, Ty::Label) | (Ty::Label, Ty::Guid) => {}
            (Ty::Text(_), Ty::Label) if literal(yes.1).is_some() => {}
            (Ty::Code(Some(_)) | Ty::Text(Some(_)), Ty::Label) | (Ty::Label, Ty::Code(Some(_)) | Ty::Text(Some(_))) => {
                let sized = if matches!(t, Ty::Label) { f } else { t };
                // Pinned lengths: Code[20] and Text[10] (corpus:"Test Ternary Contracts" TI_Ternary_*), Text[100], Text[3], Code[3],
                // Code[10] and Code[250] either way (corpus:"LT Y66 Ternary Label", al-runner issue 6659).
                if !matches!(sized, Ty::Code(Some(3 | 10 | 20 | 250)) | Ty::Text(Some(3 | 10 | 100))) {
                    self.assume(al_builtins::assumptions::Assumption::TernaryLabelBranch)
                }
            }
            // The other pairs of the run matrix: the false branch converts to the true branch's type
            // (corpus:"LT Y31 Cd Text"/Text_Label, corpus:"LT Y31 Cd Label"/Label_Text, corpus:"LT Y31 Cd Label"/Label_Char,
            // corpus:"LT Y31 Cd Label"/Label_Guid).
            _ if super::conv_matrix::covers(al_builtins::conv::Family::Cd, t, f) => {}
            _ => return unpinned(),
        }
        self.convert_to(t, f, value)
    }

    pub(crate) fn ternary_false_branch(&mut self, t: &Ty, f: &Ty, value: ir::Expr) -> L<ir::Expr> {
        if t == f || matches!(t, Ty::Unknown) || matches!(f, Ty::Unknown) {
            return Ok(value);
        }
        // A pair of the run matrix of implicit conversions: the false branch converts to the true branch's type when it is
        // taken, as `:=` converts it (corpus types/operators-expressions/Y31ConvCd.al, LT Y31 Cd: a Text[10] true branch
        // makes an 11-character Text fail StringLengthExceeded, a Byte true branch makes the Char 'a' a Byte, an Option true
        // branch makes a Duration its ordinal; the numbers, Char, Byte, Option, Enum, Duration, Text, Code, Guid and Label).
        // Also corpus:"Test Ternary Contracts"/BN_Ternary_IntegerAndDecimalBranches, corpus:"Test Ternary Contracts"/TryIntTrue, corpus:"Test Ternary Contracts"/TryDecTrue, corpus:"Test Ternary Contracts"/BN_Ternary_Code20TrueBranch, corpus:"Test Ternary Contracts"/TryCodeTrue, corpus:"Test Ternary Contracts"/TryTextTrue, corpus:"LT QX Tern Sized"/QX_Ternary_SizedTextTarget,
        // corpus:"LT UF Tern Guid Label"/GuidTrue_TextAndLiteralFalse, corpus:"LT UF Tern Guid Label"/GuidTrue_NonGuidTextBranch, types/operators-expressions/UpTernary.al:111-188.
        if super::conv_matrix::covers(al_builtins::conv::Family::Cd, t, f) {
            return self.convert_to(t, f, value);
        }
        let pinned = match (t, f) {
            // Code[N] against another Code length (corpus:"Test Ternary Contracts"/BN_Ternary_Code20TrueBranch).
            (Ty::Code(_), Ty::Code(_)) => true,
            // A Code true branch takes a Guid false branch as its text in braces, 38 characters, which fits a Code of 38 and more
            // (types/guid/UfTernaryGuidLabel.al:107-150, Code[40]; al-runner issue 6160).
            (Ty::Code(Some(n)), Ty::Guid) if *n >= 38 => true,
            // A Text true branch takes a Variant false branch's text, a Variant true branch keeps what the false branch is
            // (corpus:"Test Ternary Contracts"/BN_Ternary_VariantBranch).
            (Ty::Text(_), Ty::Variant) => true,
            (Ty::Variant, _) => true,
            // An interface true branch takes a codeunit false branch that implements it, as an assignment to the interface does:
            // the false branch calls the codeunit's implementation (corpus:"LT UP Factory"/ViaCast, corpus:"LT UP Factory"/ViaVariable, corpus:"LT UP Factory"/AssignToInterfaceVariable with corpus:"LT UP Ternary Tests"/UP_Ternary_InterfaceTrueCodeunitFalse;
            // al-runner issue 6215). The reverse order does not compile (AL0122, must-not-compile 2291) and stays refused here.
            (Ty::Object(ObjKind::Interface, _), Ty::Object(ObjKind::Codeunit, _)) => true,
            _ => false,
        };
        if !pinned {
            return Err(format!(
                "a conditional expression whose branches have different types ({t} and {f}): the conversion of the false branch is not pinned"
            ));
        }
        self.convert_to(t, f, value)
    }

    fn convert_raw(&self, target: &Ty, src: &Ty, value: ir::Expr) -> L<ir::Expr> {
        let slot = self.rt(target)?;
        // A number variable into a Text or Code is AL0122 (must-not-compile 0069 for an Integer; the other numbers are not judged by
        // the checker). Only a Variant (FieldRef.Value) converts at run time (corpus:"LT VarNum FieldRef"), so the direct
        // assignment stays refused.
        if matches!(slot, RtType::Text(_) | RtType::Code(_))
            && matches!(src, Ty::Integer | Ty::BigInteger | Ty::Decimal)
        {
            return Err(format!(
                "{src} into a {} (a compile error in AL; only a Variant holding a number converts)",
                if matches!(slot, RtType::Text(_)) {
                    "Text"
                } else {
                    "Code"
                }
            ));
        }
        // An identity conversion is not emitted (ADR-031 item 2.2): the value already has the slot's type. Only the
        // types whose conversion is the identity qualify; a Text or Code keeps its conversion (it checks the length of
        // what a concatenation made), as does everything that copies, wraps or normalizes.
        if is_identity_scalar(&slot) && self.rt(src).is_ok_and(|from| from == slot) {
            return Ok(value);
        }
        // A DotNet result has no static type: it must fit the target exactly (ADR-014).
        if matches!(src, Ty::DotNet(a) if a.is_empty()) && !matches!(slot, RtType::DotNet(_)) {
            return Ok(ir::Expr::DotNetCoerce(slot, Box::new(value)));
        }
        let RtType::Interface(iface) = slot else {
            return Ok(ir::Expr::Convert(slot, Box::new(value)));
        };
        let iface = iface as usize;
        let iname = &self.ws.objects[iface].name;
        self.gate_multi_extends(iface)?;
        match src {
            // The same interface, or one it extends: the value is the same instance
            // (corpus:"Probe Interface Contracts"/Interface_ExtendedInterface_IsAndAs).
            Ty::Object(ObjKind::Interface, n) => {
                let from = self.resolve_obj(ObjKind::Interface, n)?;
                self.gate_multi_extends(from)?;
                if from != iface && !self.ws.interface_bases(from).contains(&iface) {
                    return Err(format!(
                        "interface \"{}\" into interface \"{iname}\", which it does not extend",
                        crate::types::display_name(n)
                    ));
                }
                Ok(ir::Expr::Convert(slot, Box::new(value)))
            }
            Ty::Object(ObjKind::Codeunit, n) => {
                let cu = self.resolve_obj(ObjKind::Codeunit, n)?;
                if !self.implements(cu, iface) {
                    return Err(format!(
                        "codeunit \"{}\" does not implement interface \"{iname}\"",
                        crate::types::display_name(n)
                    ));
                }
                Ok(ir::Expr::Convert(slot, Box::new(value)))
            }
            Ty::Enum(n) => self.enum_impl(n, iface, value),
            other => Err(format!("{other} into interface \"{iname}\" is not lowered yet")),
        }
    }

    /// The cast of an enum value to interface `iface`: per declared ordinal the value's own
    /// `Implementation`, else the enum's `DefaultImplementation`; undeclared ordinals take
    /// `UnknownValueImplementation` (corpus:"EDI Default Impl Tests"/EnumInterface_ValueWithOwnImplementation_PrefersItOverTheDefault, corpus:"EDI Default Impl Tests"/EnumInterface_UndeclaredOrdinal_UsesUnknownValueImplementation, corpus:"EDI Default Impl Tests"/EnumInterface_DeclaredOrdinalThroughFromInteger_StillUsesTheDeclaredChain,
    /// corpus:"EEI Enum Ext Impl Tests": an enumextension adds values with their own
    /// `Implementation` and falls back to the base enum's default).
    pub(crate) fn enum_impl(&self, enum_name: &str, iface: usize, value: ir::Expr) -> L<ir::Expr> {
        use crate::members::ImplSlot;
        let e = self.resolve_obj(ObjKind::Enum, enum_name)?;
        self.embeds.borrow_mut().insert(e);
        self.embeds.borrow_mut().insert(iface);
        let iname = &self.ws.objects[iface].name;
        // An enum that implements an interface that extends `iface` and not `iface` itself, assigned to `iface`: the app
        // compiles but BC cannot publish it, with one or many bases ("Failure while emitting method ... This program
        // location is thought to be unreachable" on every major; header of IxMultiExtends.al).
        // An enum whose list also names `iface` follows the rule of `lower/enum_lists_both.rs`.
        let rule = self.enum_family_cast(e, iface)?;
        if matches!(rule, super::enum_lists_both::FamilyCast::Main) && self.enum_implements_derived_only(e, iface) {
            return Err(format!(
                "enum \"{enum_name}\" implements an interface that extends \"{iname}\": BC cannot publish an app that assigns it to \"{iname}\" (\"This program location is thought to be unreachable\", header of IxMultiExtends.al)"
            ));
        }
        let find = |slot: &ImplSlot| -> L<Option<usize>> {
            for im in self.members[e].enum_impls.iter().filter(|i| i.slot == *slot) {
                if !self.entry_names(im, iface) {
                    continue;
                }
                let file = self.ws.objects[im.declared_in].file;
                return match self.ws.resolve_ref(file, ObjKind::Codeunit, &im.codeunit) {
                    Resolution::Found(c) => Ok(Some(c)),
                    _ => Err(format!("codeunit `{}` is outside the workspace", im.codeunit.join("."))),
                };
            }
            Ok(None)
        };
        let default = find(&ImplSlot::Default)?;
        let unknown = find(&ImplSlot::Unknown)?;
        let mut by_ordinal = Vec::new();
        for (ordinal, vname) in &self.members[e].enum_values {
            match find(&ImplSlot::Value(*ordinal))?.or(default) {
                Some(c) => by_ordinal.push((*ordinal as i32, c)),
                None => {
                    return Err(format!(
                        "enum \"{enum_name}\" value `{vname}` has no implementation of interface \"{iname}\""
                    ));
                }
            }
        }
        let cast_index = match rule {
            super::enum_lists_both::FamilyCast::Served { cast_index } => cast_index,
            super::enum_lists_both::FamilyCast::Main => None,
        };
        let at = self.expansion(super::localize::Expanded::EnumImpl {
            enum_: e,
            interface: iface,
            by_ordinal,
            unknown,
        });
        Ok(ir::Expr::EnumImpl {
            value: Box::new(value),
            by_ordinal: vec![(ir::walk::EXPAND_ORDINAL, at)],
            unknown: None,
            cast_index,
        })
    }

    /// `x is I` and `x as I` on an interface value: whether the codeunit instance the variable
    /// holds implements `I` (corpus:"Probe Interface Contracts":
    /// Interface_ExtendedInterface_IsAndAs pins both for an implementing instance). The
    /// implementing codeunits are known here, so the test is a set of object indexes.
    pub(crate) fn interface_test(&mut self, n: &SyntaxNode, kids: &[SyntaxNode]) -> L<ir::Expr> {
        let is = sig_tokens(n)[0].text().eq_ignore_ascii_case("is");
        if !matches!(self.ty_ref(&kids[0]), Ty::Object(ObjKind::Interface, _)) {
            return Err("`is` and `as` on a value that is not an interface variable are not lowered yet".into());
        }
        let name = crate::check::type_name_text(&kids[1]);
        let iface = self.resolve_obj(ObjKind::Interface, &name)?;
        self.gate_multi_extends(iface)?;
        self.gate_multi_extends_of(&kids[0])?;
        let objects: Vec<u32> = self.implementers(iface).iter().map(|&cu| cu as u32).collect();
        let value = Box::new(self.expr(&kids[0])?);
        let at = self.expansion(super::localize::Expanded::InterfaceTest {
            interface: iface,
            objects,
        });
        Ok(ir::Expr::InterfaceTest {
            value,
            objects: vec![ir::walk::EXPAND_U32, at as u32],
            cast: !is,
        })
    }

    /// A call of an interface procedure on `receiver`: it runs the same-named procedure of
    /// whichever codeunit the variable holds, so every implementation is a possible target.
    /// The routine of interface procedure `offset` of `iface` when it has a body: the default
    /// implementation a codeunit that does not declare the member runs (runtime 18.0;
    /// corpus:interface:"LT CW I68"/Req, corpus:interface:"LT CW I68"/Opt, corpus:interface:"LT CW I68"/Chain).
    fn interface_default_body(&self, iface: usize, offset: usize) -> Option<usize> {
        let routine = self.routine_at.get(&(iface, offset))?;
        let node = self.routine_nodes.get(iface).get(routine)?;
        node.body().is_some().then_some(routine)
    }

    /// Whether codeunit `cu` has a `local` procedure of the member's name beside the interface's default body. Which body
    /// a call through the interface runs then is not pinned (BC raised "Function ID ... was called" on the Linux tier;
    /// the file header of corpus:"LT CW Default Methods", not asserted), so the codeunit is left off the targets: a call on its
    /// instance refuses when it runs (`Session::interface_target_value`).
    fn local_beside_default(&self, cu: usize, name: &str) -> bool {
        self.members[cu]
            .procedures
            .iter()
            .any(|p| p.local && p.name.eq_ignore_ascii_case(name))
    }

    pub(crate) fn interface_call(
        &mut self,
        iface: usize,
        offset: usize,
        receiver: Option<&SyntaxNode>,
        args: &[SyntaxNode],
    ) -> L<ir::Expr> {
        // A bare call of a member in a default body of the same interface runs that member of the
        // implementing instance the body runs on (corpus:interface:"LT CW I68"/Chain, `Chain`
        // calls `Req`; corpus:"LT CW Default Methods"/CW_Default_NonPublicImplementations, 'default chain of inherit req').
        self.gate_multi_extends(iface)?;
        let in_default_body = receiver.is_none() && self.this_call_reaches(iface);
        // `this.Member(..)` there (the `this` receiver is dropped by `call`) does the same: it calls the implementing
        // codeunit's member, its override of another default member, and picks an overload by its arguments
        // (corpus:"LT R6924d This Default"/R6924d_This_CallsImplementor, corpus:"LT R6924d This Default"/R6924d_This_Overload).
        if let Some(receiver) = receiver {
            if !matches!(self.ty_ref(receiver), Ty::Object(ObjKind::Interface, _)) {
                return Err("an interface procedure called on something that is not an interface variable".into());
            }
            self.gate_multi_extends_of(receiver)?;
        } else if !in_default_body {
            return Err("an interface procedure called without a receiver is not lowered yet".into());
        }
        let sig = self.members[iface]
            .procedures
            .iter()
            .find(|p| p.offset == offset)
            .ok_or("interface procedure signature")?
            .clone();
        let default_body = self.interface_default_body(iface, offset);
        // The interface the call goes through: the receiver variable's, or in a default body the interface of the body.
        let through = match receiver.map(|r| self.ty_ref(r)) {
            Some(Ty::Object(ObjKind::Interface, n)) => self.resolve_obj(ObjKind::Interface, &n.clone())?,
            _ => self.oi,
        };
        let omitters_left_off = self.omitted_default_left_off(through);
        let mut targets = Vec::new();
        for &cu in self.implementers(iface).iter() {
            let same_shape: Vec<_> = self.members[cu]
                .procedures
                .iter()
                .filter(|p| {
                    !p.local
                        && p.name.eq_ignore_ascii_case(&sig.name)
                        && p.params.len() == sig.params.len()
                        && p.params.iter().zip(&sig.params).all(|(a, b)| a.by_var == b.by_var)
                })
                .collect();
            let exact = same_shape
                .iter()
                .find(|p| p.params.iter().zip(&sig.params).all(|(a, b)| a.ty == b.ty));
            let Some(imp) = exact.or(same_shape.first()) else {
                if let Some(routine) = default_body {
                    if omitters_left_off {
                        continue;
                    }
                    if self.local_beside_default(cu, &sig.name) {
                        continue;
                    }
                    targets.push((cu, ir::walk::DEFAULT_BODY));
                    if !targets.contains(&(iface, routine)) {
                        self.calls.push((iface, routine));
                        targets.push((iface, routine));
                    }
                    continue;
                }
                return Err(format!(
                    "codeunit \"{}\" implements \"{}\" without a procedure `{}`",
                    self.ws.objects[cu].name, self.ws.objects[iface].name, sig.name
                ));
            };
            let routine = self.routine_at.get(&(cu, imp.offset)).ok_or("procedure not found")?;
            self.calls.push((cu, routine));
            targets.push((cu, routine));
        }
        // No implementer in the workspace (an optional capability nobody added yet, an extensible enum
        // whose values live in apps not loaded): alc accepts the call, so it lowers with no targets
        // (al-runner issue 6299). The variable can then only be unassigned when the call runs, which
        // raises "Interface not initialized" (corpus:"Probe Interface Contracts"/Interface_CallOnUnassignedVariable_Throws_InterfaceNotInitialized); an instance
        // the list does not hold is refused at run time (`interface_target_value`).
        let receiver = Box::new(match receiver {
            Some(r) => self.expr(r)?,
            None => ir::Expr::ThisInstance,
        });
        let mut out = Vec::new();
        for (i, a) in args.iter().enumerate() {
            let p = sig.params.get(i).ok_or("too many arguments")?;
            self.note_mock_param_by_var(p.by_var, a);
            // A by-value `MockGraphQuery` parameter of the interface procedure goes by reference, as in a call by name.
            if let Some(arg) = self.mock_by_ref(self.ws.objects[iface].file, p.by_var, &p.ty, a) {
                out.push(arg);
                continue;
            }
            if p.by_var {
                let arg = ir::Arg::Ref(self.place(a)?);
                if let Some(why) = self.var_option_arg_refusal(None, &p.ty, a, &arg) {
                    return Ok(ir::Expr::Refused(format!("call `{}`: {why}", sig.name)));
                }
                out.push(arg);
            } else {
                let mut value = self.expr_into(&p.ty, a)?;
                self.refuse_variant_argument(&p.ty, a, TextConstantSite::Other)?;
                if matches!(self.ty_ref(a), Ty::Variant) {
                    value = self.variant_into_measured(&p.ty, value, 0)?;
                }
                out.push(ir::Arg::Value(self.convert_arg(&p.ty, self.ty_ref(a), value)?));
            }
        }
        let params = {
            let node = ast::routines_in(self.ws.object_ast(iface).syntax())
                .into_iter()
                .find(|r| usize::from(r.syntax().text_range().start()) == offset)
                .ok_or("interface procedure node")?;
            super::localize::parameters_of(&node)
        };
        let at = self.expansion(super::localize::Expanded::InterfaceCall {
            interface: iface,
            name: sig.name.to_lowercase(),
            params,
            omitters_left_off,
            targets,
        });
        Ok(ir::Expr::InterfaceCall {
            receiver,
            targets: vec![(ir::walk::EXPAND, at)],
            args: out,
        })
    }
}

/// Whether converting a value of this type to a slot of the same type changes nothing.
fn is_identity_scalar(t: &RtType) -> bool {
    matches!(
        t,
        RtType::Boolean
            | RtType::Integer
            | RtType::BigInteger
            | RtType::Decimal
            | RtType::Date
            | RtType::Time
            | RtType::DateTime
            | RtType::Duration
            | RtType::Guid
    )
}

/// A `DotNet` result on its way into a slot with a length says where it goes (`ir::OperandUse::StoreChecked`, or
/// `StoreUnchecked`); every other expression is left as it is.
pub(super) fn into_store(value: ir::Expr, how: Option<ir::OperandUse>) -> ir::Expr {
    match (value, how) {
        (ir::Expr::DotNetCoerce(t @ (RtType::Text(Some(_)) | RtType::Code(Some(_))), x), Some(how)) => {
            ir::Expr::DotNetCoerce(t, Box::new(ir::Expr::DotNetOperand(x, how)))
        }
        (value, _) => value,
    }
}

/// `into_store` for a by-value argument, which checks the length.
pub(super) fn argument_store(value: ir::Expr) -> ir::Expr {
    into_store(value, Some(ir::OperandUse::StoreChecked))
}

/// `exit(<DotNet result>)` in a procedure that returns `rt`: coerced, with no length check.
pub(super) fn exit_store(rt: &RtType, value: ir::Expr) -> ir::Expr {
    let value = ir::Expr::DotNetCoerce(rt.clone(), Box::new(value));
    into_store(value, Some(ir::OperandUse::StoreUncheckedRechecked))
}

const MAX_LEN_OF_SKU_ID: &str =
    "MaxStrLen of a variable that takes SkuInfo.SkuId: BC answers 2048 there, not the declared length (not served)";

/// Whether `e` is a call of the builtin `id`.
pub(super) fn is_builtin(e: &ir::Expr, id: &str) -> bool {
    matches!(e, ir::Expr::Builtin { id: b, .. } if super::call::builtin_id(id).is_ok_and(|i| i == *b))
}

/// Where a Label or TextConst goes into a Variant (`Lowerer::text_constant_into_variant`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum TextConstantSite {
    /// `V := X` with `V` a local Variant variable.
    AssignToLocalVariant,
    /// A by-value Variant parameter of a `local procedure` of the same object with no attribute, called bare.
    ArgumentOfSameObjectProcedure,
    /// Anywhere else: an exit value, an interface or another object's procedure, a global or a field.
    Other,
}
