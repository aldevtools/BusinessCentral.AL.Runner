//! The client compile of a Boolean control expression (`Visible`, `Editable`, `Enabled`, `HideValue`): BC compiles these again on
//! the client when the page opens, with a grammar of its own. [`client_expression`] names what that compile does that the
//! runtime cannot follow, [`binary_arithmetic`] whether the expression has an operator that grammar lacks; the lowering
//! (`lower/page_client_expr.rs`) decides what each case does.
//! [`xor_client_error`] writes BC's message for an expression with `xor`, which that grammar lacks too.
//! Entry points: `client_expression`, `binary_arithmetic`, `xor_client_error`.
use al_ir::ArithOp;

/// BC's message for a page control expression with `xor`, which the client compile quotes as it rewrites it: a page
/// variable as `p<id>p<id><Name>`, parentheses spaced, and the position of `xor` in that text (al-runner issue 12096).
/// Only the written forms a cell has, over `globals` (the page's variables as declared, written the same way):
/// `A xor B` and `A xor true` (ControlExpressionXor.al XorExpr_Editable_OpenEdit_RaisesExpressionParse, corpus pull
/// request 2921; ControlExpressionXorShapes.al XorShape_Reversed_OpenEdit_RaisesExpressionParse, XorShape_Literal_OpenEdit_RaisesExpressionParse, corpus pull request
/// 2933), and `(A xor B) and A` (XorShape_Nested_OpenEdit_RaisesExpressionParse). `None`: any other form.
pub fn xor_client_error(value: &str, page_id: u32, globals: &[String]) -> Option<String> {
    // Every page id a cell has is five digits long (ControlExpressionXorCounts.al, pages 712xx,
    // corpus pull request 3026); the corpus's id ranges have no other length.
    if !(10_000..100_000).contains(&page_id) {
        return None;
    }
    let variable = |w: &str| {
        // As declared, quotes aside; a quoted name must be written quoted.
        let quoted = w.strip_prefix('"').and_then(|w| w.strip_suffix('"'));
        if !globals.iter().any(|g| g == quoted.unwrap_or(w)) {
            return None;
        }
        // A quoted name keeps its quotes around the rewritten one (XorCount_Quoted_, a name with a space).
        if let Some(name) = quoted {
            let plain = name.contains(' ') && name.chars().all(|c| c.is_ascii_alphanumeric() || c == ' ');
            return plain.then(|| format!("\"p{page_id}p{page_id}{name}\""));
        }
        // One character, long and underscore names: XorCount_Short_, XorCount_Long_, XorCount_Underscore_.
        let plain = w.chars().all(|c| c.is_ascii_alphanumeric() || c == '_');
        plain.then(|| format!("p{page_id}p{page_id}{w}"))
    };
    let pair = |t: &str| {
        let (a, b) = t.split_once(" xor ")?;
        let right = match b {
            "true" => b.to_string(),
            _ if a != b => variable(b)?,
            _ => return None,
        };
        Some((variable(a)?, right))
    };
    let (text, tail) = match value.strip_prefix('(') {
        Some(rest) => {
            let (inner, c) = rest.split_once(") and ")?;
            let (a, b) = pair(inner)?;
            if b == "true" || inner.split_once(" xor ")?.0 != c {
                return None;
            }
            (
                format!("( {a} xor {b} ) and {a}"),
                "Expected the following character: ).",
            )
        }
        None => {
            let (a, b) = pair(value)?;
            (format!("{a} xor {b}"), "End of expression expected..")
        }
    };
    let index = text.find(" xor ")? + 1;
    Some(format!(
        "Error compiling dynamic control expression: '{text}' at index '{index}'. The error is: {tail}"
    ))
}

