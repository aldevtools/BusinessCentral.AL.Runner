//! Lowering of routines and statements.
//!
//! Entry points: `routine`, `stmt`, `assign`, `place`.
use super::*;
use crate::workspace::Subscription;
use al_syntax::ast::NodeText;

/// Where the captions `Evaluate` into an Option field reads come from (`option_field_captions`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum OptionCaptions {
    /// The field's OptionCaption.
    Caption,
    /// The field's OptionCaptionML property text.
    Ml,
    /// The field declares no caption: the member names.
    None,
    /// The field's OptionCaption repeats its member names entry by entry.
    SameAsNames,
}

impl Lowerer<'_> {
    /// Records what a local variable `n` of `r`, declared by `v` with type `ty`, is for the reads and conversions that ask:
    /// its Label text (`label`) and XLIFF id, whether it is a TextConst, its texts by language, Locked, MaxLength, the plain
    /// text constant forms, and whether it is a Variant.
    fn note_local_var_facts(&mut self, r: &ast::Routine, v: &ast::VarDecl, n: &str, label: Option<&String>, ty: &Ty) {
        let key = n.to_lowercase();
        let t = v.type_ref();
        if let Some(l) = label {
            self.local_labels.insert(key.clone(), l.clone());
            if let Some(id) = self.label_xliff_id(Some(r), n) {
                self.local_label_xliff.insert(key.clone(), id);
            }
        }
        if is_textconst(t.as_ref()) {
            self.local_textconsts.insert(key.clone());
        }
        if let Some(texts) = t.as_ref().and_then(textconst_languages) {
            self.local_textconst_languages.insert(key.clone(), texts);
        }
        if t.as_ref().is_some_and(label_locked) {
            self.local_locked_labels.insert(key.clone());
        }
        if t.as_ref().is_some_and(plain_text_constant) {
            self.local_plain_text_constants.insert(key.clone());
        }
        if matches!(ty, Ty::Variant) {
            self.local_variant_vars.insert(key.clone());
        }
        if let Some(max) = t.as_ref().and_then(label_maxlength) {
            self.local_maxlength_labels.insert(key, max);
        }
    }

    pub(crate) fn routine(&mut self, r: &ast::Routine) -> ir::Routine {
        #[cfg(test)]
        if r.name() == "InjectedLowerPanic" {
            panic!("injected lowering panic");
        }
        // A routine the compiler made up (a page expression) has no source.
        self.emit_pos = self.lines.is_some() && !crate::pages::is_synthetic(&r.name());
        let pos = match r.keyword_offset().filter(|_| self.emit_pos) {
            Some(k) => self.add_pos(k, k + 1).unwrap_or(ir::NO_POS),
            None => ir::NO_POS,
        };
        let end_pos = match r.end_offset().filter(|_| self.emit_pos) {
            Some(k) => self.add_pos(k, k + 1).unwrap_or(ir::NO_POS),
            None => ir::NO_POS,
        };
        let begin_pos = match r.begin_offset().filter(|_| self.emit_pos) {
            Some(k) => self.add_pos(k, k + 1).unwrap_or(ir::NO_POS),
            None => ir::NO_POS,
        };
        self.locals.clear();
        self.set_char_option_byte_locals(r.local_var_decls());
        self.local_labels.clear();
        self.local_label_xliff.clear();
        self.local_textconsts.clear();
        self.local_plain_text_constants.clear();
        self.local_variant_vars.clear();
        self.local_textconst_languages.clear();
        self.local_locked_labels.clear();
        self.local_maxlength_labels.clear();
        self.local_var_attrs.clear();
        self.tys.clear();
        self.tys_on = true;
        let mut locals = Vec::new();
        let mut by_var = Vec::new();
        let mut mock_value = Vec::new();
        let add = |lw: &mut Self, name: String, ty: Ty, locals: &mut Vec<ir::Slot>| match lw.rt(&ty) {
            Ok(rt) => {
                lw.locals.insert(name.to_lowercase(), locals.len());
                locals.push(ir::Slot::new(name, rt));
            }
            Err(e) => {
                lw.reasons.push(format!("`{name}`: {e}"));
                lw.locals.insert(name.to_lowercase(), locals.len());
                locals.push(ir::Slot::new(name, RtType::Variant));
            }
        };
        for p in r.params() {
            let ty = p.type_ref().map(|t| Ty::from_type_ref(&t)).unwrap_or(Ty::Unknown);
            let mock = !p.is_var() && self.is_mock_graph_query(self.file, &ty);
            mock_value.push(mock);
            by_var.push(p.is_var() || mock);
            add(self, p.name(), ty, &mut locals);
        }
        let params = locals.len();
        self.var_params.clone_from(&by_var);
        self.mock_value_params = mock_value;
        self.reads_var_max_len = false;
        self.has_with = false;
        let ret_ty = r.return_type().map(|t| Ty::from_type_ref(&t));
        self.ret_decl = ret_ty.clone();
        let ret = match &ret_ty {
            Some(t) => match self.rt(t) {
                Ok(rt) => Some(rt),
                Err(e) => {
                    self.reasons.push(format!("return type: {e}"));
                    None
                }
            },
            None => None,
        };
        self.ret_ty = ret.clone();
        let mut ret_local = None;
        if let (Some(n), Some(t)) = (r.return_name(), &ret_ty) {
            ret_local = Some(locals.len());
            add(self, n, t.clone(), &mut locals);
        }
        self.named_ret = ret_local;
        for v in r.local_var_decls() {
            let ty = v.type_ref().map(|t| Ty::from_type_ref(&t)).unwrap_or(Ty::Unknown);
            let label = v.type_ref().as_ref().and_then(label_text);
            let refusal = v.type_ref().as_ref().and_then(textconst_refusal);
            let attrs = var_attribute_names(&v);
            // A local record, also a temporary one, and every element of a local one-dimension array of records start with
            // the declared value and go back to it on Clear of the element and of the array
            // (corpus:"LT SF Flow"/SF_ArrayAndTemporaryVariable).
            let declared = declared_security_filtering(&v, &attrs, || match self.rt(&ty) {
                Ok(RtType::Record(..)) => true,
                Ok(RtType::Array(dims, e)) => dims.len() == 1 && matches!(*e, RtType::Record(..)),
                _ => false,
            });
            for n in v.names() {
                if !attrs.is_empty() {
                    self.local_var_attrs
                        .insert(n.to_lowercase(), attrs_left(&attrs, &declared));
                }
                if let Some(Err(e)) = &declared {
                    self.reasons.push(format!("`{n}`: {e}"));
                }
                self.note_local_var_facts(r, &v, &n, label.as_ref(), &ty);
                if let Some(why) = refusal {
                    self.reasons.push(format!("`{n}`: {why}"));
                }
                let before = locals.len();
                add(self, n, ty.clone(), &mut locals);
                if let Some(slot) = locals.get_mut(before) {
                    slot.security_filtering = declared.clone().and_then(Result::ok);
                    slot.security_filtering_not_kept = security_filtering_not_kept(&attrs, &declared);
                    slot.declared_temporary = matches!(ty, Ty::Record { temporary: true, .. });
                }
            }
        }
        // An InStream handed back (the named return value or a `var` parameter) that the routine created with the Blob or Temp
        // Blob CreateInStream on a local variable reads as empty once the local is out of scope (streams/
        // corpus:"LT DC InStream Scope"/Item60_InStreamFromLocalTempBlob, corpus:"LT DC InStream Scope"/Item60_InStreamFromLocalTempRecord, corpus:"LT DC InStream Scope"/ViaLocalSource, corpus:"LT DC InStream Scope"/RH_VarInStreamFromOtherCodeunitLocalTempBlob). The pinned shapes read as empty; the others are refused when the call runs
        // (`stream_of_a_local_handed_back`). A procedure of another codeunit named CreateInStream is no such call.
        let is_instream = |t: Option<al_syntax::ast::TypeRef>| {
            t.is_some_and(|t| t.syntax().text_string().trim().eq_ignore_ascii_case("instream"))
        };
        let mut handed: Vec<String> = r
            .params()
            .filter(|p| p.is_var() && is_instream(p.type_ref()))
            .map(|p| p.name().to_lowercase())
            .collect();
        if let Some(n) = r.return_name().filter(|_| is_instream(r.return_type())) {
            handed.push(n.to_lowercase());
        }
        self.stream_scope.clear();
        if !handed.is_empty() {
            let local_names: Vec<String> = r
                .local_var_decls()
                .flat_map(|v| v.names())
                .map(|n| n.to_lowercase())
                .collect();
            if let Some(b) = r.body() {
                let mut scope = self.stream_of_a_local_handed_back(&b, &handed, &local_names);
                // A call that is no statement of its own cannot be refused alone when it runs: the routine is refused.
                scope.retain(|(_, s)| match s {
                    StreamScope::Static(why) => {
                        self.reasons.push(why.clone());
                        false
                    }
                    _ => true,
                });
                self.stream_scope = scope;
            }
        }
        // OnQueryClosePage with a named Boolean return value (corpus:"LT QCR Named Tests"): never assigned, the trigger
        // answers Yes and the page closes (corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedNeverAssignedHandlerOk_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedNeverAssignedHandlerCancel_Observed); read before an assignment it reads as Yes (corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedReadsResultFirstHandlerOk_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedReadsResultFirstHandlerCancel_Observed, see the Load in
        // lower/expr.rs); assigned false and ending without `exit`, the page stays open (corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedFalseThenFallThroughHandlerOk_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedFalseThenFallThroughHandlerCancel_Observed). The `__assigned` flag
        // tells an unassigned value from an assigned one.
        let qcp =
            r.is_trigger() && r.name().eq_ignore_ascii_case("onqueryclosepage") && matches!(ret, Some(RtType::Boolean));
        if qcp {
            if let Some(l) = ret_local {
                let flag = locals.len();
                locals.push(ir::Slot::new("__assigned", RtType::Boolean));
                self.qcp_ret = Some((l, flag));
            }
        }
        self.hidden_base = locals.len();
        self.hidden_locals.clear();
        let mut body = match r.body() {
            Some(b) => self.stmts_of(&b),
            None => Vec::new(),
        };
        // `--tdd` (ADR-051 decision 10): a routine with a variable of a stub object instantiates the object.
        if self.checked.tdd_decls.as_ref().is_some_and(|d| !d.objects.is_empty()) {
            let marks = self.tdd_object_marks(r);
            body.splice(0..0, marks);
        }
        locals.append(&mut self.hidden_locals);
        if qcp {
            // A Boolean OnQueryClosePage that reaches its end without a value lets the page close
            // (corpus:"LT QCR Branch Tests"/OnQueryClosePage_NamedTrueIfFlagFlagFalseHandlerOk_Observed and its siblings).
            let yes = ir::Expr::Const(ir::Const::Boolean(true));
            match self.qcp_ret.take() {
                Some((l, flag)) => {
                    let guard = vec![ir::Stmt::If(
                        ir::Expr::Unary(ir::UnOp::Not, Box::new(ir::Expr::Load(ir::Place::Local(flag)))),
                        vec![ir::Stmt::Assign(ir::Place::Local(l), yes.clone())],
                        Vec::new(),
                    )];
                    body = guard_exits(body, &guard);
                    body.extend(guard);
                }
                None => {
                    body.push(ir::Stmt::Exit(Some(yes)));
                }
            }
        }
        // The service tier implements a `[Native]` procedure; its AL body is empty. Running that body
        // would answer the default value of the return type, which is not what the platform answers.
        // A few have an implementation here (`platform_native`, pinned by the corpus); the others are refused.
        let native = (body.is_empty() && r.attributes().any(|a| a.name().eq_ignore_ascii_case("native")))
            .then(|| {
                let types: Vec<String> = r
                    .params()
                    .map(|p| p.type_ref().map(|t| t.type_name().to_lowercase()).unwrap_or_default())
                    .collect();
                al_builtins::platform_native::find(&self.ws.objects[self.oi].name, &r.name(), &types)
            })
            .flatten()
            .and_then(|entry| ir::BuiltinId::of(entry.id));
        if let Some(id) = native {
            let call = ir::Expr::Builtin {
                id,
                receiver: None,
                args: (0..params)
                    .map(|i| ir::Arg::Value(ir::Expr::Load(ir::Place::Local(i))))
                    .collect(),
                ret_used: ret_ty.is_some(),
            };
            body = vec![if ret_ty.is_some() {
                ir::Stmt::Exit(Some(call))
            } else {
                ir::Stmt::Expr(call)
            }];
        } else if body.is_empty() && r.attributes().any(|a| a.name().eq_ignore_ascii_case("native")) {
            // Refused when it runs, not when it lowers: code that can reach the native but never calls it runs on BC
            // (al-runner issue 5684, an install routine that calls `Agent Utilities.SetInstructions` only per row).
            body = vec![ir::Stmt::Expr(ir::Expr::Refused(format!(
                "[Native] procedure `{}` is implemented by the platform and has no AL body (what it answers is not pinned)",
                r.name()
            )))];
        }
        let expr_tys = self.take_table(&body);
        self.tys_on = false;
        let field = r
            .syntax()
            .ancestors()
            .filter_map(ast::Section::cast)
            .find(|s| s.name().eq_ignore_ascii_case("field"))
            .and_then(|s| {
                let id: u32 = s.args().first()?.parse().ok()?;
                self.table_of[self.oi].and_then(|t| self.field_pos(t, id))
            });
        let container = r.syntax().ancestors().find_map(ast::Section::cast).map(|sec| {
            let arg = sec.args().first().cloned().unwrap_or_default();
            (
                sec.name().to_ascii_lowercase(),
                arg.trim().trim_matches('"').to_string(),
            )
        });
        ir::Routine {
            name: r.name(),
            field,
            container,
            is_trigger: r.is_trigger(),
            attributes: self.attributes_of(r),
            params,
            by_var,
            locals,
            ret,
            ret_local,
            body: body.into(),
            pos,
            end_pos,
            begin_pos,
            expr_tys,
            reads_var_max_len: self.reads_var_max_len,
            has_with: self.has_with,
            local: r.is_local(),
            internal: r.is_internal(),
            signature: signature(r),
        }
    }

    /// The first argument of `Format`. An Option field with an `OptionCaption` formats as the
    /// caption, not the member name (corpus:"Precompiled Field Opt Caption"/Format_OptionValue_AnswersItsCaption,
    /// a Base Application table whose caption differs from its member). The value keeps its
    /// ordinal and takes the caption list. Other Format forms on such a field are not pinned.
    /// `number9`: the call is `Format(x, 0, 9)`.
    ///
    /// A member named through the field, `Format(Row.Opt::Two)`, shows its caption too (misc/lt-probes-needed-2/
    /// corpus:"LT PnB Enum Option"/OptionField_FormatUsesOptionCaption: `Dos`).
    ///
    /// A translation file of the field's app gives the captions in the language in force, at run time over the source
    /// captions (corpus:"LT TA Xliff Tests"/TA_Captions_And_Options, `System.TranslatedText#1`; ADR-053).
    pub(crate) fn format_option_field(&mut self, plain: bool, number9: bool, arg: &SyntaxNode) -> L<ir::Expr> {
        let owner = self.option_caption_owner(arg);
        let value = self.format_option_captions(plain, number9, arg)?;
        match owner {
            Some(owner) => self.translated_option_text(value, owner, None),
            None => Ok(value),
        }
    }

    /// [`Self::format_option_field`] with the source captions.
    pub(super) fn format_option_captions(&mut self, plain: bool, number9: bool, arg: &SyntaxNode) -> L<ir::Expr> {
        let value = self.expr(arg)?;
        let member = arg.kind() == SyntaxKind::ScopeExpr;
        let field_node = if member {
            match arg.children().next() {
                Some(lhs) => lhs,
                None => return Ok(value),
            }
        } else {
            arg.clone()
        };
        let Some(Res::Field { table, id: field }) = self.res(&field_node).cloned() else {
            return Ok(value);
        };
        let Some(f) = self.members[table].fields.iter().find(|f| f.id == field) else {
            return Ok(value);
        };
        // OptionCaptionML gives the captions of the session language (corpus:"LT X Table Props Tests"/OptionCaptionML_Field_CaptionPerLanguage):
        // the value takes them when it runs.
        if let (Ty::Option(_), Some((_, ml))) = (
            &f.ty,
            f.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case("OptionCaptionML")),
        ) {
            if member && !plain && !number9 {
                return Err(format!(
                    "Format of member {} of option field {} with a length or format number (only the plain form and `0, 9` are pinned)",
                    arg.text(),
                    f.name
                ));
            }
            let ml = ml.clone();
            return Ok(ir::Expr::Builtin {
                id: super::call::builtin_id("System.OptionCaptionML#1")?,
                receiver: None,
                args: vec![
                    ir::Arg::Value(value),
                    ir::Arg::Value(ir::Expr::Const(ir::Const::Text(ml))),
                ],
                ret_used: true,
            });
        }
        let (Ty::Option(names), Some((_, text))) = (
            &f.ty,
            f.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case("OptionCaption")),
        ) else {
            return Ok(value);
        };
        if al_syntax::ast::text_over_max_length(text) {
            return Err(format!(
                "Format of option field {} whose OptionCaption is longer than its MaxLength (whether it is cut is not pinned)",
                f.name
            ));
        }
        let Some(list) = crate::members::first_string_literal(text) else {
            return Err(format!("Format of option field {} with OptionCaption `{text}`", f.name));
        };
        let captions: Vec<String> = list.split(',').map(str::to_string).collect();
        if &captions == names {
            return Ok(value);
        }
        // Every form of Format reads the caption list (corpus:"PA Text Date Format":
        // Format_OptionFieldAndOptionVariable): standard formats 2 and 9 the ordinal, a length cuts or pads the caption.
        // A member named through the field is pinned in the plain form (corpus:"LT PnB Enum Option"/OptionField_FormatUsesOptionCaption) and with format number 9, which
        // gives the ordinal (corpus:"LT PnE Format Option"/OptionField_CaptionDiffersFromMember, corpus:"LT PnE Format Option"/OptionField_CaptionDiffersFromMember_German).
        if member && !plain && !number9 {
            return Err(format!(
                "Format of member {} of option field {} with a length or format number (only the plain form and `0, 9` are pinned)",
                arg.text(),
                f.name
            ));
        }
        // A caption list shorter than the members shows the member names past its end, a longer one is cut to the members
        // (an ordinal past the members shows its number): corpus:"LT FmtOpt Captions"
        // (`Uno,Dos` for One,Two,Three: `Three`; `Uno,Dos,Tres,Quatro` for One,Two: ordinal 2 is `2`).
        // An empty entry shows the member name too (assumption `translated-option-fieldref-value-text`; for the member " "
        // corpus:"LT AX Format Option"/BlankFirstMember_Format).
        if captions
            .iter()
            .zip(names)
            .any(|(c, n)| c.is_empty() && !n.trim().is_empty())
        {
            self.assume(al_builtins::assumptions::Assumption::TranslatedOptionFieldrefValueText);
        }
        let captions = al_builtins::conv::option_field_variant::member_texts(names, &list);
        Ok(ir::Expr::Convert(RtType::Option(captions.into()), Box::new(value)))
    }

    /// Evaluate into an Option field whose OptionCaption is longer than its MaxLength is not pinned, so it is refused.
    pub(crate) fn refuse_evaluate_option_caption_ml(&mut self, arg: &SyntaxNode) -> L<()> {
        let Some(Res::Field { table, id: field }) = self.res(arg).cloned() else {
            return Ok(());
        };
        let Some(f) = self.members[table].fields.iter().find(|f| f.id == field) else {
            return Ok(());
        };
        if matches!(f.ty, Ty::Option(_))
            && f.properties
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case("OptionCaption") && al_syntax::ast::text_over_max_length(v))
        {
            return Err(format!(
                "Evaluate into option field {} whose OptionCaption is longer than its MaxLength (not pinned)",
                f.name
            ));
        }
        Ok(())
    }

    /// The OptionCaption entries of an Option table field passed as `arg`, as a comma list, when the field has a literal
    /// OptionCaption of as many entries as members that differs from them; for a field with OptionCaptionML, the property text
    /// and `true` (the captions of the session language are taken when it runs, format-evaluate/
    /// corpus:"LT Option Evaluate Captions"/CaptionML_ByLanguage). `None` for any other argument.
    pub(crate) fn option_field_captions(&mut self, arg: &SyntaxNode) -> Option<(String, OptionCaptions)> {
        let Some(Res::Field { table, id: field }) = self.res(arg).cloned() else {
            return None;
        };
        // The Field table's Class column reads as an Option field, not as a FieldClass value: `3` is read and shown as 3, the
        // name KeyFieldReference is rejected, the error lists the members joined by `,` (format-evaluate/
        // SoEvaluateSystemOptions.al:3843 FieldTableClassColumn_Evaluate).
        if self.field_table_class_column(arg) {
            let f = self.members[table].fields.iter().find(|f| f.id == field)?;
            let Ty::Option(names) = &f.ty else {
                return None;
            };
            return Some((names.join(","), OptionCaptions::None));
        }
        let platform = self.ws.objects[table].id.is_some_and(|id| id >= 2_000_000_000);
        let f = self.members[table].fields.iter().find(|f| f.id == field)?;
        if let (Ty::Option(_), Some((_, ml))) = (
            &f.ty,
            f.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case("OptionCaptionML")),
        ) {
            return Some((ml.trim().to_string(), OptionCaptions::Ml));
        }
        let Ty::Option(names) = &f.ty else {
            return None;
        };
        let Some((_, text)) = f
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("OptionCaption"))
        else {
            // A field of an app's table that declares no caption: its members are its captions (corpus:"LT P68 Transfer Enum Opt"/OptionField_OrdinalNotAMember_ValidateAndEvaluate, corpus:"LT P137 Evaluate Opt"/P137_Evaluate_OptionFieldWithoutCaption, corpus:"LT P137 Evaluate Opt"/P137_Evaluate_OptionFieldResultUnused,
            // corpus:"LT AX Format Option"/BlankFirstMember_Evaluate). The Option fields of platform tables keep the rules of their system options (`sysenum`).
            return (!platform && !names.iter().any(|n| n.contains(',')))
                .then(|| (names.join(","), OptionCaptions::None));
        };
        let list = crate::members::first_string_literal(text)?;
        let captions: Vec<&str> = list.split(',').collect();
        if captions.len() != names.len() {
            return None;
        }
        // Captions equal to the names, on a field of an app's table: al-builtins `evaluate::option_field` reads the
        // numbers `option_text::same_as_names_number` takes, and the rest as a field without captions. A platform
        // table's field with such captions keeps that reading (`None`): no evidence measured one.
        if captions.iter().zip(names).all(|(c, n)| c == n) {
            return (!platform).then(|| (list.to_string(), OptionCaptions::SameAsNames));
        }
        Some((list.to_string(), OptionCaptions::Caption))
    }

    /// Whether `arg` is the Class column of the Field table (2000000041), an Option field with the members of FieldClass.
    pub(crate) fn field_table_class_column(&mut self, arg: &SyntaxNode) -> bool {
        let Some(Res::Field { table, id: field }) = self.res(arg).cloned() else {
            return false;
        };
        self.ws.objects[table].id == Some(2_000_000_041)
            && self.members[table]
                .fields
                .iter()
                .any(|f| f.id == field && f.name.eq_ignore_ascii_case("Class") && matches!(f.ty, Ty::Option(_)))
    }

    /// Whether `arg` is a Decimal table field that declares how it is formatted (`DecimalPlaces`, `AutoFormatType` or
    /// `AutoFormatExpression`). StrSubstNo, Message and Error `%n` of such a field substitute `Format` of it (al-runner issue 5791).
    pub(crate) fn decimal_field_declares_format(&mut self, arg: &SyntaxNode) -> bool {
        let Some(Res::Field { table, id: field }) = self.res(arg).cloned() else {
            return false;
        };
        self.members[table]
            .fields
            .iter()
            .find(|f| f.id == field)
            .is_some_and(|f| {
                matches!(f.ty, Ty::Decimal)
                    && f.properties.iter().any(|(k, _)| {
                        ["DecimalPlaces", "AutoFormatType", "AutoFormatExpression"]
                            .iter()
                            .any(|n| k.eq_ignore_ascii_case(n))
                    })
            })
    }

    /// Whether the Decimal table field `arg` declares only `AutoFormatType = 0`: it formats as a plain Decimal
    /// (corpus:"LT RW Decimal Field Places"/RW_StrSubstNo_DecimalField_TempRecord `Amt0`: `70`).
    pub(crate) fn decimal_field_is_plain(&mut self, arg: &SyntaxNode) -> bool {
        let Some(Res::Field { table, id: field }) = self.res(arg).cloned() else {
            return false;
        };
        self.members[table]
            .fields
            .iter()
            .find(|f| f.id == field)
            .is_some_and(|f| {
                let has = |n: &str| f.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case(n));
                !has("DecimalPlaces")
                    && !has("AutoFormatExpression")
                    && f.properties
                        .iter()
                        .any(|(k, v)| k.eq_ignore_ascii_case("AutoFormatType") && v.trim() == "0")
            })
    }

    /// Why `Format`, StrSubstNo, Message or Error of the Decimal table field `arg` is not pinned: its AutoFormatType is not
    /// modelled (`pagefmt::unmodelled_auto_format_type`), or the field declares `DecimalPlaces` and an AutoFormat beside it.
    /// Only `DecimalPlaces` with `AutoFormatType = 1` and a blank
    /// `AutoFormatExpression` is pinned (the AutoFormat wins: corpus:"LT RW Decimal Field Places"/RW_StrSubstNo_DecimalField_TempRecord
    /// `Dp33Amt1` gives `70.00`). `AutoFormatType = 0` is the default and keeps the places.
    pub(crate) fn decimal_field_format_unpinned(&mut self, arg: &SyntaxNode) -> Option<String> {
        let Some(Res::Field { table, id: field }) = self.res(arg).cloned() else {
            return None;
        };
        let f = self.members[table].fields.iter().find(|f| f.id == field)?;
        if !matches!(f.ty, Ty::Decimal) {
            return None;
        }
        let prop = |n: &str| {
            f.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case(n))
                .map(|(_, v)| v.trim().to_string())
        };
        // An AutoFormatType the runtime does not model, with or without DecimalPlaces or an expression beside it.
        if let Some(why) = prop("AutoFormatType").and_then(|k| al_builtins::pagefmt::unmodelled_auto_format_type(&k)) {
            return Some(format!("Format of Decimal field {}: {why}", f.name));
        }
        prop("DecimalPlaces")?;
        let (aft, expr) = (prop("AutoFormatType"), prop("AutoFormatExpression"));
        match (aft.as_deref(), expr.as_deref()) {
            (None | Some("0"), None) | (Some("1"), Some("''")) => None,
            // An amount or a unit amount without an expression, or a unit amount with a blank one: the AutoFormat wins too
            // (corpus:"LT FM Fields Tests" StrSubstNo_Format_DecimalField_DecAf1Places, _DecAf2Places, _DecAf2Expr,
            // corpus PR 1256; al-runner issue 7404).
            (Some("1" | "2"), None) | (Some("2"), Some("''")) => None,
            // A unit amount whose expression is no text: the AutoFormat wins (corpus:"LT SA UA Tests"
            // `A2Dp`, DecimalPlaces 0:1: `1,234.5000` with a currency of 4:4 unit-amount places).
            (Some("2"), Some(e)) if !e.starts_with('\'') => None,
            // The same for an amount whose expression is a field of the row or a procedure: `DecimalPlaces = 2 : 5` or `0 : 5`
            // beside it, the currency's places win (corpus:"LT Y17 AF Procedure"/AF_DecimalPlaces_T1_FieldOfRow
            // `0.010` with a currency of 3:3, `0.00` without one; corpus:"LT Y17 AF Procedure"/AF_DecimalPlaces_T1_Procedure).
            (Some("1"), Some(e)) if !e.starts_with('\'') => None,
            _ => Some(format!(
                "Format of Decimal field {} with DecimalPlaces and an AutoFormat beside it (not pinned: only AutoFormatType = 1 \
                 with a blank AutoFormatExpression is)",
                f.name
            )),
        }
    }

    /// `lowered` (the `Format` of the Decimal table field `arg`, or its StrSubstNo, Message or Error substitution) behind the check
    /// that no subscriber could write the AutoFormat result (al-vm `auto_format_writer`), for a field of AutoFormatType 1, 2, 4, 5, 10
    /// or 11 (`pagefmt::resolved_auto_format_type`): the check runs first, the Format only after it. Any other argument as it is.
    pub(crate) fn auto_format_writer_guard(&mut self, arg: &SyntaxNode, lowered: ir::Expr) -> Result<ir::Expr, String> {
        let Some(Res::Field { table, id: field }) = self.res(arg).cloned() else {
            return Ok(lowered);
        };
        let Some(f) = self.members[table].fields.iter().find(|f| f.id == field) else {
            return Ok(lowered);
        };
        let kind = f
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("AutoFormatType"))
            .map(|(_, v)| v.trim().to_string())
            .filter(|k| al_builtins::pagefmt::resolved_auto_format_type(k));
        let (Ty::Decimal, Some(kind)) = (&f.ty, kind) else {
            return Ok(lowered);
        };
        let guard = ir::Expr::Builtin {
            id: super::call::builtin_id("System.AutoFormatWriterGuard#1")?,
            receiver: None,
            args: vec![ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(
                kind.parse().expect("a resolved type is a number"),
            )))],
            ret_used: true,
        };
        Ok(ir::Expr::Ternary(
            Box::new(guard),
            Box::new(lowered),
            Box::new(ir::Expr::Const(ir::Const::Text(String::new()))),
        ))
    }

    /// The places `min:max` a Decimal table field declares for `Format`: its `DecimalPlaces`, else the precision of its
    /// `AutoFormatExpression` (type 10), else the 2:2 of a blank-expression amount (type 1) or 2:5 of a unit amount (type 2)
    /// (corpus:"LT P113 AutoFormat"/P113_AF_TableFieldFormatIsPlain, pages/properties/
    /// corpus:"LT P119 Table Tests"/P119_DecimalPlaces). An amount (type 1) without an `AutoFormatExpression` gives 2:2 from BC 28 only (the
    /// mode 1 beside it: `Gate::AutoFormatAmountFieldRoundsFrom28`,
    /// corpus:"LT AT Precision Std Format 2"/QS_AutoFormatFields_EnUs); a unit amount (type 2) without one keeps every digit
    /// (the same test, `1,234.5678`), except under the format strings measured on fields, where it has 2:5 places on every BC
    /// version (mode 2: `.00` for `<Decimals>` of 5, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_AutoFormatFields_EnUs_1
    /// and its siblings _2 to _4). Mode 0: the places always hold. `None` for any other argument or field.
    pub(crate) fn decimal_field_places(&mut self, arg: &SyntaxNode) -> Option<(String, i32)> {
        let Some(Res::Field { table, id: field }) = self.res(arg).cloned() else {
            return None;
        };
        let f = self.members[table].fields.iter().find(|f| f.id == field)?;
        if !matches!(f.ty, Ty::Decimal) {
            return None;
        }
        let prop = |n: &str| {
            f.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case(n))
                .map(|(_, v)| v.trim().to_string())
        };
        let digits = |p: &str| p.split(':').all(|x| x.trim().parse::<u32>().is_ok());
        // An amount AutoFormat with a blank expression wins over DecimalPlaces (corpus:"LT RW Decimal Field Places"/RW_StrSubstNo_DecimalField_TempRecord `Dp33Amt1`: `70.00`).
        if prop("AutoFormatType").as_deref() == Some("1") && prop("AutoFormatExpression").as_deref() == Some("''") {
            return Some(("2:2".into(), 0));
        }
        // An amount without an expression and a unit amount with a blank one win over DecimalPlaces as they do without it
        // (corpus:"LT FM Fields Tests" StrSubstNo_Format_DecimalField_DecAf1Places: 2:2 from BC 28, every digit on 27.5; _DecAf2Expr: 2:5).
        if prop("DecimalPlaces").is_some() {
            match (
                prop("AutoFormatType").as_deref(),
                prop("AutoFormatExpression").as_deref(),
            ) {
                (Some("1"), None) => return Some(("2:2".into(), 1)),
                (Some("2"), Some("''")) => return Some(("2:5".into(), 0)),
                _ => {}
            }
        }
        // A unit amount whose expression is no text: its places come from the expression when it runs, DecimalPlaces beside it
        // or not (`auto_format_expression_field`; corpus:"LT SA UA Tests" `A2Dp`). The same for an amount (types/
        // corpus:"LT Y17 AF Procedure"/AF_DecimalPlaces_T1_FieldOfRow).
        if matches!(prop("AutoFormatType").as_deref(), Some("1" | "2"))
            && prop("AutoFormatExpression").is_some_and(|e| !e.starts_with('\''))
        {
            return None;
        }
        if let Some(p) = prop("DecimalPlaces").filter(|p| digits(p)) {
            return Some((p.replace(' ', ""), 0));
        }
        let expr = prop("AutoFormatExpression");
        match prop("AutoFormatType").as_deref() {
            Some("10") => {
                let text = expr?;
                let rest = text.split("<Precision,").nth(1)?;
                let p = rest.split('>').next()?.trim().to_string();
                digits(&p).then_some((p, 0))
            }
            Some("1") if expr.as_deref() == Some("''") => Some(("2:2".into(), 0)),
            Some("1") if expr.is_none() => Some(("2:2".into(), 1)),
            Some("2") if expr.as_deref() == Some("''") => Some(("2:5".into(), 0)),
            Some("2") if expr.is_none() => Some(("2:5".into(), 2)),
            _ => None,
        }
    }

    /// `arg` as a Decimal table field with AutoFormatType 2, 4 or 5, no AutoFormatExpression and no DecimalPlaces: the place of its
    /// record, its number and its AutoFormatType. `Format` of it (without a length or format) and StrSubstNo, Message and Error `%n`
    /// take the places of General Ledger Setup when it runs (corpus:"LT SA UA Tests" `A2No`, `A4No`,
    /// `A5No`).
    pub(crate) fn auto_format_field_without_expression(&mut self, arg: &SyntaxNode) -> Option<(ir::Place, usize, i32)> {
        let Some(Res::Field { table, id: field }) = self.res(arg).cloned() else {
            return None;
        };
        let f = self.members[table].fields.iter().find(|f| f.id == field)?;
        let prop = |n: &str| {
            f.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case(n))
                .map(|(_, v)| v.trim().to_string())
        };
        let kind = match prop("AutoFormatType").as_deref() {
            Some("2") => 2,
            Some("4") => 4,
            Some("5") => 5,
            _ => return None,
        };
        // A unit amount with DecimalPlaces beside it takes the setup's places all the same (format-evaluate/format-matrix/
        // corpus:"LT FM Fields Tests" StrSubstNo_Format_DecimalField_DecAf2Places, corpus PR 1256); for types 4 and 5 that is not pinned.
        if !matches!(f.ty, Ty::Decimal)
            || (prop("DecimalPlaces").is_some() && kind != 2)
            || prop("AutoFormatExpression").is_some()
        {
            return None;
        }
        match self.place(arg).ok()? {
            ir::Place::Field(base, _) => Some((*base, field as usize, kind)),
            _ => None,
        }
    }

    /// Whether `arg` is a Decimal table field whose AutoFormatExpression is an expression (not a text): `Format` of it in
    /// code applies the field's AutoFormat, evaluated with the record when it runs (format-evaluate/
    /// corpus:"LT QI Table Field AutoFormat"/QI_TableFieldExpression_FormatInCode). Gives the place of the record and the
    /// field's number, and 11 for AutoFormatType 11 (else 0): its expression, a text literal too, is the format string
    /// (corpus:"LT Y43 AF11 Tests").
    pub(crate) fn auto_format_expression_field(&mut self, arg: &SyntaxNode) -> Option<(ir::Place, usize, i32)> {
        let Some(Res::Field { table, id: field }) = self.res(arg).cloned() else {
            return None;
        };
        let f = self.members[table].fields.iter().find(|f| f.id == field)?;
        if !matches!(f.ty, Ty::Decimal) {
            return None;
        }
        let prop = |n: &str| {
            f.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case(n))
                .map(|(_, v)| v.trim().to_string())
        };
        let expr = prop("AutoFormatExpression")?;
        // A constant currency code is pinned for an amount and a unit amount (corpus:"LT SA UA Tests" `A1Lit`, `A2Lit`: the
        // currency's places), and for types 4 and 5 with a code that is no currency (format-evaluate/
        // AxFillerBuilderAutoFormat.al:193-260, checked when it runs); a blank text keeps its fixed places (`decimal_field_places`).
        let constant_code = matches!(prop("AutoFormatType").as_deref(), Some("1" | "2" | "4" | "5")) && expr.len() > 2;
        let kind = if prop("AutoFormatType").as_deref() == Some("11") {
            11
        } else {
            0
        };
        if expr.starts_with('\'') && !constant_code && kind != 11 {
            return None;
        }
        match self.place(arg).ok()? {
            ir::Place::Field(base, _) => Some((*base, field as usize, kind)),
            _ => None,
        }
    }

    pub(crate) fn attributes_of(&self, r: &ast::Routine) -> Vec<ir::Attribute> {
        r.attributes()
            .map(|a| ir::Attribute {
                text: al_syntax::ast::plain_literals(&a.syntax().text_string()).into_owned(),
                name: a.name(),
                args: a
                    .args()
                    .map(|l| {
                        l.children()
                            .filter_map(|e| {
                                self.constant(&e).ok().or_else(|| {
                                    a.name()
                                        .eq_ignore_ascii_case("TestDataSource")
                                        .then(|| self.object_id_arg(&e))
                                        .flatten()
                                })
                            })
                            .collect()
                    })
                    .unwrap_or_default(),
                publisher: self.subscriber_publisher(&a),
            })
            .collect()
    }

    /// What `[EventSubscriber(ObjectType::<Kind>, <publisher>, ...)]` names as its publisher, resolved in this file
    /// (`Workspace::subscriber_publisher`); [`ir::PublisherRef::NotSubscriber`] for every other attribute. A publisher argument
    /// of another form than [`subscriber_publisher_parts`] reads is [`ir::PublisherRef::Unread`].
    pub(super) fn subscriber_publisher(&self, a: &al_syntax::ast::Attribute) -> ir::PublisherRef {
        if !a.name().eq_ignore_ascii_case("EventSubscriber") {
            return ir::PublisherRef::NotSubscriber;
        }
        let args: Vec<String> = a
            .args()
            .map(|l| l.children().map(|e| e.text().to_string()).collect())
            .unwrap_or_default();
        let (Some(kind), Some(publisher)) = (args.first(), args.get(1)) else {
            return ir::PublisherRef::Unread;
        };
        // The kind as the scan of a dependency file reads it (`Workspace::subscribers_of`): `ObjectType::Table` names a table.
        let kind = ObjKind::from_keyword(kind.rsplit("::").next().unwrap_or_default().trim().trim_matches('"'));
        match subscriber_publisher_parts(publisher) {
            Some(parts) => {
                let manual = a.syntax().ancestors().find_map(ast::Object::cast).is_some_and(|o| {
                    o.properties().any(|p| {
                        p.name().eq_ignore_ascii_case("EventSubscriberInstance")
                            && p.value_text().eq_ignore_ascii_case("Manual")
                    })
                });
                let sub = Subscription {
                    event: args.get(2).map_or("", String::as_str),
                    element: args.get(3).map_or("", String::as_str),
                    manual,
                };
                self.ws.subscriber_publisher(self.file, kind, &parts, &sub)
            }
            None => ir::PublisherRef::Unread,
        }
    }

    /// `Codeunit::"Name"` as an attribute argument: the object's id. `[TestDataSource(Codeunit::"Name", 'Set')]` and
    /// `[TestDataSource(<id>, 'Set')]` name the same data source (corpus al-language-testlibraries/test-framework/
    /// data-driven-tests-and-handlers/BiTestHandlerDefault.al:12-13, :264 and :274, observed on BC 29).
    fn object_id_arg(&self, e: &SyntaxNode) -> Option<ir::Const> {
        let text = e.text().to_string();
        let (kind, name) = text.split_once("::")?;
        let kind = ObjKind::from_type_name(kind.trim()).filter(|k| *k == ObjKind::Codeunit)?;
        let parts = crate::members::name_parts(name.trim());
        match self.ws.resolve_ref(self.file, kind, &parts) {
            Resolution::Found(o) => self.ws.objects[o].id.map(|id| ir::Const::Integer(id as i32)),
            _ => None,
        }
    }

    /// A routine of a dependency app that nothing reached: its name and attributes (so event
    /// subscribers stay registered), no body, and a reason that refuses anything that runs it.
    pub(crate) fn stub(&mut self, r: &ast::Routine) -> ir::Routine {
        self.refused(r, crate::check::NOT_REACHED.into())
    }

    /// A routine without a body, and `reason` that refuses anything that runs it.
    pub(crate) fn refused(&mut self, r: &ast::Routine, reason: String) -> ir::Routine {
        self.reasons.push(reason);
        ir::Routine {
            name: r.name(),
            field: None,
            container: None,
            is_trigger: r.is_trigger(),
            attributes: self.attributes_of(r),
            params: 0,
            by_var: Vec::new(),
            locals: Vec::new(),
            ret: None,
            ret_local: None,
            body: Vec::new().into(),
            pos: ir::NO_POS,
            end_pos: ir::NO_POS,
            begin_pos: ir::NO_POS,
            expr_tys: Vec::new(),
            reads_var_max_len: false,
            has_with: false,
            local: r.is_local(),
            internal: r.is_internal(),
            signature: signature(r),
        }
    }

    /// Records the position of the code at `start..end` of the file being lowered and returns its id.
    pub(crate) fn add_pos(&mut self, start: usize, end: usize) -> Option<u32> {
        let lines = self.lines.as_ref()?;
        let (line, col) = lines.locate(start);
        let (end_line, _) = lines.locate(end.saturating_sub(1).max(start));
        let p = ir::SrcPos {
            file: lines.file,
            line,
            col,
            end_line,
            object: self.oi as u32,
            routine: self.routine_idx as u32,
        };
        self.positions.push(p);
        Some(self.positions.len() as u32 - 1)
    }

    /// The marker for statement `n`, when the routine being lowered has positions.
    pub(crate) fn mark(&mut self, n: &SyntaxNode) -> Option<ir::Stmt> {
        if !self.emit_pos {
            return None;
        }
        let (start, end) = significant_span(n)?;
        self.add_pos(start, end).map(ir::Stmt::Pos)
    }

    /// Statement children of a block-like node, flattened.
    pub(crate) fn stmts_of(&mut self, n: &SyntaxNode) -> Vec<ir::Stmt> {
        let mut out = Vec::new();
        for c in n.children().filter(|c| is_stmt(c.kind())) {
            out.extend(self.stmt(&c));
        }
        out
    }

    /// `asserterror` with its statement `body`.
    fn assert_error_stmt(&mut self, body: Option<&SyntaxNode>) -> ir::Stmt {
        let block = body.is_some_and(|k| k.kind() == SyntaxKind::Block);
        let mut stmts = self.stmt_or_empty(body);
        if block {
            plain_fieldref_value_writes(&mut stmts);
        }
        refuse_assert_error_leaves(&mut stmts, false);
        ir::Stmt::AssertError(stmts)
    }

    pub(crate) fn stmt_or_empty(&mut self, n: Option<&SyntaxNode>) -> Vec<ir::Stmt> {
        n.map(|n| self.stmt(n)).unwrap_or_default()
    }

    /// Notes that the lowering of the statement being lowered rests on assumption `a`: the statement is
    /// preceded by `Stmt::Assume(a)`, so a test that runs it is reported as flagged.
    pub(crate) fn assume(&self, a: al_builtins::assumptions::Assumption) {
        mark_once(self.assumed.borrow_mut().last_mut(), a);
    }

    /// Notes assumption `a` on the outermost statement of the routine that holds the statement being lowered: a test
    /// that runs that statement is flagged even when the inner statement never runs (a foreach of no element). For a
    /// fact the routine's compile rests on rather than the run of the inner statement.
    pub(crate) fn assume_outermost(&self, a: al_builtins::assumptions::Assumption) {
        mark_once(self.assumed.borrow_mut().first_mut(), a);
    }

    /// `--tdd` (ADR-051 decision 10): a value written to a stub Text or Code field is refused when it is longer than the
    /// length the stub is declared with, as the real length is not known yet.
    pub(crate) fn tdd_fit(&self, target: &SyntaxNode, target_ty: &Ty, value: ir::Expr) -> ir::Expr {
        let Some(d) = self.checked.tdd_decls.as_ref().filter(|d| !d.fields.is_empty()) else {
            return value;
        };
        if !matches!(target_ty, Ty::Text(_) | Ty::Code(_)) {
            return value;
        }
        let Some(Res::Field { table, id }) = self.res(target).cloned() else {
            return value;
        };
        if !d.fields.contains_key(&(table, id)) {
            return value;
        }
        let name = self.members[table]
            .fields
            .iter()
            .find(|f| f.id == id)
            .map(|f| f.name.clone())
            .unwrap_or_default();
        ir::Expr::TddFit {
            max: crate::check::tdd_decl::STUB_TEXT_LENGTH,
            why: crate::check::tdd_decl::stub_field_reason(&name),
            inner: Box::new(value),
        }
    }

    /// `--tdd`: a `Stmt::TddMark` for each stub object a parameter or local of `r` has as its type.
    fn tdd_object_marks(&self, r: &ast::Routine) -> Vec<ir::Stmt> {
        let Some(d) = self.checked.tdd_decls.as_ref() else {
            return Vec::new();
        };
        let tys = r
            .params()
            .filter_map(|p| p.type_ref())
            .chain(r.local_var_decls().filter_map(|v| v.type_ref()))
            .map(|t| Ty::from_type_ref(&t));
        if d.objects.is_empty() {
            return Vec::new();
        }
        let mut out: Vec<String> = Vec::new();
        for t in tys {
            if let Some(sig) = self.tdd_object_sig(&t) {
                if !out.contains(&sig) {
                    out.push(sig);
                }
            }
        }
        out.into_iter().map(ir::Stmt::TddMark).collect()
    }

    /// `--tdd`: the signature of the stub object a variable of type `t` is an instance of, if it is one.
    pub(crate) fn tdd_object_sig(&self, t: &Ty) -> Option<String> {
        let d = self.checked.tdd_decls.as_ref().filter(|d| !d.objects.is_empty())?;
        let (kind, name) = match t {
            Ty::Record { table, .. } => (ObjKind::Table, table),
            Ty::Object(k, n) => (*k, n),
            Ty::Enum(n) => (ObjKind::Enum, n),
            _ => return None,
        };
        match self.ws.resolve_ref(self.file, kind, &[name.to_string()]) {
            Resolution::Found(oi) => d.objects.get(&oi).cloned(),
            _ => None,
        }
    }

    pub(crate) fn stmt(&mut self, n: &SyntaxNode) -> Vec<ir::Stmt> {
        self.tdd_marked.borrow_mut().push(Vec::new());
        self.assumed.borrow_mut().push(Vec::new());
        let mark = self.tys.len();
        let mut out = self.stmt_plain(n);
        if n.kind() == SyntaxKind::ExprStmt && !self.stream_scope.is_empty() {
            out = self.stream_scope_stmt(n, out);
        }
        if self.tys_on && n.kind() != SyntaxKind::Block {
            self.seal_stmts(mark, &out);
        }
        let marks = self.assumed.borrow_mut().pop().unwrap_or_default();
        let tdd = self.tdd_marked.borrow_mut().pop().unwrap_or_default();
        if (!marks.is_empty() || !tdd.is_empty()) && !out.is_empty() {
            // After the position marker, which belongs to the statement that follows it.
            let at = usize::from(matches!(out.first(), Some(ir::Stmt::Pos(_))));
            let n_marks = marks.len();
            for (i, a) in marks.into_iter().enumerate() {
                out.insert(at + i, ir::Stmt::Assume(a));
            }
            for (i, s) in tdd.into_iter().enumerate() {
                out.insert(at + n_marks + i, ir::Stmt::TddMark(s));
            }
        }
        out
    }

    /// A `CreateInStream` call statement that creates a handed-back stream on a local (see
    /// `stream_of_a_local_handed_back`): a pinned shape marks the stream as read empty after the call, any other is refused
    /// when it runs.
    fn stream_scope_stmt(&mut self, n: &SyntaxNode, out: Vec<ir::Stmt>) -> Vec<ir::Stmt> {
        let Some(range) = n.children().next().map(|c| c.text_range()) else {
            return out;
        };
        let Some(scope) = self
            .stream_scope
            .iter()
            .find(|(r, _)| *r == range)
            .map(|(_, s)| s.clone())
        else {
            return out;
        };
        match scope {
            StreamScope::Refuse(why) | StreamScope::Static(why) => {
                let mut refused: Vec<ir::Stmt> =
                    out.into_iter().take_while(|s| matches!(s, ir::Stmt::Pos(_))).collect();
                refused.push(ir::Stmt::Expr(ir::Expr::Refused(why)));
                refused
            }
            StreamScope::Gone(stream) => {
                let mark = self.place(&stream).and_then(|place| {
                    Ok(ir::Stmt::Expr(ir::Expr::Builtin {
                        id: super::call::builtin_id("InStream.OwnerOutOfScope#1")?,
                        receiver: Some(Box::new(ir::Arg::Ref(place))),
                        args: Vec::new(),
                        ret_used: false,
                    }))
                });
                let mut out = out;
                out.push(mark.unwrap_or_else(|why| ir::Stmt::Expr(ir::Expr::Refused(why))));
                out
            }
        }
    }

    /// A call or other expression used as a statement. A try function called as a statement behaves like a normal method
    /// (doc: TryFunction attribute), so its errors propagate.
    /// `continue;` in an object that declares a procedure named Continue calls the procedure; the loop goes on with the
    /// rest of the body (corpus:"PU Continue Probe"/Continue_WithProcedureNamedContinue, codeunit 82150: `123|calls=1`). Only a procedure of the object itself without parameters or return value is pinned.
    fn continue_stmt(&mut self) -> L<ir::Stmt> {
        let found = self.members[self.oi]
            .procedures
            .iter()
            .filter(|p| p.name.eq_ignore_ascii_case("continue"))
            .map(|p| (p.offset, p.declared_in, p.params.is_empty() && p.ret.is_none()))
            .collect::<Vec<_>>();
        match found.as_slice() {
            [] => Ok(ir::Stmt::Continue),
            [(offset, declared_in, true)] if *declared_in == self.oi => {
                let routine = self.routine_at.get(&(self.oi, *offset)).ok_or("procedure not found")?;
                if self.routine_has_attribute(self.oi, routine, &["tryfunction"]) {
                    return Err("`continue;` with a TryFunction named Continue (not pinned)".into());
                }
                self.declared_in_both_proc(self.oi, *offset)?;
                self.calls.push((self.oi, routine));
                Ok(ir::Stmt::Expr(ir::Expr::Call {
                    object: self.oi,
                    routine,
                    instance: None,
                    args: Vec::new(),
                    try_call: false,
                }))
            }
            _ => Err("`continue;` where a procedure named Continue takes parameters, returns a value, is overloaded or comes from another object (not pinned)".into()),
        }
    }

    fn expr_stmt(&mut self, e: &SyntaxNode) -> L<ir::Stmt> {
        self.expr(e).map(unused_result)
    }

    pub(crate) fn stmt_plain(&mut self, n: &SyntaxNode) -> Vec<ir::Stmt> {
        use SyntaxKind::*;
        let kids: Vec<SyntaxNode> = n.children().collect();
        // A statement the parser recovered from an error can lack its parts (an `if` with no condition). The file's
        // tests are not run (the parse error is their reason), but its routines are still lowered: refuse, never index
        // past the parts.
        let (parts, what) = match n.kind() {
            ExprStmt => (1, "a call statement"),
            IfStmt => (1, "an if statement"),
            WhileStmt => (1, "a while statement"),
            RepeatStmt => (1, "a repeat statement"),
            CaseStmt => (1, "a case statement"),
            WithStmt => (1, "a with statement"),
            AssignStmt => (2, "an assignment"),
            ForeachStmt => (2, "a foreach statement"),
            ForStmt => (3, "a for statement"),
            _ => (0, ""),
        };
        let r = match n.kind() {
            Block => return self.stmts_of(n),
            _ if kids.len() < parts => Err(format!("{what} without its parts (the parser did not accept it)")),
            ExprStmt => {
                // A call that passes `CurrFieldNo` to a `var` parameter: the callee works on a local that holds its value, and
                // what the local holds afterwards becomes the record's CurrFieldNo (corpus:"LT P170 Curr Var"/P170_CurrFieldNo_PassedToVarParameter_CalleeAssigns,
                // corpus:"LT P170 Curr Var"/P170_CurrFieldNo_PassedToVarParameter_InValidate; a copy of it is not the property, corpus:"LT P170 Curr Var"/P170_CurrFieldNo_CopyIsNotTheProperty).
                let outer = self.curr_field_args.replace(Vec::new());
                let lowered = self.expr_stmt(&kids[0]);
                let args = std::mem::replace(&mut self.curr_field_args, outer).unwrap_or_default();
                match lowered {
                    Ok(call) if !args.is_empty() => {
                        let mut out: Vec<ir::Stmt> = self.mark(n).into_iter().collect();
                        let builtin = |id: &str, rec: usize, args: Vec<ir::Arg>, used: bool| -> L<ir::Expr> {
                            Ok(ir::Expr::Builtin {
                                id: super::call::builtin_id(id)?,
                                receiver: Some(Box::new(ir::Arg::Ref(ir::Place::Global(rec)))),
                                args,
                                ret_used: used,
                            })
                        };
                        let mut after = Vec::new();
                        for &(tmp, rec) in &args {
                            match (
                                builtin("Record.CurrFieldNo#1", rec, Vec::new(), true),
                                builtin(
                                    "Record.SetCurrFieldNo#1",
                                    rec,
                                    vec![ir::Arg::Value(ir::Expr::Load(ir::Place::Local(tmp)))],
                                    false,
                                ),
                            ) {
                                (Ok(get), Ok(set)) => {
                                    out.push(ir::Stmt::Assign(ir::Place::Local(tmp), get));
                                    after.push(ir::Stmt::Expr(set));
                                }
                                (Err(e), _) | (_, Err(e)) => {
                                    self.reasons.push(e);
                                    return Vec::new();
                                }
                            }
                        }
                        out.push(call);
                        out.extend(after);
                        return out;
                    }
                    other => other,
                }
            }
            AssignStmt => {
                self.mark_table_extension_try_result(&kids[0], &kids[1]);
                self.assign(n, &kids)
            }
            // See ForeachStmt: in a foreach nested in another loop the shape is refused.
            IfStmt if self.loops.last() == Some(&true) && continue_else(n) => {
                Err("`if ... then continue else ...` in a foreach nested in another loop (microsoft/AL issue 8339, not pinned)".into())
            }
            IfStmt => {
                let else_at = sig_tokens(n)
                    .iter()
                    .find(|t| t.text().eq_ignore_ascii_case("else"))
                    .map(|t| t.text_range().start());
                let cond = self.condition(&kids[0]);
                let (mut then_s, mut else_s) = (Vec::new(), Vec::new());
                for k in kids.iter().skip(1) {
                    let lowered = self.stmt(k);
                    if else_at.is_some_and(|e| k.text_range().start() > e) {
                        else_s.extend(lowered);
                    } else {
                        then_s.extend(lowered);
                    }
                }
                cond.map(|c| match c {
                    // `if Client.UseServerCertificateValidation(false) then;`: no branch reads the result, so the call is a
                    // statement. The call never fails where it is implemented, so the result's use changes nothing else.
                    ir::Expr::Builtin {
                        id,
                        receiver,
                        args,
                        ret_used: true,
                    } if then_s.is_empty()
                        && else_s.is_empty()
                        && id.name() == "HttpClient.UseServerCertificateValidation#1" =>
                    {
                        ir::Stmt::Expr(ir::Expr::Builtin {
                            id,
                            receiver,
                            args,
                            ret_used: false,
                        })
                    }
                    c => ir::Stmt::If(c, then_s, else_s),
                })
            }
            WhileStmt => {
                let cond = self.condition(&kids[0]);
                self.loops.push(false);
                let body = self.stmt_or_empty(kids.get(1));
                self.loops.pop();
                cond.map(|c| ir::Stmt::While(c, body))
            }
            RepeatStmt => {
                let (until, body_nodes) = kids.split_last().expect("repeat has until");
                let mut body = Vec::new();
                self.loops.push(false);
                for b in body_nodes {
                    body.extend(self.stmt(b));
                }
                self.loops.pop();
                self.condition(until).map(|u| ir::Stmt::Repeat(body, u))
            }
            ForStmt => {
                let down = sig_tokens(n).iter().any(|t| t.text().eq_ignore_ascii_case("downto"));
                let var = self.place(&kids[0]);
                let (from, to) = self.for_bounds(&kids, down);
                self.loops.push(false);
                let body = self.stmt_or_empty(kids.get(3));
                self.loops.pop();
                (|| {
                    Ok(ir::Stmt::For {
                        var: var?,
                        from: from?,
                        to: to?,
                        down,
                        body,
                    })
                })()
            }
            ForeachStmt => {
                let var = self.place(&kids[0]);
                let coll = self.expr(&kids[1]);
                // `if ... then continue else ...` as the body of a foreach, or anywhere in a foreach nested in another loop: BC
                // skips the else branch in the nested shape (corpus:"PU Continue Probe"/Continue_ForeachInFor_IfContinueElse, Continue_ForeachInFor_IfContinueElse:
                // `seen` is empty; microsoft/AL issue 8339), which no rule explains yet. Only a block in a foreach that is not
                // nested is pinned to behave as continue does elsewhere (corpus:"PU Continue Probe"/Continue_ForeachInFor_IfContinueElse, `A.C.`). Refused until a probe pins it.
                // `loops` notes per enclosing loop whether it is such a nested foreach.
                let nested = !self.loops.is_empty();
                let direct = kids.get(2).is_some_and(continue_else);
                self.loops.push(nested);
                let body = self.stmt_or_empty(kids.get(2));
                self.loops.pop();
                (|| {
                    if direct {
                        return Err("`if ... then continue else ...` as the body of a foreach (microsoft/AL issue 8339, not pinned)".into());
                    }
                    self.multi_extends_foreach(&kids[1])?;
                    Ok(ir::Stmt::Foreach {
                        var: var?,
                        collection: coll?,
                        body,
                    })
                })()
            }
            CaseStmt => self.case(&kids),
            // `with Rec do Stmt`: the names the checker took from the record read and write that record
            // (corpus:"LT P114 With Statement",
            // corpus:"LT WithN"). The record is read as a place each time.
            WithStmt => {
                self.has_with = true;
                let start = usize::from(n.text_range().start());
                let place = match self.ty_ref(&kids[0]) {
                    Ty::Record { .. } => self.place(&kids[0]),
                    other => Err(format!("with on a value of type {other} is not lowered (only records)")),
                };
                match place {
                    Ok(p) => {
                        self.with_places.insert(start, p);
                        let body = self.stmt_or_empty(kids.get(1));
                        self.with_places.remove(&start);
                        return body;
                    }
                    Err(e) => Err(e),
                }
            }
            ExitStmt => match kids.first() {
                None => Ok(ir::Stmt::Exit(None)),
                Some(e) => self.expr_into(&self.ret_decl.clone().unwrap_or(Ty::Boolean), e).and_then(|v| {
                    if let Some(decl) = self.ret_decl.clone() {
                        self.refuse_session_ending_ternary(&decl, e)?;
                        self.text_constant_into_variant(&decl, e, super::convert::TextConstantSite::Other)?;
                    }
                    // A DotNet result must fit the return type exactly (ADR-014). An interface
                    // result takes what an interface variable takes: a codeunit that implements
                    // it, an enum, or an interface it extends (corpus:"Probe Interface Contracts":
                    // Interface_VarParameterAndReturnValue_CarryTheReference, `exit(Impl)`).
                    if let Some(decl @ Ty::Object(ObjKind::Interface, _)) = self.ret_decl.clone() {
                        return self
                            .convert_to(&decl, self.ty_ref(e), v)
                            .map(|v| ir::Stmt::Exit(Some(v)));
                    }
                    // A Variant returned as an Integer checks the range as `:=` does, and every Variant meets the cells the matrix
                    // pins for a Variant (`convert_to`, `Variant.Into#1`).
                    if let (Some(decl @ Ty::Integer), Ty::Variant) = (self.ret_decl.clone(), self.ty_ref(e)) {
                        return self.convert_to(&decl, &Ty::Variant, v).map(|v| ir::Stmt::Exit(Some(v)));
                    }
                    let v = match (self.ret_decl.clone(), self.ty_ref(e)) {
                        (Some(decl), Ty::Variant) => self.variant_into(&decl, v)?,
                        _ => v,
                    };
                    // A one-character literal returned as a number is a Char, as in `:=` (`convert_to`; LT Y31 Cv Literals
                    // `LitChar1_To_Integer` exit).
                    if let Some(decl @ (Ty::Integer | Ty::BigInteger | Ty::Decimal | Ty::Byte | Ty::Option(_) | Ty::Duration)) =
                        self.ret_decl.clone()
                    {
                        if matches!(&v, ir::Expr::Const(ir::Const::Text(s)) if s.encode_utf16().count() == 1) {
                            return self.convert_to(&decl, self.ty_ref(e), v).map(|v| ir::Stmt::Exit(Some(v)));
                        }
                    }
                    // `exit(FR.Value())` from a procedure that returns a number converts as `I := FR.Value()` does
                    // (al-vm `Op::ConvertFieldValue`; a Date, Time or DateTime value takes BC's error, issue 9265); the
                    // result then converts into the return type as every exit value does. Into a Text or Code the op
                    // takes the cells of `fieldref_value_text::fieldref_value_at_exit` (issue 9285). The lowered value
                    // is checked, so a parenthesized `exit((FR.Value()))` takes this path too (issue 9305).
                    if let Some(rt) = self.ret_ty.clone()
                        && (al_builtins::fieldref_value_temporal::is_number_target(&rt)
                            || matches!(rt, RtType::Text(_) | RtType::Code(_)))
                        && super::convert::is_builtin(&v, "FieldRef.Value#1")
                    {
                        return Ok(ir::Stmt::Exit(Some(ir::Expr::Convert(rt, Box::new(v)))));
                    }
                    Ok(ir::Stmt::Exit(Some(match (self.ty_ref(e), &self.ret_ty) {
                        (Ty::DotNet(a), Some(rt)) if a.is_empty() && !matches!(rt, RtType::DotNet(_)) => {
                            ir::Expr::DotNetCoerce(rt.clone(), Box::new(v))
                        }
                        _ => v,
                    })))
                }),
            },
            BreakStmt => Ok(ir::Stmt::Break),
            ContinueStmt => self.continue_stmt(),
            AssertErrorStmt => Ok(self.assert_error_stmt(kids.first())),
            other => Err(format!("statement {other:?} is not lowered yet")),
        };
        match r {
            Ok(s) => match self.mark(n) {
                Some(m) => vec![m, s],
                None => vec![s],
            },
            // A statement that uses a variable whose attribute is not supported refuses when it runs, not the whole
            // routine: Base Application declares such variables in routines whose other paths run (`var_attr_refusal`).
            Err(e) if self.run_failures.contains_key(&e) => {
                let (message, code) = self.run_failures[&e].clone();
                let s = ir::Stmt::Expr(ir::Expr::Fail { message, code });
                match self.mark(n) {
                    Some(m) => vec![m, s],
                    None => vec![s],
                }
            }
            Err(e) if self.run_refusals.contains(&e) => {
                let s = ir::Stmt::Expr(ir::Expr::Refused(e));
                match self.mark(n) {
                    Some(m) => vec![m, s],
                    None => vec![s],
                }
            }
            Err(e) => {
                if self.reasons.is_empty() {
                    self.refusal_at = self.src_pos(n);
                }
                self.reasons.push(e);
                Vec::new()
            }
        }
    }

    /// Where statement `n` starts, without adding it to the routine's positions.
    fn src_pos(&self, n: &SyntaxNode) -> Option<ir::SrcPos> {
        let lines = self.lines.as_ref()?;
        let (start, end) = significant_span(n)?;
        let (line, col) = lines.locate(start);
        let (end_line, _) = lines.locate(end.saturating_sub(1).max(start));
        Some(ir::SrcPos {
            file: lines.file,
            line,
            col,
            end_line,
            object: self.oi as u32,
            routine: self.routine_idx as u32,
        })
    }

    /// The converted value of a compound assignment. Into a Decimal field it keeps its kind: its range check is not the
    /// assignment's.
    fn compound_value(&self, place: &ir::Place, target_ty: &Ty, value: ir::Expr) -> L<ir::Expr> {
        let converted = ir::Expr::Convert(self.rt(target_ty)?, Box::new(value));
        Ok(
            if matches!(place, ir::Place::Field(..)) && matches!(target_ty, Ty::Decimal) {
                ir::Expr::CompoundFieldValue(Box::new(converted))
            } else {
                converted
            },
        )
    }

    /// `CurrFieldNo := FieldNo(X)` in table code sets the field number of the implicit Rec. Base Application's
    /// `SelltoContactLookup` does it before it validates a field. The corpus pins reading CurrFieldNo
    /// (corpus:"TP CurrFieldNo Tests"); the assignment is not pinned (docs/probes-needed.md). `None`: the target
    /// is not the implicit Rec's CurrFieldNo.
    fn curr_field_no_assign(&mut self, n: &SyntaxNode, kids: &[SyntaxNode]) -> Option<L<ir::Stmt>> {
        let target = kids[0].kind() == SyntaxKind::NameRef
            && matches!(self.res(&kids[0]), Some(Res::Global(g)) if g == "currfieldno")
            && !self.globals.contains_key("currfieldno");
        target.then(|| self.set_curr_field_no(n, kids))
    }

    fn set_curr_field_no(&mut self, n: &SyntaxNode, kids: &[SyntaxNode]) -> L<ir::Stmt> {
        if !sig_tokens(n).iter().any(|t| t.kind() == SyntaxKind::Assign) {
            return Err("a compound assignment to CurrFieldNo is not lowered (not pinned)".into());
        }
        let rec = self
            .rec_slot
            .ok_or("CurrFieldNo outside code that has an implicit Rec")?;
        let value = self.expr(&kids[1])?;
        let value = self.convert_to(&Ty::Integer, self.ty_ref(&kids[1]), value)?;
        Ok(ir::Stmt::Expr(ir::Expr::Builtin {
            id: ir::BuiltinId::of("Record.SetCurrFieldNo#1").ok_or("Record.SetCurrFieldNo#1 has no builtin id")?,
            receiver: Some(Box::new(ir::Arg::Ref(ir::Place::Global(rec)))),
            args: vec![ir::Arg::Value(value)],
            ret_used: false,
        }))
    }

    /// `Ok := TryX(...)` where the bare call binds a TryFunction that a table extension declares: assumed until
    /// corpus-pr99999:"ERR TryExt Tests" is in the pin. A Variant target ran before and is not part of it.
    fn mark_table_extension_try_result(&mut self, target: &SyntaxNode, rhs: &SyntaxNode) {
        let bare = matches!(self.ty_ref(target), Ty::Boolean)
            && rhs.kind() == SyntaxKind::CallExpr
            && (rhs.children().next()).is_some_and(|c| c.kind() == SyntaxKind::NameRef);
        let Some(&Res::Proc { object, offset }) = self.res(rhs).filter(|_| bare) else {
            return;
        };
        if self.ws.objects[object].kind != ObjKind::TableExtension {
            return;
        }
        let routine = self.routine_at.get(&(object, offset));
        if routine.is_some_and(|r| self.routine_has_attribute(object, r, &["tryfunction"])) {
            self.assume(al_builtins::assumptions::Assumption::TableExtensionTryResultAssigned);
        }
    }

    pub(crate) fn assign(&mut self, n: &SyntaxNode, kids: &[SyntaxNode]) -> L<ir::Stmt> {
        if self.bare_this_of_record(&kids[0]) {
            return Err("assignment to `this` of a table (not pinned)".into());
        }
        for k in kids.iter().take(2) {
            self.security_filtering_array_refusal(k, "an array assignment")?;
        }
        if let Some(stmt) = self.memberless_option_array_assign(n, kids) {
            return stmt;
        }
        if let Some(stmt) = self.moved_stub_field_assign(n, &kids[0], &kids[1]) {
            return stmt;
        }
        self.own_named_caption_target(&kids[0])?;
        if let Some(stmt) = self.curr_field_no_assign(n, kids) {
            return stmt;
        }
        // `V := rhs` on a `[RunOnClient]` variable: `V := V.Create()` or `V := V.Ctor()` raises on the right side first
        // (`dotnet_member`), a service-tier object raises in the assignment (`run_on_client_assign`).
        if let Some(why) = self.run_on_client_var(&kids[0]) {
            return self.run_on_client_assign(n, kids, why);
        }
        // `X.Property := value` on a DotNet value (ADR-014).
        if let Some(Res::DotNetMember(name)) = self.res(&kids[0]).cloned() {
            if kids[0].kind() == SyntaxKind::MemberExpr {
                if sig_tokens(n).iter().any(|t| {
                    matches!(
                        t.kind(),
                        SyntaxKind::PlusAssign
                            | SyntaxKind::MinusAssign
                            | SyntaxKind::StarAssign
                            | SyntaxKind::SlashAssign
                    )
                }) {
                    return Err("compound assignment to a DotNet property is not lowered yet".into());
                }
                let value = self.dotnet_arg(&kids[1])?;
                return self
                    .dotnet_member(&kids[0], &kids[0], &name, ir::DotNetOp::Set(name.clone()), vec![value])
                    .map(ir::Stmt::Expr);
            }
        }
        // `Page.Control.SetValue := x` is the call `SetValue(x)` (Microsoft's Tests-ERM write it so, ERM Pmt. Tolerance VAT
        // Appln.): a member without parentheses on a test page control that the checker leaves unresolved.
        if kids[0].kind() == SyntaxKind::MemberExpr
            && self.res(&kids[0]).is_none()
            && matches!(kids[0].children().next().map(|b| self.ty_ref(&b)), Some(Ty::Builtin(t)) if t.as_ref() == "TestField")
            && member_ident(&kids[0]).is_some_and(|m| m.eq_ignore_ascii_case("SetValue"))
            && sig_tokens(n).iter().any(|t| t.kind() == SyntaxKind::Assign)
        {
            let recv = kids[0].children().next().ok_or("member base")?;
            let receiver = match self.place(&recv) {
                Ok(p) => ir::Arg::Ref(p),
                Err(_) => ir::Arg::Value(self.expr(&recv)?),
            };
            let rhs = self.expr(&kids[1])?;
            return Ok(ir::Stmt::Expr(ir::Expr::Builtin {
                id: super::call::builtin_id("TestField.SetValue#1")?,
                receiver: Some(Box::new(receiver)),
                args: vec![ir::Arg::Value(rhs)],
                ret_used: false,
            }));
        }
        // `Attr.Value := x` on an XmlAttribute is the call `Attr.Value(x)`: it changes the attribute inside its element, also
        // after Add, to '' and with a namespace (corpus:"LT XmT Attributes"/QZ_Attribute_ValueAssignment, QZ_Attribute_ValueAssignment). The other Xml
        // properties alc lets code assign are the same call (al-runner issue 6045): XmlText, XmlCData and XmlComment
        // `Value`, on a variable and on the result of `AsXmlText()`, and XmlDeclaration `Version`, `Encoding` and
        // `Standalone` (call forms pinned by corpus:"LT XmT Doc ReadWrite"/Document_SetDeclaration). XmlDocumentType and XmlProcessingInstruction
        // have Set methods, no property (alc: AL0132). A compound assignment stays refused.
        if kids[0].kind() == SyntaxKind::MemberExpr && sig_tokens(n).iter().any(|t| t.kind() == SyntaxKind::Assign) {
            let setter = match (
                kids[0].children().next().map(|b| self.ty_ref(&b)),
                member_ident(&kids[0]),
            ) {
                (Some(Ty::Builtin(t)), Some(m)) => xml_property_setter(t.as_ref(), &m),
                _ => None,
            };
            if let Some(setter) = setter {
                let recv = kids[0].children().next().ok_or("member base")?;
                let receiver = match self.place(&recv) {
                    Ok(p) => ir::Arg::Ref(p),
                    Err(_) => ir::Arg::Value(self.expr(&recv)?),
                };
                let rhs = self.expr(&kids[1])?;
                let rhs = self.convert_to(&Ty::Text(None), self.ty_ref(&kids[1]), rhs)?;
                return Ok(ir::Stmt::Expr(ir::Expr::Builtin {
                    id: super::call::builtin_id(setter)?,
                    receiver: Some(Box::new(receiver)),
                    args: vec![ir::Arg::Value(rhs)],
                    ret_used: false,
                }));
            }
        }
        // `Part.PAGE.Proc := value`: the checker picked the one-parameter procedure and recorded it on the target.
        if kids[0].kind() == SyntaxKind::MemberExpr
            && matches!(self.res(&kids[0]), Some(Res::Proc { .. }))
            && sig_tokens(n).iter().any(|t| t.kind() == SyntaxKind::Assign)
        {
            return self.call(&kids[0], &kids[0], &kids[1..2]).map(ir::Stmt::Expr);
        }
        if let Some(stmt) = self.assign_call(n, kids) {
            return stmt;
        }
        // `Proc := value` calls a procedure of this object that takes one value parameter (Base Application's Service
        // Line writes `SetHideWarrantyWarning := true`; corpus:"LT Assign One"). The checker leaves the
        // name unresolved (it looks for a call with no arguments), so the procedure is found here by its name.
        if kids[0].kind() == SyntaxKind::NameRef
            && self.res(&kids[0]).is_none()
            && sig_tokens(n).iter().any(|t| t.kind() == SyntaxKind::Assign)
        {
            let name = kids[0].text_string();
            let name = name.trim().trim_matches('"');
            let found = self.members[self.oi]
                .procedures
                .iter()
                .filter(|p| p.name.eq_ignore_ascii_case(name))
                .map(|p| (p.offset, p.params.clone()))
                .collect::<Vec<_>>();
            if let [(offset, params)] = found.as_slice() {
                if params.len() == 1 && !params[0].by_var {
                    let routine = self.routine_at.get(&(self.oi, *offset)).ok_or("procedure not found")?;
                    self.declared_in_both_proc(self.oi, *offset)?;
                    let value = self.expr(&kids[1])?;
                    let value = self.convert_to(&params[0].ty, self.ty_ref(&kids[1]), value)?;
                    self.calls.push((self.oi, routine));
                    let try_call = self.routine_has_attribute(self.oi, routine, &["tryfunction"]);
                    return Ok(ir::Stmt::Expr(ir::Expr::Call {
                        object: self.oi,
                        routine,
                        instance: None,
                        args: vec![ir::Arg::Value(value)],
                        try_call,
                    }));
                }
            }
        }
        // `FieldRef.Value := x` is the setter form of the `Value` method
        // (corpus:"Test RecordRef CRUD"/RecordRef_Insert_NewRecord_RecordExists): not a place, a builtin call.
        if let Some(Res::Builtin(id)) = self.res(&kids[0]).cloned() {
            let sig = self
                .catalog
                .by_id(&id)
                .filter(|s| is_property_setter(&s.receiver, &s.name))
                .cloned();
            // The member without arguments resolves to the getter; where the setter is an overload of its own
            // (`XmlReadOptions.PreserveWhitespace#2`), the assignment calls that one.
            let (id, sig) = match sig.filter(|s| s.params.is_empty()).and_then(|s| {
                self.catalog
                    .overloads(&s.receiver, &s.name)
                    .into_iter()
                    .find(|o| o.params.len() == 1)
                    .cloned()
            }) {
                Some(setter) => (self.catalog.id(&setter), Some(setter)),
                None => (
                    id.clone(),
                    self.catalog
                        .by_id(&id)
                        .filter(|s| is_property_setter(&s.receiver, &s.name))
                        .cloned(),
                ),
            };
            let member = kids[0].kind() == SyntaxKind::MemberExpr;
            // Without a receiver the member is a global function (`WorkDate := d`) or a Record
            // member of the implicit Rec of table, page and dataitem code (`FilterGroup := 2`).
            // A bare page property in a page or page extension (`Caption := ...`) is `CurrPage.<property>`, as for the bare
            // page methods (al-runner issues 6021 and 6250; the checker resolves the name in `check/calls.rs`).
            let current_page = !member
                && sig.as_ref().is_some_and(|s| s.instance && s.receiver == "Page")
                && matches!(self.ws.objects[self.oi].kind, ObjKind::Page | ObjKind::PageExtension);
            let implicit = !member
                && sig.as_ref().is_some_and(|s| {
                    !s.instance
                        || (s.receiver == "Record" && (self.rec_slot.is_some() || self.supplied_by_with(&kids[0])))
                })
                || current_page;
            if let Some(sig) = sig.filter(|_| member || implicit) {
                // A test page control's setter form is run by the test client, not a native builtin.
                if al_builtins::native::lookup(&id).is_none() && !id.starts_with("TestField.") {
                    return Err(format!("builtin {id} is not implemented"));
                }
                if super::is_compound_assign(n) {
                    return Err("compound assignment to a setter-form builtin is not lowered yet".into());
                }
                // `NsMgr.NameTable := Doc.NameTable` is the call form (al-runner issue 6526;
                // corpus:"LT XmT XPath Namespaces" Y29_NameTable_AssignForm_SelectsLikeCallForm).
                let receiver = if member {
                    let recv = kids[0].children().next().ok_or("member base")?;
                    // `CurrReport` is the running report: the VM takes it when a report builtin has
                    // no receiver (as for the call form). A static member (`System.WorkDate`)
                    // has none.
                    let current_report = sig.receiver == "Report"
                        && matches!(
                            self.ws.objects[self.oi].kind,
                            ObjKind::Report | ObjKind::ReportExtension
                        )
                        && recv.text_string().trim().eq_ignore_ascii_case("CurrReport");
                    // `RequestOptionsPage` is the request page of the running report: no variable to take.
                    let request_page = sig.receiver == "RequestPage"
                        && matches!(
                            self.ws.objects[self.oi].kind,
                            ObjKind::Report | ObjKind::ReportExtension
                        )
                        && ["RequestOptionsPage", "CurrReport.RequestOptionsPage"]
                            .iter()
                            .any(|n| recv.text().to_string().trim().eq_ignore_ascii_case(n));
                    if !sig.instance || current_report || request_page {
                        None
                    } else {
                        Some(Box::new(match self.place(&recv) {
                            Ok(p) => ir::Arg::Ref(p),
                            Err(_) => ir::Arg::Value(self.expr(&recv)?),
                        }))
                    }
                } else if current_page {
                    let slot = self
                        .globals
                        .get("currpage")
                        .ok_or("`CurrPage` is not lowered for this object")?;
                    Some(Box::new(ir::Arg::Ref(ir::Place::Global(*slot))))
                } else if sig.instance {
                    Some(Box::new(ir::Arg::Ref(self.implicit_rec(&kids[0])?)))
                } else {
                    None
                };
                let rhs = self.expr(&kids[1])?;
                let id = match id.as_str() {
                    "FieldRef.Value#1" => {
                        let recv = member.then(|| kids[0].children().next()).flatten();
                        self.fieldref_written_id(&id, recv.as_ref(), Some(&kids[1]))
                            .map_or(id, str::to_string)
                    }
                    _ => id,
                };
                return Ok(ir::Stmt::Expr(ir::Expr::Builtin {
                    id: super::call::builtin_id(&id)?,
                    receiver,
                    args: vec![ir::Arg::Value(rhs)],
                    ret_used: false,
                }));
            }
        }
        // `GlobalLanguage := Id` is the other spelling of `GlobalLanguage(Id)` (System Application's
        // "Reten. Pol. Telemetry Impl." writes it so; the setter is pinned by
        // corpus:"Test SessionSettings"/SessionSettings_RequestSessionUpdate_DoesNotChangeTheRunningSessionLanguage): a builtin call, not a place.
        if let Some(Res::Builtin(id)) = self.res(&kids[0]).cloned() {
            if id == "System.GlobalLanguage#1" && kids[0].kind() != SyntaxKind::MemberExpr {
                if super::is_compound_assign(n) {
                    return Err("compound assignment to GlobalLanguage is not lowered yet".into());
                }
                let rhs = self.expr(&kids[1])?;
                return Ok(ir::Stmt::Expr(ir::Expr::Builtin {
                    id: super::call::builtin_id(&id)?,
                    receiver: None,
                    args: vec![ir::Arg::Value(rhs)],
                    ret_used: false,
                }));
            }
        }
        let place = self.place(&kids[0])?;
        let target_ty = self.ty_of(&kids[0]);
        self.refuse_label_ternary_into_variant(&target_ty, &kids[1])?;
        let rhs = self.run_on_client_assigned(n, &target_ty, &kids[1]);
        let rhs = rhs.map_or_else(|| self.expr_into(&target_ty, &kids[1]), Ok)?;
        let rhs = self.tdd_fit(&kids[0], &target_ty, rhs);
        let op = sig_tokens(n).into_iter().find(|t| {
            matches!(
                t.kind(),
                SyntaxKind::Assign
                    | SyntaxKind::PlusAssign
                    | SyntaxKind::MinusAssign
                    | SyntaxKind::StarAssign
                    | SyntaxKind::SlashAssign
            )
        });
        let op_kind = op.map(|t| t.kind());
        if op_kind == Some(SyntaxKind::PlusAssign) && self.guid_plus_text_is_kept(&target_ty, &kids[1]) {
            return Ok(ir::Stmt::Expr(rhs));
        }
        let value = match op_kind {
            Some(SyntaxKind::PlusAssign) => {
                ir::Expr::Binary(ir::BinOp::Add, Box::new(ir::Expr::Load(place.clone())), Box::new(rhs))
            }
            Some(SyntaxKind::MinusAssign) => {
                ir::Expr::Binary(ir::BinOp::Sub, Box::new(ir::Expr::Load(place.clone())), Box::new(rhs))
            }
            Some(SyntaxKind::StarAssign) => {
                ir::Expr::Binary(ir::BinOp::Mul, Box::new(ir::Expr::Load(place.clone())), Box::new(rhs))
            }
            Some(SyntaxKind::SlashAssign) => {
                ir::Expr::Binary(ir::BinOp::Div, Box::new(ir::Expr::Load(place.clone())), Box::new(rhs))
            }
            _ => rhs,
        };
        // A `FieldRef.Value()` into a record's Text or Code field stays unconverted here: the field write turns a number into its Format text.
        let variant_into_text_field = matches!(place, ir::Place::Field(..))
            && matches!(target_ty, Ty::Text(_) | Ty::Code(_))
            // `FieldRef.Value()` is typed Unknown by the checker: its number goes into the field as its Format text
            // (corpus:"LT VarNum FieldRef"/TextField_FromFieldRefValue_Numbers), where a Variant holding
            // a number raises TypeConversion (corpus:"LT VarNum To Field"/TextField_FromVariantInteger_Result and siblings).
            && matches!(self.ty_ref(&kids[1]), Ty::Unknown)
            && matches!(op_kind, Some(SyntaxKind::Assign) | None);
        // A Variant holding an Integer or a Date assigned to a Text variable raises TypeConversion (corpus
        // corpus:"LT VaT Compare"/Concat_After_Conversion, af117 and af121); the conversion into a field, a parameter
        // or a returned value is another path (corpus:"LT VarNum To Field"; assumption date-to-text-is-format).
        let variant_into_text_variable = matches!(
            place,
            ir::Place::Local(_) | ir::Place::Global(_) | ir::Place::BaseGlobal(_) | ir::Place::ExtGlobal(..)
        ) && matches!(target_ty, Ty::Text(_) | Ty::Code(_))
            && matches!(self.ty_ref(&kids[1]), Ty::Variant)
            && matches!(op_kind, Some(SyntaxKind::Assign) | None)
            && matches!(&value, ir::Expr::Load(p) if matches!(p, ir::Place::Local(_) | ir::Place::Global(_) | ir::Place::BaseGlobal(_) | ir::Place::ExtGlobal(..)));
        if variant_into_text_variable {
            let ir::Expr::Load(src_place) = value.clone() else {
                unreachable!()
            };
            let cond = variant_into_text_guard(&src_place, &target_ty)?;
            let converted = self.convert_assigned(&target_ty, self.ty_ref(&kids[1]), value)?;
            let raises = super::conv_matrix::variant_raises(src_place, matches!(target_ty, Ty::Code(_)))?;
            let guarded = ir::Expr::Ternary(Box::new(cond), Box::new(raises), Box::new(converted));
            return Ok(ir::Stmt::Assign(place, guarded));
        }
        // A Variant variable holding an Integer, a BigInteger or a Decimal assigned to a Text or Code field raises the same
        // TypeConversion as into a variable (corpus:"LT VarNum To Field"/TextField_FromVariantInteger_Result,
        // _BigInteger_, _Decimal_, CodeField_FromVariantNumbers_Result, TextField_FromVariantNumber_TooLong); a call result such as
        // `FieldRef.Value()` converts to its Format text (corpus:"LT VarNum FieldRef"/TextField_FromFieldRefValue_Numbers).
        // Other contents of the Variant keep the unconverted path.
        if matches!(place, ir::Place::Field(..))
            && matches!(target_ty, Ty::Text(_) | Ty::Code(_))
            && matches!(op_kind, Some(SyntaxKind::Assign) | None)
            && matches!(self.ty_ref(&kids[1]), Ty::Variant)
            && matches!(&value, ir::Expr::Load(p) if matches!(p, ir::Place::Local(_) | ir::Place::Global(_) | ir::Place::BaseGlobal(_) | ir::Place::ExtGlobal(..)))
        {
            let ir::Expr::Load(src_place) = value.clone() else {
                unreachable!()
            };
            let is = |id: &str| -> L<ir::Expr> {
                Ok(ir::Expr::Builtin {
                    id: super::call::builtin_id(id)?,
                    receiver: Some(Box::new(ir::Arg::Ref(src_place.clone()))),
                    args: Vec::new(),
                    ret_used: true,
                })
            };
            let or = |a: ir::Expr, b: ir::Expr| ir::Expr::Binary(ir::BinOp::Or, Box::new(a), Box::new(b));
            let cond = or(
                or(
                    or(is("Variant.IsInteger#1")?, is("Variant.IsBigInteger#1")?),
                    is("Variant.IsDecimal#1")?,
                ),
                // An Enum or Option in a Variant raises too (corpus:"LT VarNum Enum Option": `text field`, `code field`).
                // A Date as well, as into a Text parameter (reports/request-page/P147DateToText.al:89-105).
                or(is("Variant.IsOption#1")?, is("Variant.IsDate#1")?),
            );
            let raises = super::conv_matrix::variant_raises(src_place, matches!(target_ty, Ty::Code(_)))?;
            let guarded = ir::Expr::Ternary(Box::new(cond), Box::new(raises), Box::new(value));
            return Ok(ir::Stmt::Assign(place, guarded));
        }
        // `B := A` of two interface variables raises when A holds no implementation (corpus:"LT OjT Interface Basics"/Uninitialized_AssignedFromUninitialized). A Variant into an Integer raises TypeConversion:Overflow for a BigInteger or Duration beyond its range
        // (corpus:"LT VaT Convert Errors"/BigIntegerVariant_To_Integer; corpus:"LT P85 Duration Convert"/Duration_Via_Variant).
        if matches!(op_kind, Some(SyntaxKind::Assign) | None) && !variant_into_text_field {
            let checked = match (&target_ty, self.ty_ref(&kids[1])) {
                (Ty::Object(ObjKind::Interface, _), Ty::Object(ObjKind::Interface, _)) => {
                    Some("Interface.AssertAssigned#1")
                }
                (Ty::Integer, Ty::Variant) => Some("Variant.IntoInteger#1"),
                // A Variant into an Option variable or field: a BigInteger beyond Integer raises TypeConversion:Overflow
                // (corpus:"LT BigInt To Option"/QO_Variant_ToOptionVariable, corpus:"LT BigInt To Option"/QO_Variant_ToOptionField_Assign QO_Variant_ToOptionVariable,
                // QO_Variant_ToOptionField_Assign); the value then converts as any value does.
                (Ty::Option(_), Ty::Variant) => Some("Variant.IntoOption#1"),
                _ => None,
            };
            if let Some(id) = checked {
                let value = match id {
                    "Interface.AssertAssigned#1" => self.convert_to(&target_ty, self.ty_ref(&kids[1]), value)?,
                    "Variant.IntoOption#1" => {
                        let checked = ir::Expr::Builtin {
                            id: super::call::builtin_id(id)?,
                            receiver: None,
                            args: vec![ir::Arg::Value(value)],
                            ret_used: true,
                        };
                        let value = self.convert_assigned(&target_ty, &Ty::Variant, checked)?;
                        return Ok(ir::Stmt::Assign(place, value));
                    }
                    _ => self.variant_into_assigned(&target_ty, value)?,
                };
                return Ok(ir::Stmt::Assign(
                    place,
                    ir::Expr::Builtin {
                        id: super::call::builtin_id(id)?,
                        receiver: None,
                        args: vec![ir::Arg::Value(value)],
                        ret_used: true,
                    },
                ));
            }
        }
        if let Some(text_constant) = self.text_constant_assigned(op_kind, kids, &target_ty, &value)? {
            return Ok(ir::Stmt::Assign(place, text_constant));
        }
        // A Byte assigned to a character of a Text or Code goes in unconverted: the runtime maps a byte from 0x80 up to the
        // character Format shows for it (corpus:"LT Byte Format"/Show, `Interp::write_char`).
        let byte_into_text_char = matches!(op_kind, Some(SyntaxKind::Assign) | None)
            && matches!(self.ty_ref(&kids[1]), Ty::Byte)
            && kids[0].kind() == SyntaxKind::IndexExpr
            && kids[0]
                .children()
                .next()
                .is_some_and(|b| matches!(self.ty_ref(&b), Ty::Text(_) | Ty::Code(_)));
        let value = match op_kind {
            _ if variant_into_text_field || byte_into_text_char => value,
            Some(SyntaxKind::Assign) | None => self.converted_assigned(&place, &target_ty, &kids[1], value)?,
            Some(_) => self.compound_value(&place, &target_ty, value)?,
        };
        let value = self.guard_var_dotnet_param(&place, &target_ty, value);
        if let Some((l, flag)) = self.qcp_ret {
            if place == ir::Place::Local(l) {
                // An assignment to the named return value of an OnQueryClosePage notes that it has one.
                return Ok(ir::Stmt::If(
                    ir::Expr::Const(ir::Const::Boolean(true)),
                    vec![
                        ir::Stmt::Assign(place, value),
                        ir::Stmt::Assign(ir::Place::Local(flag), ir::Expr::Const(ir::Const::Boolean(true))),
                    ],
                    Vec::new(),
                ));
            }
        }
        Ok(ir::Stmt::Assign(place, value))
    }

    pub(crate) fn case(&mut self, kids: &[SyntaxNode]) -> L<ir::Stmt> {
        let scrutinee = self.operand(&kids[0], ir::OperandUse::Value)?;
        // A text literal label of a Code selector is converted to the selector's Code: `'abc'` matches the Code `ABC` before the
        // label `'ABC'` does, and a label longer than the Code raises StringLengthExceeded with its text in upper case
        // (corpus:"Test Case Contracts"/BN_Case_CodeSelectorAndLabels, BN_Case_CodeSelectorAndLabels). A Text selector compares by case (corpus:"Test Case Contracts"/BN_Case_CodeSelectorAndLabels).
        // A Text variable label and the bounds of a range (text literals or Text variables) are converted the same way
        // (corpus:"Test Case Contracts"/PYC_Case_CodeSelector_VariableAndRangeLabels, PYC_Case_CodeSelector_VariableAndRangeLabels). A Code label whose length can
        // exceed the selector's is not pinned and is refused; other labels keep the plain comparison.
        let code_selector = match self.ty_of(&kids[0]) {
            t @ Ty::Code(_) => Some(t),
            _ => None,
        };
        let selector = self.ty_of(&kids[0]);
        let mut branches = Vec::new();
        let mut otherwise = Vec::new();
        for k in &kids[1..] {
            match k.kind() {
                SyntaxKind::CaseBranch => {
                    let parts: Vec<SyntaxNode> = k.children().collect();
                    let mut labels = Vec::new();
                    let mut body = Vec::new();
                    for p in &parts {
                        if is_stmt(p.kind()) {
                            body.extend(self.stmt(p));
                        } else if let Some(label) =
                            self.matrix_set_elem(al_builtins::conv::Family::CmpCase, &selector, p)?
                        {
                            labels.push(label);
                        } else if let Some(code) = &code_selector {
                            labels.push(self.code_case_label(code, p)?);
                        } else {
                            labels.push(self.set_elem(p)?);
                        }
                    }
                    branches.push((labels, body));
                }
                SyntaxKind::CaseElse => otherwise = self.stmts_of(k),
                _ => {}
            }
        }
        // `case <Variant> of <label>:` raises when the first label is compared, whatever the Variant holds and whatever the label is
        // (corpus:"LT VUE Tests": Unassigned_Variant_CaseMatches, EnumZero_, EnumOne_, IntegerZero_,
        // ClearedVariant_CaseMatches, Unassigned_Variant_CaseMatches_InsideProcedure). The scrutinee is evaluated first. The corpus asserts the text only (GetLastErrorText),
        // so the error code is left empty.
        if matches!(self.ty_of(&kids[0]), Ty::Variant) && branches.iter().any(|(labels, _)| !labels.is_empty()) {
            return Ok(ir::Stmt::Case {
                scrutinee,
                branches: vec![(
                    vec![ir::SetElem::One(ir::Expr::Fail {
                        message: "Unable to compare operands of type NavVariant with NavVariant.".into(),
                        code: String::new(),
                    })],
                    Vec::new(),
                )],
                otherwise: Vec::new(),
            });
        }
        Ok(ir::Stmt::Case {
            scrutinee,
            branches,
            otherwise,
        })
    }

    /// One label of a `case` with a Code selector (see `case`).
    fn code_case_label(&mut self, code: &Ty, n: &SyntaxNode) -> L<ir::SetElem> {
        let bound = |this: &mut Self, c: &SyntaxNode| -> L<ir::Expr> {
            let e = this.expr(c)?;
            if super::expr::is_string_literal(c) {
                return this.convert_to(code, &Ty::Text(None), e);
            }
            match (this.ty_of(c), code) {
                (t @ Ty::Text(_), _) => this.convert_to(code, &t, e),
                (Ty::Code(Some(n)), Ty::Code(Some(m))) if n <= *m => Ok(e),
                (Ty::Code(_), Ty::Code(None)) => Ok(e),
                // A longer Code label is converted to the selector's Code as a Text label is: a value that fits compares as it is,
                // a longer one raises StringLengthExceeded when the label is reached (al-runner issue 6491; corpus writer Y20,
                // corpus:"LT Y20 Case Code Label"/Y20_Case_CodeSelector_LongerCodeVariableLabels).
                (t @ Ty::Code(_), Ty::Code(Some(_))) => this.convert_to(code, &t, e),
                (t @ Ty::Code(_), _) => Err(format!(
                    "a case label of type {t} with a selector of type {code}: whether the label is converted to the selector's length is not pinned"
                )),
                _ => Ok(e),
            }
        };
        if n.kind() != SyntaxKind::RangeExpr {
            return Ok(ir::SetElem::One(bound(self, n)?));
        }
        let dotdot = sig_tokens(n)
            .into_iter()
            .find(|t| t.kind() == SyntaxKind::DotDot)
            .expect("range has ..")
            .text_range()
            .start();
        let mut lo = None;
        let mut hi = None;
        for c in n.children() {
            let e = bound(self, &c)?;
            if c.text_range().start() < dotdot {
                lo = Some(e);
            } else {
                hi = Some(e);
            }
        }
        Ok(ir::SetElem::Range(lo, hi))
    }

    pub(crate) fn set_elem(&mut self, n: &SyntaxNode) -> L<ir::SetElem> {
        if n.kind() != SyntaxKind::RangeExpr {
            return Ok(ir::SetElem::One(self.expr(n)?));
        }
        let dotdot = sig_tokens(n)
            .into_iter()
            .find(|t| t.kind() == SyntaxKind::DotDot)
            .expect("range has ..")
            .text_range()
            .start();
        let mut lo = None;
        let mut hi = None;
        for c in n.children() {
            let e = self.expr(&c)?;
            if c.text_range().start() < dotdot {
                lo = Some(e);
            } else {
                hi = Some(e);
            }
        }
        Ok(ir::SetElem::Range(lo, hi))
    }

    /// The argument for a `var` parameter: the variable it names. Base Application passes the implicit
    /// `CurrFieldNo` to event publishers that declare `var CallingFieldNo: Integer` (`Sales Header`,
    /// `OnBeforeShouldSearchForCustomerByName`). `CurrFieldNo` is no variable: in a call statement the callee gets a
    /// local that holds its value, and what it assigns comes back to `CurrFieldNo` after the call (record/curr-field-no/
    /// corpus:"LT P170 Curr Var"/P170_CurrFieldNo_PassedToVarParameter_CalleeAssigns, corpus:"LT P170 Curr Var"/P170_CurrFieldNo_PassedToVarParameter_InValidate). In a call inside an expression it is refused.
    pub(crate) fn by_var_arg(&mut self, a: &SyntaxNode) -> L<ir::Arg> {
        // `this` in a report, passed to a `var` parameter of the report's type: the parameter holds the running
        // report (see `expr` for the assumption).
        if a.kind() == SyntaxKind::NameRef
            && crate::check::is_this_keyword(a)
            && self.ws.objects[self.oi].kind == ObjKind::Report
        {
            return Ok(ir::Arg::Value(self.expr(a)?));
        }
        if self.bare_this_of_record(a) {
            return Err("`this` of a table passed to a `var` parameter (not pinned)".into());
        }
        match self.place(a) {
            Ok(p) => Ok(ir::Arg::Ref(p)),
            Err(_) if a.kind() == SyntaxKind::NameRef && a.text_string().trim().eq_ignore_ascii_case("CurrFieldNo") => {
                let rec = self
                    .rec_slot
                    .ok_or("CurrFieldNo outside code that has an implicit Rec")?;
                let Some(args) = self.curr_field_args.as_mut() else {
                    return Err(
                        "CurrFieldNo passed to a var parameter of a call inside an expression is not lowered (the write-back is pinned for a call statement only)"
                            .into(),
                    );
                };
                let tmp = self.hidden_base + self.hidden_locals.len();
                args.push((tmp, rec));
                self.hidden_locals.push(ir::Slot::new("__currfieldno", RtType::Integer));
                Ok(ir::Arg::Ref(ir::Place::Local(tmp)))
            }
            Err(e) => Err(e),
        }
    }

    /// Why a use of the variable `name` is refused for an attribute of its declaration: `[RunOnClient]` (BC raises
    /// DotNetFromAlNotSupported, corpus:"LT AC Dn RunOnClient"/AC_DnRunOnClient_GlobalVariable) and `[WithEvents]` (the
    /// `trigger Variable::Event` handlers run when the object raises the event, corpus:"LT AC Dn WithEvents"/AC_DnWithEvents_DisposedEvent, corpus:"LT AC Dn SuppressDispose"/AC_DnSuppressDispose_Default) are not
    /// implemented, and running the variable without them would be silently wrong. The WithEvents variables `with_events::marker`
    /// accepts (a Timer, an AzureML variable of a codeunit with no trigger for it) are not refused here.
    pub(crate) fn var_attr_refusal(&self, name: &str, local: bool) -> Option<String> {
        let attrs = if local {
            self.local_var_attrs.get(name)
        } else {
            self.global_var_attrs.get(name)
        }?;
        attrs.iter().find_map(|a| match a.as_str() {
            "runonclient" => Some(format!(
                "variable `{name}` has the attribute RunOnClient, which is not supported"
            )),
            "withevents" => Some(format!(
                "variable `{name}` has the attribute WithEvents: its event triggers are not supported"
            )),
            _ => None,
        })
    }

    pub(crate) fn place(&mut self, n: &SyntaxNode) -> L<ir::Place> {
        match n.kind() {
            SyntaxKind::ParenExpr => self.place(&n.children().next().ok_or("empty parentheses")?),
            SyntaxKind::IndexExpr => {
                let kids: Vec<SyntaxNode> = n.children().collect();
                // `A[x] [y]` on a multi-dimensional array is `A[x, y]`: the chain becomes one index (types/arrays/
                // corpus:"LT P168 Chained Array Index"/P168_Chained_TwoDimensions_ReadWrite, P168_Chained_ThreeDimensionsAndText).
                if kids[0].kind() == SyntaxKind::IndexExpr && matches!(self.ty_ref(&kids[0]), Ty::Array(..)) {
                    if let ir::Place::Index(root, mut idx) = self.place(&kids[0])? {
                        for k in &kids[1..] {
                            idx.push(self.expr(k)?);
                        }
                        return Ok(ir::Place::Index(root, idx));
                    }
                }
                let base = self.place(&kids[0])?;
                let idx = kids[1..].iter().map(|k| self.expr(k)).collect::<L<Vec<_>>>()?;
                Ok(ir::Place::Index(Box::new(base), idx))
            }
            _ => match self.res(n) {
                Some(Res::MovedStubField { stub, id }) => Err(moved_stub::moved_stub_field_refusal(self.ws, *stub, *id)),
                Some(Res::TddStub(site)) if site.kind != crate::check::tdd::TddKind::Proc => {
                    Err(crate::check::tdd_decl::site_reason(site))
                }
                Some(Res::Local(name)) if self.var_attr_refusal(name, true).is_some() => {
                    let why = self.var_attr_refusal(name, true).unwrap_or_default();
                    self.run_refusals.insert(why.clone());
                    Err(why)
                }
                Some(Res::Global(name)) if !self.in_request_page && self.var_attr_refusal(name, false).is_some() => {
                    let why = self.var_attr_refusal(name, false).unwrap_or_default();
                    self.run_refusals.insert(why.clone());
                    Err(why)
                }
                // A WithEvents Timer whose one trigger is Elapsed (`with_events::marker`): only the uses the probe made.
                Some(Res::Global(name))
                    if !self.in_request_page
                        && self
                            .global_var_attrs
                            .get(name)
                            .is_some_and(|a| a.iter().any(|a| a == super::with_events::WITH_EVENTS_TIMER_ELAPSED)) =>
                {
                    let name = name.clone();
                    self.with_events_timer_use(n, &name)?;
                    self.globals
                        .get(&name)
                        .map(|i| ir::Place::Global(*i))
                        .ok_or_else(|| format!("implicit variable `{name}` is not lowered yet"))
                }
                // An AzureML WithEvents variable with no trigger (`with_events::marker`): only the uses codeunit 2001 makes.
                Some(Res::Global(name))
                    if !self.in_request_page
                        && self
                            .global_var_attrs
                            .get(name)
                            .is_some_and(|a| a.iter().any(|a| a == super::with_events::WITH_EVENTS_NO_TRIGGER)) =>
                {
                    let name = name.clone();
                    self.with_events_no_trigger_use(n, &name)?;
                    self.globals
                        .get(&name)
                        .map(|i| ir::Place::Global(*i))
                        .ok_or_else(|| format!("implicit variable `{name}` is not lowered yet"))
                }
                // The request page's Rec in OnInitReport: reading it raises (corpus:"LT Y Request Page Tests"/RS_RequestPageRec_ReadInOnInitReport_Raises,
                // RS_RequestPageRec_ReadInOnInitReport_Raises; report 88566 in corpus:report:"LT RS RP Rec In Init"). xRec is not pinned.
                Some(Res::Global(name))
                    if self.in_report_init_with_rec.is_some() && (name == "rec" || name == "xrec") =>
                {
                    let id = self.in_report_init_with_rec.unwrap_or_default();
                    if name == "xrec" {
                        let why = "the request page's xRec in OnInitReport (not pinned)".to_string();
                        self.run_refusals.insert(why.clone());
                        return Err(why);
                    }
                    let why = format!("the request page's Rec in OnInitReport of report {id}");
                    self.run_failures.insert(
                        why.clone(),
                        (
                            format!("You cannot call the RequestPage from the OnInitReport Trigger in Report ID \"{id}\" because the RequestPage is not yet initialized."),
                            "ReportRequestPageNotInitialized".into(),
                        ),
                    );
                    Err(why)
                }
                Some(Res::Local(name)) => self
                    .locals
                    .get(name)
                    .map(|i| ir::Place::Local(*i))
                    .ok_or_else(|| format!("local `{name}`")),
                // An extension variable named like a base variable is its own (corpus
                // the file header of corpus:"Probe Page Ext Base Access", Shadow).
                Some(Res::Global(name)) if name == "rec" && self.declared_rec_slot.is_some() => self.declared_rec_place(n),
                Some(Res::Global(name)) => self
                    .in_request_page
                    .then(|| self.request_page_globals.get(name))
                    .flatten()
                    .or_else(|| self.globals.get(name))
                    .map(|i| ir::Place::Global(*i))
                    .ok_or_else(|| format!("implicit variable `{name}` is not lowered yet")),
                // `CurrPage.<protected var> := ...` (or passed by var) in a page extension: alc compiles it, but in corpus writer UP's
                // probe real BC failed to open the page (al-runner issue 6219; not pinned, a check on Windows is queued).
                Some(Res::BaseGlobal(_)) if n.kind() == SyntaxKind::MemberExpr => Err(format!(
                    "`{}` written in a page extension (an assignment or a var argument through CurrPage): real BC's behavior is not pinned; assign the variable by its plain name",
                    n.text_string().trim()
                )),
                Some(Res::BaseGlobal(name)) => {
                    let name = name.clone();
                    let (slot, _, _) = self.base_var(&name)?;
                    Ok(ir::Place::BaseGlobal(slot))
                }
                Some(Res::ExtGlobal { ext, name }) => {
                    let (ext, name) = (*ext, name.clone());
                    let slot = self.ext_var(ext, &name)?;
                    Ok(ir::Place::ExtGlobal(ext, slot))
                }
                // `Other.<protected var> := ...` (or passed by var) in a table extension. Declared in another app it writes Other's
                // variable (corpus PR 1126, branch al-runtime-rs-staging-r6983, corpus:"TBL ProtVar Cross App"
                // ProtVar_OtherRecordVariable_MemberForm_OtherApp, ProtVar_SalesLineStatusCheckSuspended_MemberForm; al-runner
                // issue 6984). Declared in the same app, alc compiles it but real BC fails to compile the extension's C# (CS0131;
                // corpus:"TBL ProtVar Cross App", the comments at tables 95533 and 95535), so it is refused.
                Some(Res::RecGlobal { object, name }) => {
                    let (object, name) = (*object, name.clone());
                    if self.ws.objects[object].app == self.ws.objects[self.oi].app {
                        return Err(format!(
                            "`{}` written through another record variable, for a protected variable declared in the same app: real BC fails to compile the extension's C# (CS0131)",
                            n.text_string().trim()
                        ));
                    }
                    self.rec_global_place(n, object, &name)
                }
                Some(Res::Field { table, id }) => {
                    let (table, id) = (*table, *id);
                    // A temporary record of a platform table is an ordinary temporary table: the
                    // columns the platform provider pins do not matter (record/
                    // corpus:"Probe Platform Tables Writable"/TemporaryPlatformTables_AreOrdinaryTemporaryTables).
                    let temporary = n.kind() == SyntaxKind::MemberExpr
                        && n.children()
                            .next()
                            .is_some_and(|b| matches!(self.ty_ref(&b), Ty::Record { temporary: true, .. }));
                    if temporary {
                        self.field_pos(table, id).ok_or_else(|| "field position".to_string())?;
                    } else {
                        self.readable_field_pos(table, id)?;
                        self.coverage_test_id_read(n, table, id)?;
                        self.coverage_lookup_method_id_read(n, table, id)?;
                    }
                    let field = self.field_ref(table, id);
                    let base = match n.kind() {
                        // `this.Field` in a table or table extension is the field of the current record, as the bare
                        // name is (corpus:table:"LT PnF This Row"/ViaThisField; al-runner issue 6211).
                        SyntaxKind::MemberExpr if self.this_is_current_record(n) => self.implicit_rec(n)?,
                        SyntaxKind::MemberExpr => self.place(&n.children().next().ok_or("member base")?)?,
                        _ => self.implicit_rec(n)?,
                    };
                    Ok(ir::Place::Field(Box::new(base), field))
                }
                _ if n.kind() == SyntaxKind::NameRef && n.text_string().trim().eq_ignore_ascii_case("this") => Err(
                    "`this` passed by reference (`BindSubscription(this)`) is not lowered: no corpus test passes the running instance as an argument"
                        .into(),
                ),
                _ => Err(self
                    .base_member(n)
                    .or_else(|| self.control_add_in(n))
                    .or_else(|| self.bare_report_method_without_call(n))
                    .unwrap_or_else(|| format!("`{}` is not assignable", n.text()))),
            },
        }
    }
}

