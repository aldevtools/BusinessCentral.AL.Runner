//! The client compile of a Boolean control expression (`Visible`, `Editable`, `Enabled`, `HideValue`): BC compiles these again on
//! the client when the page opens, with a grammar of its own. [`client_expression`] names what that compile does that the
//! runtime cannot follow; the lowering (`lower/page_client_expr.rs`) decides what each case does.
//! Entry point: `client_expression`.

/// Why BC cannot run a Boolean control expression (`Visible`, `Editable`, `Enabled`, `HideValue`) the way the runtime
/// would: BC compiles these on the client when the page opens ("dynamic control expression"), with a grammar of its own.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ClientExpr {
    /// The client compile fails on every measured BC version: the page is refused.
    Refused(String),
    /// A BigInteger literal (`0L`): the client compile fails on BC 27 (`Not a valid number`) and runs from BC 28
    /// (testpage/CcPageLeads.al:801-808, Expr_BigIntegerLiteral_Enabled, `#if BC28PLUS`).
    BigIntegerLiteral(String),
    /// A qualified value through a member of a variable (`E.Mode::Beta`): BC replaces it by its constant before the client
    /// compile when `E` is a global Record variable and `Mode` an Enum field (testpage/CcPageLeads.al:1051, :1118, :1185,
    /// :1386). It runs only where the lowering confirms those types; the text is the refusal reason for when it cannot.
    QualifiedThroughMember(String),
}

/// What the client compile of Boolean control expression `value` does that the runtime cannot follow, or `None`.
///
/// Pinned failures (testpage/CcPageLeads.al): a member of a procedure's result (`GetRow().Flag`, :764,
/// "The type of function 'GetRow' is unknown."), a date literal (`Rec.D = 0D`, :846, "Not a valid number."), a member of a
/// global record (`GlobalRow.Grp = 2`, :880, "The identifier 'GlobalRow.Grp' could not be found."). The error texts carry an
/// index and a rewritten expression whose rule is not pinned, so these are refused, not raised. A call, a time or datetime
/// literal and a member of anything but `Rec`, `xRec` or `this` are refused with them: their client compile is not pinned
/// (Base Application and the System Application use none of them).
///
/// One member of something else passes the scan: a qualified value through one member of a variable (`E.Mode::Beta`,
/// `E."Mode Two"::"Gamma Delta"`), as [`ClientExpr::QualifiedThroughMember`]. BC compiles and runs it for an Enum field of
/// a global Record variable (testpage/CcPageLeads.al:1051, :1118, :1185, :1386, VisibleExpr_V1 to V6); the lowering checks
/// those types (`lower/page_client_expr.rs`) and refuses every other case.
pub fn client_expression(value: &str) -> Option<ClientExpr> {
    let b: Vec<char> = value.chars().collect();
    let mut i = 0;
    let mut prev_word: Option<String> = None;
    let mut big = None;
    let mut through_member = false;
    let refuse = |what: &str| {
        Some(ClientExpr::Refused(format!(
            "{what} in the dynamic control expression `{}` (BC compiles it on the client when the page opens; not pinned)",
            value.trim()
        )))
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
            prev_word = Some(w);
            continue;
        }
        if c.is_whitespace() {
            i += 1;
            continue;
        }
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
                continue;
            }
            _ => {}
        }
        prev_word = None;
        i += 1;
    }
    match (big, through_member) {
        // A BigInteger literal together with a qualified value through a member: the mix is not pinned.
        (Some(_), true) => refuse("a BigInteger literal with a qualified value through a member"),
        (Some(big), false) => Some(big),
        (None, true) => Some(ClientExpr::QualifiedThroughMember(format!(
            "a qualified value through a member that is not an Enum field of a global Record variable in the dynamic control \
             expression `{}` (BC compiles it on the client when the page opens; pinned only for an Enum field of a global Record \
             variable, testpage/CcPageLeads.al:1051)",
            value.trim()
        ))),
        (None, false) => None,
    }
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
        // testpage/CcPageLeads.al:764, :846, :880.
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
        // Record (testpage/CcPageLeads.al:1051, :1118, :1185, :1386).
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
}