/// Why BC cannot run a Boolean control expression (`Visible`, `Editable`, `Enabled`, `HideValue`) the way the runtime
/// would: BC compiles these on the client when the page opens ("dynamic control expression"), with a grammar of its own.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ClientExpr {
    /// The client compile fails on every measured BC version: the page is refused.
    Refused(String),
    /// A BigInteger literal (`0L`): the client compile fails on BC 27 (`Not a valid number`) and runs from BC 28
    /// (corpus:"LT CC Page Leads"/Expr_BigIntegerLiteral_Enabled, Expr_BigIntegerLiteral_Enabled, `#if BC28PLUS`).
    BigIntegerLiteral(String),
    /// A qualified value through a member of a variable (`E.Mode::Beta`): BC replaces it by its constant before the client
    /// compile when `E` is a global Record variable and `Mode` an Enum field (corpus:"LT CC Page Leads"/VisibleExpr_V1_MemberEnumValue, corpus:"LT CC Page Leads"/VisibleExpr_V2_MemberEnumValue, corpus:"LT CC Page Leads"/VisibleExpr_V3_MemberEnumValue,
    /// corpus:"LT CC Page Leads"/VisibleExpr_V6_MemberEnumValue). It runs only where the lowering confirms those types; the text is the refusal reason for when it cannot.
    QualifiedThroughMember(String),
}

/// What the client compile of Boolean control expression `value` does that the runtime cannot follow, or `None`.
///
/// Pinned failures (corpus:"LT CC Page Leads"): a member of a procedure's result (`GetRow().Flag`, corpus:"LT CC Page Leads"/Expr_RecordReturningProcedure_Editable,
/// "The type of function 'GetRow' is unknown."), a date literal (`Rec.D = 0D`, corpus:"LT CC Page Leads"/Expr_DateEqualsZeroDate_Editable, "Not a valid number."), a member of a
/// global record (`GlobalRow.Grp = 2`, corpus:"LT CC Page Leads"/Expr_GlobalRecord_ActionEnabled, "The identifier 'GlobalRow.Grp' could not be found."). The error texts carry an
/// index and a rewritten expression whose rule is not pinned, so these are refused, not raised. A call, a time or datetime
/// literal and a member of anything but `Rec`, `xRec` or `this` are refused with them: their client compile is not pinned
/// (Base Application and the System Application use none of them).
///
/// One member of something else passes the scan: a qualified value through one member of a variable (`E.Mode::Beta`,
/// `E."Mode Two"::"Gamma Delta"`), as [`ClientExpr::QualifiedThroughMember`]. BC compiles and runs it for an Enum field of
/// a global Record variable (corpus:"LT CC Page Leads"/VisibleExpr_V1_MemberEnumValue, corpus:"LT CC Page Leads"/VisibleExpr_V2_MemberEnumValue, corpus:"LT CC Page Leads"/VisibleExpr_V3_MemberEnumValue, corpus:"LT CC Page Leads"/VisibleExpr_V6_MemberEnumValue, VisibleExpr_V1 to V6); the lowering checks
/// those types (`lower/page_client_expr.rs`) and refuses every other case.
pub fn client_expression(value: &str) -> Option<ClientExpr> {
    scan(value).0
}

/// The binary arithmetic operators (`div`, `mod`, `*`, `/`, `+`, a binary `-`) of Boolean control expression `value`, each
/// once in the order met, or none when it has a form the client compile fails on: the client grammar has none (pages/controls/ControlExpressionArithmetic.al,
/// open corpus PR 1706). A unary minus and a negative literal are no arithmetic there (VisibleNegateFalse,
/// VisibleNegLiteralFalse). What BC does depends on the property and where the control sits (the VM's
/// `pages/client_arithmetic.rs`).
pub fn binary_arithmetic(value: &str) -> Vec<ArithOp> {
    match scan(value) {
        (Some(ClientExpr::Refused(_)), _) => Vec::new(),
        (_, ops) => ops,
    }
}

