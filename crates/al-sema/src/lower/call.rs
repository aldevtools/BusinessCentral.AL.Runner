//! Lowering of calls.
use super::option_field_variant::VariantPlace;
use super::*;
use al_syntax::ast::NodeText;

/// Whether `r` is the bare name `CurrPage`.
fn is_currpage_name(r: &SyntaxNode) -> bool {
    r.kind() == SyntaxKind::NameRef && r.text_string().trim().eq_ignore_ascii_case("CurrPage")
}

impl Lowerer<'_> {
    fn prepare_call_resolution(
        &mut self,
        node: &SyntaxNode,
        receiver: Option<&SyntaxNode>,
        args: &[SyntaxNode],
    ) -> L<Option<Res>> {
        let resolution = self.res(node).cloned();
        if let Some(Res::Builtin(id)) = &resolution {
            self.system_function_named_like_a_rec_field(node, receiver)?;
            self.coverage_test_id_call(id, receiver, args)?;
            self.moved_stub_method(id, receiver, args.len())?;
            let currpage = receiver.is_some_and(is_currpage_name);
            crate::own_named_page_methods::save_record_refusal(self.ws, self.oi, id, currpage, args.len())?;
        }
        self.own_named_caption(node, receiver, resolution.as_ref())?;
        Ok(resolution)
    }

    /// `own_named_caption` for `target`, the target of an assignment.
    pub(crate) fn own_named_caption_target(&mut self, target: &SyntaxNode) -> L<()> {
        let receiver = (target.kind() == SyntaxKind::MemberExpr)
            .then(|| target.first_child())
            .flatten();
        let res = self.res(target).cloned();
        self.own_named_caption(target, receiver.as_ref(), res.as_ref())
    }

    /// `Caption` on a page that declares procedures named Caption: runs where BC 29.0 was measured, through the
    /// assumption, and refuses elsewhere (`own_named_page_methods::caption_gate`). `node` is the call, or the member or
    /// name read or assigned.
    fn own_named_caption(
        &mut self,
        node: &SyntaxNode,
        receiver: Option<&SyntaxNode>,
        resolution: Option<&Res>,
    ) -> L<()> {
        use crate::own_named_page_methods::{CaptionGate, CaptionReceiver, caption_gate, request_page_caption_refusal};
        let callee = match node.kind() {
            SyntaxKind::CallExpr => node.first_child().ok_or("callee")?,
            _ => node.clone(),
        };
        let member = match callee.kind() {
            SyntaxKind::MemberExpr => callee.children().nth(1),
            SyntaxKind::NameRef => Some(callee.clone()),
            _ => None,
        };
        if !member.is_some_and(|m| m.text_string().trim().trim_matches('"').eq_ignore_ascii_case("Caption")) {
            return Ok(());
        }
        let currpage = receiver.is_some_and(is_currpage_name);
        if receiver.is_none() || currpage {
            request_page_caption_refusal(self.ws, self.oi, node, currpage)?;
        }
        let (kind, page) = match receiver {
            None => match self.ws.objects[self.oi].kind {
                ObjKind::Page => (CaptionReceiver::Bare, Some(self.oi)),
                ObjKind::PageExtension => (CaptionReceiver::Bare, self.ws.extension_target(self.oi)),
                _ => return Ok(()),
            },
            Some(r) if r.kind() == SyntaxKind::NameRef => match self.ty_ref(r) {
                Ty::Object(ObjKind::Page, name) => {
                    let kind = if currpage {
                        CaptionReceiver::CurrPage
                    } else {
                        CaptionReceiver::PageVariable
                    };
                    (kind, self.resolve_obj(ObjKind::Page, name).ok())
                }
                _ => return Ok(()),
            },
            Some(_) => return Ok(()),
        };
        let Some(page) = page else { return Ok(()) };
        let platform = matches!(resolution, Some(Res::Builtin(_)));
        let proc = match resolution {
            Some(Res::Proc { object, offset }) => Some((*object, *offset)),
            _ => None,
        };
        match caption_gate(self.ws, self.oi, page, kind, node, platform, proc) {
            CaptionGate::Keep | CaptionGate::Platform => Ok(()),
            CaptionGate::Refuse(why) => Err(why),
        }
    }

    /// `Rec.SecurityFiltering()` read on a variable declared with `[SecurityFiltering(...)]` answers the declared value on
    /// BC (corpus:"LT AC Attributes"/AC_Attr_SecurityFiltering_Variable); the runtime keeps it for a local record, a local
    /// one-dimension array of records and a global record of a codeunit, a table, a page or a report
    /// (`shared::declared_security_filtering`), so the read is refused on anything else (a global of another kind of object,
    /// a global array, an array of more dimensions: not pinned). An element `X[i]` is judged by its array `X`.
    fn security_filtering_read_refusal(&self, callee: &SyntaxNode, args: &[SyntaxNode]) -> L<()> {
        if !args.is_empty() || callee.kind() != SyntaxKind::MemberExpr {
            return Ok(());
        }
        let mut kids = callee.children();
        let (Some(recv), Some(member)) = (kids.next(), kids.next()) else {
            return Ok(());
        };
        if !member
            .text()
            .to_string()
            .trim()
            .eq_ignore_ascii_case("SecurityFiltering")
        {
            return Ok(());
        }
        let mut recv = recv;
        while recv.kind() == SyntaxKind::IndexExpr {
            let Some(base) = recv.children().next() else {
                return Ok(());
            };
            recv = base;
        }
        let attrs = match self.res(&recv) {
            Some(Res::Local(n)) => self.local_var_attrs.get(n),
            Some(Res::Global(n)) => self.global_var_attrs.get(n),
            _ => None,
        };
        if attrs.is_some_and(|a| a.iter().any(|a| a == "securityfiltering")) {
            return Err(format!(
                "SecurityFiltering() of `{}`, declared with the attribute SecurityFiltering: the declared value is not kept",
                recv.text_string().trim()
            ));
        }
        Ok(())
    }

    /// `n` names a whole array declared with `[SecurityFiltering(...)]` in an array assignment (`what`) or a CopyArray. The
    /// probe corpus:"LT SF Flow"/SF_ArrayAndTemporaryVariable reads the elements of such an array only directly
    /// (and after Clear of an element and of the array); what an element reads after the array was assigned or copied, in
    /// either direction, is not measured, so the routine is refused.
    pub(crate) fn security_filtering_array_refusal(&self, n: &SyntaxNode, what: &str) -> L<()> {
        let n = match n.kind() {
            SyntaxKind::ParenExpr => match n.children().next() {
                Some(inner) => inner,
                None => return Ok(()),
            },
            _ => n.clone(),
        };
        if n.kind() != SyntaxKind::NameRef || !matches!(self.ty_ref(&n), crate::types::Ty::Array(..)) {
            return Ok(());
        }
        let attrs = match self.res(&n) {
            Some(Res::Local(name)) => self.local_var_attrs.get(name),
            Some(Res::Global(name)) => self.global_var_attrs.get(name),
            _ => None,
        };
        if attrs.is_some_and(|a| {
            a.iter()
                .any(|a| a == "securityfiltering" || a == SECURITY_FILTERING_KEPT)
        }) {
            return Err(format!(
                "{what} of the array `{}`, declared with the attribute SecurityFiltering: what its elements read is not pinned",
                n.text_string().trim()
            ));
        }
        Ok(())
    }

    /// Whether `field` (the receiver of a Media method, `X.Layout`) is a field of a Report Layout List record.
    fn report_layout_list_field(&self, field: &SyntaxNode) -> bool {
        if field.kind() != SyntaxKind::MemberExpr {
            return false;
        }
        let Some(rec) = field.children().next() else {
            return false;
        };
        matches!(self.ty_ref(&rec), crate::types::Ty::Record { table, .. }
            if crate::types::display_name(table).eq_ignore_ascii_case("Report Layout List"))
    }

    /// `--tdd` (ADR-051 decision 4): a stub site becomes `ir::Expr::TddStub`; one whose return type is not known is
    /// refused with the reason the checker gave. Every stub site is a call with no callee the checker resolved, so the
    /// object is noted as `unresolved_call` notes it (`Lowered::unresolved_calls`).
    fn tdd_stub(&mut self, site: &crate::check::tdd::TddSite, args: &[SyntaxNode]) -> L<ir::Expr> {
        use crate::check::tdd::TddRet;
        self.unresolved_call = true;
        let ty = match &site.ret {
            TddRet::Refused(why) => return Err(why.clone()),
            TddRet::Pending => {
                return Err(format!(
                    "--tdd: cannot infer the return type of {} from its use",
                    site.shown()
                ));
            }
            TddRet::NoValue => None,
            TddRet::Value(t) => Some(self.rt(t)?),
        };
        let stub = crate::check::tdd::signature(self.ws, site).ok_or("--tdd: a stub without a signature")?;
        let args = args.iter().map(|a| self.expr(a)).collect::<L<Vec<_>>>()?;
        Ok(ir::Expr::TddStub { stub, args, ty })
    }

    /// The receiver of a bare report method in a report's procedure (see `call`): the report's own instance for `RunModal`
    /// and `Run`, else none (the VM takes the report whose code runs). In a trigger only the bare `UseRequestPage` read
    /// (with or without parentheses) of a report is pinned, in OnInitReport, OnPreReport, OnPostReport, OnPreDataItem,
    /// OnAfterGetRecord, OnPostDataItem and the request page's OnOpenPage: it reads what the `CurrReport.` form reads there
    /// (corpus:report:"RPT UseRp Read A"/OnInitReport, corpus:report:"RPT UseRp Read A"/OnPreReport, corpus:report:"RPT UseRp Read A"/OnPostReport, corpus:report:"RPT UseRp Read A"/Three, the `Three(..)` logs of corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableSetFalse_Run, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableSetFalse_RunModal, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunFalse, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunModalFalse, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableDefault_Run_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableDefault_RunModal_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableSetTrue_RunModal_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunTrue_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunModalTrue_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableDefault_RunModal_RequestPageCancel, corpus:"RPT UseRp Read Tests"/UseRp_Read_ExecuteEmptyParameters, corpus:"RPT UseRp Read Tests"/UseRp_Read_RunRequestPageThenExecute, corpus:"RPT UseRp Read Tests"/UseRp_Read_PropertyFalse_VariableDefault_RunModal, corpus:"RPT UseRp Read Tests"/UseRp_Read_PropertyFalse_StaticRunTrue, corpus:"RPT UseRp Read Tests"/UseRp_Read_PropertyFalse_VariableSetTrue_RunModal_RequestPageOk, corpus:"RPT UseRp Read Tests"/OkHandlerA, corpus:"RPT UseRp Read Tests"/CancelHandlerA; corpus
    /// reports/bare-report-member/Y36BareReportMember.al:220-282, the bare form in a procedure OnPreReport calls;
    /// al-runner issues 7413, 7414). `getter`: the call has no argument.
    fn bare_report_receiver(&self, node: &SyntaxNode, name: &str, getter: bool) -> L<Option<Box<ir::Arg>>> {
        let routine = node
            .ancestors()
            .find(|a| matches!(a.kind(), SyntaxKind::Procedure | SyntaxKind::Trigger))
            .and_then(al_syntax::ast::Routine::cast);
        let is_report = self.ws.objects[self.oi].kind == ObjKind::Report;
        if let Some(trigger) = routine.as_ref().filter(|r| r.is_trigger()) {
            // The trigger kind comes from where it is declared: the report itself, a `dataitem` or the `requestpage`.
            let section = trigger
                .syntax()
                .ancestors()
                .find_map(al_syntax::ast::Section::cast)
                .map(|sec| sec.name().to_ascii_lowercase());
            let names: &[&str] = match section.as_deref() {
                None => &["OnInitReport", "OnPreReport", "OnPostReport"],
                Some("dataitem") => &["OnPreDataItem", "OnAfterGetRecord", "OnPostDataItem"],
                Some("requestpage") => &["OnOpenPage"],
                Some(_) => &[],
            };
            let pinned = is_report
                && getter
                && name.eq_ignore_ascii_case("UseRequestPage")
                && names.iter().any(|t| trigger.name().eq_ignore_ascii_case(t));
            if !pinned {
                return Err(format!(
                    "a bare `{name}` in a trigger of the report runs while the report runs (not pinned; only the read `UseRequestPage` of a report in its run and data item triggers and its request page's OnOpenPage is)"
                ));
            }
            return Ok(None);
        }
        if routine.is_none() {
            return Err(format!(
                "a bare `{name}` in a trigger of the report runs while the report runs (not pinned)"
            ));
        }
        if !(name.eq_ignore_ascii_case("RunModal") || name.eq_ignore_ascii_case("Run")) {
            return Ok(None);
        }
        if !is_report {
            return Err(format!("a bare `{name}` in a report extension (not pinned)"));
        }
        Ok(Some(Box::new(ir::Arg::Value(ir::Expr::ThisInstance))))
    }

    /// The type a builtin argument `a` converts to before the call, when it converts:
    /// - a generic parameter converts to the collection's element type;
    /// - the index or count of a List method converts as a checked cast to Integer when the argument is declared Decimal or
    ///   BigInteger (corpus:"COL List Index Types"/TryDec, corpus:"COL List Index Types"/TryBig every method but the GetRange form with a var result; corpus:"COL List Index Types"/List_DecimalIndex_WholeValue_EveryMethod a
    ///   whole value, corpus:"COL List Index Types"/List_DecimalIndex_Fraction_EveryMethod a fraction, corpus:"COL List Index Types"/List_DecimalIndex_Get_EdgeValues the Get edge values, corpus:"COL List Index Types"/List_BigIntegerIndex_EveryMethod, corpus:"COL List Index Types"/List_BigIntegerIndex_Get_EdgeValues BigInteger, corpus:"COL List Index Types"/List_DecimalExpressionAsIndex, corpus:"COL List Index Types"/List_DecimalIndex_OutsideTryFunction Decimal expressions and
    ///   statements), or in `R := L.Get(X)` on a List of [Text] when X is a local variable declared Char, Byte, or Option with
    ///   named members (corpus:"COL List Index Types"/TryOther the declarations, corpus:"COL List Index Types"/TryOther the calls, corpus:"COL List Index Types"/List_CharOptionByteIndex; `char_option_byte_get`). Any other argument
    ///   reaches the method as it is: a Variant, and a Char, Option or Byte in any other call (a platform option type such as
    ///   TextEncoding, a global, a parameter, a field, a function result, an Option without members, a List of another type,
    ///   `exit(L.Get(X))`, `L.Get(X)` as a statement or inside an expression);
    /// - any other Integer parameter takes a Decimal argument as a checked cast (the arm below), except the text functions.
    fn builtin_arg_slot(&self, id: &str, param: &str, receiver: Option<&SyntaxNode>, a: &SyntaxNode) -> Option<Ty> {
        match (param, receiver.map(|r| self.ty_of(r))) {
            ("T", Some(Ty::List(el))) => Some(*el),
            ("TKey", Some(Ty::Dictionary(k, _))) => Some(*k),
            ("TValue", Some(Ty::Dictionary(_, v))) => Some(*v),
            ("Integer", Some(Ty::List(_))) => {
                let pinned = match self.ty_of(a) {
                    Ty::Decimal | Ty::BigInteger => matches!(
                        id,
                        "List.Get#1"
                            | "List.Get#2"
                            | "List.Set#1"
                            | "List.Insert#1"
                            | "List.RemoveAt#1"
                            | "List.GetRange#1"
                            | "List.RemoveRange#1"
                    ),
                    Ty::Char | Ty::Option(_) | Ty::Byte => id == "List.Get#1" && self.char_option_byte_get(receiver, a),
                    _ => false,
                };
                pinned.then_some(Ty::Integer)
            }
            // A Decimal in the Integer parameter of any other builtin converts by its value, whatever the expression: a checked
            // cast, a fraction or a value past Int32 raises ConversionCast (assumption `decimal-in-integer-parameter`, corpus pull
            // request 2557 ArgDecFormat.al, ArgDecOther.al, ArgFormsFormat.al).
            ("Integer", _) if *self.ty_ref(a) == Ty::Decimal && !builtin_reads_decimal_itself(id) => {
                self.assume(al_builtins::assumptions::Assumption::DecimalInIntegerParameter);
                Some(Ty::Integer)
            }
            _ => None,
        }
    }

    /// The argument `a` of a builtin parameter `param`, converted before the call when it converts: to the type
    /// `builtin_arg_slot` names, or, for a Variant argument of an Integer parameter, through `System.HeldDecimalAsInteger#1`,
    /// which converts a Variant that holds a Decimal and passes any other kind on (assumption `decimal-in-integer-parameter`, set
    /// when a Decimal is held). The builtins of `builtin_reads_decimal_itself` and the List methods but `List.Get` read a Decimal
    /// themselves as main did, so their Variant is passed as it is. `List.Get` reads a Variant that holds a BigInteger itself.
    fn builtin_arg_conversion(
        &mut self,
        id: &str,
        param: &str,
        receiver: Option<&SyntaxNode>,
        a: &SyntaxNode,
    ) -> Result<Option<ir::Expr>, String> {
        if let Some(el) = self.builtin_arg_slot(id, param, receiver, a) {
            return Ok(Some(ir::Expr::Convert(self.rt(&el)?, Box::new(self.expr(a)?))));
        }
        let variant_in_integer = param == "Integer"
            && *self.ty_ref(a) == Ty::Variant
            && !builtin_reads_decimal_itself(id)
            && (id == "List.Get#1" || !matches!(receiver.map(|r| self.ty_of(r)), Some(Ty::List(_))));
        if !variant_in_integer {
            return Ok(None);
        }
        Ok(Some(ir::Expr::Builtin {
            id: builtin_id("System.HeldDecimalAsInteger#1")?,
            receiver: None,
            args: vec![ir::Arg::Value(self.expr(a)?)],
            ret_used: true,
        }))
    }

    /// Whether `name` is a variable of the routine's own `var` section: not a parameter, a return value or a global.
    pub(crate) fn is_local_var_section_name(&self, name: &str) -> bool {
        self.local_var_section_names.contains(name)
    }

    /// Keeps the names of the routine's local variables whose declaration writes `Char`, `Byte`, or `Option` with named
    /// members.
    pub(crate) fn set_char_option_byte_locals(&mut self, decls: impl Iterator<Item = ast::VarDecl>) {
        self.local_char_option_byte_vars.clear();
        self.local_var_section_names.clear();
        for v in decls {
            self.local_var_section_names
                .extend(v.names().into_iter().map(|n| n.to_lowercase()));
            let pinned = v
                .type_ref()
                .is_some_and(|t| match t.type_name().to_ascii_lowercase().as_str() {
                    "char" | "byte" => true,
                    // `Option` alone has one nameless member; the pin's members all have names (`Option Zero,One,Two,Three`).
                    "option" => t.option_members().iter().all(|m| !m.is_empty()),
                    _ => false,
                });
            if pinned {
                self.local_char_option_byte_vars
                    .extend(v.names().into_iter().map(|n| n.to_lowercase()));
            }
        }
    }

    /// The `List.Get` call whose argument is `a` has the facts of corpus:"COL List Index Types"/TryOther: the receiver is a
    /// List of [Text], the call is the whole source of a plain assignment `R := L.Get(X)`, and `X` names a local variable
    /// whose declaration writes `Char`, `Byte`, or `Option` with named members.
    fn char_option_byte_get(&self, receiver: Option<&SyntaxNode>, a: &SyntaxNode) -> bool {
        let text_list = receiver.is_some_and(|r| matches!(self.ty_of(r), Ty::List(el) if *el == Ty::Text(None)));
        let local = a.kind() == SyntaxKind::NameRef
            && matches!(self.res(a), Some(Res::Local(n)) if self.local_char_option_byte_vars.contains(n));
        let call = a
            .parent()
            .filter(|l| l.kind() == SyntaxKind::ArgList)
            .and_then(|l| l.parent())
            .filter(|c| c.kind() == SyntaxKind::CallExpr);
        let assigned = call.is_some_and(|c| {
            c.parent().is_some_and(|p| {
                let mut kids = p.children();
                p.kind() == SyntaxKind::AssignStmt
                    && sig_tokens(&p).iter().any(|t| t.kind() == SyntaxKind::Assign)
                    && kids.next().is_some_and(|lhs| lhs != c)
                    && kids.next().as_ref() == Some(&c)
            })
        });
        text_list && local && assigned
    }

    /// A call resolved on `node` (the CallExpr, or the callee for a call without parentheses).
    /// Whether the argument `a` is written as a `FieldRef.Value()` call.
    pub(super) fn is_fieldref_value(&self, a: &SyntaxNode) -> bool {
        matches!(self.res(a), Some(Res::Builtin(i)) if i == "FieldRef.Value#1")
    }

    /// The id of the implementation for a call whose first argument is written as a `FieldRef.Value()` call:
    /// - `TextBuilder.Append` appends the formatted value (corpus:"LT TBD Tests");
    /// - `Abs` of a Date, Time or DateTime raises as its conversion into a Decimal does (corpus PR 1629,
    ///   recordref-fieldref/fieldref-value-convert/FvcTemporalIntoNumberPlaces.al:322-354 `abs`).
    fn field_value_argument_id(&self, id: &str, args: &[SyntaxNode]) -> Option<&'static str> {
        if !args.first().is_some_and(|a| self.is_fieldref_value(a)) {
            return None;
        }
        match id {
            "TextBuilder.Append#1" => Some("TextBuilder.AppendFieldValue#1"),
            "System.Abs#1" => Some("System.AbsFieldValue#1"),
            _ => None,
        }
    }

    /// `System.FormatRecordId#1` for `Format` of an argument typed RecordId: a RecordId that `Evaluate` made from a table number
    /// no table has formats as `Table <number>` there (corpus PR 1863, EvaluateRecordIdTableNumber.al:139, :158, :259); through
    /// a Variant it is not measured and refuses (al-builtins `format_value`). Readers of `System.Format#1` match it through
    /// `BuiltinId::written_base`.
    fn record_id_argument_id(&self, id: &str, args: &[SyntaxNode]) -> Option<&'static str> {
        (id == "System.Format#1" && args.first().is_some_and(|a| self.is_record_id(a)))
            .then_some("System.FormatRecordId#1")
    }

    /// The id of the implementation for a call whose argument type BC treats apart: a RecordId, then a Variant, then the
    /// value of `FieldRef.Value(X)` or `FieldRef.Validate(X)` with its `receiver` ([`Self::fieldref_written_id`]).
    fn typed_argument_id(&self, id: &str, receiver: Option<&SyntaxNode>, args: &[SyntaxNode]) -> Option<&'static str> {
        self.record_id_argument_id(id, args)
            .or_else(|| self.variant_argument_id(id, args))
            .or_else(|| self.fieldref_written_id(id, receiver, args.first()))
    }

    /// The id of the implementation for a call whose argument is written as a Variant, where BC treats it apart.
    fn variant_argument_id(&self, id: &str, args: &[SyntaxNode]) -> Option<&'static str> {
        let variant = |i: usize| args.get(i).is_some_and(|a| matches!(self.ty_of(a), Ty::Variant));
        match id {
            "System.Format#1" if args.len() >= 3 && variant(0) => Some("System.FormatVariant#1"),
            // A record that reaches GetTable through a Variant loses its ChangeCompany (types/lt-cw-variant-leads/
            // corpus:"LT CW Variant ChangeCompany"/CW_Variant_KeepsOrDropsChangeCompany `variant to recordref`).
            "RecordRef.GetTable#1" if variant(0) => Some("RecordRef.GetTableVariant#1"),
            // A Variant converts into the field as through `FieldRef.Validate` (corpus
            // corpus:"REC Validate Variant Tests"; al-runner issue 6975).
            "Record.Validate#1" if args.len() == 2 && variant(1) => Some("Record.ValidateVariant#1"),
            // A Text inside a Variant goes by ordinal digits on an Enum or Option control
            // (corpus:"LT BE Enum SetValue Tests"/SetValue_FCompat_VariantTexts_FromBlank).
            "TestField.SetValue#1" if variant(0) => Some("TestField.SetValueVariant#1"),
            // A value of another type than the field's converts by how it is written (al-vm `setrange_convert`).
            "FieldRef.SetRange#1" | "FieldRef.SetFilter#1" | "Record.SetRange#1" | "Record.SetFilter#1" => {
                self.setrange_written_id(id, args)
            }
            _ => None,
        }
    }

    /// The id for a write of `value` through `FieldRef.Value#1` (`FR.Value(X)`, and `FR.Value := X` in `stmt.rs`, `assign`)
    /// or `FieldRef.Validate#1` (`FR.Validate(X)`, and `FR.Validate := X`, which lowers as the call: `is_assign_call`) by how
    /// the value is written, `None` for a written form no rule reads. A `FieldRef.Value()`
    /// call is told apart first (BC reads it as the value of its field, although it types like a Variant), then a Variant, then
    /// a Text, Code or Label (al-vm `fieldref_media_text`); an Integer named alone goes to [`Self::fieldref_value_written_id`].
    pub(super) fn fieldref_written_id(
        &self,
        id: &str,
        receiver: Option<&SyntaxNode>,
        value: Option<&SyntaxNode>,
    ) -> Option<&'static str> {
        let setter = match id {
            "FieldRef.Value#1" => true,
            "FieldRef.Validate#1" => false,
            _ => return None,
        };
        let mut written = value?.clone();
        while written.kind() == SyntaxKind::ParenExpr {
            written = written.children().next()?;
        }
        let ids = if self.is_fieldref_value(&written) {
            ["FieldRef.ValueFieldRefValue#1", "FieldRef.ValidateFieldRefValue#1"]
        } else {
            match self.ty_of(&written) {
                Ty::Variant => ["FieldRef.ValueVariant#1", "FieldRef.ValidateVariant#1"],
                Ty::Text(_) | Ty::Code(_) | Ty::Label => ["FieldRef.ValueText#1", "FieldRef.ValidateText#1"],
                _ if setter => return self.fieldref_value_written_id(receiver, value),
                _ => return None,
            }
        };
        Some(ids[usize::from(!setter)])
    }

    /// The id for the `FieldRef.Value#1` setter of an Integer written as such (issue 9264): `FieldRef.ValueInteger#1` when, as the cells write it,
    /// - the receiver is a FieldRef named alone that is a local variable or a `var` parameter of the routine (the local
    ///   `FR0` of FvcIntegerIntoDateAssertError.al:48 and :115, the `var FR` parameter of
    ///   FvcIntegerIntoDateRecordStates.al:39-47),
    /// - and the value is an Integer named alone that is a local variable or a by-value parameter of the routine (the
    ///   parameter `X` of FvcIntegerIntoDateRecordStates.al:39-47, the local `X` of FvcIntegerIntoDateAssertError.al:40).
    ///
    /// It tells al-builtins `fieldref_variant_cells::integer_into_date_field` that the value was written as a typed
    /// Integer, which the run-time value does not show. It writes as `FieldRef.Value#1` does. Every other receiver (a
    /// global, an array element, a call such as `RR.Field(2)`, a by-value FieldRef parameter) and every other operand
    /// keeps `FieldRef.Value#1`: a literal, an expression, a global, a `var` parameter, a field, a call, and a Variant.
    /// The write cannot tell a Variant's Integer from a record's Option member constant the runner holds as an Integer
    /// (`V := Rec.Opt::Member`), which no cell measures in a Variant: a local option's literal is an Integer in a
    /// Variant (corpus:"LT P89 Is Misc"/NearTypes_TextVsCode_IntegerVsBigInteger), and the constant formats as its member name (corpus:"Test Code Coverage Table"/CodeCoverage_AfterRecording_LineRowsFollowTheSource).
    pub(super) fn fieldref_value_written_id(
        &self,
        receiver: Option<&SyntaxNode>,
        value: Option<&SyntaxNode>,
    ) -> Option<&'static str> {
        let declared = |n: &String| self.is_local_var_section_name(n);
        let param = |n: &String, by_var: bool| {
            self.locals
                .get(n)
                .is_some_and(|&l| self.var_params.get(l) == Some(&by_var))
        };
        let named = |n: &SyntaxNode| n.kind() == SyntaxKind::NameRef;
        let fieldref = receiver.is_some_and(|r| {
            named(r)
                && matches!(self.ty_of(r), Ty::Builtin(ref b) if b.eq_ignore_ascii_case("FieldRef"))
                && matches!(self.res(r), Some(Res::Local(n)) if declared(n) || param(n, true))
        });
        let value = value?;
        let local = named(value) && matches!(self.res(value), Some(Res::Local(n)) if declared(n) || param(n, false));
        ((self.ty_of(value), fieldref, local) == (Ty::Integer, true, true)).then_some("FieldRef.ValueInteger#1")
    }

    pub(crate) fn call(&mut self, node: &SyntaxNode, callee: &SyntaxNode, args: &[SyntaxNode]) -> L<ir::Expr> {
        if let Some(Res::TddStub(site)) = self.res(node).cloned() {
            return self.tdd_stub(&site, args);
        }
        if let Some(Res::DotNetMember(name)) = self.res(node).cloned() {
            let args = args.iter().map(|a| self.dotnet_arg(a)).collect::<L<Vec<_>>>()?;
            let op = if node.kind() == SyntaxKind::CallExpr {
                ir::DotNetOp::Call(name.clone())
            } else {
                ir::DotNetOp::Get(name.clone())
            };
            return self.dotnet_member(node, callee, &name, op, args);
        }
        self.security_filtering_read_refusal(callee, args)?;
        if callee.kind() == SyntaxKind::NameRef && callee.text_string().trim().eq_ignore_ascii_case("CopyArray") {
            for a in args.iter().take(2) {
                self.security_filtering_array_refusal(a, "CopyArray")?;
            }
        }
        // A control add-in as an argument (`BusinessChartBuffer.UpdateChart(CurrPage.BusinessChart)`, by `var` or by value)
        // refuses when the call runs, as a call of its methods does below: Base Application's chart pages make it on a path a
        // flag guards. Control add-ins are not modelled; no corpus test passes one.
        if let Some(why) = args.iter().find_map(|a| self.control_add_in(a)) {
            return Ok(ir::Expr::Refused(format!("call `{}`: {why}", node.text())));
        }
        // `this.Proc(...)` calls on the running instance, as the bare call does.
        let receiver_node = (callee.kind() == SyntaxKind::MemberExpr)
            .then(|| callee.children().next())
            .flatten()
            .filter(|r| !crate::check::is_this_keyword(r));
        match self.prepare_call_resolution(node, receiver_node.as_ref(), args)? {
            Some(Res::Proc { object, offset }) if self.ws.objects[object].kind == ObjKind::Interface => {
                self.interface_call(object, offset, receiver_node.as_ref(), args)
            }
            Some(Res::Proc { object, offset }) => {
                self.proc_call_refusal(node, object, offset)?;
                self.mark_return_namespace(node, object, offset);
                let routine = self.routine_at.get(&(object, offset)).ok_or("procedure not found")?;
                let sig = self.request_proc_refusal(object, offset)?;
                let instance = match &receiver_node {
                    // `this.Proc()` runs on the current instance, like a bare call.
                    Some(r)
                        if r.kind() == SyntaxKind::NameRef && r.text_string().trim().eq_ignore_ascii_case("this") =>
                    {
                        if object != self.oi {
                            return Err("`this` calls a procedure of another object".into());
                        }
                        None
                    }
                    Some(r)
                        if matches!(
                            self.ty_of(r),
                            Ty::Object(
                                ObjKind::Codeunit | ObjKind::Page | ObjKind::XmlPort | ObjKind::Report | ObjKind::Query,
                                _
                            ) | Ty::Record { .. }
                        ) =>
                    {
                        Some(Box::new(self.expr(r)?))
                    }
                    Some(_) => return Err("procedure calls on this receiver are not lowered yet".into()),
                    // A procedure of the record of a `with` statement runs on that record.
                    None if self.supplied_by_with(node) => Some(Box::new(ir::Expr::Load(self.implicit_rec(node)?))),
                    None if object == self.oi => {
                        self.declared_in_both_proc(object, offset)?;
                        self.bare_is_dirty_unpinned(node, object, offset)?;
                        self.report_item_same_name_refusal(node)?;
                        None
                    }
                    // A page or report extension calling a procedure of the page or report it extends.
                    None if self.base_object().is_some_and(|(b, _, _)| b == object) => {
                        self.base_call_allowed(object, routine)?;
                        Some(Box::new(ir::Expr::BaseInstance))
                    }
                    // A table extension calling its table's procedure: on the same Rec.
                    None if self.table_of[object].is_some() && self.rec_slot.is_some() => {
                        self.report_item_same_name_refusal(node)?;
                        Some(Box::new(ir::Expr::Load(ir::Place::Global(
                            self.rec_slot.expect("checked"),
                        ))))
                    }
                    None => return Err("implicit calls into another object are not lowered yet".into()),
                };
                // The routine node is the one `routine_at` numbered, so no search by offset.
                let try_call = self.routine_has_attribute(object, routine, &["tryfunction"]);
                let receiver_kind = match &receiver_node {
                    Some(r) if instance.is_some() => match self.ty_of(r) {
                        Ty::Object(k, _) => Some(k),
                        Ty::Record { .. } => Some(ObjKind::Table),
                        _ => None,
                    },
                    _ => None,
                };
                let mut out = Vec::new();
                for (i, a) in args.iter().enumerate() {
                    let p = sig.params.get(i).ok_or("too many arguments")?;
                    if let Some(arg) = self.dotnet_param_arg((object, routine), p.by_var, &p.ty, a)? {
                        out.push(arg);
                        continue;
                    }
                    if p.by_var {
                        let arg = self.by_var_arg(a)?;
                        if let Some(why) = self.var_option_arg_refusal(Some((object, routine)), &p.ty, a, &arg) {
                            return Ok(ir::Expr::Refused(format!("call `{}`: {why}", node.text())));
                        }
                        // A `var` Text or Code parameter handed on to another `var` parameter keeps the declared length of the
                        // first caller's variable or field (text/text-methods/MaxStrLen.Codeunit.al:146-170,
                        // PYC_MaxStrLen_VarParameterHops; to an event's subscribers too, :172-201): the routine takes the
                        // lengths from its caller to hand them on.
                        if matches!(p.ty, Ty::Text(_) | Ty::Code(_))
                            && let ir::Arg::Ref(ir::Place::Local(j)) = &arg
                            && self.var_params.get(*j).copied().unwrap_or(false)
                            && matches!(self.ty_of(a), Ty::Text(_) | Ty::Code(_))
                        {
                            self.reads_var_max_len = true;
                        }
                        out.push(arg);
                    } else {
                        if let Some(kind) = receiver_kind {
                            if let Some(fail) = self.char_into_number_of_other_object(kind, &p.ty, a)? {
                                out.push(ir::Arg::Value(fail));
                                continue;
                            }
                        }
                        let value = self.expr_into(&p.ty, a)?;
                        // A Variant handed to a by-value Text or Code parameter goes in as it is: the callee's binding converts it, and
                        // raises TypeConversion for a number, Boolean, Date, Enum or Option (types/variant/
                        // corpus:"LT VarNum Text Param"; the text follows the session language, corpus:"LT P147 Date To Text").
                        // The cells the matrix pins for a Variant apply first (`Variant.Into#1`: a Byte is its character).
                        if matches!(p.ty, Ty::Text(_) | Ty::Code(_)) && matches!(self.ty_ref(a), Ty::Variant) {
                            out.push(ir::Arg::Value(self.variant_into(&p.ty, value)?));
                            continue;
                        }
                        // A Variant handed to a by-value Record parameter goes in as it is too: the binding gives a RecordRef of
                        // another table the ObjectDefinitionChanged error, where an assignment raises NotSupportedOperation
                        // (corpus:"LT AR Record Probes"/SG_VariantRecordRef_OtherTable_AssignAndParameter `param`;
                        // al-vm `record_ref_into_record_param`). A Record is a Record of any table there as before. For a
                        // TryFunction callee the conversion stays at the call: whether it runs inside the try is not pinned.
                        if !try_call && matches!(p.ty, Ty::Record { .. }) && matches!(self.ty_ref(a), Ty::Variant) {
                            out.push(ir::Arg::Value(value));
                            continue;
                        }
                        // A Notification handed to a by-value parameter is the caller's own (the binding in al-vm lib.rs shares it too): no copy.
                        let is_notification =
                            |t: &Ty| matches!(t, Ty::Builtin(n) if n.eq_ignore_ascii_case("notification"));
                        if is_notification(&p.ty) && is_notification(self.ty_ref(a)) {
                            out.push(ir::Arg::Value(value));
                            continue;
                        }
                        let (callee_local, callee_has_attributes) = self.callee_shape(object, routine);
                        let site = if receiver_node.is_none()
                            && ir::is_same_object_procedure_argument(
                                object == self.oi,
                                instance.is_none(),
                                callee_local,
                                callee_has_attributes,
                            ) {
                            super::convert::TextConstantSite::ArgumentOfSameObjectProcedure
                        } else {
                            super::convert::TextConstantSite::Other
                        };
                        if let Some(textconst) = self.refuse_variant_argument(&p.ty, a, site)? {
                            out.push(ir::Arg::Value(self.text_constant(value, textconst)?));
                            continue;
                        }
                        // A Text or Code handed to a by-value Text or Code parameter of a TryFunction is converted by the callee's
                        // binding, inside the try: a text too long for a Code[20] parameter makes the TryFunction answer false
                        // (corpus:"LT TxB TextAssign"/LT_BU_TextAssign_LongTextToCode20Parameter, LT_BU_TextAssign_LongTextToCode20Parameter). A Decimal or
                        // a BigInteger handed to an Integer parameter too: 2.5 and 3000000000 make it answer false with the conversion
                        // error (corpus:"LT TxB TextAssign"/PYC_TryFunction_NumberArgumentConversion, corpus:"LT TxB TextAssign"/OuterDecimal, corpus:"LT TxB TextAssign"/OuterBig, corpus:"LT TxB TextAssign"/TryTakeInteger PYC_TryFunction_NumberArgumentConversion; types/operators-expressions/
                        // corpus:"LT P79 Enum From Numbers"/TryFromInt, corpus:"LT P79 Enum From Numbers"/TryEvalBig, corpus:"LT P79 Enum From Numbers"/TryFromBigViaInteger, corpus:"LT P79 Enum From Numbers"/Run, corpus:"LT P79 Enum From Numbers"/FromInteger_WithBigIntegerArgument). The other types keep the conversion at the call:
                        // whether theirs runs inside the try is not pinned.
                        if try_call
                            && ((matches!(p.ty, Ty::Text(_) | Ty::Code(_))
                                && matches!(self.ty_ref(a), Ty::Text(_) | Ty::Code(_)))
                                || (matches!(p.ty, Ty::Integer)
                                    && matches!(self.ty_ref(a), Ty::Decimal | Ty::BigInteger)))
                        {
                            out.push(ir::Arg::Value(value));
                            continue;
                        }
                        let place = VariantPlace::of_argument(receiver_kind, object == self.oi, callee_has_attributes);
                        out.push(ir::Arg::Value(self.converted_arg(place, &p.ty, a, value)?));
                    }
                }
                self.calls.push((object, routine));
                Ok(ir::Expr::Call {
                    object,
                    routine,
                    instance,
                    args: out,
                    try_call,
                })
            }
            // MaxStrLen reads the declared length of its argument's type, which values do not
            // carry (corpus:"Test Text Extended" MaxStrLen_*: 50 for Text[50], 2147483647 for Text).
            Some(Res::Builtin(id)) if id.starts_with("Text.MaxStrLen#") => {
                let arg = args.first().ok_or("MaxStrLen without an argument")?;
                // A `var` Text or Code parameter reports the declared length of the caller's variable or field, which the
                // call hands to the frame (corpus:"LT TxB MaxStrLen"/LT_BU_MaxStrLen_TextParameters:
                // `var text with field text100 = 100`, `var text30 with field text100 = 100`, `var code30 with code20 = 20`).
                if arg.kind() == SyntaxKind::NameRef
                    && matches!(self.ty_of(arg), Ty::Text(_) | Ty::Code(_))
                    && let Ok(ir::Place::Local(i)) = self.place(arg)
                    && self.var_params.get(i).copied().unwrap_or(false)
                {
                    self.reads_var_max_len = true;
                    return Ok(ir::Expr::Builtin {
                        id: builtin_id("Text.MaxStrLenOfVarParameter#1")?,
                        receiver: None,
                        args: vec![ir::Arg::Ref(ir::Place::Local(i))],
                        ret_used: true,
                    });
                }
                match self.ty_of(arg) {
                    Ty::Text(Some(n)) | Ty::Code(Some(n)) => Ok(ir::Expr::Const(ir::Const::Integer(n as i32))),
                    Ty::Text(None) | Ty::Code(None) => Ok(ir::Expr::Const(ir::Const::Integer(i32::MAX))),
                    // A TextConst has the length 2048 (corpus:"LT VaT TextConst"/TextConst_MaxStrLen: Simple, Long, Empty and
                    // MultiLang). A Label answers 2048 too (corpus:"LT TxC Label Attributes"/Label_MaxLength).
                    Ty::Label => Ok(ir::Expr::Const(ir::Const::Integer(2048))),
                    // A Guid, null or not, answers 2147483647 (corpus:"LT AJ Misc"/Guid_TextConcatenationAndMaxStrLen).
                    Ty::Guid => Ok(ir::Expr::Const(ir::Const::Integer(i32::MAX))),
                    other => Err(format!("MaxStrLen of a value of type {other}")),
                }
            }
            // ArrayLen reads the shape of its argument's type, which array values do not keep
            // (corpus:"Test Array Stream Contracts" ArrayLen_*).
            Some(Res::Builtin(id)) if id.starts_with("System.ArrayLen#") => {
                let arg = args.first().ok_or("ArrayLen without an argument")?;
                let Ty::Array(dims, _) = self.ty_of(arg) else {
                    return Err("ArrayLen of something that is not an array variable".into());
                };
                // A one-dimensional array is measured when the call runs: a parameter holds the caller's array. The array a
                // procedure returns has the length its declaration gives (al-runner issue 6658).
                if dims.len() == 1 && args.len() == 1 && arg.kind() != SyntaxKind::CallExpr {
                    return Ok(ir::Expr::Builtin {
                        id: builtin_id(&id)?,
                        receiver: None,
                        args: vec![ir::Arg::Ref(self.place(arg)?)],
                        ret_used: true,
                    });
                }
                let dim = match args.get(1) {
                    Some(d) => match self.expr(d)? {
                        ir::Expr::Const(ir::Const::Integer(k)) => Some(k),
                        _ => return Err("ArrayLen with a dimension that is not a constant".into()),
                    },
                    None if dims.len() == 1 => Some(1),
                    // Without a dimension the total number of elements
                    // (corpus:"Probe Streams Contracts"/ArrayLen_MultiDimensional_WithAndWithoutDimension).
                    None => {
                        let total: u32 = dims.iter().product();
                        return Ok(ir::Expr::Const(ir::Const::Integer(total as i32)));
                    }
                };
                match dim.and_then(|k| usize::try_from(k - 1).ok()).and_then(|k| dims.get(k)) {
                    Some(n) => Ok(ir::Expr::Const(ir::Const::Integer(*n as i32))),
                    // A dimension outside the array raises when the call runs (corpus:"LT SyT Arrays"/ArrayLen_Values
                    // `dim 3 of 2d`, `dim 0`); the call carries the dimension and the number of dimensions.
                    None => Ok(ir::Expr::Builtin {
                        id: builtin_id(&id)?,
                        receiver: None,
                        args: vec![
                            ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(dim.unwrap_or(0)))),
                            ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(dims.len() as i32))),
                        ],
                        ret_used: true,
                    }),
                }
            }
            // Refused when it runs, so code that never reaches it still runs: Base Application's Item Picture page exports in an
            // action's trigger, which a test that only opens an Item Card never invokes. What the call writes is not pinned (the
            // corpus skips it: corpus:"LT P102 Media" line 5).
            // `MediaSet.ExportFile` runs in the company build only (al-builtins media.rs `set_export_file`).
            Some(Res::Builtin(id)) if id == "Media.ExportFile#1" => Ok(ir::Expr::Refused(format!(
                "builtin {id}: what a media export writes to the server's file system is not pinned (docs/probes-needed.md)"
            ))),
            // The Layout of a Report Layout List row: its HasValue is No for a built-in layout (corpus:"PZ Report Layout Media"/Layout_Media_OfBuiltInLayouts),
            // and its export writes the layout file of the app's package (corpus:"LT Y17 Layout Export Tests"/Export_Rdlc_RenderingSection,
            // corpus master). The VM looks the layout up by the row's report id and name (`Report.LayoutListExportStream#1`, the row
            // as its receiver); an empty Media field of another table exports nothing (al-builtins media.rs `media_export`).
            Some(Res::Builtin(id))
                if id == "Media.ExportStream#1"
                    && receiver_node.as_ref().is_some_and(|r| self.report_layout_list_field(r)) =>
            {
                let row = receiver_node
                    .as_ref()
                    .and_then(|r| r.children().next())
                    .ok_or("the Layout field without its record")?;
                let [stream] = args else {
                    return Err("Media.ExportStream of a Report Layout List Layout without one OutStream".into());
                };
                Ok(ir::Expr::Builtin {
                    id: builtin_id("Report.LayoutListExportStream#1")?,
                    receiver: Some(Box::new(ir::Arg::Value(self.expr(&row)?))),
                    args: vec![ir::Arg::Value(self.expr(stream)?)],
                    ret_used: true,
                })
            }
            Some(Res::Builtin(id)) if id == "System.GetDotNetType#1" => self.get_dotnet_type_call(args),
            Some(Res::Builtin(id)) => {
                al_builtins::native::lookup(&id).ok_or_else(|| format!("builtin {id} is not implemented"))?;
                self.multi_extends_builtin(&id, receiver_node.as_ref(), args)?;
                let sig = self
                    .catalog
                    .by_id(&id)
                    .ok_or_else(|| format!("{id} not in catalog"))?
                    .clone();
                if id == "System.Format#1" || id == "System.Format#2" {
                    if let Some(why) = args.first().and_then(|a| self.decimal_field_format_unpinned(a)) {
                        return Ok(ir::Expr::Refused(why));
                    }
                }
                // `Format(Rec.Field)` of an AutoFormatType 2, 4 or 5 field without an expression takes the setup's places when it runs
                // (`auto_format_field_without_expression`); with a length or format, `decimal_field_places` decides as before.
                let without_expression = if id == "System.Format#1" && args.len() == 1 {
                    args.first().and_then(|a| self.auto_format_field_without_expression(a))
                } else {
                    None
                };
                let decimal_field_places =
                    if (id == "System.Format#1" || id == "System.Format#2") && without_expression.is_none() {
                        args.first().and_then(|a| self.decimal_field_places(a))
                    } else {
                        None
                    };
                let auto_format_field = if id == "System.Format#1" && decimal_field_places.is_none() {
                    match &without_expression {
                        Some((record, pos, kind)) => Some((record.clone(), *pos, *kind)),
                        None => args.first().and_then(|a| self.auto_format_expression_field(a)),
                    }
                } else {
                    None
                };
                self.with_events_clear_all(&id)?;
                let option_captions = if id == "System.Evaluate#1" {
                    if let Some(a) = args.first() {
                        self.refuse_evaluate_option_caption_ml(a)?;
                    }
                    args.first().and_then(|a| self.option_field_captions(a))
                } else {
                    None
                };
                let emit_id = if id == "System.Evaluate#1" {
                    self.evaluate_id(args.first(), option_captions.is_some(), args.len())
                        .to_string()
                } else if id == "Dialog.Error#2" && args.first().is_some_and(|a| a.kind() != SyntaxKind::Literal) {
                    self.error_variant_id(args)
                } else if let Some(form_id) = self.error_text_variant_id(&id, args) {
                    form_id
                } else if let Some(typed_id) = self.typed_argument_id(&id, receiver_node.as_ref(), args) {
                    typed_id.to_string()
                } else if let Some(field_value_id) = self.field_value_argument_id(&id, args) {
                    field_value_id.to_string()
                } else if id == "TextBuilder.Append#1"
                    && args.first().is_some_and(|a| {
                        matches!(self.ty_of(a), Ty::Variant)
                            && matches!(self.res(a), Some(Res::Local(_) | Res::Global(_)))
                    })
                {
                    // A Variant variable holding a number raises (corpus:"LT NumTxt Format"/TextBuilderAppend_VariantNumber_Result);
                    // a `FieldRef.Value()` argument goes to `TextBuilder.AppendFieldValue#1`.
                    "TextBuilder.AppendVariant#1".to_string()
                } else if (id == "System.Format#1" || id == "System.Format#2") && decimal_field_places.is_some() {
                    "System.FormatDecimalField#1".to_string()
                } else if id == "System.Format#1" && auto_format_field.is_some() {
                    "System.FormatAutoFormatField#1".to_string()
                } else if id == "System.Format#1" && args.first().is_some_and(|a| self.field_table_class_column(a)) {
                    "System.FormatOptionColumn#1".to_string()
                } else if let Some(clear) = self.with_events_timer_clear_id(&id, args) {
                    clear.to_string()
                } else {
                    // `Blob.Length` compared with 0: only the sign of the stored size is observed (issue 6896; blob_length_sign.rs).
                    Self::blob_length_emit_id(&id, node)
                };
                if let Some(e) = self.is_null_or_clear(&id, args)? {
                    return Ok(e);
                }
                let receiver = match &receiver_node {
                    // `CurrReport` is the report whose code is running: the VM takes the running
                    // instance when a report builtin has no receiver.
                    Some(r)
                        if sig.instance
                            && sig.receiver == "Report"
                            && matches!(
                                self.ws.objects[self.oi].kind,
                                ObjKind::Report | ObjKind::ReportExtension
                            )
                            && r.text_string().trim().eq_ignore_ascii_case("CurrReport") =>
                    {
                        None
                    }
                    // `RequestOptionsPage` is the request page of the report whose code is running; it has
                    // no variable to take as a receiver.
                    Some(r)
                        if sig.instance
                            && sig.receiver == "RequestPage"
                            && matches!(
                                self.ws.objects[self.oi].kind,
                                ObjKind::Report | ObjKind::ReportExtension
                            )
                            && is_request_options_page(&r.text_string()) =>
                    {
                        None
                    }
                    Some(r) if sig.receiver == "Enum" && sig.name != "AsInteger" => Some(self.enum_receiver(r, &id)?),
                    // A Label is its text: the variable holds none (reads lower to the constant).
                    Some(r) if sig.instance && sig.receiver == "Label" => Some(Box::new(ir::Arg::Value(self.expr(r)?))),
                    Some(r) if sig.instance => Some(Box::new(match self.place(r) {
                        Ok(p) => ir::Arg::Ref(p),
                        Err(_) => ir::Arg::Value(self.expr(r)?),
                    })),
                    // `this.Run()` in a codeunit runs the codeunit's own instance: its globals see the run, an error is
                    // returned when the result is used, and the record form hands the record to OnRun
                    // (corpus:"LT AJ This Run"/ThisRun_WithOnRunCode, corpus:"LT AJ This Run"/ThisRun_EmptyOnRun,
                    // corpus:"LT AJ This Run"/ThisRun_OnRunRaisesError, corpus:"LT AJ This Run"/ThisRun_WithRecordParameter). The bare `Run()` / `Run(Rec)`
                    // does the same (corpus:"LT AJ This Run"/QZ_BareRun_WithOnRunCode, corpus:"LT AJ This Run"/QZ_BareRun_OnRunRaisesError, corpus:"LT AJ This Run"/QZ_BareRunRec_IfNotRun, the QZ_BareRun* tests).
                    None if sig.instance
                        && id == "Codeunit.Run#1"
                        && self.ws.objects[self.oi].kind == ObjKind::Codeunit
                        && (callee.kind() == SyntaxKind::NameRef
                            || callee.kind() == SyntaxKind::MemberExpr
                                && callee
                                    .children()
                                    .next()
                                    .is_some_and(|r| crate::check::is_this_keyword(&r))) =>
                    {
                        Some(Box::new(ir::Arg::Value(ir::Expr::ThisInstance)))
                    }
                    // A bare page method in a page or page extension (`Update()`, `Close()`) runs on `CurrPage`, as the
                    // `CurrPage.` form does (al-runner issue 6021; the checker resolves it in `check/calls.rs`).
                    None if sig.instance
                        && sig.receiver == "Page"
                        && callee.kind() == SyntaxKind::NameRef
                        && matches!(self.ws.objects[self.oi].kind, ObjKind::Page | ObjKind::PageExtension) =>
                    {
                        let slot = self
                            .globals
                            .get("currpage")
                            .ok_or("`CurrPage` is not lowered for this object")?;
                        Some(Box::new(ir::Arg::Ref(ir::Place::Global(*slot))))
                    }
                    // A bare report method in a report's or report extension's procedure is the `CurrReport.` form: the VM
                    // takes the report whose code runs (corpus:"LT Y36 BRM Tests"/Y36_BareGetter_OnUnrunVariable, corpus:"LT Y36 BRM Tests"/Y36_BareGetter_InsideRun_NoRequestWindow, corpus:"LT Y36 BRM Tests"/Y36_BareGetter_InsideRun_RequestWindow, corpus:"LT Y36 BRM Tests"/WithoutRows, corpus:"LT Y36 BRM Tests"/Y36_BareSetter_ThenRun, corpus:"LT Y36 BRM Tests"/Y36_ExtBareSetter_ThenRun, corpus:"LT Y36 BRM Tests"/Y36_BareGetter_AfterVariableSetter, corpus:"LT Y36 BRM Tests"/Y36_BareSetTableView_ThenRun, also
                    // on a report variable never run and from a report extension; the checker resolves only the pinned names,
                    // `check::calls::BARE_REPORT_MEMBERS`). In a trigger only the read `UseRequestPage` is pinned (`bare_report_receiver`). The bare `RunModal()` and
                    // `Run()` run the report's own instance: the triggers run once, the globals they set read back through the
                    // variable, a second call raises ObjectHasAlreadyBeenRun (corpus:"LT Y40 BRR Tests":
                    // 214-377, corpus master ac3499d6). From a report extension they are not pinned.
                    None if sig.instance
                        && sig.receiver == "Report"
                        && callee.kind() == SyntaxKind::NameRef
                        && matches!(
                            self.ws.objects[self.oi].kind,
                            ObjKind::Report | ObjKind::ReportExtension
                        ) =>
                    {
                        self.bare_report_receiver(node, &sig.name, args.is_empty())?
                    }
                    // An unqualified record method in table code runs on the implicit Rec.
                    None if sig.instance && matches!(sig.receiver.as_str(), "Record" | "Query") => {
                        Some(Box::new(ir::Arg::Ref(self.implicit_rec(node)?)))
                    }
                    // A bare `Run(Page::X, ...)` in a page is the static Page.Run (the checker resolves it, `check::calls`;
                    // corpus:"LT Y47 Unqualified Run", al-runner issue 6590).
                    _ => None,
                };
                let mut out = Vec::new();
                for (i, a) in args.iter().enumerate() {
                    let p = sig
                        .params
                        .get(i)
                        .or_else(|| sig.params.last().filter(|p| p.variadic))
                        .ok_or("too many arguments")?;
                    // `Clear(X)` of a declared DotNet variable goes by place like any other variable.
                    let clears_dotnet =
                        id == "System.Clear#1" && matches!(self.ty_ref(a), Ty::DotNet(al) if !al.is_empty());
                    if let (false, Ty::DotNet(alias)) = (clears_dotnet, self.ty_of(a)) {
                        let receiver_ty = receiver_node.as_ref().map(|r| self.ty_of(r));
                        out.push(ir::Arg::Value(self.dotnet_builtin_arg(
                            &id,
                            p,
                            a,
                            &alias,
                            receiver_ty,
                        )?));
                        continue;
                    }
                    // A bare control name in a field position of a test page method.
                    if a.kind() == SyntaxKind::NameRef
                        && self.res(a).is_none()
                        && matches!(self.ty_ref(a), Ty::Builtin(b) if &**b == "TestField")
                        && receiver_node.as_ref().is_some_and(|r| {
                            matches!(
                                self.ty_of(r),
                                Ty::TestPage(_) | Ty::TestRequestPage(_) | Ty::TestPart(_)
                            )
                        })
                    {
                        let name = al_syntax::ast::significant_green_tokens(a)
                            .find(|t| matches!(t.kind(), SyntaxKind::Ident | SyntaxKind::QuotedIdent))
                            .map(|t| ast::unquote_ident(t.text()))
                            .ok_or("control name")?;
                        let recv = receiver_node.clone().expect("checked");
                        out.push(ir::Arg::Value(self.control_named(&recv, &name)?));
                        continue;
                    }
                    // `Source.CopyFilter(FromField, Target."ToField")`: the target is a field of another
                    // record variable, passed as that record and the field's position.
                    if id == "Record.CopyFilter#1" && i == 1 {
                        let Some(Res::Field { table, id: fid }) = self.res(a).cloned() else {
                            return Err("CopyFilter to something that is not a field of a record".into());
                        };
                        self.readable_field_pos(table, fid)?;
                        let field = self.field_ref(table, fid);
                        let base = match a.kind() {
                            SyntaxKind::MemberExpr => self.place(&a.children().next().ok_or("member base")?)?,
                            _ => self.implicit_rec(a)?,
                        };
                        out.push(ir::Arg::Ref(base));
                        out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::FieldPos(field as u32))));
                        continue;
                    }
                    // `FilterPageBuilder.AddField(Name, Rec."Field", ..)`: the field of a record variable, passed as that record
                    // and the field's position, so that the runtime can check it is a field of the control's table
                    // (corpus:"W3 FilterPage Probe"/RunModal_WithAFilterPageHandler_Confirmed, corpus:"LT PlT FilterPageBuilder"/AddField_Variants).
                    if id.starts_with("FilterPageBuilder.AddField#") && i == 1 {
                        if let Some(Res::Field { table, id: fid }) = self.res(a).cloned() {
                            self.readable_field_pos(table, fid)?;
                            let field = self.field_ref(table, fid);
                            let base = match a.kind() {
                                SyntaxKind::MemberExpr => self.place(&a.children().next().ok_or("member base")?)?,
                                _ => self.implicit_rec(a)?,
                            };
                            out.push(ir::Arg::Ref(base));
                            out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::FieldPos(field as u32))));
                            continue;
                        }
                    }
                    // A field reference is passed for a parameter that names a field (`Param::names_field`); every other
                    // parameter takes the field's VALUE (`RecRef.Field(Buf."Field No.")`, `RecRef.FieldExist(Buf.Name)`).
                    match (p.names_field(), self.res(a).cloned()) {
                        // `Page.RunModal(Id, Rec, Rec."Field")` names the field by its NUMBER (the runtime checks the table has it, errors/
                        // corpus:"LT P106 Run Errors": a literal 999 is "supplied field number '999' cannot be found"); a field position would be wrong
                        // for a table whose numbers have gaps (Segment Line."Contact Via" is field 34, position 30).
                        (true, Some(Res::Field { table, id: fid })) if id.starts_with("Page.Run") => {
                            self.readable_field_pos(table, fid)?;
                            out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(fid as i32))));
                            continue;
                        }
                        (true, Some(Res::Field { table, id: fid })) => {
                            self.named_field_pos(table, fid, &id)?;
                            let field = self.field_ref(table, fid);
                            out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::FieldPos(field as u32))));
                            continue;
                        }
                        // A query column is named by its position in the query's column list.
                        // The query is the table; the column's position in its list is the field number.
                        (true, Some(Res::QueryColumn { query, column })) => {
                            let field = self.field_ref(query, column as u32);
                            out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::FieldPos(field as u32))));
                            continue;
                        }
                        _ => {}
                    }
                    // `Page.FindFirstField(Name, v)` names the control bare. The corpus only
                    // qualifies it (`ListPage."Integer Field"`, corpus:"Test BC Report Handlers"/TestPage_FindFirstField_ByIntegerValue);
                    // what a bare name means (the receiver's controls first?) is not pinned.
                    if p.ty == "TestField"
                        && a.kind() != SyntaxKind::MemberExpr
                        && !matches!(self.res(a), Some(Res::Local(_) | Res::Global(_)))
                    {
                        return Err(format!(
                            "the TestField argument `{}` is a bare control name: only the qualified form is pinned by a corpus test",
                            a.text()
                        ));
                    }
                    let elem = self.builtin_arg_conversion(&id, &p.ty, receiver_node.as_ref(), a)?;
                    // CopyArray writes into its destination in place, so both arrays are passed as places: the destination can be a
                    // row of a two-dimensional array (a copy that is written back), and the source's dimensions are checked at run time.
                    out.push(if p.by_var || (id == "System.CopyArray#1" && i < 2) {
                        self.ref_arg(&id, i, a)?
                    } else if let Some(converted) = elem {
                        ir::Arg::Value(converted)
                    // A Variant argument with a standard format number 3 to 8 raises an error that names the type
                    // 'Variant' (corpus:"LT ScT Fmt Integer"): `System.FormatVariant#1` checks the number when it runs,
                    // a literal, a variable or an expression alike.
                    } else if id.starts_with("System.Format#") && i == 0 {
                        ir::Arg::Value(self.format_value_arg(&id, args, a)?)
                    // The substituted values of StrSubstNo, Message and Error are `Format`ted: an Option
                    // field shows its caption (corpus:"PW XmlPort FmtEval Probe"/Import_Xml_Option,
                    // `%3` of a field with OptionCaption).
                    } else if i > 0
                        && (id.starts_with("Text.StrSubstNo#")
                            || id.starts_with("Dialog.Message#")
                            || id.starts_with("Dialog.Error#"))
                    {
                        // A Decimal field that declares its format is substituted as `Format(Rec.Field)`, the version gate
                        // of an amount without an expression included (corpus:"LT RW Decimal Field Places"/RW_StrSubstNo_DecimalField_TempRecord
                        // RW_StrSubstNo_DecimalField_TempRecord, corpus:"LT RW Decimal Field Places"/RW_StrSubstNo_DecimalField_DatabaseRecord a row read with Get, corpus:"LT RW Decimal Field Places"/RW_MessageError_DecimalField Message and Error; misc/
                        // corpus:"LT SA UA Tests": AutoFormatType 1, 2, 4 and 5 with a field of the row, a
                        // constant code or no expression, Message and Error too). The places are lost through any other carrier
                        // (corpus:"LT RW Decimal Field Places"/RW_StrSubstNo_DecimalField_Carriers: a variable, `(Rec.F)`, `Rec.F + 0`, a FieldRef; corpus:"LT SA UA Tests"
                        // `varA2`). The shapes no corpus test measures are refused (DecimalPlaces beside another AutoFormat).
                        let unpinned = self.decimal_field_format_unpinned(a);
                        let without_expression = self.auto_format_field_without_expression(a);
                        let places = if without_expression.is_none() {
                            self.decimal_field_places(a)
                        } else {
                            None
                        };
                        let expression = if without_expression.is_none() && places.is_none() {
                            self.auto_format_expression_field(a)
                        } else {
                            None
                        };
                        let lowered = match (places, without_expression.or(expression)) {
                            _ if !self.decimal_field_declares_format(a) || self.decimal_field_is_plain(a) => {
                                ir::Arg::Value(self.format_option_field(true, false, a)?)
                            }
                            _ if unpinned.is_some() => ir::Arg::Value(ir::Expr::Refused(unpinned.expect("checked"))),
                            (Some((places, mode)), _) => ir::Arg::Value(ir::Expr::Builtin {
                                id: builtin_id("System.FormatDecimalField#1")?,
                                receiver: None,
                                args: vec![
                                    ir::Arg::Value(self.expr(a)?),
                                    ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(0))),
                                    ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(0))),
                                    ir::Arg::Value(ir::Expr::Const(ir::Const::Text(places))),
                                    ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(mode))),
                                ],
                                ret_used: true,
                            }),
                            (None, Some((record, field_no, kind))) => ir::Arg::Value(ir::Expr::Builtin {
                                id: builtin_id("System.FormatAutoFormatField#1")?,
                                receiver: None,
                                args: vec![
                                    ir::Arg::Value(self.expr(a)?),
                                    ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(0))),
                                    ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(0))),
                                    ir::Arg::Value(ir::Expr::Load(record)),
                                    ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(field_no as i32))),
                                    ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(kind))),
                                ],
                                ret_used: true,
                            }),
                            (None, None) => ir::Arg::Value(ir::Expr::Refused(
                                "StrSubstNo, Message or Error %n of a Decimal field with this DecimalPlaces or AutoFormat: its places are not pinned (docs/probes-needed.md)".into(),
                            )),
                        };
                        match lowered {
                            ir::Arg::Value(e) => ir::Arg::Value(self.auto_format_writer_guard(a, e)?),
                            other => other,
                        }
                    } else {
                        ir::Arg::Value(self.expr(a)?)
                    });
                }
                self.evaluate_option_field_args(&id, &emit_id, args, option_captions, &mut out)?;
                // `--tdd` (ADR-051 decision 10): `Validate(StubField, Value)` checks the stub length as an assignment does.
                if id.starts_with("Record.Validate#") && args.len() == 2 && out.len() == 2 {
                    let ty = self.ty_of(&args[0]);
                    if let ir::Arg::Value(v) = out.pop().expect("two arguments") {
                        let v = self.tdd_fit(&args[0], &ty, v);
                        out.push(ir::Arg::Value(v));
                    }
                }
                // The declared length of a Text or Code variable goes along as a fourth argument.
                if emit_id == "System.EvaluateBounded#1" {
                    if let Some(Ty::Text(Some(n)) | Ty::Code(Some(n))) = args.first().map(|a| self.ty_of(a)) {
                        while out.len() < 3 {
                            out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(0))));
                        }
                        out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(n as i32))));
                    }
                }
                // The record and the field's position go along: the places come from the field's AutoFormatExpression when it runs.
                // A sixth argument: the AutoFormatType of a field without an expression (`auto_format_field_without_expression`), else 0.
                if let (true, Some((record, pos, kind))) =
                    (emit_id == "System.FormatAutoFormatField#1", auto_format_field)
                {
                    while out.len() < 3 {
                        out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(0))));
                    }
                    out.push(ir::Arg::Value(ir::Expr::Load(record)));
                    out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(pos as i32))));
                    out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(kind))));
                }
                // The places, and when they hold (`decimal_field_places`: always, from BC 28 only, or under the measured format
                // strings only).
                if let (true, Some((places, mode))) = (emit_id == "System.FormatDecimalField#1", decimal_field_places) {
                    while out.len() < 3 {
                        out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(0))));
                    }
                    out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Text(places))));
                    out.push(ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(mode))));
                }
                let lowered = ir::Expr::Builtin {
                    id: builtin_id(&emit_id)?,
                    receiver,
                    args: out,
                    ret_used: true,
                };
                match args.first() {
                    Some(a) if id == "System.Format#1" || id == "System.Format#2" => {
                        self.auto_format_writer_guard(a, lowered)
                    }
                    _ => Ok(lowered),
                }
            }
            None => self.no_callee(node, callee, receiver_node.as_ref(), args),
            Some(r) => Err(format!(
                "call `{}` to {} is not lowered yet",
                node.text(),
                match r {
                    Res::Local(_) | Res::Global(_) => "a variable",
                    Res::Field { .. } | Res::QueryColumn { .. } => "a field",
                    Res::EnumValue { .. } | Res::OptionValue(_) => "an enum or option value",
                    Res::ObjectId(_) => "an object id",
                    _ => "this kind of callee",
                }
            )),
        }
    }

    /// A Char argument for a by-value number parameter of a procedure called on a variable of another object (`receiver`
    /// is its kind). A Char variable handed to an Integer parameter of a report procedure fails with 'Unable to convert from
    /// System.Char to System.Int32.' (code Conversion), with and without a report extension that adds an overload, measured on
    /// Windows too (reports/runtime/BvReportCharArg.al:72-116); a local procedure converts it (:160-170, the
    /// runtime's usual conversion). The same call on another codeunit was measured on the Linux tiers only (:140-158), so it
    /// is refused until the Windows check; other receivers, other number types and other Char expressions are not pinned and
    /// are refused. `None`: not such an argument.
    /// Enum metadata calls (`"Name".Names()`, `Var.Ordinals()`, `"Name".FromInteger(n)`) receive the enum itself: its object
    /// index, as an enum constant. `Ns.Sub."Name".FromInteger(n)` names it through its namespace (`Res::NamespacedEnumReceiver`).
    fn enum_receiver(&mut self, r: &SyntaxNode, id: &str) -> L<Box<ir::Arg>> {
        let object = if let Some(Res::NamespacedEnumReceiver(ei)) = self.res(r) {
            let ei = *ei;
            self.assume(al_builtins::assumptions::Assumption::NamespacedEnumReceiver);
            ei
        } else {
            let Ty::Enum(name) = self.ty_of(r) else {
                return Err(format!("{id}: the receiver is not an enum type"));
            };
            self.resolve_obj(ObjKind::Enum, &name)?
        };
        Ok(Box::new(ir::Arg::Value(ir::Expr::Const(ir::Const::Enum(
            object as u32,
            0,
        )))))
    }

    /// Whether routine `routine` of object `object` is local and whether it declares attributes; `(false, true)` for a
    /// routine without a node.
    fn callee_shape(&self, object: usize, routine: usize) -> (bool, bool) {
        self.routine_nodes
            .get(object)
            .get(routine)
            .map_or((false, true), |r| (r.is_local(), r.attributes().next().is_some()))
    }

    fn char_into_number_of_other_object(&self, receiver: ObjKind, param: &Ty, arg: &SyntaxNode) -> L<Option<ir::Expr>> {
        if !matches!(self.ty_ref(arg), Ty::Char)
            || !matches!(
                param,
                Ty::Integer | Ty::BigInteger | Ty::Decimal | Ty::Byte | Ty::Duration
            )
        {
            return Ok(None);
        }
        let variable =
            arg.kind() == SyntaxKind::NameRef && matches!(self.res(arg), Some(Res::Local(_) | Res::Global(_)));
        match receiver {
            ObjKind::Report if variable && matches!(param, Ty::Integer) => Ok(Some(ir::Expr::Fail {
                message: "Unable to convert from System.Char to System.Int32.".into(),
                code: "Conversion".into(),
            })),
            ObjKind::Codeunit if variable && matches!(param, Ty::Integer) => Err(
                "a Char variable into an Integer parameter of another codeunit (measured on Linux only, Windows check queued)".into(),
            ),
            _ => Err(format!(
                "a Char into a {param} parameter of a {receiver} procedure called on a variable: the conversion is not pinned"
            )),
        }
    }

    /// A bare call of a codeunit's own IsDirty in a codeunit with TableNo, outside its OnRun: whether the call is the
    /// codeunit's procedure or Record.IsDirty of the implicit Rec is not pinned (only OnRun is:
    /// corpus:"LT WithAmb"/BN_With_ImplicitWithInTableNoCodeunit, see `Checker::lookup_callable`).
    fn bare_is_dirty_unpinned(&self, node: &SyntaxNode, object: usize, offset: usize) -> L<()> {
        if self.ws.objects[object].kind != ObjKind::Codeunit || self.rec_slot.is_none() {
            return Ok(());
        }
        let named_is_dirty = self.members[object]
            .procedures
            .iter()
            .any(|p| p.offset == offset && p.name.eq_ignore_ascii_case("IsDirty"));
        if !named_is_dirty {
            return Ok(());
        }
        let in_on_run = node
            .ancestors()
            .find_map(ast::Routine::cast)
            .is_some_and(|r| r.is_trigger() && r.name().eq_ignore_ascii_case("OnRun"));
        if in_on_run {
            return Ok(());
        }
        Err("a bare IsDirty() outside OnRun of a codeunit with TableNo: its own procedure or Record.IsDirty is not pinned".into())
    }

    /// A call in a report data item to a name the report and the item's table both declare, in a shape no corpus test
    /// pins (the checker's AR1006, see `Checker::lookup_callable`; corpus:"LT CJ Dataset Tests"/SameNameProcedure_ExtensionField_SaveAsXml pins
    /// only one procedure on each side with the same parameters). Also a bare call in a third object's code to a name a
    /// table and another app's table extension declare with the same parameters (`same_signature_in_two_objects`).
    fn report_item_same_name_refusal(&self, node: &SyntaxNode) -> L<()> {
        let (app, path) = (self.ws.files[self.file].app, &self.ws.files[self.file].path);
        let at: usize = node.text_range().start().into();
        match self.checked.diagnostic_at(app, path, at, &["AR1006"]) {
            Some(d) => Err(d.message.clone()),
            None => Ok(()),
        }
    }

    /// The checker named the returned record in the declaring object's namespace (`Checker::qualify_ret`): the call
    /// runs on the assumption `return-type-declaring-namespace` when that name differs from the declared one.
    fn mark_return_namespace(&mut self, node: &SyntaxNode, object: usize, offset: usize) {
        let declared = self.members[object]
            .procedures
            .iter()
            .find(|p| p.offset == offset)
            .and_then(|p| p.ret.as_ref());
        if let (Some(Ty::Record { table: declared, .. }), Ty::Record { table, .. }) = (declared, self.ty_of(node)) {
            if *declared != table {
                self.assume(al_builtins::assumptions::Assumption::ReturnTypeDeclaringNamespace);
            }
        }
    }

    /// A call of a procedure AL code declares that the lowering refuses: two overloads take the arguments and one needs an
    /// enum conversion (the checker's AR1008, `check/enum_overload.rs`), or the procedure has a twin in a page or report
    /// extension (`twin_call_refusal`). An overload chosen by an assumed rule (AR1009) marks the assumption.
    fn proc_call_refusal(&mut self, node: &SyntaxNode, object: usize, offset: usize) -> L<()> {
        let (app, path) = (self.ws.files[self.file].app, &self.ws.files[self.file].path);
        let at: usize = node.text_range().start().into();
        let here = |code: &str| self.checked.diagnostic_at(app, path, at, &[code]);
        if let Some(d) = here("AR1008") {
            return Err(d.message.clone());
        }
        // The overload choice an enum argument made by the assumed Integer rule (`enum_overload_verdict`).
        if here("AR1009").is_some() {
            self.assume(al_builtins::assumptions::Assumption::EnumOverloadOwnType);
        }
        self.twin_call_refusal(object, offset)
    }

    /// `IsNull` or `Clear` of one argument that `call` lowers apart, or `None`.
    /// - `IsNull` of a `[RunOnClient]` DotNet variable: the variable can never be assigned (its constructor and `Create`
    ///   raise), so it is null (onprem-dotnet/lt-bg-runonclient/BgRunOnClient.al:171-176, :211-223 `ok Yes`; the second pin is
    ///   on corpus master from PR 790).
    /// - `Clear` of a `[RunOnClient]` variable: it stays null (corpus master 92fdde19,
    ///   onprem-dotnet/lt-bg-runonclient/BgRunOnClient.al:454-480 Y16_RunOnClient_ClearAndVariant `cleared isnull=Yes`).
    fn is_null_or_clear(&self, id: &str, args: &[SyntaxNode]) -> L<Option<ir::Expr>> {
        let [a] = args else {
            return Ok(None);
        };
        let shortcut = (id == "System.IsNull#1" || id == "System.Clear#1") && self.run_on_client_var(a).is_some();
        Ok(shortcut.then_some(ir::Expr::Const(ir::Const::Boolean(true))))
    }

    /// The checker's runtime refusal of this call, if any: AL0666 (a builtin newer than the app's runtime) or AR1007
    /// (an app below the runtime floor calls a builtin AL Runner cannot clear for it; al-runner issue 5573).
    pub(crate) fn runtime_refusal(&self, node: &SyntaxNode) -> Option<String> {
        let (app, path) = (self.ws.files[self.file].app, &self.ws.files[self.file].path);
        let at: usize = node.text_range().start().into();
        self.checked
            .diagnostic_at(app, path, at, &["AL0666", "AR1007"])
            .map(|d| format!("{} {}", d.code, d.message))
    }
}