impl Lowerer<'_> {
    /// `Other.<protected var>` in a table extension as a place: the slot of the table's or the extension's variable on the
    /// record in `Other` (al-runner issue 6984; corpus PR 1126, corpus:"TBL ProtVar Cross App", read in the
    /// same app by ProtVar_OtherRecordVariable_MemberFormRead_SameAppTable and _SameAppSibling).
    pub(crate) fn rec_global_place(&mut self, n: &SyntaxNode, object: usize, name: &str) -> L<ir::Place> {
        let slot = if self.ws.objects[object].kind == ObjKind::Table {
            let (slot, _, label) = self.base_var(name)?;
            if label.is_some() {
                return Err(format!(
                    "`{name}`, a Label of the table, through another record variable (not pinned)"
                ));
            }
            slot
        } else {
            self.ext_var(object, name)?
        };
        let base = self.place(&n.children().next().ok_or("member base")?)?;
        Ok(ir::Place::RecGlobal(Box::new(base), object, slot))
    }
}

/// `ir::Routine::signature`.
fn signature(r: &ast::Routine) -> al_builtins::native::Signature {
    use al_builtins::native::{DeclaredParameter, Signature};
    if r.is_trigger() || r.is_local() {
        return Signature::Other;
    }
    let mut params = r.params();
    let Some(one) = params.next() else {
        return Signature::NoParameter;
    };
    let (Some(ty), None) = (one.type_ref(), params.next()) else {
        return Signature::Other;
    };
    let array = ty.type_name().eq_ignore_ascii_case("array");
    let element = if array { ty.type_args().into_iter().next() } else { None };
    Signature::One(DeclaredParameter {
        type_name: element.unwrap_or(ty).type_name(),
        array,
    })
}

