//! Lowering of `Call()[i]`: an element of the array a procedure returns. One rule for every element type and number of
//! dimensions; what BC does is in the assumption `returned-array-element`.

use super::*;
use al_syntax::ast::NodeText;

/// The element types the probes measured. An array of `List` or `Dictionary` does not compile (AL0408); a type that is not
/// here has no cell and keeps the refusal of an index over a call.
fn is_measured_element(ty: &Ty) -> bool {
    match ty {
        Ty::Integer | Ty::BigInteger | Ty::Decimal | Ty::Boolean | Ty::Char | Ty::Text(_) | Ty::Code(Some(_)) => true,
        Ty::Date | Ty::Time | Ty::DateTime | Ty::Duration | Ty::DateFormula | Ty::Guid => true,
        Ty::Option(_) | Ty::Enum(_) | Ty::Variant | Ty::Record { .. } => true,
        Ty::Object(kind, _) => matches!(kind, ObjKind::Codeunit | ObjKind::Interface),
        Ty::Builtin(name) => ["RecordId", "JsonObject", "JsonToken", "JsonArray", "JsonValue"].contains(&&**name),
        _ => false,
    }
}

impl Lowerer<'_> {
    /// The lowering of `Call()[i]` for a shape `returned_array_element` accepts: the call, then each index in order, and the
    /// assumption when the shape is not one of the two pinned cells.
    pub(super) fn returned_element_expr(&mut self, n: &SyntaxNode) -> L<ir::Expr> {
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
    /// pull requests 2367 (`ReturnedArrayElement.al`), 2543 (`ReturnedArrayIndexCall.al`, `ReturnedArrayTypes.al`), 2556
    /// (`ReturnedArrayConsumers.al`) and 2570 (`ReturnedArrayByValueParam.al`; the runtime refuses the elements that died with the frame that owned their array, al-vm `returned_array.rs`);
    /// two cells are pinned (`is_pinned_returned_element`), the rest runs through
    /// the assumption `returned-array-element`. The shape, each fact by equality with the cells:
    /// - the call is a call of a procedure of a codeunit, an interface or a table (a variable, a parameter, an array element,
    ///   `this`, the object's own call, a call result and a record method are all measured, so the receiver is not read);
    /// - the result has one index per dimension, in any grouping (`[i, j]` and `[i][j]`); a row (fewer indexes than
    ///   dimensions) is not measured as a value and stays refused;
    /// - the element type is one the cells hold (`is_measured_element`);
    /// - every index is an Integer expression; it may call a procedure, written with or without parentheses: the receiver call
    ///   runs first, then the index, then the element is read off the array as it is then (a view of the global or `var`
    ///   array an `exit` returns, a copy made at return for a named result or a by-value parameter; the runtime holds the
    ///   same array in the first case and a copy in the second). A Decimal or Text index stays refused;
    /// - any number of dimensions: each is checked on its own, 3 and 10 dimensions measured the same as 2.
    ///
    /// Returns the call and the indexes in order, and whether the shape is one of the two pinned cells.
    pub(super) fn returned_array_element(&self, n: &SyntaxNode) -> Option<(SyntaxNode, Vec<SyntaxNode>, bool)> {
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
        let measured_callee = base.kind() == SyntaxKind::CallExpr
            && matches!(
                base.children().next().and_then(|c| self.res(&c).or_else(|| self.res(&base))),
                Some(Res::Proc { object, .. })
                    if matches!(self.ws.objects[*object].kind, ObjKind::Codeunit | ObjKind::Interface | ObjKind::Table)
            );
        let integer_indexes = indexes.iter().all(|i| matches!(self.ty_ref(i), Ty::Integer));
        (measured_callee && is_measured_element(element) && integer_indexes && indexes.len() == dims.len()).then(|| {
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

    /// A record that is a value and no place: what a procedure returns, or an element of the array it returns.
    pub(super) fn is_record_value(&self, n: &SyntaxNode) -> bool {
        n.kind() == SyntaxKind::CallExpr || self.returned_array_element(n).is_some()
    }

    /// `GetLocation(Code)."Bin Mandatory"`, `P.GetRecs()[2].Name`: a field of a record value. The value is evaluated and the field
    /// read off the record it gives. No corpus test reads a field of a returned record (docs/probes-needed.md).
    pub(super) fn field_of_record_value(&mut self, base: &SyntaxNode, table: usize, id: u32) -> L<ir::Expr> {
        self.readable_field_pos(table, id)?;
        if self.is_coverage_test_id(table, id) {
            return Err(al_builtins::platform::coverage_test_id_refusal(
                "the Test ID of a record a procedure returns",
            ));
        }
        let field = self.field_ref(table, id);
        Ok(ir::Expr::FieldOf(Box::new(self.expr(base)?), field))
    }
}