/// The [`ir::BuiltinId`] of a catalog overload id. Every catalog id has one (a test in al-builtins checks it), so
/// this fails only when `builtin_ids.rs` is stale.
impl Lowerer<'_> {
    /// How the text argument `a` of `Error` or `FieldError` is written, as far as the corpus tells the forms apart for
    /// `GetLastErrorText(true)`: a string literal; a Label or TextConst variable of the object or of the routine
    /// (corpus:"LT Err Text Exclude Label", lt-last-error-text-forms/
    /// corpus:"LT LET TextConst", corpus:"LT FETC FieldError Const"); a Text or Code variable of the routine, a
    /// concatenation with `+` or a `StrSubstNo` call (corpus:"LT LET TextVar"/TryTextVar, corpus:"LT LET TextVar"/TryTextVarPercentNoArg, corpus:"LT LET TextVar"/TryTextVarWithArg, corpus:"LT LET TextVar"/TryCodeVar, corpus:"LT LET TextVar"/TryTextVarEmpty, corpus:"LT LET TextVar"/ErrorTextVariable_Asserterror_ExcludeFlag,
    /// corpus:"LT FET FieldError Text"/FieldErrorTextVariable_FilledField_ExcludeFlag, corpus:"LT Err Text Exclude Label"/TryStrSubstNo). Anything else (a global variable, a field,
    /// another call that is not a procedure with a Text result) is `Other`.
    /// The catalog id of `Error(Label, ...)` or `Error(Variable, ...)`: the text `GetLastErrorText(true)` answers depends on
    /// how the text is written (al_builtins::native::ErrorTextForm); a string literal keeps `Dialog.Error#2` (corpus
    /// corpus:"LT P86 Last Error"/PlainError_Exclude).
    fn error_variant_id(&mut self, args: &[SyntaxNode]) -> String {
        use al_builtins::native::ErrorTextForm;
        if args.first().is_some_and(|a| self.is_user_proc_text(a)) {
            self.assume(al_builtins::assumptions::Assumption::ErrorTextProcedureResult);
        }
        // `Error(<global Text or Code variable>)`: the measured shapes answer as a local Text variable does
        // (`error_global_text.rs`); every other keeps `Dialog.ErrorNotLiteral#1`.
        if let Some(id) = super::error_global_text::global_text_error_id(self, args) {
            return id.to_string();
        }
        match args.first().map_or(ErrorTextForm::Other, |a| self.error_text_form(a)) {
            ErrorTextForm::Constant => "Dialog.ErrorConstant#1",
            ErrorTextForm::Computed | ErrorTextForm::Literal => "Dialog.ErrorComputed#1",
            ErrorTextForm::Other => "Dialog.ErrorNotLiteral#1",
        }
        .to_string()
    }

    /// The catalog id of a call whose `GetLastErrorText(true)` depends on how its text is written, other than `Error`.
    fn error_text_variant_id(&self, id: &str, args: &[SyntaxNode]) -> Option<String> {
        use al_builtins::native::ErrorTextForm;
        let literal = || matches!(self.error_text_form(&args[0]), ErrorTextForm::Literal);
        if id.starts_with("ErrorInfo.Create#") && matches!(args.len(), 1 | 2) && literal() {
            // The form of the message is what `GetLastErrorText(true)` after `FieldError(Field, ErrorInfo)` answers by
            // (corpus:"LT SN LET More Forms"/TryFieldErrorInfo, corpus:"LT SN LET More Forms"/FieldErrorInfoAndBlankDateTime_ExcludeFlag).
            Some("ErrorInfo.CreateLiteral#1".to_string())
        } else if matches!(id, "Record.FieldError#1" | "Record.FieldError#2") && args.len() == 2 {
            Some(self.field_error_variant_id(id, args))
        } else if id.starts_with("FieldRef.FieldError#") && args.len() == 1 && literal() {
            // Only a literal is measured on a FieldRef (corpus-pr2462:"LT EXI FieldError Info"/FieldRefForms).
            Some("FieldRef.FieldErrorLiteral#1".to_string())
        } else {
            None
        }
    }

    /// The catalog id of `FieldError(Field, Text)`: as for `Error`, the flag's text depends on how the text is written.
    /// Only a Label or TextConst of the object is pinned (corpus:"LT FETC FieldError Const"); a local one stays refused.
    fn field_error_variant_id(&self, id: &str, args: &[SyntaxNode]) -> String {
        use al_builtins::native::ErrorTextForm;
        let local_label = args
            .get(1)
            .is_some_and(|a| matches!(self.res(a), Some(Res::Local(_))) && matches!(self.ty_of(a), Ty::Label));
        match args.get(1).map_or(ErrorTextForm::Other, |a| self.error_text_form(a)) {
            ErrorTextForm::Constant if local_label => id,
            ErrorTextForm::Constant => "Record.FieldErrorConstant#1",
            ErrorTextForm::Computed | ErrorTextForm::Literal => "Record.FieldErrorComputed#1",
            ErrorTextForm::Other => id,
        }
        .to_string()
    }

    /// `a` is a call of an AL procedure that returns a Text or a Code.
    fn is_user_proc_text(&self, a: &SyntaxNode) -> bool {
        a.kind() == SyntaxKind::CallExpr
            && matches!(self.res(a), Some(Res::Proc { .. }))
            && matches!(self.ty_of(a), Ty::Text(_) | Ty::Code(_))
    }

    pub(crate) fn error_text_form(&self, a: &SyntaxNode) -> al_builtins::native::ErrorTextForm {
        use al_builtins::native::ErrorTextForm;
        if a.kind() == SyntaxKind::Literal {
            return ErrorTextForm::Literal;
        }
        let ty = self.ty_of(a);
        match a.kind() {
            SyntaxKind::BinExpr
                if matches!(ty, Ty::Text(_) | Ty::Code(_))
                    && sig_tokens(a).first().is_some_and(|t| t.text() == "+") =>
            {
                return ErrorTextForm::Computed;
            }
            SyntaxKind::CallExpr => {
                let strsubstno = matches!(self.res(a), Some(Res::Builtin(i)) if i.starts_with("Text.StrSubstNo#"));
                // A procedure's Text or Code result is a value: a Label returned as text answers the redacted text
                // (corpus:"LT Err Text Exclude Label"/ExcludeFlag_LabelHandedOnAsText, corpus:"LT LET Origin Source"/LabelAsText, ExcludeFlag_LabelHandedOnAsText
                // `proc_true`). Only that shape is pinned (`error-text-procedure-result`).
                let user_proc_text =
                    matches!(self.res(a), Some(Res::Proc { .. })) && matches!(ty, Ty::Text(_) | Ty::Code(_));
                return if strsubstno || user_proc_text {
                    ErrorTextForm::Computed
                } else {
                    ErrorTextForm::Other
                };
            }
            _ => {}
        }
        match (self.res(a), ty) {
            // A local Label or TextConst answers as a global one does, for every argument type and property
            // (corpus:"LT Err Text Exclude Label"/ExcludeFlag_LocalLabelNoArgsOneArgTwoArgs, corpus:"LT Err Text Exclude Label"/ExcludeFlag_LocalLabelArgumentTypes, corpus:"LT Err Text Exclude Label"/ExcludeFlag_LocalLabelCommentLockedMaxLengthCrLf, corpus:"LT Err Text Exclude Label"/ExcludeFlag_LabelHandedOnAsText, corpus:"LT Err Text Exclude Label"/ExcludeFlag_LocalLabelAsserterrorAndCodeunitRun; corpus:"LT LET TextConst"/ErrorTextConst_LocalTextConst_ExcludeFlag).
            (Some(Res::Global(_) | Res::Local(_)), Ty::Label) => ErrorTextForm::Constant,
            (Some(Res::Local(_)), Ty::Text(_) | Ty::Code(_)) => ErrorTextForm::Computed,
            _ => ErrorTextForm::Other,
        }
    }
}