/// A call as a statement: its result is not used.
pub(super) fn unused_result(e: ir::Expr) -> ir::Stmt {
    match e {
        ir::Expr::Builtin { id, receiver, args, .. } => ir::Stmt::Expr(ir::Expr::Builtin {
            id,
            receiver,
            args,
            ret_used: false,
        }),
        ir::Expr::Call {
            object,
            routine,
            instance,
            args,
            ..
        } => ir::Stmt::Expr(ir::Expr::Call {
            object,
            routine,
            instance,
            args,
            try_call: false,
        }),
        e => ir::Stmt::Expr(e),
    }
}

/// The name after the last dot of a member expression.
fn member_ident(n: &SyntaxNode) -> Option<String> {
    let text = n.text_string();
    let last = text.rsplit('.').next()?.trim().trim_matches('"');
    (!last.is_empty()).then(|| last.to_string())
}

/// `body` with `guard` in front of every `exit` that gives no value (the named return value of an OnQueryClosePage).
fn guard_exits(body: Vec<ir::Stmt>, guard: &[ir::Stmt]) -> Vec<ir::Stmt> {
    use ir::Stmt as S;
    let mut out = Vec::with_capacity(body.len());
    for s in body {
        match s {
            S::Exit(None) => {
                out.extend(guard.iter().cloned());
                out.push(S::Exit(None));
            }
            S::If(c, a, b) => out.push(S::If(c, guard_exits(a, guard), guard_exits(b, guard))),
            S::While(c, b) => out.push(S::While(c, guard_exits(b, guard))),
            S::Repeat(b, c) => out.push(S::Repeat(guard_exits(b, guard), c)),
            S::AssertError(b) => out.push(S::AssertError(guard_exits(b, guard))),
            S::For {
                var,
                from,
                to,
                down,
                body,
            } => out.push(S::For {
                var,
                from,
                to,
                down,
                body: guard_exits(body, guard),
            }),
            S::Foreach { var, collection, body } => out.push(S::Foreach {
                var,
                collection,
                body: guard_exits(body, guard),
            }),
            S::Case {
                scrutinee,
                branches,
                otherwise,
            } => out.push(S::Case {
                scrutinee,
                branches: branches.into_iter().map(|(e, b)| (e, guard_exits(b, guard))).collect(),
                otherwise: guard_exits(otherwise, guard),
            }),
            other => out.push(other),
        }
    }
    out
}