/// [`client_expression`] of `value`, and its binary arithmetic operators.
fn scan(value: &str) -> (Option<ClientExpr>, Vec<ArithOp>) {
    let b: Vec<char> = value.chars().collect();
    let mut i = 0;
    let mut prev_word: Option<String> = None;
    let mut big = None;
    let mut through_member = false;
    // Whether the last token ended an operand, so a `+`, `-`, `div` or `mod` after it is binary; and the operators met.
    let (mut operand, mut ops) = (false, Vec::new());
    let mut met = |op: ArithOp| {
        if !ops.contains(&op) {
            ops.push(op)
        }
    };
    let refuse = |what: &str| {
        let why = format!(
            "{what} in the dynamic control expression `{}` (BC compiles it on the client when the page opens; not pinned)",
            value.trim()
        );
        (Some(ClientExpr::Refused(why)), Vec::new())
    };
    while i < b.len() {
        let c = b[i];
        if c == '\'' {
            i += 1;
            while i < b.len() {
                if b[i] == '\'' {
                    if b.get(i + 1) == Some(&'\'') {
                        i += 2;
                        continue;
                    }
                    break;
                }
                i += 1;
            }
            i += 1;
            prev_word = None;
            operand = true;
            continue;
        }
        let word = if c == '"' {
            let start = i;
            i += 1;
            while i < b.len() && b[i] != '"' {
                i += 1;
            }
            i += 1;
            Some(b[start..i.min(b.len())].iter().collect::<String>())
        } else if c.is_ascii_digit() {
            let start = i;
            while i < b.len()
                && (b[i].is_ascii_alphanumeric() || b[i] == '.' && b.get(i + 1).is_some_and(|d| d.is_ascii_digit()))
            {
                i += 1;
            }
            let lit: String = b[start..i].iter().collect::<String>().to_ascii_lowercase();
            if lit.ends_with('d') || lit.ends_with('t') {
                return refuse("a date or time literal");
            }
            if lit.ends_with('l') {
                big = Some(ClientExpr::BigIntegerLiteral(format!(
                    "a BigInteger literal in the dynamic control expression `{}`: a BC version without gate BigIntegerLiteralInControlExpressionFrom28 fails to compile it when the page opens \
                     (testpage/CcPageLeads.al:801-808; the error text's index rule is not pinned)",
                    value.trim()
                )));
            }
            prev_word = None;
            operand = true;
            continue;
        } else if c.is_alphabetic() || c == '_' {
            let start = i;
            while i < b.len() && (b[i].is_alphanumeric() || b[i] == '_') {
                i += 1;
            }
            Some(b[start..i].iter().collect::<String>())
        } else {
            None
        };
        if let Some(w) = word {
            let lower = w.to_ascii_lowercase();
            let keyword = ["and", "or", "not", "xor", "div", "mod", "in"].contains(&lower.as_str());
            match lower.as_str() {
                "div" if operand => met(ArithOp::Div),
                "mod" if operand => met(ArithOp::Mod),
                _ => {}
            }
            operand = !keyword;
            prev_word = Some(w);
            continue;
        }
        if c.is_whitespace() {
            i += 1;
            continue;
        }
        // A unary minus (`-Rec.X > 0`, `X < -1`) is evaluated like any comparison (ControlExpressionArithmetic.al
        // VisibleNegateFalse, VisibleNegLiteralFalse, EditableNegateTrue, EditableNegLiteralTrue); a unary plus is as before.
        match c {
            '*' => met(ArithOp::Times),
            '/' => met(ArithOp::Slash),
            '+' if operand => met(ArithOp::Plus),
            '-' if operand => met(ArithOp::Minus),
            _ => {}
        }
        operand = matches!(c, ')' | ']');
        match c {
            '(' => {
                if let Some(w) = &prev_word {
                    if !["and", "or", "not", "xor", "div", "mod", "in"].contains(&w.to_ascii_lowercase().as_str()) {
                        return refuse("a call");
                    }
                }
            }
            '.' if b.get(i + 1) != Some(&'.') => match &prev_word {
                Some(w) if ["rec", "xrec", "this"].contains(&w.trim_matches('"').to_ascii_lowercase().as_str()) => {}
                Some(_) if member_then_scope(&b, i + 1) => through_member = true,
                _ => return refuse("a member access"),
            },
            ':' if b.get(i + 1) == Some(&':') => {
                // `Rec.Status::Open`, `"Enum"::Value`: the value name is a word, not a member.
                i += 2;
                while i < b.len() && b[i].is_whitespace() {
                    i += 1;
                }
                if i < b.len() && b[i] == '"' {
                    i += 1;
                    while i < b.len() && b[i] != '"' {
                        i += 1;
                    }
                    i += 1;
                } else {
                    while i < b.len() && (b[i].is_alphanumeric() || b[i] == '_') {
                        i += 1;
                    }
                }
                prev_word = None;
                operand = true;
                continue;
            }
            _ => {}
        }
        prev_word = None;
        i += 1;
    }
    let main = match (big, through_member) {
        // A BigInteger literal together with a qualified value through a member: the mix is not pinned.
        (Some(_), true) => refuse("a BigInteger literal with a qualified value through a member").0,
        (Some(big), false) => Some(big),
        (None, true) => Some(ClientExpr::QualifiedThroughMember(format!(
            "a qualified value through a member that is not an Enum field of a global Record variable in the dynamic control \
             expression `{}` (BC compiles it on the client when the page opens; pinned only for an Enum field of a global Record \
             variable, testpage/CcPageLeads.al:1051)",
            value.trim()
        ))),
        (None, false) => None,
    };
    (main, ops)
}