/// The builtins whose Integer parameter reads a Decimal itself and has a clean pin, so they get no conversion and no
/// assumption here: the text functions (al-builtins `textfns::int_or_decimal`; text/text-methods/PadStr.Codeunit.al:122-235 and
/// the CopyStr, DelStr, InsStr and SelectStr `*Decimal*` tests) and `Enum.FromInteger`, whose Variant holding a Decimal is
/// pinned (al-language/types/enum-option/EnumFromIntegerVariant.al:41 `FromInteger_VariantHolding`, answered by the Decimal
/// arm of `enum_from_integer`), `Random` (format-evaluate/AjScalars.al:393 `Random_Decimal_1_5`, ConversionCast), `Record.Next`
/// (record/NextFraction_risky.al:26 `P98_Next_FractionLiteral`) and `DMY2Date` (types/Y81DMY2Date.al:183
/// `Y81_DMY2Date_DecimalArguments`, format-evaluate/Y71EvaluateDashedDates.al:207 `DMY2Date_ArgumentKinds`).
fn builtin_reads_decimal_itself(id: &str) -> bool {
    matches!(
        id,
        "Text.CopyStr#1"
            | "Text.DelStr#1"
            | "Text.InsStr#1"
            | "Text.PadStr#1"
            | "Text.SelectStr#1"
            | "Enum.FromInteger#1"
            | "System.Random#1"
            | "System.DMY2Date#1"
            | "Record.Next#1"
    )
}