/// `if <cond> then continue else <stmt>`, the then branch a bare `continue` or a block with a `continue` of its own.
fn continue_else(n: &SyntaxNode) -> bool {
    if n.kind() != SyntaxKind::IfStmt {
        return false;
    }
    let Some(else_at) = sig_tokens(n)
        .iter()
        .find(|t| t.text().eq_ignore_ascii_case("else"))
        .map(|t| t.text_range().start())
    else {
        return false;
    };
    n.children()
        .skip(1)
        .filter(|k| k.text_range().start() < else_at)
        .any(|k| match k.kind() {
            SyntaxKind::ContinueStmt => true,
            SyntaxKind::Block => k.children().any(|c| c.kind() == SyntaxKind::ContinueStmt),
            _ => false,
        })
}

impl Lowerer<'_> {
    /// The calls `<receiver>.CreateInStream(<name>, ...)` of a routine body (calls in the syntax tree, so comments and
    /// strings never match) with `<name>` resolving to one of `handed` (an InStream the caller gets back), the receiver a
    /// Blob or the Temp Blob codeunit and its root name resolving to one of `locals` (a variable of the routine's own `var`
    /// section). Pinned (corpus:"LT DC InStream Scope"): the call is the last statement of the body, the
    /// receiver is a local `Codeunit "Temp Blob"` (corpus:"LT DC InStream Scope"/FromTempBlob, corpus:"LT DC InStream Scope"/FromTempBlobVar, corpus:"LT DC InStream Scope"/Item60_InStreamFromLocalTempRecord, corpus:"LT DC InStream Scope"/ViaLocalSource, corpus:"LT DC InStream Scope"/RH_VarInStreamFromOtherCodeunitLocalTempBlob) or the Blob field of a local `temporary` record
    /// (corpus:"LT DC InStream Scope"/FromTempRecord, corpus:"LT DC InStream Scope"/FromTenantMedia), and the body uses the local only as the root of a member (`TempBlob.CreateOutStream`, `TempRec.Id := 1`).
    /// Those read as empty after the call; any other such call is refused when it runs.
    fn stream_of_a_local_handed_back(
        &self,
        body: &SyntaxNode,
        handed: &[String],
        locals: &[String],
    ) -> Vec<(rowan::TextRange, StreamScope)> {
        let local_named = |n: &SyntaxNode, names: &[String]| match self.res(n) {
            Some(Res::Local(v)) => names.iter().any(|h| h.eq_ignore_ascii_case(v)),
            _ => false,
        };
        let last_call = body
            .children()
            .filter(|c| is_stmt(c.kind()))
            .last()
            .filter(|c| c.kind() == SyntaxKind::ExprStmt)
            .and_then(|c| c.children().next())
            .map(|c| c.text_range());
        let mut out = Vec::new();
        for call in al_syntax::ast::descendants_of_kind(body, SyntaxKind::CallExpr) {
            let mut kids = call.children();
            let (Some(callee), Some(args)) = (kids.next(), kids.find(|k| k.kind() == SyntaxKind::ArgList)) else {
                continue;
            };
            if callee.kind() != SyntaxKind::MemberExpr {
                continue;
            }
            let mut parts = callee.children();
            let (Some(recv), Some(member)) = (parts.next(), parts.next()) else {
                continue;
            };
            if !member.text_string().trim().eq_ignore_ascii_case("CreateInStream") {
                continue;
            }
            let Some(first) = args.children().next() else {
                continue;
            };
            if first.kind() != SyntaxKind::NameRef || !local_named(&first, handed) {
                continue;
            }
            let blob = matches!(self.ty_ref(&recv), Ty::Builtin(n) if n.eq_ignore_ascii_case("Blob"));
            let temp_blob = matches!(self.ty_ref(&recv), Ty::Object(ObjKind::Codeunit, n) if self.is_temp_blob(n));
            if !blob && !temp_blob {
                continue;
            }
            let mut root = recv.clone();
            while matches!(
                root.kind(),
                SyntaxKind::MemberExpr | SyntaxKind::IndexExpr | SyntaxKind::CallExpr | SyntaxKind::ParenExpr
            ) {
                match root.children().next() {
                    Some(c) => root = c,
                    None => break,
                }
            }
            if root.kind() != SyntaxKind::NameRef || !local_named(&root, locals) {
                continue;
            }
            let pinned_receiver = if temp_blob {
                recv.kind() == SyntaxKind::NameRef
            } else {
                recv.kind() == SyntaxKind::MemberExpr
                    && recv.children().next().is_some_and(|c| c == root)
                    && matches!(self.ty_ref(&root), Ty::Record { temporary: true, .. })
            };
            let Some(Res::Local(root_name)) = self.res(&root) else {
                continue;
            };
            let only_member_root = body
                .descendants()
                .filter(|n| n.kind() == SyntaxKind::NameRef)
                .filter(|n| matches!(self.res(n), Some(Res::Local(v)) if v.eq_ignore_ascii_case(root_name)))
                .all(|n| {
                    n.parent().is_some_and(|p| {
                        p.kind() == SyntaxKind::MemberExpr && p.children().next().is_some_and(|c| c == n)
                    })
                });
            let why = || {
                format!(
                    "an InStream handed back to the caller is created on the local variable `{}`: BC reads it as empty once \
                     the local is out of scope, the runtime keeps the bytes",
                    root.text_string().trim()
                )
            };
            let scope = if pinned_receiver && only_member_root && last_call == Some(call.text_range()) {
                StreamScope::Gone(first)
            } else if call.parent().is_some_and(|p| p.kind() == SyntaxKind::ExprStmt) {
                StreamScope::Refuse(why())
            } else {
                StreamScope::Static(why())
            };
            out.push((call.text_range(), scope));
        }
        out
    }

    /// Whether codeunit `name` is the System Application's Temp Blob (codeunit 4100).
    fn is_temp_blob(&self, name: &str) -> bool {
        self.resolve_obj(ObjKind::Codeunit, name).is_ok_and(|i| {
            let o = &self.ws.objects[i];
            o.id == Some(4100) && o.name.eq_ignore_ascii_case("Temp Blob")
        })
    }
}

