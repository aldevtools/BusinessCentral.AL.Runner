//! A compound assignment whose right side is the `Value` of a FieldRef: the value is typed Joker, and no compound
//! assignment takes a Joker (al-runner issue 9283).
//!
//! The AL compilers of BC 27, 28 and 29 report AL0175 (`Operator '<op>' cannot be applied to operands of type '<left>'
//! and 'Joker'`) at the statement; `I := FR.Value()` compiles (corpus:"PZ Find Directions"/TryRecordRefFind). Pinned by
//! must-not-compile 3834, 3835, 3850-3861 and 3869-3875 (corpus 600cb7324).
//!
//! The base shape (3834) is a local Integer `+=` the `Value()` of a local FieldRef. Each other pin varies one fact from
//! it, and a statement that varies two facts or more is not pinned and compiles as before. The facts:
//! - the left name: a parameter, a `var` parameter, a global or a named return value instead of a local (3850-3852,
//!   3873), and not a field that shadows a same-named variable;
//! - the left type and operator: Integer with `-=`, `*=` or `/=` (3835, 3860, 3861), or Decimal, BigInteger or Text
//!   (no length) with `+=` (3856-3858);
//! - the right side: the FieldRef a parameter, `var` parameter, global or named return value (3855, 3872, 3874,
//!   3875), an element of an array of FieldRef (3854), `RecRef.Field(<number>)` (3853), `RecRef.FieldIndex(<n>)`
//!   (3869), `KeyRef.FieldIndex(<n>)` (3870), the array, RecordRef or KeyRef a local variable in the last three, or a call of a procedure that returns a FieldRef (3871), or `Value`
//!   without parentheses (3859).
use super::*;

impl Checker<'_> {
    /// AL0175 for the assignment statement `stmt`, `lhs <op>= rhs`, where `lhs` (`target` its type) and `rhs` are of
    /// the measured shapes.
    pub(crate) fn al_compound_joker(
        &mut self,
        sc: &Scope,
        stmt: &SyntaxNode,
        lhs: &SyntaxNode,
        target: &Ty,
        rhs: &SyntaxNode,
    ) {
        let op = al_syntax::ast::significant_green_tokens(stmt).find_map(|t| match t.kind {
            SyntaxKind::PlusAssign => Some("+="),
            SyntaxKind::MinusAssign => Some("-="),
            SyntaxKind::StarAssign => Some("*="),
            SyntaxKind::SlashAssign => Some("/="),
            _ => None,
        });
        let Some(op) = op else { return };
        // Facts of the statement that differ from the base shape (3834).
        let mut varies = u8::from(op != "+=");
        let left = match target {
            Ty::Integer => "Integer",
            Ty::Decimal if op == "+=" => "Decimal",
            Ty::BigInteger if op == "+=" => "BigInteger",
            Ty::Text(None) if op == "+=" => "Text",
            _ => return,
        };
        varies += u8::from(left != "Integer");
        // What the left name resolves to, as the resolver recorded it: a field that shadows a same-named variable (a
        // page's source-table field, a `with` record's field) is not judged.
        let l = lhs.text_range();
        let left_is_var = lhs.kind() == SyntaxKind::NameRef
            && matches!(
                self.resolutions
                    .get(&(sc.file, l.start().into(), l.end().into()))
                    .map(Res::inner),
                Some(Res::Local(_) | Res::Global(_))
            );
        varies += u8::from(!is_local_var_ref(lhs));
        let right = if left_is_var {
            self.fieldref_value_read(sc, rhs)
        } else {
            None
        };
        if right.is_some_and(|r| varies + r <= 1) && !self.in_dependency(sc.file) {
            self.diag(
                sc,
                stmt,
                "AL0175",
                format!("Operator '{op}' cannot be applied to operands of type '{left}' and 'Joker'"),
            );
        }
    }

    /// How many facts of `rhs` differ from the base shape (a local FieldRef's `Value()`) when it reads a FieldRef's
    /// value in a measured form (`X.Value()` without arguments or `X.Value`, X one of the measured receivers); `None`
    /// when it is not such a read.
    fn fieldref_value_read(&self, sc: &Scope, rhs: &SyntaxNode) -> Option<u8> {
        if !self.is_fieldref_value(sc, rhs) {
            return None;
        }
        let (member, bare) = match rhs.kind() {
            SyntaxKind::CallExpr => {
                let no_args = rhs
                    .children()
                    .nth(1)
                    .is_some_and(|list| list.children().next().is_none());
                match rhs.children().next() {
                    Some(m) if no_args => (m, false),
                    _ => return None,
                }
            }
            SyntaxKind::MemberExpr => (rhs.clone(), true),
            _ => return None,
        };
        let receiver = member
            .children()
            .next()
            .filter(|_| member.kind() == SyntaxKind::MemberExpr)?;
        let in_scope = |n: &SyntaxNode| n.kind() == SyntaxKind::NameRef && sc_has_var(sc, &name_of(n).to_lowercase());
        // A FieldRef variable in scope: 0 for a local (3834), 1 for a parameter, `var` parameter, global or named
        // return value (3855, 3872, 3874, 3875).
        let variable = |n: &SyntaxNode| in_scope(n).then(|| u8::from(!is_local_var_ref(n)));
        if bare {
            // 3859: `I += FR.Value`, FR a local.
            return variable(&receiver).map(|v| 1 + v);
        }
        match receiver.kind() {
            SyntaxKind::NameRef => variable(&receiver),
            // 3854: an element of an array of FieldRef.
            // The array a local variable (0), else a parameter, `var` parameter or global: a second fact.
            SyntaxKind::IndexExpr => receiver
                .children()
                .next()
                .filter(|base| in_scope(base))
                .map(|base| 1 + u8::from(!is_local_var_ref(&base))),
            // 3853, 3869, 3870: `RecRef.Field(<number>)`, `RecRef.FieldIndex(<n>)`, `KeyRef.FieldIndex(<n>)`; 3871: a
            // procedure that returns a FieldRef.
            SyntaxKind::CallExpr => {
                let r = receiver.text_range();
                let res = self
                    .resolutions
                    .get(&(sc.file, r.start().into(), r.end().into()))
                    .map(Res::inner);
                let measured = matches!(
                    res,
                    Some(Res::Builtin(id))
                        if id == "RecordRef.Field#2" || id == "RecordRef.FieldIndex#1" || id == "KeyRef.FieldIndex#1"
                ) || matches!(res, Some(Res::Proc { .. }));
                // The RecordRef or KeyRef a local variable (0), else a parameter, `var` parameter, global or return
                // value: a second fact. A procedure's receiver is not read (3871).
                let builtin = matches!(res, Some(Res::Builtin(_)));
                let base = receiver.children().next().and_then(|callee| callee.children().next());
                let non_local = builtin && !base.is_some_and(|b| is_local_var_ref(&b));
                measured.then_some(1 + u8::from(non_local))
            }
            _ => None,
        }
    }
}