/// Whether `b[i..]` is one name (plain or quoted) and then `::`, spaces allowed around both: the `Mode::` of `E.Mode::Beta`.
fn member_then_scope(b: &[char], mut i: usize) -> bool {
    let skip_spaces = |mut i: usize| {
        while i < b.len() && b[i].is_whitespace() {
            i += 1;
        }
        i
    };
    i = skip_spaces(i);
    let start = i;
    if b.get(i) == Some(&'"') {
        i += 1;
        while i < b.len() && b[i] != '"' {
            i += 1;
        }
        if i >= b.len() || i == start + 1 {
            return false;
        }
        i += 1;
    } else {
        while i < b.len() && (b[i].is_alphanumeric() || b[i] == '_') {
            i += 1;
        }
        if i == start || b[start].is_ascii_digit() {
            return false;
        }
    }
    i = skip_spaces(i);
    b.get(i) == Some(&':') && b.get(i + 1) == Some(&':')
}

#[cfg(test)]
mod tests {
    #[test]
    fn client_compiled_control_expressions_that_bc_fails_on_are_named() {
        use super::{ClientExpr, client_expression};
        let refused = |e: &str| matches!(client_expression(e), Some(ClientExpr::Refused(_)));
        // corpus:"LT CC Page Leads"/Expr_RecordReturningProcedure_Editable, corpus:"LT CC Page Leads"/Expr_DateEqualsZeroDate_Editable, corpus:"LT CC Page Leads"/Expr_GlobalRecord_ActionEnabled.
        assert!(refused("GetRow().Flag"));
        assert!(refused("Rec.D = 0D"));
        assert!(refused("GlobalRow.Grp = 2"));
        assert!(refused("Rec.T = 0T"));
        assert!(refused("IsOk()"));
        assert!(matches!(
            client_expression("0L <> Rec.Big"),
            Some(ClientExpr::BigIntegerLiteral(_))
        ));
        // Shapes the corpus and Microsoft's apps run.
        for ok in [
            "not HideIt",
            "Rec.Flag",
            "Rec.Value <> ''",
            "Rec.Value <> 'a.b(c)'",
            "(Rec.LineType = Rec.LineType::One) or (Rec.LineType = Rec.LineType::Two)",
            "Rec.\"Report Output Type\" = Rec.\"Report Output Type\"::Print",
            "(SourceItemTrackingEntryType = \"Item Tracking Entry Type\"::\"Serial No.\")",
            "this.UserGreetingVisible",
            "Cnt > 3",
            "(2 = 3)",
            "not (HideIt or SecondFlag)",
            "Rec.Amount > 1.5",
        ] {
            assert_eq!(client_expression(ok), None, "{ok}");
        }
        // A qualified value through a member of a variable: runs only where the lowering confirms an Enum field of a global
        // Record (corpus:"LT CC Page Leads"/VisibleExpr_V1_MemberEnumValue, corpus:"LT CC Page Leads"/VisibleExpr_V2_MemberEnumValue, corpus:"LT CC Page Leads"/VisibleExpr_V3_MemberEnumValue, corpus:"LT CC Page Leads"/VisibleExpr_V6_MemberEnumValue).
        for through in [
            "Dir = E.Mode::Beta",
            "Rec.Kind = E.Mode::Beta",
            "E.Mode::Beta = Rec.Kind",
            "Dir = E.\"Mode Two\"::\"Gamma Delta\"",
            "Dir = E . Mode :: Beta",
        ] {
            assert!(
                matches!(client_expression(through), Some(ClientExpr::QualifiedThroughMember(_))),
                "{through}"
            );
        }
        // Still refused: an array element, a nested member, a member read, a BigInteger literal with the new form.
        assert!(refused("E[1].Mode::Beta = Dir"));
        assert!(refused("A.B.C::V = Dir"));
        assert!(refused("E.Mode = Dir"));
        assert!(refused("0L <> Rec.Big and (Dir = E.Mode::Beta)"));
        assert!(refused("(Dir = E.Mode::Beta) and GetRow().Flag"));
    }