pub(super) fn builtin_id(id: &str) -> Result<ir::BuiltinId, String> {
    ir::BuiltinId::of(id).ok_or_else(|| format!("builtin {id} has no builtin id (regenerate builtin_ids.rs)"))
}

/// The parameter type name a collection element of type `t` stands for, in the spelling of the
/// builtin catalog (empty when no DotNet value may be passed for it).
pub(super) fn element_param_name(t: &Ty) -> String {
    match t {
        Ty::Integer => "Integer",
        Ty::BigInteger => "BigInteger",
        Ty::Decimal => "Decimal",
        Ty::Boolean => "Boolean",
        Ty::Char => "Char",
        Ty::Byte => "Byte",
        Ty::Text(_) => "Text",
        Ty::Code(_) => "Code",
        Ty::Date => "Date",
        Ty::Time => "Time",
        Ty::DateTime => "DateTime",
        Ty::Duration => "Duration",
        Ty::Guid => "Guid",
        Ty::Variant => "Variant",
        Ty::DotNet(_) => "DotNet",
        _ => "",
    }
    .to_string()
}

/// `RequestOptionsPage` or `CurrReport.RequestOptionsPage`: the request page of the report whose code is running.
fn is_request_options_page(text: &str) -> bool {
    text.trim()
        .rsplit('.')
        .next()
        .is_some_and(|last| last.eq_ignore_ascii_case("RequestOptionsPage"))
}