/// The setter that `X.Member := v` calls on an Xml node type, if the member is a property alc lets code assign.
fn xml_property_setter(ty: &str, member: &str) -> Option<&'static str> {
    let m = member.to_ascii_lowercase();
    Some(match (ty, m.as_str()) {
        ("XmlAttribute", "value") => "XmlAttribute.Value#1",
        ("XmlText", "value") => "XmlText.Value#1",
        ("XmlCData", "value") => "XmlCData.Value#1",
        ("XmlComment", "value") => "XmlComment.Value#1",
        ("XmlDeclaration", "version") => "XmlDeclaration.Version#1",
        ("XmlDeclaration", "encoding") => "XmlDeclaration.Encoding#1",
        ("XmlDeclaration", "standalone") => "XmlDeclaration.Standalone#1",
        _ => return None,
    })
}

/// The condition under which a Variant read from `src_place` raises when it is assigned to a Text or Code variable of type
/// `target_ty`, and the `Nav<Type>` its error names (see the caller in `assign`).
fn variant_into_text_guard(src_place: &ir::Place, target_ty: &Ty) -> L<ir::Expr> {
    let is = |id: &str| -> L<ir::Expr> {
        Ok(ir::Expr::Builtin {
            id: super::call::builtin_id(id)?,
            receiver: Some(Box::new(ir::Arg::Ref(src_place.clone()))),
            args: Vec::new(),
            ret_used: true,
        })
    };
    // A Date, Time or DateTime in a Variant raises into a Text and a Code variable alike
    // (corpus:"LT P147 Date To Text"/QO_DateVariant_EachConversion, corpus:"LT P147 Date To Text"/QO_BlankDateVariant_EachConversion, corpus:"LT P147 Date To Text"/QO_ClosingDateVariant_EachConversion, corpus:"LT P147 Date To Text"/QO_TimeVariant_EachConversion, corpus:"LT P147 Date To Text"/QO_DateTimeVariant_EachConversion, QO_*Variant_EachConversion; the
    // NavCode text: corpus:"LT VarNum To Field"). Into a Code variable nothing else is settled.
    let or = |a: ir::Expr, b: ir::Expr| ir::Expr::Binary(ir::BinOp::Or, Box::new(a), Box::new(b));
    let dates = or(
        or(is("Variant.IsDate#1")?, is("Variant.IsTime#1")?),
        is("Variant.IsDateTime#1")?,
    );
    Ok(if matches!(target_ty, Ty::Code(_)) {
        dates
    } else {
        // An Enum or Option in a Variant raises too (corpus:"LT VarNum Enum Option": `text variable`), a Boolean as well
        // (types/variant/Y67VariantNumeric.al:288-317 Variant_Numbers_B `boolean true`).
        or(
            or(or(is("Variant.IsInteger#1")?, is("Variant.IsBoolean#1")?), dates),
            is("Variant.IsOption#1")?,
        )
    })
}