    /// A binary arithmetic operator: BC's client grammar has none (pages/controls/ControlExpressionArithmetic.al, open corpus
    /// PR 1706). A unary minus and a negative literal are no arithmetic there (VisibleNegateFalse, VisibleNegLiteralFalse).
    #[test]
    fn binary_arithmetic_is_named_and_a_unary_minus_is_not() {
        use super::{ClientExpr, binary_arithmetic, client_expression};
        use al_ir::ArithOp::{Div, Minus, Mod, Plus, Slash, Times};
        for (e, ops) in [
            ("(Rec.\"Entry No.\" div Zero) >= 0", vec![Div]),
            ("(Rec.\"Entry No.\" / Zero) >= 0", vec![Slash]),
            ("(Rec.\"Entry No.\" + One) < 0", vec![Plus]),
            ("(Rec.\"Entry No.\" - One) > 100", vec![Minus]),
            ("(Rec.\"Entry No.\" * One) < 0", vec![Times]),
            ("(Rec.\"Entry No.\" mod One) > 0", vec![Mod]),
            ("Rec.\"Entry No.\" + One < 0", vec![Plus]),
            (
                "(Rec.\"Entry No.\" + One) < (Rec.\"Entry No.\" - One)",
                vec![Plus, Minus],
            ),
            ("(1 + 1) = 3", vec![Plus]),
            ("(Rec.Description + 'x') = ''", vec![Plus]),
            ("Rec.Status::Open-1 = 0", vec![Minus]),
            ("(A)-B > 0", vec![Minus]),
            ("(A * 2 + B * 3 - -C) div D > 0", vec![Times, Plus, Minus, Div]),
        ] {
            assert_eq!(binary_arithmetic(e), ops, "{e}");
            assert_eq!(client_expression(e), None, "{e}");
        }
        for e in [
            "-Rec.\"Entry No.\" > 0",
            "Rec.\"Entry No.\" < -1",
            "(-1 < Rec.\"Entry No.\") and not -A",
            "Rec.\"A+B / C-D\" > 0",
            "Rec.Name = 'a-b+c*d/e div f'",
            "Rec.Amount > 1.5",
        ] {
            assert!(binary_arithmetic(e).is_empty() && client_expression(e).is_none(), "{e}");
        }
        // Mixed with a form the lowering checks: classified as without the arithmetic, which is still named.
        assert_eq!(binary_arithmetic("0L + Rec.Big > 0"), vec![Plus]);
        assert!(matches!(
            client_expression("0L + Rec.Big > 0"),
            Some(ClientExpr::BigIntegerLiteral(_))
        ));
        assert_eq!(binary_arithmetic("Dir = E.Mode::Beta + 1"), vec![Plus]);
        assert!(matches!(
            client_expression("Dir = E.Mode::Beta + 1"),
            Some(ClientExpr::QualifiedThroughMember(_))
        ));
        // A refused form still refuses with arithmetic next to it, and names none.
        assert!(binary_arithmetic("GetRow().Flag + 1 > 0").is_empty());
        assert!(matches!(
            client_expression("GetRow().Flag + 1 > 0"),
            Some(ClientExpr::Refused(_))
        ));
    }
}
