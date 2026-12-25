//! Which implementation `Evaluate` (`System.Evaluate#1`) lowers to, chosen by its target.
//!
//! Which builtin `Evaluate` lowers to, by its target (an Option field with captions, a `var` Option
//! parameter declared without members or an element of a `var` array of them, an IsolationLevel variable, an Option variable, an Enum variable or field, a Date or Boolean variable, a
//! bounded Text or Code). Entry points: `evaluate_id`.
use super::*;

impl Lowerer<'_> {
    /// The builtin id `Evaluate(target, ...)` runs; `field_captions`: the target is an Option field whose captions
    /// `option_field_captions` found.
    /// `arity`: the number of arguments of the call.
    pub(super) fn evaluate_id(&self, target: Option<&SyntaxNode>, field_captions: bool, arity: usize) -> &'static str {
        let Some(a) = target else {
            return "System.Evaluate#1";
        };
        if field_captions {
            return "System.EvaluateOptionField#1";
        }
        if let Some(id) = self.memberless_var_option_parameter(a) {
            return id;
        }
        // An IsolationLevel variable of the routine's `var` section: the target carries its declared type, which the reader of the
        // numbers 5 to 10 measured on such a variable is gated on (al-builtins `option_text::field`,
        // corpus:"W4 Platform Option Tests"/IsolationLevel_OrdinalsByEvaluate, corpus:"W4 Platform Option Tests"/TryEvalIsolation, corpus:"W4 Platform Option Tests"/IsolationLevel_OrdinalsByEvaluate, two arguments). A global,
        // a parameter, an array element and a call with a format number keep the plain id.
        if arity == 2 && self.declared_isolation_level(a) && self.declared_local(a) {
            return "System.EvaluateIsolationLevelVariable#1";
        }
        // Evaluate into an Option variable: a variable has no OptionCaption, so a text that is neither an ordinal nor a
        // member name is a plain rejection (P86Eval.al:Eval Option, `Bet`, `-1`, `1,0`). A field may name a member by its
        // caption, which the value does not carry, so a field keeps the id that refuses it.
        // An element of an Option array variable reads as the variable does: an unknown name answers false and keeps the
        // element (corpus:"LT PnC Option Array"/OptionArray_Evaluate_And_Out_Of_Range, OptionArray_Evaluate_And_Out_Of_Range).
        let var = if a.kind() == SyntaxKind::IndexExpr {
            a.children().next()
        } else {
            Some(a.clone())
        };
        if matches!(self.ty_of(a), Ty::Option(_))
            && var.is_some_and(|v| matches!(self.res(&v), Some(Res::Local(_) | Res::Global(_))))
        {
            return "System.EvaluateVariableOption#1";
        }
        // A Date or DateTime local variable or parameter: the readers of corpus PR 1503 (al-builtins `evaluate::short_us_date`)
        // were measured on these targets only; a field, a global and an array element keep the plain id.
        if matches!(self.ty_of(a), Ty::Date | Ty::DateTime) && matches!(self.res(a), Some(Res::Local(_))) {
            return "System.EvaluateDateVariable#1";
        }
        // An Enum variable of the routine's `var` section, and an Enum record field named directly: the blank-text readers of
        // al-builtins `evaluate::enum_text` were measured on these targets only (corpus:"LT NB Evaluate",
        // corpus:"LT OBC Evaluate"/OBC_Enum_Last; al-runner issue 8356). A global, a parameter, a return value and
        // an array element keep the plain id.
        if matches!(self.ty_of(a), Ty::Enum(_)) {
            if self.declared_local(a) {
                return "System.EvaluateEnumVariable#1";
            }
            if matches!(self.res(a), Some(Res::Field { .. })) {
                return "System.EvaluateEnumField#1";
            }
        }
        // A Guid or a RecordId variable of the routine's `var` section or `var` parameter: the hex-group text of a Guid and the
        // table number of a RecordId were measured on these targets only (corpus PR 1863, EvaluateGuidHexGroups.al:15-50,
        // EvaluateRecordIdTableNumber.al:65-90; al-builtins `evaluate/guid_hex_groups.rs`, al-vm `recordid_table_name.rs`).
        // A field, a global, a value parameter, a return value and an array element keep the plain id.
        let guid_or_record_id = matches!(self.ty_of(a), Ty::Guid) || self.is_record_id(a);
        if guid_or_record_id && (self.declared_local(a) || self.var_parameter(a)) {
            return "System.EvaluateLocalVariable#1";
        }
        // A DateFormula variable of the routine's `var` section or `var` parameter: the texts of corpus:"LT GL Date Formula"/TryEvaluate
        // and corpus:"LT GL Date Formula"/TryEvaluate9 were measured on these targets only (al-builtins
        // `date_formula_language::EvaluateCall`). Every other target keeps the plain id.
        if matches!(self.ty_of(a), Ty::DateFormula) && (self.declared_local(a) || self.var_parameter(a)) {
            return "System.EvaluateDateFormulaVariable#1";
        }
        // A Boolean variable of the routine's `var` section or `var` parameter, without a format number: the texts of
        // corpus:"LT GL Boolean Words"/TryEvaluate and corpus:"LT GL Boolean Words"/TryEvaluateRaise were measured on these
        // targets only (al-builtins `filter_boolean_words::EvaluateCall`). Every other target keeps the plain id.
        if arity == 2 && matches!(self.ty_of(a), Ty::Boolean) && (self.declared_local(a) || self.var_parameter(a)) {
            return "System.EvaluateBooleanVariable#1";
        }
        // A number without a format number: the filter texts of al-builtins `evaluate/filter_text.rs` were measured on these
        // targets only.
        if arity == 2 && self.pinned_number_target(a) {
            return "System.EvaluateNumber#1";
        }
        if arity == 2 && self.probed_number_target(a) {
            return "System.EvaluateOtherNumber#1";
        }
        if matches!(self.ty_of(a), Ty::Text(Some(_)) | Ty::Code(Some(_))) {
            return "System.EvaluateBounded#1";
        }
        "System.Evaluate#1"
    }

    /// Whether `a` is typed RecordId.
    pub(super) fn is_record_id(&self, a: &SyntaxNode) -> bool {
        matches!(self.ty_of(a), Ty::Builtin(b) if b.eq_ignore_ascii_case("RecordId"))
    }

    /// `a` is a Decimal, Integer or BigInteger variable of the routine's `var` section or `var` parameter, or a Decimal field
    /// `R.F` of a Record that is one (corpus:"LT ECF Probe"/CellDec, corpus:"LT ECF Probe"/CellInt, corpus:"LT ECF Probe"/CellBig, corpus:"LT ECF Probe"/CellField and the `Try` procedures they
    /// call).
    fn pinned_number_target(&self, a: &SyntaxNode) -> bool {
        let own = |v: &SyntaxNode| self.declared_local(v) || self.var_parameter(v);
        match a.kind() {
            SyntaxKind::NameRef => matches!(self.ty_of(a), Ty::Decimal | Ty::Integer | Ty::BigInteger) && own(a),
            SyntaxKind::MemberExpr => {
                matches!(self.ty_of(a), Ty::Decimal)
                    && matches!(self.res(a), Some(Res::Field { .. }))
                    && a.children().next().is_some_and(|record| own(&record))
            }
            _ => false,
        }
    }

    /// `a` is a target only corpus PR 2740 measures the filter texts on (codeunit "LT ECF Probe" `Used` and `TryStatement`), a
    /// Decimal, Integer or BigInteger:
    /// - a parameter, a return value or a declared global;
    /// - an element of an array of the routine's `var` section, of a `var` parameter or of the declared globals;
    /// - a field of a record that is a local, a parameter or a declared global, or an element of such a record array;
    /// - in the code of a table, its own field: `Rec.F` or the bare name;
    /// - a FieldRef of the `var` section, a `var` parameter or a declared global (`into_field_ref` reads the type of its field).
    ///
    /// Every other expression keeps the plain id: `Rec` and a bare field name of any other object, `xRec`, the record of a data
    /// item or an XMLport element, a name a `with` supplies, a field of a function's result, a member of `this`.
    fn probed_number_target(&self, a: &SyntaxNode) -> bool {
        let own = |v: &SyntaxNode| self.declared_local(v) || self.var_parameter(v) || self.declared_global(v);
        let first = a.children().next();
        match (self.ty_of(a), a.kind()) {
            (Ty::Decimal | Ty::Integer | Ty::BigInteger, SyntaxKind::NameRef) => match self.res(a) {
                Some(Res::Local(_)) => true,
                Some(Res::Field { .. }) => self.own_field_of_table(a),
                _ => self.declared_global(a),
            },
            (Ty::Decimal | Ty::Integer | Ty::BigInteger, SyntaxKind::IndexExpr) => {
                first.is_some_and(|array| own(&array))
            }
            (Ty::Decimal | Ty::Integer | Ty::BigInteger, SyntaxKind::MemberExpr) => {
                matches!(self.res(a), Some(Res::Field { .. }))
                    && first.is_some_and(|record| match record.kind() {
                        SyntaxKind::NameRef => match self.res(&record) {
                            Some(Res::Local(n)) => self.locals.get(n).is_some_and(|&slot| Some(slot) != self.named_ret),
                            Some(Res::Global(n)) if n == "rec" && self.in_table_code() => true,
                            _ => self.declared_global(&record),
                        },
                        SyntaxKind::IndexExpr => record.children().next().is_some_and(|array| own(&array)),
                        _ => false,
                    })
            }
            (Ty::Builtin(b), SyntaxKind::NameRef) => b.eq_ignore_ascii_case("FieldRef") && own(a),
            _ => false,
        }
    }

    /// The code being lowered is that of a table (not of a table extension).
    fn in_table_code(&self) -> bool {
        self.ws.objects[self.oi].kind == ObjKind::Table
    }

    /// The bare field name `a` in the code of a table names a field of its own record, not one a `with` supplies.
    fn own_field_of_table(&self, a: &SyntaxNode) -> bool {
        let with = self
            .checked
            .resolutions
            .get(&key(self.file, a))
            .and_then(Res::with_stmt);
        self.in_table_code() && with.is_none()
    }

    /// `a` names a variable the object declares in its own `var` sections, not an implicit one (`Rec`, `xRec`, a data item).
    fn declared_global(&self, a: &SyntaxNode) -> bool {
        let Some(Res::Global(n)) = (a.kind() == SyntaxKind::NameRef).then(|| self.res(a)).flatten() else {
            return false;
        };
        let object = self.ws.object_ast(self.oi);
        !self.in_request_page
            && object
                .var_decls()
                .any(|v| v.names().iter().any(|name| name.eq_ignore_ascii_case(n)))
    }

    /// `a` names a variable of the routine's `var` section: a slot past the parameters that is not the named return value.
    fn declared_local(&self, a: &SyntaxNode) -> bool {
        let Some(Res::Local(n)) = (a.kind() == SyntaxKind::NameRef).then(|| self.res(a)).flatten() else {
            return false;
        };
        self.locals.get(n).is_some_and(|&slot| self.is_var_section_slot(slot))
    }

    /// `a` names a `var` parameter of the routine.
    fn var_parameter(&self, a: &SyntaxNode) -> bool {
        let Some(Res::Local(n)) = (a.kind() == SyntaxKind::NameRef).then(|| self.res(a)).flatten() else {
            return false;
        };
        self.locals
            .get(n)
            .is_some_and(|&slot| self.var_params.get(slot) == Some(&true))
    }

    /// The target is a `var` parameter declared `Option` without members, or an element of a `var` array parameter of such
    /// Options (`var_option_arg::memberless_var_option_param`): it reads the caller's members, the Evaluate natives of these ids
    /// read the text against them (al-builtins `evaluate::option_text`).
    fn memberless_var_option_parameter(&self, a: &SyntaxNode) -> Option<&'static str> {
        let id = match a.kind() {
            SyntaxKind::NameRef => "System.EvaluateMemberlessVarOption#1",
            SyntaxKind::IndexExpr => "System.EvaluateMemberlessVarOptionElement#1",
            _ => return None,
        };
        self.memberless_var_option_param(a).map(|_| id)
    }

    /// The extra arguments of an `Evaluate` (`id`, lowered to `emit_id`) into an Option field, appended to `out`. The text goes
    /// through `System.TranslatedText#1`, refused where a translation file could change the captions (ADR-053 step 1); the
    /// OptionCaption goes along as a fourth argument and where it comes from as a fifth (al-builtins `evaluate::option_captions`;
    /// none for a plain OptionCaption). A plain OptionCaption of a numbered table also takes the table and field numbers
    /// (fifth argument `TRANSLATABLE`): under the probe language the Evaluate reads the translated captions itself, and the text
    /// read gets a last `true` that leaves the text to it (al-builtins `evaluate::translated_caption`).
    pub(super) fn evaluate_option_field_args(
        &mut self,
        id: &str,
        emit_id: &str,
        args: &[SyntaxNode],
        option_captions: Option<(String, super::stmt::OptionCaptions)>,
        out: &mut Vec<ir::Arg>,
    ) -> L<()> {
        let mut numbers = None;
        if id == "System.Evaluate#1" && matches!(out.get(1), Some(ir::Arg::Value(_))) {
            if let Some(owner) = args.first().and_then(|a| self.option_caption_owner(a)) {
                let members = self.option_field_members(&args[0]).unwrap_or_default();
                if emit_id == "System.EvaluateOptionField#1"
                    && matches!(option_captions, Some((_, super::stmt::OptionCaptions::Caption)))
                {
                    numbers = owner.field.as_ref().map(|(t, f, _)| (*t, *f));
                }
                let placeholder = ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(0)));
                if let ir::Arg::Value(v) = std::mem::replace(&mut out[1], placeholder) {
                    let mut read = self.translated_option_text(v, owner, Some(&members))?;
                    if let (Some(_), ir::Expr::Builtin { args, .. }) = (numbers, &mut read) {
                        args.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Boolean(true))));
                    }
                    out[1] = ir::Arg::Value(read);
                }
            }
        }
        let (true, Some((captions, kind))) = (emit_id == "System.EvaluateOptionField#1", option_captions) else {
            return Ok(());
        };
        while out.len() < 3 {
            out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(0))));
        }
        out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Text(captions))));
        let int = |n: i32| ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(n)));
        use al_builtins::evaluate::option_captions as from;
        match (kind, numbers) {
            (super::stmt::OptionCaptions::Ml, _) => out.push(int(from::ML)),
            (super::stmt::OptionCaptions::None, _) => out.push(int(from::NONE)),
            (super::stmt::OptionCaptions::SameAsNames, _) => out.push(int(from::SAME_AS_NAMES)),
            (super::stmt::OptionCaptions::Caption, Some((table, field))) => {
                out.extend([int(from::TRANSLATABLE), int(table as i32), int(field as i32)]);
            }
            (super::stmt::OptionCaptions::Caption, None) => {}
        }
        Ok(())
    }
}