impl Lowerer<'_> {
    /// A call the checker resolved no callee for (the `None` arm of `call`): what is pinned about such a call, else the
    /// refusal of `unresolved_call`.
    fn no_callee(
        &mut self,
        node: &SyntaxNode,
        callee: &SyntaxNode,
        receiver_node: Option<&SyntaxNode>,
        args: &[SyntaxNode],
    ) -> L<ir::Expr> {
        // The checker refused a builtin of a newer runtime (ADR-015 3.3): say why.
        if let Some(why) = self.runtime_refusal(node) {
            return Err(why);
        }
        // `Window.Open(..)` in a report extension, where `Window` is a variable of the base report.
        if let Some(why) = self.base_member(callee) {
            return Err(why);
        }
        // `CurrPage.<AddIn>.Method()`: the add-in was never created, so the call raises an error when it runs (ADR-027
        // section 3 row 18; corpus:"LT AC ControlAddIn" TZ_*), and code that never reaches it runs (Base Application's
        // "Item Tracking Lines" calls its barcode add-in only after the client said it is supported).
        if callee.kind() == SyntaxKind::MemberExpr {
            if let Some(control) = callee.children().next().and_then(|b| self.usercontrol_name(&b)) {
                return Ok(self.control_add_in_call(node, control, args));
            }
        }
        // A procedure of a control add-in called through a `ControlAddIn` variable or parameter (al-runner issue 6154: a page
        // part keeps the add-in its host page handed it, and a flag guards every call). Which add-in such a variable holds,
        // and what the call does in a test session, is not pinned: the call refuses when it runs, and code that does not
        // reach it runs.
        if receiver_node
            .is_some_and(|r| matches!(self.ty_of(r), Ty::Builtin(ref n) if n.eq_ignore_ascii_case("ControlAddIn")))
        {
            return Ok(ir::Expr::Refused(format!(
                "call `{}`: a procedure of a control add-in held by a ControlAddIn variable (not pinned)",
                node.text()
            )));
        }
        // `--tdd`: `Target.Missing().Insert()`, a stub site used as a receiver, says why it is refused. The stub site is a
        // call with no callee the checker resolved (see `tdd_stub`).
        if let Some(why) = self.refused_stub(receiver_node) {
            self.unresolved_call = true;
            return Err(why);
        }
        Err(self.unresolved_call(node))
    }

    /// `--tdd`: the reason the checker gave for refusing `receiver`, when it is a refused stub site.
    fn refused_stub(&self, receiver: Option<&SyntaxNode>) -> Option<String> {
        match receiver.and_then(|r| self.res(r)) {
            Some(Res::TddStub(site)) => match &site.ret {
                crate::check::tdd::TddRet::Refused(why) => Some(why.clone()),
                _ => None,
            },
            _ => None,
        }
    }

    /// The reason that refuses a call the checker resolved no callee for. The object is noted
    /// (`Lowered::unresolved_calls`): after a declaration of a codeunit changes, such a call may resolve to it, and the
    /// incremental compile cannot tell (`incremental::readers`).
    fn unresolved_call(&mut self, node: &SyntaxNode) -> String {
        self.unresolved_call = true;
        format!("call `{}` has no callee the checker resolved", node.text())
    }
}