/// The publisher argument of an `[EventSubscriber]` as the name parts `Workspace::subscriber_publisher` takes, in exactly two
/// forms: `<Kind>::<name>` with the name plain or qualified (`Codeunit::"Name"`, `Codeunit::Ns."Name"`), and a bare object id
/// (`ObjectType::Table, 483`, the form 17 subscribers of Microsoft's apps write; one part, the digits, found by id as before
/// al-runner issue 8171). `None` for any other text.
fn subscriber_publisher_parts(text: &str) -> Option<Vec<String>> {
    let text = text.trim();
    if let Some((kind, name)) = text.split_once("::") {
        let kind = kind.trim();
        let is_ident = !kind.is_empty() && kind.chars().all(|c| c.is_ascii_alphanumeric() || c == '_');
        let parts = crate::members::name_parts(name.trim());
        return (is_ident && parts.iter().all(|p| !p.is_empty())).then_some(parts);
    }
    (text.bytes().all(|b| b.is_ascii_digit()) && text.parse::<u32>().is_ok()).then(|| vec![text.to_string()])
}

/// The `FieldRef.Value` writes of an `asserterror begin ... end` block run as `FieldRef.Value#1`: corpus PR 1984 measured the
/// bare statement (`asserterror FR0.Value(X);`, FvcIntegerIntoDateAssertError.al:48), and a block lowers to the same
/// statements, so only the id tells al-vm `fieldref_value_into::lone_write` the two forms apart
/// (`Lowerer::fieldref_local_value_id`). `FieldRef.ValueBoolean#1` stays: its answer does not depend on the error frame (al-vm
/// `typed_boolean_write`).
fn plain_fieldref_value_writes(body: &mut [ir::Stmt]) {
    use al_builtins::builtin_id::ids::FIELDREF_VALUE_1;
    for s in body.iter_mut() {
        if let ir::Stmt::Expr(ir::Expr::Builtin { id, .. }) = s
            && *id == al_builtins::builtin_id::ids::FIELDREF_VALUEINTEGER_1
        {
            *id = FIELDREF_VALUE_1;
        }
    }
}

/// Replaces each statement of `body`, the body of an `asserterror`, that leaves it by a refusal that is raised when the
/// statement runs (al-runner issue 8289, `ir::ASSERT_ERROR_LEAVE`): an `exit` without a value, or a `break` or `continue`
/// outside a loop of the body (`in_loop`: the statements are inside such a loop). A leave the run does not reach keeps main's
/// result. An `exit` with a value leaves only when its value raises nothing: the VM refuses it then (`op_assert`). A procedure
/// the body calls has its own exit.
fn refuse_assert_error_leaves(body: &mut [ir::Stmt], in_loop: bool) {
    use ir::Stmt;
    for s in body.iter_mut() {
        match s {
            Stmt::Exit(None) => *s = Stmt::Expr(ir::Expr::Refused(ir::ASSERT_ERROR_LEAVE.into())),
            Stmt::Break | Stmt::Continue if !in_loop => {
                *s = Stmt::Expr(ir::Expr::Refused(ir::ASSERT_ERROR_LEAVE.into()))
            }
            Stmt::If(_, a, b) => {
                refuse_assert_error_leaves(a, in_loop);
                refuse_assert_error_leaves(b, in_loop);
            }
            Stmt::Case {
                branches, otherwise, ..
            } => {
                for (_, b) in branches.iter_mut() {
                    refuse_assert_error_leaves(b, in_loop);
                }
                refuse_assert_error_leaves(otherwise, in_loop);
            }
            Stmt::AssertError(b) => refuse_assert_error_leaves(b, in_loop),
            Stmt::While(_, b) | Stmt::Repeat(b, _) | Stmt::For { body: b, .. } | Stmt::Foreach { body: b, .. } => {
                refuse_assert_error_leaves(b, true)
            }
            Stmt::Exit(Some(_))
            | Stmt::Break
            | Stmt::Continue
            | Stmt::Assign(..)
            | Stmt::Expr(_)
            | Stmt::Pos(_)
            | Stmt::Assume(_)
            | Stmt::TddMark(_) => {}
        }
    }
}

/// Adds assumption `a` to the marks of a statement frame, once.
fn mark_once(frame: Option<&mut Vec<al_builtins::assumptions::Assumption>>, a: al_builtins::assumptions::Assumption) {
    if let Some(frame) = frame.filter(|f| !f.contains(&a)) {
        frame.push(a);
    }
}
