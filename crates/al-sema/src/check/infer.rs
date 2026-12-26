//! Type inference for expressions and the diagnostics that hang off it.
//!
//! Entry points: `infer`, `al_unresolved_name`, `name`.
use super::*;
use crate::workspace::Naming;
use al_syntax::ast::NodeText;

impl<'a> Checker<'a> {
    /// AL0122 for an enum assigned to an enum of another type whose TARGET does not state
    /// `AssignmentCompatibility = true` (the source's property does not help): corpus must-not-compile
    /// 0074 and 0075, and the file header of corpus:"PX Enum Probe" for the target that
    /// states it. An enum the front end cannot resolve is not judged. Reported for the workspace only.
    pub(crate) fn al_enum_assignment(&mut self, sc: &Scope, rhs: &SyntaxNode, target: &Ty, source: &Ty) {
        let (Ty::Enum(t), Ty::Enum(s)) = (target, source) else {
            return;
        };
        if self.ws.is_dependency(sc.oi) {
            return;
        }
        let (Some(ti), Some(si)) = (self.resolve(sc, ObjKind::Enum, t), self.resolve(sc, ObjKind::Enum, s)) else {
            return;
        };
        if ti == si || self.members[ti].assignment_compatible {
            return;
        }
        let (tn, sn) = (self.ws.objects[ti].name.clone(), self.ws.objects[si].name.clone());
        self.diag(
            sc,
            rhs,
            "AL0122",
            format!("Cannot implicitly convert type 'Enum \"{sn}\"' to 'Enum \"{tn}\"'"),
        );
    }

    /// AL0122 for a conditional expression with a codeunit true branch and an interface false branch: the interface does not
    /// convert to the codeunit (must-not-compile 2291, corpus PR 808 at branch commit 910da83e; al-runner issue 6215). Other
    /// pairs of object types are not judged. Reported for the workspace only.
    pub(crate) fn al_ternary_interface_into_codeunit(&mut self, sc: &Scope, no: &SyntaxNode, t: &Ty, f: &Ty) {
        let (Ty::Object(ObjKind::Codeunit, c), Ty::Object(ObjKind::Interface, i)) = (t, f) else {
            return;
        };
        if self.ws.is_dependency(sc.oi) {
            return;
        }
        let (Some(ci), Some(ii)) = (
            self.resolve(sc, ObjKind::Codeunit, c),
            self.resolve(sc, ObjKind::Interface, i),
        ) else {
            return;
        };
        let (cn, iname) = (self.ws.objects[ci].name.clone(), self.ws.objects[ii].name.clone());
        self.diag(
            sc,
            no,
            "AL0122",
            format!("Cannot implicitly convert type 'Interface \"{iname}\"' to 'Codeunit \"{cn}\"'"),
        );
    }

    /// AL0122 for the two shapes the must-not-compile corpus pins: an Integer variable assigned to a
    /// Text (case 0069, `T := I`) and a text literal of more than one character assigned to an Integer
    /// (case 0070, `I := 'text'`; a one-character literal is a Char, which an Integer takes). Other
    /// sources (a call, a Text variable) and targets (Code, BigInteger, ...) are not judged.
    pub(crate) fn al_integer_text_assignment(&mut self, sc: &Scope, rhs: &SyntaxNode, target: &Ty, source: &Ty) {
        if self.ws.is_dependency(sc.oi) {
            return;
        }
        // A Char variable minus a one-character literal is an Integer, so it cannot go into a Text; a Char variable plus a literal of
        // two or more characters is a Text, so it cannot go into an Integer (must-not-compile 1041, `T := C - 'A'`, `I := C + 'AB'`).
        // Other operators, operand shapes and targets are not judged.
        if rhs.kind() == SyntaxKind::BinExpr {
            if let Some(message) = self
                .char_literal_result(sc, rhs, target)
                .or_else(|| self.integer_sum_into_text(sc, rhs, target))
            {
                self.diag(sc, rhs, "AL0122", message);
            }
            return;
        }
        let message = match (target, source) {
            // An Integer variable into a Code[N] (must-not-compile 1250, `C := I` into a Code[20]). Code without a length is
            // not pinned.
            (Ty::Code(Some(n)), Ty::Integer) if rhs.kind() == SyntaxKind::NameRef => {
                format!("Cannot implicitly convert type 'Integer' to 'Code[{n}]'")
            }
            // A Text variable into an Integer (must-not-compile 1250, `I := T`). Text[N] is not pinned.
            (Ty::Integer, Ty::Text(None)) if rhs.kind() == SyntaxKind::NameRef => {
                "Cannot implicitly convert type 'Text' to 'Integer'".to_string()
            }
            (Ty::Text(len), Ty::Integer) if rhs.kind() == SyntaxKind::NameRef => {
                let t = len.map_or("Text".to_string(), |n| format!("Text[{n}]"));
                format!("Cannot implicitly convert type 'Integer' to '{t}'")
            }
            // A Text variable (case 0501, `D := T`) into a Decimal; a text literal of more than one character is judged below as for an
            // Integer (case 0501, `D := '100'`). Text[30], Code and a one-character literal are not judged.
            (Ty::Decimal, Ty::Text(None)) if rhs.kind() == SyntaxKind::NameRef => {
                "Cannot implicitly convert type 'Text' to 'Decimal'".to_string()
            }
            (Ty::Integer | Ty::Decimal, Ty::Text(None)) if rhs.kind() == SyntaxKind::Literal => {
                let Some(tok) =
                    al_syntax::ast::significant_green_tokens(rhs).find(|t| t.kind() == SyntaxKind::StringLit)
                else {
                    return;
                };
                if al_syntax::ast::string_lit_text(tok.text()).chars().count() <= 1 {
                    return;
                }
                format!(
                    "Cannot implicitly convert type 'Text' to '{}'",
                    if matches!(target, Ty::Decimal) {
                        "Decimal"
                    } else {
                        "Integer"
                    }
                )
            }
            _ => return,
        };
        self.diag(sc, rhs, "AL0122", message);
    }

    /// AL0122 for two call results under `:=` (`exit` and the other contexts are not pinned): the platform caption read
    /// through `CurrPage`, with or without parentheses, into an Integer (must-not-compile 3211, 3212: beside an own
    /// `Caption(): Integer` the read is still the platform caption, a Text), and a call without arguments of an own
    /// procedure that returns an Integer into a Text (3214, `S := Caption()` beside an own `Caption(): Integer`; Text[N]
    /// is not pinned).
    pub(crate) fn al_call_result_assignment(&mut self, sc: &Scope, rhs: &SyntaxNode, target: &Ty, source: &Ty) {
        if self.ws.is_dependency(sc.oi) {
            return;
        }
        let message = match (target, source) {
            (Ty::Integer, _) if self.currpage_caption_read(sc, rhs) => {
                "Cannot implicitly convert type 'Text' to 'Integer'"
            }
            (Ty::Text(None), Ty::Integer) if self.own_parameterless_call(sc, rhs) => {
                "Cannot implicitly convert type 'Integer' to 'Text'"
            }
            _ => return,
        };
        self.diag(sc, rhs, "AL0122", message.to_string());
    }

    /// Whether the bare name `target` in a page's code names only the page's own parameterless `Caption(): Text`: the
    /// target of `Caption := 'X'` there is that procedure, not the page caption (must-not-compile 3210, AL0129).
    fn own_text_caption_named(&self, sc: &Scope, target: &SyntaxNode, visible: &[&Cand]) -> bool {
        self.ws.objects[sc.oi].kind == ObjKind::Page
            && name_of(target).eq_ignore_ascii_case("Caption")
            && !visible.is_empty()
            && visible.iter().all(|c| match c.target {
                Res::Proc { object, offset } => {
                    object == sc.oi
                        && self.members[object]
                            .procedure_at(offset)
                            .is_some_and(|p| p.params.is_empty() && p.ret == Some(Ty::Text(None)))
                }
                _ => false,
            })
    }

    /// The resolution the checker stored for `node`.
    pub(crate) fn res_at(&self, sc: &Scope, node: &SyntaxNode) -> Option<&Res> {
        self.stored_res(sc, node).map(Res::inner)
    }

    /// The resolution of `node` with its wrappers (`with` statement, assumption), for code that stores it again.
    fn stored_res(&self, sc: &Scope, node: &SyntaxNode) -> Option<&Res> {
        let r = node.text_range();
        self.resolutions.get(&(sc.file, r.start().into(), r.end().into()))
    }

    /// Whether `rhs` is `CurrPage.Caption` or `CurrPage.Caption()` and names the platform method `Page.Caption`.
    fn currpage_caption_read(&self, sc: &Scope, rhs: &SyntaxNode) -> bool {
        let (member_expr, args) = match rhs.kind() {
            SyntaxKind::CallExpr => (rhs.first_child(), crate::own_named_page_methods::call_args(rhs)),
            SyntaxKind::MemberExpr => (Some(rhs.clone()), None),
            _ => return false,
        };
        let Some(member_expr) = member_expr.filter(|m| m.kind() == SyntaxKind::MemberExpr) else {
            return false;
        };
        let (Some(recv), Some(member)) = (member_expr.first_child(), member_expr.children().nth(1)) else {
            return false;
        };
        let platform = |n: &SyntaxNode| matches!(self.res_at(sc, n), Some(Res::Builtin(id)) if id == "Page.Caption#1");
        matches!(args, None | Some(0))
            && is_currpage(sc, &recv)
            && (platform(rhs) || platform(&member_expr) || platform(&member))
    }

    /// Whether `rhs` is a bare call without arguments of a procedure of the object whose code holds it, in code with no
    /// implicit Rec (`no_implicit_rec`), under a name whose binding is measured: `Caption` in a page's code
    /// (must-not-compile 3214:4-17), or a name no builtin has. There no table procedure is in scope, so the checker binds
    /// the own procedure as 3214 does.
    fn own_parameterless_call(&self, sc: &Scope, rhs: &SyntaxNode) -> bool {
        let Some(callee) = (rhs.kind() == SyntaxKind::CallExpr)
            .then(|| rhs.first_child())
            .flatten()
            .filter(|c| c.kind() == SyntaxKind::NameRef)
        else {
            return false;
        };
        let name = name_of(&callee);
        let measured = (name.eq_ignore_ascii_case("Caption") && self.ws.objects[sc.oi].kind == ObjKind::Page)
            || self.only_own_can_bind(&name);
        measured
            && self.no_implicit_rec(sc)
            && crate::own_named_page_methods::call_args(rhs) == Some(0)
            && matches!(self.res_at(sc, rhs), Some(Res::Proc { object, .. }) if *object == sc.self_obj)
    }

    /// Whether no builtin of any type or version has a method or function called `name`: no builtin can bind a call of
    /// that name. A procedure of an implicit Rec's table still can; `no_implicit_rec` excludes that code.
    fn only_own_can_bind(&self, name: &str) -> bool {
        !self.catalog.knows_name(name)
    }

    /// Whether the code of `sc` has no implicit Rec and no `with` record: a page with no SourceTable (the shape of
    /// must-not-compile 3214:4-6) or a codeunit with no TableNo. Every other object kind, a SourceTable page, a TableNo
    /// codeunit (also outside OnRun) and report data items are not measured for 3214 and keep main's answer.
    fn no_implicit_rec(&self, sc: &Scope) -> bool {
        let obj = &self.ws.objects[sc.oi];
        let table_no = || {
            self.ws
                .object_ast(sc.oi)
                .properties()
                .any(|p| p.name().eq_ignore_ascii_case("TableNo"))
        };
        sc.rec.is_none()
            && sc.withs.is_empty()
            && (obj.kind == ObjKind::Page || (obj.kind == ObjKind::Codeunit && !table_no()))
    }

    /// The message of AL0122 for an Integer sum into a Text: `T := I + 1` (must-not-compile 1250), also two integer literals
    /// as in `exit(1 + 2)` of a procedure returning Text (al-runner issue 5588, alc measured by the reporter; the text is
    /// 1250's). Only `+` with two operands that are Integer variables or literals is judged; a Text[N] target is not.
    fn integer_sum_into_text(&self, sc: &Scope, bin: &SyntaxNode, target: &Ty) -> Option<String> {
        if !matches!(target, Ty::Text(None)) || op_token(bin) != "+" {
            return None;
        }
        let kids: Vec<SyntaxNode> = bin.children().collect();
        let [left, right] = kids.as_slice() else { return None };
        let integer = |n: &SyntaxNode| {
            let r = n.text_range();
            matches!(n.kind(), SyntaxKind::NameRef | SyntaxKind::Literal)
                && matches!(
                    self.types.get(&(sc.file, r.start().into(), r.end().into())),
                    Some(Ty::Integer)
                )
        };
        (integer(left) && integer(right)).then(|| "Cannot implicitly convert type 'Integer' to 'Text'".to_string())
    }

    /// The message of AL0122 for `Char var - 'A'` into a Text or `Char var + 'AB'` into an Integer, else `None`.
    fn char_literal_result(&self, sc: &Scope, bin: &SyntaxNode, target: &Ty) -> Option<String> {
        let kids: Vec<SyntaxNode> = bin.children().collect();
        let [left, right] = kids.as_slice() else { return None };
        // A character taken by index from a Text variable, plus or minus a one-character literal, in either order, into a Text
        // (must-not-compile 1150; a Text[N] target is not pinned and not judged).
        if let Ty::Text(None) = target
            && matches!(op_token(bin).as_str(), "+" | "-")
            && (left.kind() == SyntaxKind::IndexExpr || right.kind() == SyntaxKind::IndexExpr)
        {
            let ty_at = |n: &SyntaxNode| {
                let r = n.text_range();
                self.types.get(&(sc.file, r.start().into(), r.end().into())).cloned()
            };
            let l = ty_at(left).unwrap_or(Ty::Unknown);
            let r = ty_at(right).unwrap_or(Ty::Unknown);
            if crate::check::char_and_one_char_literal(&op_token(bin), &kids, &l, &r, &ty_at) {
                return Some("Cannot implicitly convert type 'Integer' to 'Text'".to_string());
            }
            return None;
        }
        if left.kind() != SyntaxKind::NameRef || right.kind() != SyntaxKind::Literal {
            return None;
        }
        let r = left.text_range();
        let left_ty = self.types.get(&(sc.file, r.start().into(), r.end().into()))?;
        if !matches!(left_ty, Ty::Char) {
            return None;
        }
        let tok = al_syntax::ast::significant_green_tokens(right).find(|t| t.kind() == SyntaxKind::StringLit)?;
        let chars = al_syntax::ast::string_lit_text(tok.text()).chars().count();
        match (op_token(bin).as_str(), target) {
            ("-", Ty::Text(len)) if chars == 1 => {
                let t = len.map_or("Text".to_string(), |n| format!("Text[{n}]"));
                Some(format!("Cannot implicitly convert type 'Integer' to '{t}'"))
            }
            ("+", Ty::Integer) if chars >= 2 => Some("Cannot implicitly convert type 'Text' to 'Integer'".to_string()),
            _ => None,
        }
    }

    /// AL0175 for the two shapes must-not-compile 0500 pins (corpus tests/must-not-compile/cases/
    /// 0500-char-minus-text.al:1-2): `Char - Text` and `Text - Char`, both operands variables, the Text one
    /// unbounded. A text literal with a Char compiles (an Integer), and Text[N], Code and other operands are
    /// not pinned, so they are not judged. Reported for the workspace only.
    fn al_char_minus_text(&mut self, sc: &Scope, node: &SyntaxNode, kids: &[SyntaxNode], l: &Ty, r: &Ty) {
        if op_token(node) != "-" || self.ws.is_dependency(sc.oi) || kids.len() != 2 {
            return;
        }
        if !kids.iter().all(|k| k.kind() == SyntaxKind::NameRef) {
            return;
        }
        let (a, b) = match (l, r) {
            (Ty::Char, Ty::Text(None)) => ("Char", "Text"),
            (Ty::Text(None), Ty::Char) => ("Text", "Char"),
            _ => return,
        };
        self.diag(
            sc,
            node,
            "AL0175",
            format!("Operator '-' cannot be applied to operands of type '{a}' and '{b}'"),
        );
    }

    /// AL0398 for Decimal constants where an Option ordinal is expected: the labels of `case O of 1.0:` (corpus
    /// tests/must-not-compile/cases/2008-case-option-decimal-label.al:1) and the list of `O in [0.0, 1.5]`
    /// (2009-option-in-decimal-list.al:1-2), `O` an Option variable. Only plain Decimal literals are judged; a
    /// Decimal variable label and `O = 1.5` compile (corpus:"PR Option Integer Probe"/QsCompare, corpus:"PR Option Integer Probe"/QS_Case_OptionSelector_DecimalVariableLabel). In a list, only
    /// one of Decimal literals alone (the pinned shape). Reported for the workspace only.
    pub(crate) fn al_option_decimal_constants(
        &mut self,
        sc: &Scope,
        selector: &SyntaxNode,
        sel_ty: &Ty,
        consts: &[SyntaxNode],
    ) {
        if self.ws.is_dependency(sc.oi) || selector.kind() != SyntaxKind::NameRef || !matches!(sel_ty, Ty::Option(_)) {
            return;
        }
        let decimal = |n: &SyntaxNode| -> Option<String> {
            if n.kind() != SyntaxKind::Literal {
                return None;
            }
            al_syntax::ast::significant_green_tokens(n)
                .find(|t| !t.kind().is_trivia())
                .filter(|t| t.kind() == SyntaxKind::Decimal)
                .map(|t| t.text().to_string())
        };
        for c in consts {
            if let Some(text) = decimal(c) {
                self.diag(
                    sc,
                    c,
                    "AL0398",
                    format!("Constant value '{text}' is outside of the valid ordinal range for this Option type"),
                );
            }
        }
    }

    /// AL0122 for the scalar pairs the must-not-compile corpus pins, where the source is a plain name (a variable,
    /// parameter or field): Decimal, Integer and Text to Boolean (0260, 0265, 0286), Date to Text (0261), Boolean,
    /// Text, Decimal and DateTime to Date (0262, 0264, 0268, 0269), Variant to an Enum (0263), a Record to an
    /// Integer (0266), a Time to an Integer (0271), a JsonToken to a JsonObject (0273); a text literal of two or
    /// more characters to a Boolean (0270); and a one-character text literal (a Char) to an Enum (0267). Other
    /// pairs are not judged.
    pub(crate) fn al_scalar_assignment(&mut self, sc: &Scope, rhs: &SyntaxNode, target: &Ty, source: &Ty) {
        if self.ws.is_dependency(sc.oi) {
            return;
        }
        let from = match rhs.kind() {
            SyntaxKind::NameRef => {
                let json = |t: &Ty, n: &str| matches!(t, Ty::Builtin(b) if b.eq_ignore_ascii_case(n));
                let pinned = matches!(
                    (target, source),
                    (Ty::Boolean, Ty::Decimal | Ty::Integer | Ty::Text(None))
                        | (Ty::Text(_), Ty::Date)
                        | (Ty::Date, Ty::Boolean | Ty::Text(_) | Ty::Decimal | Ty::DateTime)
                        | (Ty::Enum(_), Ty::Variant)
                        | (Ty::Integer, Ty::Record { .. } | Ty::Time)
                        // Corpus must-not-compile 0430, 0435, 0445, 0438, 0448 (to a Boolean), 0433, 0434, 0436, 0407
                        // (from a Boolean or a Text), 0401, 0403 (from an enum), 0412 to 0419 (to an enum). The
                        // enum pairs hold whatever `AssignmentCompatibility` says (0401, 0403: enum A states it).
                        | (Ty::Boolean, Ty::BigInteger | Ty::Option(_) | Ty::Enum(_))
                        | (Ty::Integer | Ty::BigInteger, Ty::Boolean)
                        | (Ty::Option(_), Ty::Boolean | Ty::Text(None))
                        | (Ty::Text(_) | Ty::Code(_), Ty::Enum(_))
                        | (
                            Ty::Enum(_),
                            Ty::Decimal | Ty::Code(_) | Ty::Text(_) | Ty::Boolean | Ty::Date | Ty::Char
                        )
                ) || (json(target, "JsonObject") && json(source, "JsonToken"))
                    // Corpus must-not-compile 1190 (Boolean into Text), 1191 (Boolean into Code[10]), 1193 (Date into
                    // DateTime) and 1833 (BigText into Text; al-runner issue 5588).
                    || matches!(
                        (target, source),
                        (Ty::Text(None), Ty::Boolean) | (Ty::Code(Some(_)), Ty::Boolean) | (Ty::DateTime, Ty::Date)
                    )
                    || (matches!(target, Ty::Text(None)) && json(source, "BigText"));
                pinned.then(|| match source {
                    Ty::Builtin(b) if b.eq_ignore_ascii_case("BigText") => "BigText".to_string(),
                    _ => source.to_string(),
                })
            }
            SyntaxKind::Literal => {
                // An integer literal to a Boolean (corpus must-not-compile 0432).
                if matches!(target, Ty::Boolean)
                    && al_syntax::ast::significant_green_tokens(rhs).any(|t| t.kind() == SyntaxKind::Integer)
                {
                    let from = "Integer".to_string();
                    self.diag(
                        sc,
                        rhs,
                        "AL0122",
                        format!("Cannot implicitly convert type '{from}' to '{target}'"),
                    );
                    return;
                }
                let chars = al_syntax::ast::significant_green_tokens(rhs)
                    .find(|t| t.kind() == SyntaxKind::StringLit)
                    .map(|tok| al_syntax::ast::string_lit_text(tok.text()).chars().count());
                match (target, chars) {
                    (Ty::Enum(_), Some(1)) => Some("Char".to_string()),
                    (Ty::Boolean, Some(n)) if n > 1 => Some("Text".to_string()),
                    // A text literal of two characters into a BigInteger (must-not-compile 1251; the Decimal half of the
                    // case is `al_integer_text_assignment`'s).
                    (Ty::BigInteger, Some(n)) if n > 1 => Some("Text".to_string()),
                    _ => None,
                }
            }
            _ => None,
        };
        let Some(from) = from else { return };
        self.diag(
            sc,
            rhs,
            "AL0122",
            format!("Cannot implicitly convert type '{from}' to '{target}'"),
        );
    }

    /// AL0122 for an Enum assigned to a Decimal, in the three shapes writer TL's must-not-compile cases pin (al-runner
    /// issue 6060, branch al-runtime-rs-staging-pub-tl): an Enum variable (case 2249), an enum value `"E"::B` (2250)
    /// and an Enum field of a record into a Decimal field (2251). An Option into a Decimal compiles. Other sources (a
    /// call, a parenthesized expression) are not judged.
    pub(crate) fn al_enum_decimal_assignment(&mut self, sc: &Scope, rhs: &SyntaxNode, target: &Ty, source: &Ty) {
        if self.ws.is_dependency(sc.oi) || !matches!((target, source), (Ty::Decimal, Ty::Enum(_))) {
            return;
        }
        if !matches!(
            rhs.kind(),
            SyntaxKind::NameRef | SyntaxKind::ScopeExpr | SyntaxKind::MemberExpr
        ) {
            return;
        }
        self.diag(
            sc,
            rhs,
            "AL0122",
            format!("Cannot implicitly convert type '{source}' to 'Decimal'"),
        );
    }

    /// AL0122 for a condition that is no Boolean (corpus must-not-compile 0285 `if I then`, 0286 `while T do`):
    /// the pairs of an assignment to a Boolean.
    pub(crate) fn al_condition(&mut self, sc: &Scope, cond: &SyntaxNode, source: &Ty) {
        self.al_scalar_assignment(sc, cond, &Ty::Boolean, source);
    }

    /// AL0122 (corpus must-not-compile 0275): the result of a procedure that returns nothing is assigned. Only a
    /// bare call of a procedure of the object itself is judged, for a scalar target.
    pub(crate) fn al_no_result_assignment(&mut self, sc: &Scope, rhs: &SyntaxNode, target: &Ty, source: &Ty) {
        if self.ws.is_dependency(sc.oi)
            || rhs.kind() != SyntaxKind::CallExpr
            || *source != Ty::Unknown
            || !matches!(
                target,
                Ty::Integer
                    | Ty::BigInteger
                    | Ty::Decimal
                    | Ty::Boolean
                    | Ty::Text(_)
                    | Ty::Code(_)
                    | Ty::Date
                    | Ty::Time
                    | Ty::DateTime
                    | Ty::Guid
            )
        {
            return;
        }
        let Some(callee) = rhs.children().next() else { return };
        if callee.kind() == SyntaxKind::MemberExpr {
            return self.al_no_result_page_variable_call(sc, rhs, &callee, target);
        }
        if callee.kind() != SyntaxKind::NameRef {
            return;
        }
        let name = name_of(&callee);
        let own = self.members[sc.self_obj].procedures_named(&name);
        if own.is_empty() || own.iter().any(|p| p.ret.is_some()) || sc_has_var(sc, &name.to_lowercase()) {
            return;
        }
        let has_try_overload = self
            .ws
            .object_ast(sc.self_obj)
            .routines()
            .any(|r| r.name().eq_ignore_ascii_case(&name) && r.is_try_function());
        // A TryFunction returns a Boolean without declaring one (corpus:"LT ErT Try Basics"/TryReturnValues). The routine
        // the call binds answers it: in a table extension `self_obj` is the extended table, which does not declare it.
        if let Some(&Res::Proc { object, offset }) = self.res_at(sc, rhs)
            && let in_with = self.with_of(sc, rhs)
            && self.reaches_try_function(sc, object, offset, in_with)
            // Into another type only the object's own function is measured (case 6223).
            && (*target == Ty::Boolean || object == sc.oi && !in_with)
        {
            if *target != Ty::Boolean {
                return self.al_try_result_into_other_type(sc, rhs, target);
            }
            // Assumed until corpus-pr2910:"ERR TryExt Tests" is in the pin. Beside a TryFunction of the same name in the
            // table itself the call compiled before and carries no mark.
            if !has_try_overload && self.ws.objects[object].kind == ObjKind::TableExtension {
                self.assume_try_result(sc, rhs);
            }
            return;
        }
        if has_try_overload {
            return;
        }
        self.diag(
            sc,
            rhs,
            "AL0122",
            format!("Cannot implicitly convert type 'None' to '{target}'"),
        );
    }

    /// Whether the call binds a `[TryFunction]` whose result the calling object is known to take: its own, one of the table a
    /// table extension extends, or one of another extension of that table, seen as AL0161 sees it (a `local` procedure is not
    /// visible in another object, must-not-compile 0359-local-procedure-of-table-via-record.al:1; `internal` ends at the
    /// app). Every other caller keeps AL0122 from None: the code of the table itself, and the record of another table or a
    /// `local` procedure in a `with` statement.
    fn reaches_try_function(&self, sc: &Scope, object: usize, offset: usize, in_with: bool) -> bool {
        let declared_in = self.ws.object_ast(object);
        let Some(routine) = declared_in
            .routines()
            .find(|r| usize::from(r.syntax().text_range().start()) == offset && r.is_try_function())
        else {
            return false;
        };
        if object == sc.oi && !(in_with && routine.is_local()) {
            return true;
        }
        let (caller, declaring) = (&self.ws.objects[sc.oi], &self.ws.objects[object]);
        let same_table = object == sc.self_obj
            || declaring.kind == ObjKind::TableExtension && self.ws.extension_target(object) == Some(sc.self_obj);
        caller.kind == ObjKind::TableExtension
            && same_table
            && !routine.is_local()
            && !routine.is_protected()
            && (!routine.is_internal() || caller.app == declaring.app)
    }

    /// Whether a `with` statement supplied the name that the call `rhs` binds.
    fn with_of(&self, sc: &Scope, rhs: &SyntaxNode) -> bool {
        self.stored_res(sc, rhs).is_some_and(|res| res.with_stmt().is_some())
    }

    /// AL0122 (corpus pull request 2910, must-not-compile 6223-tryfunction-result-assigned-to-other-type): the result of a
    /// TryFunction is a Boolean, and a scalar target of another type does not take it.
    fn al_try_result_into_other_type(&mut self, sc: &Scope, rhs: &SyntaxNode, target: &Ty) {
        self.diag(
            sc,
            rhs,
            "AL0122",
            format!("Cannot implicitly convert type 'Boolean' to '{target}'"),
        );
    }

    /// The call `rhs` rests on the assumption `table-extension-try-result-assigned`: lowering marks the statement.
    fn assume_try_result(&mut self, sc: &Scope, rhs: &SyntaxNode) {
        if let Some(res) = self.stored_res(sc, rhs).cloned() {
            let assumed = Res::Assumed {
                assumption: al_builtins::assumptions::Assumption::TableExtensionTryResultAssigned,
                inner: Box::new(res),
            };
            self.record(sc, rhs, assumed);
        }
    }

    /// AL0122 (corpus must-not-compile 3215): `P.M()` on a local Page variable names a procedure of the page that
    /// returns nothing (`S := P.Caption()` beside an own `Caption()`). Other receivers, a procedure with an access
    /// modifier and a name a builtin shares other than `Caption` are not judged: which method BC binds there is not measured.
    fn al_no_result_page_variable_call(&mut self, sc: &Scope, rhs: &SyntaxNode, callee: &SyntaxNode, target: &Ty) {
        let Some(recv) = callee.first_child() else { return };
        let r = recv.text_range();
        let page_local = matches!(self.res_at(sc, &recv), Some(Res::Local(_)))
            && matches!(
                self.types.get(&(sc.file, r.start().into(), r.end().into())),
                Some(Ty::Object(ObjKind::Page, _))
            );
        let Some(&Res::Proc { object, offset }) = self.res_at(sc, rhs).filter(|_| page_local) else {
            return;
        };
        let Some(proc) = self.members[object].procedure_at(offset) else {
            return;
        };
        let Some(routine) = self
            .ws
            .object_ast(object)
            .routines()
            .find(|r| usize::from(r.syntax().text_range().start()) == offset)
        else {
            return;
        };
        // Measured: `Caption`, or a name no builtin has, on a procedure of the page itself without an access modifier
        // (3215:4-18).
        let public = !routine.is_local() && !routine.is_internal() && !routine.is_protected();
        let measured = public
            && self.ws.objects[object].kind == ObjKind::Page
            && (proc.name.eq_ignore_ascii_case("Caption") || self.only_own_can_bind(&proc.name));
        if measured && proc.ret.is_none() && !routine.is_try_function() {
            self.diag(
                sc,
                rhs,
                "AL0122",
                format!("Cannot implicitly convert type 'None' to '{target}'"),
            );
        }
    }

    /// AL0122 (corpus must-not-compile 0324): a codeunit variable is assigned to an interface variable and the codeunit
    /// (a source object of the workspace) implements neither the interface nor an interface that extends it. An
    /// implemented interface that does not resolve ends the check.
    pub(crate) fn al_interface_assignment(&mut self, sc: &Scope, rhs: &SyntaxNode, target: &Ty, source: &Ty) {
        let (Ty::Object(ObjKind::Interface, iname), Ty::Object(ObjKind::Codeunit, cname)) = (target, source) else {
            return;
        };
        if rhs.kind() != SyntaxKind::NameRef || self.ws.is_dependency(sc.oi) {
            return;
        }
        let (Some(ii), Some(ci)) = (
            self.resolve(sc, ObjKind::Interface, iname),
            self.resolve(sc, ObjKind::Codeunit, cname),
        ) else {
            return;
        };
        if self.ws.is_dependency(ci) {
            return;
        }
        let family = self.ws.interface_family(ii);
        let file = self.ws.objects[ci].file;
        for parts in &self.ws.objects[ci].implements {
            match self.resolve_parts(file, ObjKind::Interface, parts) {
                Some(j) if family.contains(&j) => return,
                Some(_) => {}
                None => return,
            }
        }
        self.diag(
            sc,
            rhs,
            "AL0122",
            format!(
                "Cannot implicitly convert type '{}' to '{}'",
                capitalized_kind(source),
                capitalized_kind(target)
            ),
        );
    }

    /// AL0122 (corpus pull request 1786 (IxMultiExtends*.al); alc 18 on BC 27, 28 and 29): an interface variable is assigned to an
    /// interface variable of an interface that is neither it nor one of its bases, where one of the two has a family with a
    /// base list of two or more (the interface assigned to a base, also a base of a base or a diamond's top, compiles).
    /// The compile matrix does not judge two interfaces, so `check/object.rs` calls this for every `:=` of two.
    pub(crate) fn al_interface_to_interface(&mut self, sc: &Scope, rhs: &SyntaxNode, target: &Ty, source: &Ty) {
        let (Ty::Object(ObjKind::Interface, tname), Ty::Object(ObjKind::Interface, sname)) = (target, source) else {
            return;
        };
        let (target, source) = ((target, &tname[..]), (source, &sname[..]));
        if rhs.kind() != SyntaxKind::NameRef || self.ws.is_dependency(sc.oi) {
            return;
        }
        let (Some(ti), Some(si)) = (
            self.resolve(sc, ObjKind::Interface, target.1),
            self.resolve(sc, ObjKind::Interface, source.1),
        ) else {
            return;
        };
        if ti == si
            || self.ws.interface_bases(si).contains(&ti)
            || !(self.ws.interface_multi_extends(ti) || self.ws.interface_multi_extends(si))
        {
            return;
        }
        self.diag(
            sc,
            rhs,
            "AL0122",
            format!(
                "Cannot implicitly convert type '{}' to '{}'",
                capitalized_kind(source.0),
                capitalized_kind(target.0)
            ),
        );
    }

    /// AL0132 (corpus pull request 1786 (IxMultiExtends*.al)): `V.Name(...)` on an interface variable whose interface and the interfaces
    /// it extends declare no procedure `Name`, where its family has a base list of two or more (a procedure of a sibling base
    /// is not a member of it). An interface of a dependency app is not judged.
    pub(crate) fn al_unknown_interface_member(&mut self, sc: &Scope, node: &SyntaxNode, base: &Ty, name: &str) {
        let Ty::Object(ObjKind::Interface, iname) = base else {
            return;
        };
        let Some(ii) = self.resolve(sc, ObjKind::Interface, iname) else {
            return;
        };
        if self.ws.is_dependency(sc.oi)
            || self.ws.is_dependency(ii)
            || !self.ws.interface_multi_extends(ii)
            || std::iter::once(ii)
                .chain(self.ws.interface_bases(ii))
                .any(|k| self.ws.is_dependency(k) || !self.members[k].procedures_named(name).is_empty())
        {
            return;
        }
        let shown = crate::alcodes::quoted_if_needed(&self.ws.objects[ii].name);
        self.diag(
            sc,
            node,
            "AL0132",
            format!("'Interface {shown}' does not contain a definition for '{name}'"),
        );
    }

    /// AL0161 (corpus must-not-compile 0356, 0358, 0359): `C.Name` on a codeunit variable of another codeunit, where `Name`
    /// is only declared `local` or is a global variable (never reachable through a variable).
    /// A member of a test page that is itself the receiver of another member: the control of that name (see `infer`).
    pub(super) fn receiver_control_member(
        &mut self,
        sc: &Scope,
        node: &SyntaxNode,
        base: &Ty,
        name: &str,
    ) -> Option<E> {
        if matches!(base, Ty::TestPage(_) | Ty::TestRequestPage(_) | Ty::TestPart(_))
            && !(matches!(base, Ty::TestPart(_)) && name.eq_ignore_ascii_case("Page"))
            && node
                .parent()
                .is_some_and(|p| p.kind() == SyntaxKind::MemberExpr && p.children().next().as_ref() == Some(node))
        {
            return self.page_control_member(sc, base, name);
        }
        None
    }

    /// `CurrReport.RequestOptionsPage` is AL0161 anywhere in the report except inside its `requestpage` section: in a
    /// report procedure, a report trigger or a data item trigger (must-not-compile 2514, 2580-2584). The bare
    /// `RequestOptionsPage` is the report's request page (reports/runtime/Y40BareReportRun.al:156). Request
    /// page code compiles (corpus:"LT ROP Access Compiles", al-runner #6631).
    fn currreport_request_options_page(
        &mut self,
        sc: &Scope,
        node: &SyntaxNode,
        recv: &SyntaxNode,
        base: &Ty,
        name: &str,
    ) {
        if matches!(base, Ty::Object(ObjKind::Report, _))
            && name.eq_ignore_ascii_case("RequestOptionsPage")
            && recv.kind() == SyntaxKind::NameRef
            && recv.text_string().trim().eq_ignore_ascii_case("CurrReport")
            && self.ws.objects[sc.oi].kind == ObjKind::Report
            && !in_request_page(node)
        {
            self.diag(
                sc,
                node,
                "AL0161",
                "'RequestOptionsPage' is inaccessible due to its protection level".to_string(),
            );
        }
    }

    /// AL0161 for `Break`, `BreakUnbound`, `Quit` and `Skip` on an XmlPort variable: they exist only inside the XmlPort, through
    /// `currXMLport` (corpus must-not-compile 2642-xmlport-variable-break-quit-skip.al; the members a variable has:
    /// corpus:"LT Y66 XmlPort Var Members"). Judged for a variable of another XmlPort than the code's own.
    pub(crate) fn al_xmlport_access(&mut self, sc: &Scope, node: &SyntaxNode, base: &Ty, name: &str) {
        let Some(recv) = node.children().next() else { return };
        let Ty::Object(ObjKind::XmlPort, xname) = base else {
            return;
        };
        let shown = match name.to_ascii_lowercase().as_str() {
            "break" => "Break()",
            "breakunbound" => "BreakUnbound()",
            "quit" => "Quit()",
            "skip" => "Skip()",
            _ => return,
        };
        if self.ws.is_dependency(sc.oi) || recv.kind() != SyntaxKind::NameRef {
            return;
        }
        let Some(xi) = self.resolve(sc, ObjKind::XmlPort, xname) else {
            return;
        };
        if xi == sc.oi || xi == sc.self_obj || !self.members[xi].procedures_named(name).is_empty() {
            return;
        }
        self.diag(
            sc,
            node,
            "AL0161",
            format!("'{shown}' is inaccessible due to its protection level"),
        );
    }

    /// AL0122 for `C := currXMLport.FieldSeparator` into a Char: the separator and delimiter methods return a Text when read back
    /// (catalog `Xmlport.FieldSeparator ... -> Text`; corpus must-not-compile 2652-xmlport-separator-read-into-char.al).
    pub(crate) fn al_xmlport_separator_into_char(&mut self, sc: &Scope, rhs: &SyntaxNode, target: &Ty) {
        if self.ws.is_dependency(sc.oi) || !matches!(target, Ty::Char) || rhs.kind() != SyntaxKind::MemberExpr {
            return;
        }
        let Some(recv) = rhs.children().next().filter(|c| c.kind() == SyntaxKind::NameRef) else {
            return;
        };
        if !name_of(&recv).eq_ignore_ascii_case("currXMLport") {
            return;
        }
        let member = rhs.children().nth(1).map(|m| name_of(&m).to_ascii_lowercase());
        if !matches!(
            member.as_deref(),
            Some("fieldseparator" | "fielddelimiter" | "recordseparator" | "tableseparator")
        ) {
            return;
        }
        self.diag(
            sc,
            rhs,
            "AL0122",
            "Cannot implicitly convert type 'Text' to 'Char'".to_string(),
        );
    }

    /// AL0132 for a method an XmlPort variable does not have (corpus must-not-compile 2643-xmlport-variable-userequestpage.al:
    /// `UseRequestPage` is a property of the XmlPort). The catalog lists the methods of the XmlPort data type; a name it has in no
    /// version, no procedure of the XmlPort and no element or variable of it is judged.
    pub(crate) fn al_unknown_xmlport_member(&mut self, sc: &Scope, node: &SyntaxNode, base: &Ty, name: &str) {
        let Ty::Object(ObjKind::XmlPort, xname) = base else {
            return;
        };
        if self.ws.is_dependency(sc.oi) {
            return;
        }
        let Some(xi) = self.resolve(sc, ObjKind::XmlPort, xname) else {
            return;
        };
        if self.ws.is_dependency(xi)
            || !self.members[xi].procedures_named(name).is_empty()
            || crate::base_access::declares_var(&self.ws.object_ast(xi), name)
            || self.has_named_section(xi, name)
            || !self.catalog.overloads(kind_receiver(ObjKind::XmlPort), name).is_empty()
            || !self.catalog.hidden(kind_receiver(ObjKind::XmlPort), name).is_empty()
        {
            return;
        }
        let shown = crate::alcodes::quoted_if_needed(&self.ws.objects[xi].name);
        self.diag(
            sc,
            node,
            "AL0132",
            format!("'XmlPort {shown}' does not contain a definition for '{name}'"),
        );
    }

    pub(crate) fn al_codeunit_access(&mut self, sc: &Scope, node: &SyntaxNode, base: &Ty, name: &str) {
        self.al_xmlport_access(sc, node, base, name);
        // A local procedure of a table, called through a record of it (corpus must-not-compile 0359). Judged on the
        // table's own source, so a procedure of a table extension is never taken for it.
        if let Ty::Record { table, .. } = base {
            if self.ws.is_dependency(sc.oi) {
                return;
            }
            let Some(ti) = self.resolve(sc, ObjKind::Table, table) else {
                return;
            };
            if ti == sc.oi || ti == sc.self_obj || self.ws.is_dependency(ti) {
                return;
            }
            // A built-in Record method of the name is the call there (al-runner issue 6057, see `member`).
            if !self.catalog.overloads("Record", name).is_empty() {
                return;
            }
            let ast = self.ws.object_ast(ti);
            let mut named = ast
                .routines()
                .filter(|r| r.name().eq_ignore_ascii_case(name))
                .peekable();
            if named.peek().is_some() && named.all(|r| r.is_local()) {
                self.diag(
                    sc,
                    node,
                    "AL0161",
                    format!("'{name}()' is inaccessible due to its protection level"),
                );
            }
            return;
        }
        let Ty::Object(ObjKind::Codeunit, cname) = base else {
            return;
        };
        if self.ws.is_dependency(sc.oi) {
            return;
        }
        let Some(ci) = self.resolve(sc, ObjKind::Codeunit, cname) else {
            return;
        };
        if ci == sc.oi || ci == sc.self_obj {
            return;
        }
        let procs = self.members[ci].procedures_named(name);
        let shown = if !procs.is_empty() {
            // A built-in Codeunit method of the name is the call there (al-runner issue 6057, see `member`).
            if !procs.iter().all(|p| p.local) || !self.catalog.overloads("Codeunit", name).is_empty() {
                return;
            }
            format!("{name}()")
        } else if crate::base_access::declares_var(&self.ws.object_ast(ci), name) {
            name.to_string()
        } else {
            return;
        };
        self.diag(
            sc,
            node,
            "AL0161",
            format!("'{shown}' is inaccessible due to its protection level"),
        );
    }

    /// Infers `node` as a value, calling a parameterless callable.
    pub(crate) fn ty(&mut self, sc: &mut Scope, node: &SyntaxNode) -> Ty {
        let e = self.infer(sc, node);
        self.ty_of_inferred(sc, node, e)
    }

    /// The target of `Proc := value` where `Proc` is a procedure of the workspace that takes one parameter and none takes
    /// none: AL reads it as the call `Proc(value)` (Base Application's Service Statistics writes
    /// `CurrPage.SubForm.PAGE.SetParentControl := PAGE::"Service Statistics"`). The call is picked with the value's type
    /// and recorded on the target; the type of the target is unknown (pinned by corpus:"CU AssignCall Rule").
    ///
    /// `plain` is false for a compound assignment (`X.M += v`), which only reports AL0129 for a builtin method `M`.
    pub(crate) fn assign_target_ty(
        &mut self,
        sc: &mut Scope,
        target: &SyntaxNode,
        rhs: &SyntaxNode,
        plain: bool,
    ) -> Ty {
        let e = self.infer(sc, target);
        if let E::Callable(c) = &e {
            if plain && self.measured_assign_call(sc, target, rhs, c) {
                let r = target.text_range();
                self.types
                    .insert((sc.file, r.start().into(), r.end().into()), Ty::Unknown);
                return Ty::Unknown;
            }
            let visible: Vec<&Cand> = c.iter().filter(|c| c.hidden.is_none()).collect();
            // A bare name is an assignment call only for a global builtin whose assignment form is the call (`Sleep := 1`,
            // corpus:"Probe Property Assign Forms"/Y29_Collections_Text_Sleep_AssignForms); a bare procedure name keeps its own resolution (lowering).
            if target.kind() == SyntaxKind::NameRef
                && !(plain
                    && !visible.is_empty()
                    && visible.iter().all(|c| {
                        matches!(&c.target, Res::Builtin(id) if self.catalog.by_id(id)
                            .is_some_and(|s| crate::lower::is_assign_call(&s.receiver, &s.name)))
                    }))
            {
                if plain && !self.ws.is_dependency(sc.oi) && self.own_text_caption_named(sc, target, &visible) {
                    self.diag(sc, target, "AL0129", AL0129_TEXT.to_string());
                }
                return self.ty_of_inferred(sc, target, e);
            }
            let builtins = !visible.is_empty() && visible.iter().all(|c| matches!(c.target, Res::Builtin(_)));
            if builtins && !self.ws.is_dependency(sc.oi) {
                if !plain {
                    // `C.Timeout += 1`: a compound assignment to a builtin method, also one whose plain assignment form
                    // compiles (must-not-compile 2367, corpus writer Y29, al-runner issue 6526).
                    self.diag(sc, target, "AL0129", AL0129_TEXT.to_string());
                } else if let Some((code, message)) = self.al_assign_form(sc, target, rhs, &visible) {
                    self.diag(sc, target, code, message);
                    let r = target.text_range();
                    self.types
                        .insert((sc.file, r.start().into(), r.end().into()), Ty::Unknown);
                    return Ty::Unknown;
                }
            }
            if !plain {
                return self.ty_of_inferred(sc, target, e);
            }
            // `Row.Get := 2` (record/ProbePropertyAssignmentForms.al:612, corpus writer Y29): a builtin with a variadic
            // form takes the value as its argument; its result type is not the target's.
            // A form lowering knows as a setter or an assign call (`E.Add := v`, XmlElement) takes the setter path below.
            let known_form = visible.iter().any(|c| match &c.target {
                Res::Builtin(id) => self.catalog.by_id(id).is_some_and(|s| {
                    crate::lower::is_property_setter(&s.receiver, &s.name)
                        || crate::lower::is_assign_call(&s.receiver, &s.name)
                }),
                _ => false,
            });
            if builtins && !known_form && visible.iter().any(|c| c.max == usize::MAX && c.min <= 1) {
                let r = target.text_range();
                self.types
                    .insert((sc.file, r.start().into(), r.end().into()), Ty::Unknown);
                return Ty::Unknown;
            }
            // A builtin whose only form takes the value is assigned as a property too when lowering knows it as a setter
            // (`Client.UseResponseCookies := b`: corpus:"LT SC HttpClient Prop Assign"/UseServerCertificateValidation_PropertyAssign, corpus:"LT SC HttpClient Prop Assign"/UseResponseCookies_PropertyAssign, corpus:"LT SC HttpClient Prop Assign"/PropertyAssign_ValueFromTableField).
            let setter = |c: &Cand| match &c.target {
                Res::Proc { .. } => true,
                Res::Builtin(id) => self.catalog.by_id(id).is_some_and(|s| {
                    crate::lower::is_property_setter(&s.receiver, &s.name)
                        || crate::lower::is_assign_call(&s.receiver, &s.name)
                }),
                _ => false,
            };
            let builtin_setter = |c: &&Cand| {
                matches!(&c.target, Res::Builtin(id)
                    if id == "HttpClient.UseResponseCookies#1" || id == "HttpClient.UseServerCertificateValidation#1")
            };
            // `M.AddNamespace := v`: a builtin whose only form needs two or more arguments is AL0135, and alc's text names the
            // first parameter, as for a call with no arguments (must-not-compile 2369, corpus writer Y29, al-runner issue 6526).
            if let [c] = visible.as_slice() {
                if let Res::Builtin(id) = &c.target {
                    let sig = self.catalog.by_id(id).cloned();
                    if let Some(sig) =
                        sig.filter(|s| c.min >= 2 && s.params.len() >= 2 && !self.ws.is_dependency(sc.oi))
                    {
                        let tys: Vec<&str> = sig.params.iter().map(|p| p.ty.as_str()).collect();
                        let message = format!(
                            "There is no argument given that corresponds to the required formal parameter '{}' of '{}({})'",
                            sig.params[0].name,
                            sig.name,
                            tys.join(", ")
                        );
                        self.diag(sc, target, "AL0135", message);
                    }
                    // `FR.SetFilter := '1'` is checked as `SetFilter()` (must-not-compile 2504, corpus writer Y36). Only this
                    // member with one required and further optional parameters is pinned.
                    if id == "FieldRef.SetFilter#1" && !self.ws.is_dependency(sc.oi) {
                        let message = "There is no argument given that corresponds to the required formal parameter 'String' of 'SetFilter(Text, [Joker])'";
                        self.diag(sc, target, "AL0135", message.to_string());
                    }
                }
            }
            if !visible.is_empty()
                && (visible.iter().all(|c| setter(c) && c.min == 1 && c.max >= 1) || visible.iter().all(builtin_setter))
            {
                let c = c.clone();
                let arg = self.ty(sc, rhs);
                let t = self.pick(sc, target, &c, &[arg], &name_of(target));
                let _ = t;
                let r = target.text_range();
                self.types
                    .insert((sc.file, r.start().into(), r.end().into()), Ty::Unknown);
                return Ty::Unknown;
            }
        }
        self.ty_of_inferred(sc, target, e)
    }

    /// `Caption` on a page variable or `CurrPage` of a page that declares procedures named Caption: the platform method
    /// where BC names it (`own_named_page_methods::caption_names_platform`). `node` is the member, `recv` its receiver.
    fn own_named_caption_member(
        &mut self,
        sc: &Scope,
        node: &SyntaxNode,
        recv: &SyntaxNode,
        base_ty: &Ty,
        mname: &str,
    ) -> Option<E> {
        use crate::own_named_page_methods::{CaptionReceiver, caption_names_platform, own_captions};
        let Ty::Object(ObjKind::Page, page) = base_ty else {
            return None;
        };
        if !mname.eq_ignore_ascii_case("Caption") || recv.kind() != SyntaxKind::NameRef {
            return None;
        }
        let page = self.resolve(sc, ObjKind::Page, page)?;
        let own = own_captions(self.ws, page);
        let receiver = if is_currpage(sc, recv) {
            CaptionReceiver::CurrPage
        } else {
            CaptionReceiver::PageVariable
        };
        let call_args = crate::own_named_page_methods::call_args(node);
        if own.is_empty() || !caption_names_platform(self.ws, receiver, call_args, &own, sc.oi) {
            return None;
        }
        Some(E::Callable(self.catalog_cands("Page", "Caption", true, base_ty)))
    }

    /// The compile error of the assignment form `X.M := v` of the builtin method `M` (the candidates `visible`), where alc
    /// gives one. alc reads the form as the call `X.M(v)` when exactly one form of `M` takes one argument, and else as
    /// `X.M()` (record/ProbePropertyAssignmentForms.al:375-377, corpus writer Y29, al-runner issue 6526). Only the shapes
    /// the must-not-compile corpus pins are judged; a builtin of a form the catalog cannot tell apart (an optional
    /// parameter is a getter and setter pair as often as a real optional argument) is left alone.
    fn al_assign_form(
        &mut self,
        sc: &mut Scope,
        target: &SyntaxNode,
        rhs: &SyntaxNode,
        visible: &[&Cand],
    ) -> Option<(&'static str, String)> {
        let lowered = |s: &Self, c: &Cand| match &c.target {
            Res::Builtin(id) => s.catalog.by_id(id).is_some_and(|s| {
                crate::lower::is_property_setter(&s.receiver, &s.name)
                    || crate::lower::is_assign_call(&s.receiver, &s.name)
            }),
            _ => false,
        };
        if visible.iter().any(|c| lowered(self, c)) {
            return None;
        }
        // No form takes an argument (XmlDocument.NameTable, XmlElement.InnerText, XmlNamespaceManager.PushScope:
        // must-not-compile 2365, 2366, 2371), or one form with only optional parameters, two or more of them
        // (Record.LockTable: 2370).
        let no_value = visible.iter().all(|c| c.max == 0)
            || matches!(visible, [c] if c.min == 0 && c.max >= 2 && c.max != usize::MAX);
        if no_value {
            return Some(("AL0129", AL0129_TEXT.to_string()));
        }
        // Several forms, each needing an argument (JsonObject.ReadFrom(Text) and ReadFrom(InStream): 2368). alc goes on
        // with the candidates, in an order the catalog does not keep; the first sentence is reported.
        if visible.len() >= 2 && visible.iter().all(|c| c.min >= 1) {
            return Some((
                "AL0126",
                format!("No overload for method '{}' takes 0 arguments.", member_name(target)),
            ));
        }
        // The one form takes one argument, and the value is an XML collection where another XML type is wanted
        // (`D.SetDeclaration := D.GetChildNodes()`: 2372). A collection never converts to a single XML value.
        if let [c] = visible {
            if c.min == 1 && c.max == 1 {
                let param = c.param_tys.first().cloned().unwrap_or_default();
                if let Ty::Builtin(arg) = self.ty(sc, rhs) {
                    let collection = ["XmlNodeList", "XmlAttributeCollection"]
                        .iter()
                        .any(|t| arg.eq_ignore_ascii_case(t));
                    if collection && param.starts_with("Xml") && !param.eq_ignore_ascii_case(&arg) {
                        return Some((
                            "AL0133",
                            format!("Argument 1: cannot convert from '{arg}' to '{param}'"),
                        ));
                    }
                }
            }
        }
        None
    }

    fn ty_of_inferred(&mut self, sc: &mut Scope, node: &SyntaxNode, e: E) -> Ty {
        let t = match e {
            E::Val(t) => t,
            E::Callable(c) => self.pick(sc, node, &c, &[], &name_of(node)),
            E::PartialObj(k, parts) => {
                // AL0118 (corpus must-not-compile 0222, 0223): `Codeunit::"X"` names no codeunit. Only the plain
                // one-segment name of a codeunit is judged (a namespace may qualify it; other object kinds can
                // be platform objects the workspace does not carry).
                if k == ObjKind::Codeunit
                    && parts.len() == 1
                    && parts[0].parse::<u32>().is_err()
                    && node.kind() == SyntaxKind::ScopeExpr
                    && !self.ws.names_object(sc.file, k, &parts)
                {
                    if let Some(n) = node.children().nth(1).filter(|n| n.kind() == SyntaxKind::NameRef) {
                        if !self.ws.is_dependency(sc.oi) {
                            self.diag(
                                sc,
                                node,
                                "AL0118",
                                format!("The name '{}' does not exist in the current context.", n.text()),
                            );
                        }
                    }
                }
                self.diag(
                    sc,
                    node,
                    "AR0002",
                    format!("unresolved {} `{}`", k.label(), parts.join(".")),
                );
                Ty::Integer
            }
            _ => Ty::Unknown,
        };
        let r = node.text_range();
        self.types
            .insert((sc.file, r.start().into(), r.end().into()), t.clone());
        t
    }

    /// The AL compiler's own diagnostics for a name that resolved to nothing (`alcodes.rs`). Both
    /// are reported for the code of the workspace only, never for a dependency.
    pub(crate) fn al_unresolved_name(&mut self, sc: &Scope, node: &SyntaxNode) {
        if self.ws.is_dependency(sc.oi) {
            return;
        }
        let name = name_of(node);
        let kind = self.ws.objects[sc.oi].kind;
        // AL0161 (corpus must-not-compile 0001, 0002; corpus:"Probe Page Ext Base Access",
        // header): a page extension names a base page variable that is not `protected`, or calls a
        // `local` base procedure. The extension's own variables and parameters were looked up first.
        let base_kind = match kind {
            ObjKind::PageExtension => Some(ObjKind::Page),
            ObjKind::ReportExtension => Some(ObjKind::Report),
            _ => None,
        };
        if let Some(base_kind) = base_kind {
            if let Some(b) = self.ws.extension_target(sc.oi) {
                if self.ws.objects[b].kind == base_kind {
                    let base = self.ws.object_ast(b);
                    let is_var = crate::base_access::declares_var(&base, &name);
                    let is_local_proc = base
                        .routines()
                        .any(|r| r.name().eq_ignore_ascii_case(&name) && r.is_local());
                    if is_var || is_local_proc {
                        let shown = if is_var { name.clone() } else { format!("{name}()") };
                        self.diag(
                            sc,
                            node,
                            "AL0161",
                            format!("'{shown}' is inaccessible due to its protection level"),
                        );
                        return;
                    }
                }
            }
        }
        // AL0161: `xRec` in the OnRun trigger of a codeunit with TableNo (al-runner issue 7974; corpus must-not-compile 3153,
        // corpus PR 1386; app.json features `[]`, with `NoImplicitWith` alc gives AL0118, which this checker does not read).
        if kind == ObjKind::Codeunit && sc.codeunit_on_run && sc.rec.is_some() && name.eq_ignore_ascii_case("xRec") {
            self.diag(
                sc,
                node,
                "AL0161",
                format!("'{name}' is inaccessible due to its protection level"),
            );
            return;
        }
        // AL0118 (corpus must-not-compile 0005, 0030 to 0033, 0059). A call of a bare name that nothing can
        // supply:
        // - in a codeunit without `TableNo` (no implicit record): no procedure of the codeunit and no system
        //   function;
        // - in a table, a page, a report or a page extension: the lookup above also tried the implicit
        //   record, the base object and the system functions, but not every implicit member of those is
        //   modelled, so the name must also be a method name that no type of the catalog has;
        // - the name `Rec` (not a call) in a codeunit without `TableNo`.
        let is_callee =
            node.parent().is_some_and(|p| p.kind() == SyntaxKind::CallExpr) && node.prev_sibling().is_none();
        // A bare name that is not a call (corpus must-not-compile 0200, 0205 to 0210): no variable, label,
        // field, data item or column of the object, no system variable and no function of the platform. In a
        // codeunit without an implicit record it is judged wherever it stands; in the other objects only as
        // the target of `:=` in a trigger or procedure of the object itself (not in a data item, control
        // or field trigger, whose implicit members are not all modelled).
        // A name that is the receiver of a member access (`"Warehouse Activity Type".FromInteger(99)`) can name an
        // enum or another object of an app that is not loaded (`--no-deps`, a package not found), so it is not
        // judged then: absence is unknown while an app the file sees declares a dependency that is not loaded (`Workspace::has_unloaded_dependency`;
        // corpus format-evaluate/format-matrix/FMEnum.al:327 compiles on BC with the Base App enum). The run
        // refuses what needs the object ("outside the workspace") instead of failing the whole app's compile.
        let may_name_absent_object = node
            .parent()
            .is_some_and(|p| p.kind() == SyntaxKind::MemberExpr && p.children().next().as_ref() == Some(node))
            && self.ws.has_unloaded_dependency(self.ws.files[sc.file].app);
        let bare_value = !is_callee
            && !may_name_absent_object
            && !SYSTEM_VARIABLES.iter().any(|s| s.eq_ignore_ascii_case(&name))
            && !self.catalog.knows_name(&name)
            && !self.has_named_section(sc.oi, &name)
            && !self.sibling_extension_declares(sc.oi, &name);
        let assigned =
            node.parent().is_some_and(|p| p.kind() == SyntaxKind::AssignStmt) && node.prev_sibling().is_none();
        let object_level = !node.ancestors().any(|a| a.kind() == SyntaxKind::Section);
        // A trigger or procedure of the request page itself, not of a control or action in it (must-not-compile 2110:
        // Rec in a report request page OnOpenPage without SourceTable).
        let in_request_page = node
            .ancestors()
            .filter_map(ast::Section::cast)
            .next()
            .is_some_and(|s| s.name().eq_ignore_ascii_case("requestpage"));
        // System variables the object type does not have (corpus must-not-compile 0351 to 0355): `CurrPage`,
        // `CurrReport`, `CurrXmlPort`, `CurrQuery` and `xRec` in a codeunit without `TableNo`, the first four in a table,
        // `Rec` in the object-level or request page code of a report or xmlport without a request page source table
        // (must-not-compile 2110 to 2113), `CurrPage` in an xmlport request page (2114).
        let lower = name.to_ascii_lowercase();
        let absent_system_variable = match kind {
            ObjKind::Codeunit => {
                sc.rec.is_none()
                    && matches!(
                        lower.as_str(),
                        "currpage" | "currreport" | "currxmlport" | "currquery" | "xrec"
                    )
            }
            ObjKind::Table | ObjKind::TableExtension => {
                matches!(lower.as_str(), "currpage" | "currreport" | "currxmlport" | "currquery")
            }
            ObjKind::Report => lower == "rec" && sc.rec.is_none() && (object_level || in_request_page),
            // Must-not-compile 2111 (Rec in a request page without SourceTable), 2112 (Rec in OnPreXmlPort with no request
            // page) and 2114 (CurrPage in a request page with SourceTable).
            ObjKind::XmlPort => {
                (lower == "rec" && sc.rec.is_none() && (object_level || in_request_page))
                    || (lower == "currpage" && in_request_page)
            }
            _ => false,
        } && !is_callee;
        let judged = absent_system_variable
            || match kind {
                // A bare call can also be a method of the Codeunit type called on the running instance: `Run()`
                // runs the codeunit itself (it compiles in BC; NP Retail's scanner import codeunits call it).
                ObjKind::Codeunit => {
                    sc.rec.is_none()
                        && ((is_callee
                            && self.catalog.overloads("Codeunit", &name).is_empty()
                            && self.catalog.hidden("Codeunit", &name).is_empty())
                            || name.eq_ignore_ascii_case("Rec")
                            || bare_value)
                }
                ObjKind::Table | ObjKind::Page | ObjKind::Report | ObjKind::PageExtension => {
                    (is_callee && !self.catalog.knows_name(&name) && !self.sibling_extension_declares(sc.oi, &name))
                        || (bare_value && assigned && object_level && kind != ObjKind::PageExtension)
                }
                ObjKind::Query | ObjKind::XmlPort => bare_value && assigned && object_level,
                _ => false,
            };
        if judged {
            // alc shows the name as written, quotes included (issue 7974; corpus must-not-compile 3163 in a codeunit, 3161 in a
            // table trigger, 3162 in a page trigger, corpus PR 1386; 0222 for a quoted codeunit name).
            let written = ast::significant_green_tokens(node)
                .find(|t| matches!(t.kind, SyntaxKind::Ident | SyntaxKind::QuotedIdent))
                .map_or_else(|| name.clone(), |t| t.text.to_string());
            self.diag(
                sc,
                node,
                "AL0118",
                format!("The name '{written}' does not exist in the current context."),
            );
        }
    }

    /// Whether another extension of the object that extension `oi` extends declares a procedure `name`. The
    /// extensions of one page merge, so a page extension calls a public or `internal` procedure of a sibling
    /// (Microsoft's Tests-TestLibraries UsersPBTTest.PageExt.al calls RefreshFactboxes of Base Application's
    /// UsersPerfFactboxes.PageExt.al).
    pub(crate) fn sibling_extension_declares(&self, oi: usize, name: &str) -> bool {
        let Some(base) = self.ws.extension_target(oi) else {
            return false;
        };
        self.ws.extensions_of(base).iter().filter(|&&e| e != oi).any(|&e| {
            self.ws
                .object_ast(e)
                .routines()
                .any(|r| r.name().eq_ignore_ascii_case(name))
        })
    }

    /// AL0132 for `X.Name` that the type of `X` does not have: on a Record, a library type, a TestPage or a TestPart.
    fn al_unknown_member(&mut self, sc: &Scope, node: &SyntaxNode, recv: &SyntaxNode, base: &Ty, name: &str) {
        self.al_unknown_record_member(sc, node, base, name);
        self.al_unknown_builtin_member(sc, node, base, name);
        self.al_unknown_xmlport_member(sc, node, base, name);
        self.al_unknown_test_page_member(sc, node, recv, base, name);
    }

    /// AL0132 (corpus must-not-compile 0060, 0061): `R.Name` or `R.Name(...)` on a `Record` variable
    /// whose table the workspace declares, where `Name` is no field of the table, no procedure of it and
    /// no method of `Record` in any version of the catalog. A table that an extension adds fields to is
    /// not judged (the fields of an extension that was not loaded are out of reach).
    pub(crate) fn al_unknown_record_member(&mut self, sc: &Scope, node: &SyntaxNode, base: &Ty, name: &str) {
        let Ty::Record { table, .. } = base else { return };
        if self.ws.is_dependency(sc.oi) {
            return;
        }
        let Some(ti) = self.resolve(sc, ObjKind::Table, table) else {
            return;
        };
        if !self.ws.extensions_of(ti).is_empty()
            || !self.catalog.overloads("Record", name).is_empty()
            || !self.catalog.hidden("Record", name).is_empty()
        {
            return;
        }
        // A protected variable of the table, named in another object (not an extension of the table): AL0161 (must-not-compile
        // 2953-codeunit-protected-table-var-through-record.al:1; corpus PR 1126).
        if sc.oi != ti
            && crate::base_access::visible_vars(&self.ws.object_ast(ti))
                .iter()
                .any(|(n, _)| n.eq_ignore_ascii_case(name))
        {
            self.diag(
                sc,
                node,
                "AL0161",
                format!("'{name}' is inaccessible due to its protection level"),
            );
            return;
        }
        self.diag(
            sc,
            node,
            "AL0132",
            format!("'Record \"{table}\"' does not contain a definition for '{name}'"),
        );
    }

    /// AL0132 (corpus must-not-compile 1780-inherited-default-method-on-codeunit-variable.al:1, al-runner issue 5917):
    /// `C.Name(...)` on a `Codeunit` variable whose codeunit an app under test declares, where `Name` is no procedure
    /// of it (a local one is AL0161, `al_codeunit_access`), no variable of it and no method of `Codeunit` in any version
    /// of the catalog. A codeunit of a dependency app is not judged.
    pub(crate) fn al_unknown_codeunit_member(&mut self, sc: &Scope, node: &SyntaxNode, base: &Ty, name: &str) {
        let Ty::Object(ObjKind::Codeunit, cname) = base else {
            return;
        };
        if self.ws.is_dependency(sc.oi) {
            return;
        }
        let Some(ci) = self.resolve(sc, ObjKind::Codeunit, cname) else {
            return;
        };
        if self.ws.is_dependency(ci)
            || !self.members[ci].procedures_named(name).is_empty()
            || crate::base_access::declares_var(&self.ws.object_ast(ci), name)
            || !self
                .catalog
                .overloads(kind_receiver(ObjKind::Codeunit), name)
                .is_empty()
            || !self.catalog.hidden(kind_receiver(ObjKind::Codeunit), name).is_empty()
        {
            return;
        }
        let shown = crate::alcodes::quoted_if_needed(&self.ws.objects[ci].name);
        self.diag(
            sc,
            node,
            "AL0132",
            format!("'Codeunit {shown}' does not contain a definition for '{name}'"),
        );
    }

    /// AL0132 for a method that a library type does not have (corpus must-not-compile 0107 `Length` on a Text, 0224
    /// `Contain` on a Text, 0225 `Length` on a List, 0226 `Size` on a Dictionary, 0228 `Put` on a JsonObject,
    /// 0229 `Send2` on an HttpClient, 0230 `Fieldd` on a RecordRef, 0233 `Invert` on a Boolean, 0234 `Size` on a
    /// Text, 0235 `GetName` on a JsonToken, 0236 `Add` on a TextBuilder, 2048 `Remove` on a JsonArray). Only these types are judged, and only
    /// when the catalog has no method of that name for the type in any runtime version: the catalog is not
    /// complete enough for the others.
    pub(crate) fn al_unknown_builtin_member(&mut self, sc: &Scope, node: &SyntaxNode, base: &Ty, name: &str) {
        const JUDGED: &[&str] = &[
            "JsonObject",
            "JsonArray",
            "JsonToken",
            "HttpClient",
            "RecordRef",
            "TextBuilder",
        ];
        let shown = match base {
            Ty::Text(_) => "Text".to_string(),
            Ty::Code(_) => "Code".to_string(),
            Ty::Boolean | Ty::List(_) | Ty::Dictionary(..) => base.to_string(),
            Ty::Builtin(n) if JUDGED.iter().any(|j| j.eq_ignore_ascii_case(n)) => base.to_string(),
            _ => return,
        };
        let Some(recv) = receiver_of(base) else { return };
        if self.ws.is_dependency(sc.oi)
            || !self.catalog.overloads(&recv, name).is_empty()
            || !self.catalog.hidden(&recv, name).is_empty()
        {
            return;
        }
        self.diag(
            sc,
            node,
            "AL0132",
            format!("'{shown}' does not contain a definition for '{name}'"),
        );
    }

    /// Member `name` of type `t` named as a type: its static methods, else unknown.
    fn type_name_member(&mut self, sc: &Scope, node: &SyntaxNode, t: &Ty, name: &str) -> E {
        match self.static_members(t, name) {
            Some(c) => E::Callable(c),
            None => {
                self.al_unknown_type_name_member(sc, node, t, name);
                E::Val(Ty::Unknown)
            }
        }
    }

    /// AL0132 for a member the type `Version`, named as a type, does not have in any version of the catalog, static or not,
    /// in the code of a codeunit: `Version.ToUpper()` (al-runner issue 7974; corpus must-not-compile 3154 in a procedure of a
    /// codeunit with TableNo, 3155 in a codeunit without TableNo, corpus PR 1386). Only `Version` in a codeunit is measured.
    /// In a report or an xmlport the Rec of a request page SourceTable can supply the name where this checker does not model
    /// it (alc compiles those), so every other object kind keeps main's result, as do a member the type has as an instance
    /// method (alc: AL0310) and every other type. Under a `with` whose record lacks the field alc gives the same AL0132 (alc
    /// 18.0.39.10160, review of PR 7980; no corpus case yet).
    fn al_unknown_type_name_member(&mut self, sc: &Scope, node: &SyntaxNode, t: &Ty, name: &str) {
        let measured =
            matches!(t, Ty::Builtin(n) if &**n == "Version") && self.ws.objects[sc.oi].kind == ObjKind::Codeunit;
        if !measured || self.ws.is_dependency(sc.oi) {
            return;
        }
        if !self.catalog.overloads("Version", name).is_empty() || !self.catalog.hidden("Version", name).is_empty() {
            return;
        }
        self.diag(
            sc,
            node,
            "AL0132",
            format!("'Version' does not contain a definition for '{name}'"),
        );
    }

    /// The AR1002 text. On a builtin type it says the name is in no version of the
    /// catalog, and how far the docs behind the catalog reach (ADR-015 3.3 point 5).
    pub(crate) fn no_member(&self, name: &str, t: &Ty) -> String {
        let mut m = format!("no member `{name}` on {t}");
        if receiver_of(t).is_some() {
            m.push_str(&format!(
                "; not known to the catalog (docs for runtime up to {})",
                self.catalog.newest_documented_runtime()
            ));
        }
        m
    }

    /// A call `X.Name()` is the platform's method `Name` even when the object has a member of that name that cannot be
    /// called: a page action or control, a query column, or a table field. The bare `X.Name` stays the member.
    /// The measured argumentless CurrPage.SaveRecord call also takes precedence over an internal parameterless procedure.
    fn called_builtin_over_member(&mut self, sc: &Scope, node: &SyntaxNode, base_ty: &Ty, mname: &str) -> Option<E> {
        if !(node.parent().is_some_and(|p| p.kind() == SyntaxKind::CallExpr) && node.prev_sibling().is_none()) {
            return None;
        }
        let named_member = match base_ty {
            // `CurrPage.Update(true)` is the page's method even when the page has an action or control of
            // that name (System Application's "Schedule Feature Data Update" has an action `Update`): a
            // control is not called. Real BC compiles that code; no corpus test names a control like a method.
            Ty::Object(ObjKind::Page, page) => self.resolve(sc, ObjKind::Page, page).is_some_and(|oi| {
                self.named_section(oi, mname).is_some()
                    || crate::own_named_page_methods::save_record_names_platform(
                        self.ws,
                        oi,
                        sc.oi,
                        mname,
                        node,
                        node.children().next().is_some_and(|r| is_currpage(sc, &r)),
                    )
            }),
            // `Q.Open()` is the query's method even when the query has a column named Open (Base
            // Application's "Summarized Stock By Item Trkg." has one): a column is not called.
            // Compiles in real BC; no corpus test names a column like a method (docs/probes-needed.md).
            Ty::Object(ObjKind::Query, _) => self.field_res(sc, base_ty, mname).is_some(),
            // `Rec.RecordId()` is the Record method even when the table has a field named RecordID (al-runner issue 6162;
            // real BC compiles the reporter's app, hard rule 6): a field is not called. A table procedure of the name is
            // left to `member`, which sees the field first as before. No corpus test names a field like a called method.
            // As in `member`, writing runs the table's triggers and the subscribers to its events.
            Ty::Record { table, .. } => match self.resolve(sc, ObjKind::Table, table) {
                Some(ti)
                    if self.members[ti].field(mname).is_some()
                        && self.members[ti].procedures_named(mname).is_empty() =>
                {
                    self.touch_ops(ti, super::demand::record_ops(mname));
                    true
                }
                _ => false,
            },
            _ => false,
        };
        if !named_member {
            return None;
        }
        let recv = receiver_of(base_ty)?;
        let c = self.catalog_cands(&recv, mname, true, base_ty);
        (!c.is_empty()).then_some(E::Callable(c))
    }

    pub(crate) fn infer(&mut self, sc: &mut Scope, node: &SyntaxNode) -> E {
        use SyntaxKind::*;
        // A literal and a bare name read no child node here: walking their children was most of the
        // cost of this function's child list (about 2% of a cold compile).
        let kids: Vec<SyntaxNode> = match node.kind() {
            Literal | NameRef => Vec::new(),
            _ => node.children().collect(),
        };
        match node.kind() {
            Literal => E::Val(literal_ty(node)),
            ParenExpr => E::Val(kids.first().map(|k| self.ty(sc, k)).unwrap_or(Ty::Unknown)),
            NameRef => self.name(sc, node),
            PrefixExpr => {
                let t = kids.first().map(|k| self.ty(sc, k)).unwrap_or(Ty::Unknown);
                let op = first_token(node).to_ascii_lowercase();
                // Unary minus on an Enum or Option and unary minus or plus on a Duration do not compile, though the binary
                // operators take an Enum or Option as its ordinal: AL0172 (must-not-compile cases 2268 Enum variable, 1531 and
                // 1728 Option variable, 1532 Option field, 0584 and 0585 Duration variable; al-runner issue 6156). Only a variable
                // or a field operand is pinned; reported for the workspace only.
                let ambiguous = match &t {
                    Ty::Enum(_) | Ty::Option(_) => op == "-",
                    Ty::Duration => op == "-" || op == "+",
                    _ => false,
                };
                if ambiguous
                    && let Some(k) = kids.first()
                    && matches!(k.kind(), SyntaxKind::NameRef | SyntaxKind::MemberExpr)
                    && !self.ws.is_dependency(sc.oi)
                {
                    let shown = if matches!(t, Ty::Option(_)) {
                        "Option".to_string()
                    } else {
                        t.to_string()
                    };
                    self.diag(
                        sc,
                        node,
                        "AL0172",
                        format!("Operator '{op}' is ambiguous on an operand of type '{shown}'"),
                    );
                }
                if op == "not" {
                    if let Some(k) = kids.first() {
                        self.tdd_settle(sc, k, &Ty::Boolean);
                    }
                }
                E::Val(if op == "not" {
                    Ty::Boolean
                } else if matches!(t, Ty::DotNet(_)) {
                    // A DotNet operand is settled when it runs (ADR-024).
                    Ty::DotNet("".into())
                } else {
                    t
                })
            }
            BinExpr if matches!(op_token(node).as_str(), "is" | "as") => {
                // The right operand is an interface name, not a value: it is not resolved as a
                // name here. `x is I` is a Boolean, `x as I` has the type of interface I.
                if let Some(k) = kids.first() {
                    self.ty(sc, k);
                }
                if op_token(node) == "is" {
                    E::Val(Ty::Boolean)
                } else {
                    E::Val(kids.get(1).map_or(Ty::Unknown, |n| {
                        Ty::Object(ObjKind::Interface, type_name_text(n).into())
                    }))
                }
            }
            BinExpr => {
                let l = kids.first().map(|k| self.ty(sc, k)).unwrap_or(Ty::Unknown);
                let r = kids.get(1).map(|k| self.ty(sc, k)).unwrap_or(Ty::Unknown);
                if self.conv_binary(sc, node, kids.as_slice(), &l, &r).is_none() {
                    self.al_char_minus_text(sc, node, kids.as_slice(), &l, &r);
                }
                let op = op_token(node);
                if op == "in"
                    && let [a, set] = kids.as_slice()
                    && set.kind() == SyntaxKind::SetExpr
                {
                    let elems: Vec<SyntaxNode> = set.children().collect();
                    // Each element converts to the type of the left operand (compile matrix context in_set); the
                    // elements that are not judged there keep the pinned Decimal-constant check.
                    let mut rest = Vec::new();
                    for e in &elems {
                        let r = e.text_range();
                        let et = self.types.get(&(sc.file, r.start().into(), r.end().into())).cloned();
                        let judged = et.is_some_and(|et| self.conv_to_type_of(sc, a, &l, e, &et, false).is_some());
                        if !judged {
                            rest.push(e.clone());
                        }
                    }
                    if elems.iter().all(|e| e.kind() == SyntaxKind::Literal) {
                        self.al_option_decimal_constants(sc, a, &l, &rest);
                    }
                }
                if let [a, b] = kids.as_slice() {
                    self.tdd_settle_operands(sc, &op, a, b, &l, &r);
                }
                let types = &self.types;
                let file = sc.file;
                let ty_at = |n: &SyntaxNode| {
                    let r = n.text_range();
                    types.get(&(file, r.start().into(), r.end().into())).cloned()
                };
                if char_and_one_char_literal(&op, kids.as_slice(), &l, &r, &ty_at) {
                    return E::Val(Ty::Integer);
                }
                if crate::check::integer_and_one_char_literal(&op, kids.as_slice(), &l, &r) {
                    return E::Val(if matches!(op.as_str(), "+" | "-") {
                        Ty::Integer
                    } else {
                        Ty::Boolean
                    });
                }
                E::Val(binary_ty(&op, &l, &r))
            }
            TernaryExpr => {
                if let Some(c) = kids.first() {
                    self.ty(sc, c);
                }
                let t = kids.get(1).map(|k| self.ty(sc, k)).unwrap_or(Ty::Unknown);
                if let Some(e) = kids.get(2) {
                    let f = self.ty(sc, e);
                    self.al_ternary_interface_into_codeunit(sc, e, &t, &f);
                    // The false branch converts to the type of the true branch (compile matrix context cond_branches).
                    if let Some(tb) = kids.get(1) {
                        self.conv_to_type_of(sc, tb, &t, e, &f, false);
                    }
                }
                E::Val(t)
            }
            SetExpr | RangeExpr => {
                for k in &kids {
                    self.ty(sc, k);
                }
                E::Val(Ty::Unknown)
            }
            IndexExpr => {
                let base = kids.first().map(|k| self.ty(sc, k)).unwrap_or(Ty::Unknown);
                for k in kids.iter().skip(1) {
                    self.ty(sc, k);
                }
                E::Val(match base {
                    // Fewer indices than dimensions: a row, indexed further by a chained `[y]` (`A[x] [y]`).
                    Ty::Array(dims, el) if kids.len() - 1 < dims.len() => {
                        Ty::Array(dims[kids.len() - 1..].to_vec(), el)
                    }
                    Ty::Array(_, el) => *el,
                    Ty::Text(_) | Ty::Code(_) => Ty::Char,
                    _ => Ty::Unknown,
                })
            }
            CallExpr => {
                let callee = &kids[0];
                let args: Vec<SyntaxNode> = kids.get(1).map(|a| a.children().collect()).unwrap_or_default();
                let target = match (callee.kind() == NameRef)
                    .then(|| self.lookup_callable(sc, node, &name_of(callee)))
                    .flatten()
                {
                    Some(c) => E::Callable(c),
                    None => self.infer(sc, callee),
                };
                // The receiver whose fields bare-name arguments may refer to.
                let receiver = (callee.kind() == MemberExpr)
                    .then(|| callee.children().next())
                    .flatten()
                    .and_then(|b| {
                        let r = b.text_range();
                        self.types.get(&(sc.file, r.start().into(), r.end().into())).cloned()
                    });
                let cands: Vec<&Cand> = match &target {
                    E::Callable(c) => c.iter().filter(|c| c.hidden.is_none()).collect(),
                    _ => Vec::new(),
                };
                let unknown_callee = matches!(target, E::Val(Ty::Unknown));
                let mut arg_tys = Vec::with_capacity(args.len());
                let mut field_only: Vec<usize> = Vec::new();
                self.reach_static_run(sc, callee, &args);
                for (i, a) in args.iter().enumerate() {
                    // On a receiver outside the workspace, a bare name may be one of
                    // its fields: resolve it if we can, but never report it.
                    if unknown_callee && a.kind() == NameRef {
                        let t = match self.lookup_name(sc, a) {
                            Some(E::Val(t)) => t,
                            _ => Ty::Unknown,
                        };
                        let r = a.text_range();
                        self.types
                            .insert((sc.file, r.start().into(), r.end().into()), t.clone());
                        arg_tys.push(t);
                        continue;
                    }
                    let field_pos = cands.iter().any(|c| c.is_field_pos(i));
                    // `Page.FindFirstField(Code, 'x')`: a bare name in a field position of a test page
                    // method is a control of that page (corpus
                    // corpus:"Test Page Platform Src Tests"/PositionsOnTheNamedRow).
                    if field_pos && a.kind() == NameRef {
                        if let Some(t @ (Ty::TestPage(_) | Ty::TestRequestPage(_) | Ty::TestPart(_))) = receiver.clone()
                        {
                            // A variable of that name wins; `Code` is also a type name, so the
                            // name lookup in general is not asked.
                            let var = name_of(a).to_lowercase();
                            if !sc.vars.iter().any(|f| f.contains_key(&var)) {
                                if let Some(E::Val(ct)) = self.page_control_member(sc, &t, &name_of(a)) {
                                    let r = a.text_range();
                                    self.types
                                        .insert((sc.file, r.start().into(), r.end().into()), ct.clone());
                                    arg_tys.push(ct);
                                    continue;
                                }
                            }
                        }
                    }
                    if field_pos && a.kind() == NameRef {
                        if let Some(t) = receiver.as_ref().and_then(|r| self.field_of(sc, r, &name_of(a))) {
                            if !sc.rec_unqualified && !sc_has_var(sc, &name_of(a).to_lowercase()) {
                                field_only.push(i);
                            }
                            let r = a.text_range();
                            self.types
                                .insert((sc.file, r.start().into(), r.end().into()), t.clone());
                            if let Some(r) = receiver.as_ref().and_then(|r| self.field_res(sc, r, &name_of(a))) {
                                if matches!(r, Res::QueryColumn { .. }) {
                                    self.record(sc, a, r);
                                }
                            }
                            // A `TestPage.Filter` field is a field of the page's source table
                            // (corpus the file header of corpus:"Test TestFilter").
                            let table_idx = match &receiver {
                                Some(Ty::Record { table, .. } | Ty::TestFilter(table)) => {
                                    self.resolve(sc, ObjKind::Table, table)
                                }
                                _ => None,
                            };
                            if let Some(ti) = table_idx {
                                if let Some(f) = self.members[ti].field(&name_of(a)) {
                                    let id = f.id;
                                    // `--tdd`: `CalcFields` of a stub field is refused (ADR-051 decision 10).
                                    if !self.tdd_calcfields_stub(sc, a, &kids[0], ti, id) {
                                        self.record(sc, a, self.table_field(ti, id));
                                    }
                                }
                            }
                            arg_tys.push(t);
                            continue;
                        }
                        // `--tdd` (ADR-051 decision 10): the field argument of `Rec.Validate(F, ...)`,
                        // `Rec.SetRange(F, ...)`, `Rec.TestField(F, ...)` and the other record methods that name a
                        // field names one the table lacks: a stub field site, as `Rec.F` is. Its type comes from the
                        // value arguments (`tdd_settle_field_args`).
                        if super::tdd::field_arg_method(&member_name(callee), i)
                            && self.tdd_field_arg(sc, a, &kids[0], receiver.as_ref())
                        {
                            arg_tys.push(Ty::Unknown);
                            continue;
                        }
                    }
                    arg_tys.push(self.ty(sc, a));
                }
                if unknown_callee && self.tdd_call(sc, node, callee, &arg_tys) {
                    return E::Val(Ty::Unknown);
                }
                match target {
                    E::Callable(c) if self.tdd_apps.is_some() && self.tdd_overload(sc, node, callee, &c, &arg_tys) => {
                        E::Val(Ty::Unknown)
                    }
                    E::Callable(c)
                        if matches!(callee.kind(), NameRef | MemberExpr)
                            && self.al_too_few_arguments(sc, node, &c, arg_tys.len()) =>
                    {
                        E::Val(Ty::Unknown)
                    }
                    E::Callable(c) => {
                        self.set_pick_args(sc, field_only, &args);
                        let ret = self.pick(sc, node, &c, &arg_tys, &member_name(callee));
                        // The arguments of a procedure without overloads (compile matrix contexts arg_byvalue, arg_var).
                        if let [one] = c.as_slice()
                            && let Res::Proc { object, offset } = one.target
                        {
                            let params: Option<Vec<(Ty, bool)>> = self.members[object]
                                .procedures
                                .iter()
                                .find(|p| p.offset == offset && p.declared_in == object)
                                .map(|p| p.params.iter().map(|q| (q.ty.clone(), q.by_var)).collect());
                            if let Some(params) = params.filter(|p| p.len() == args.len()) {
                                for (i, ((a, t), (p, by_var))) in args.iter().zip(&arg_tys).zip(&params).enumerate() {
                                    if !(*by_var && self.al_codeunit_to_var_interface(sc, object, a, t, p)) {
                                        self.conv_argument(sc, i, a, t, p, *by_var);
                                    }
                                }
                            }
                        }
                        if self.tdd_apps.is_some() {
                            self.tdd_settle_field_args(sc, callee, &args, &arg_tys);
                            self.tdd_settle_args(sc, node, callee, &c, &args, &arg_tys);
                        }
                        E::Val(ret)
                    }
                    E::Val(Ty::Unknown) => E::Val(Ty::Unknown),
                    E::Val(t) => {
                        self.diag(
                            sc,
                            callee,
                            "AR1004",
                            format!("`{}` of type {t} is not callable", callee.text()),
                        );
                        E::Val(Ty::Unknown)
                    }
                    _ => E::Val(Ty::Unknown),
                }
            }
            MemberExpr => {
                // `this.Member` in a codeunit, report, page, xmlport or query: the object's own procedure or global
                // variable (Microsoft Learn "this keyword": a self-reference in every object type; no corpus test
                // outside a codeunit, docs/probes-needed.md). It
                // resolves like the bare name does, without the implicit record's members. In a table or table
                // extension `this` is the current record: `this.Field` and `this.Validate(..)` resolve as the bare
                // name does, the record's members included (al-runner issue 6211: alc compiles them).
                if is_this_keyword(&kids[0])
                    && matches!(
                        self.ws.objects[sc.oi].kind,
                        ObjKind::Codeunit
                            | ObjKind::Report
                            | ObjKind::Page
                            | ObjKind::XmlPort
                            | ObjKind::Query
                            | ObjKind::ReportExtension
                            | ObjKind::PageExtension
                            | ObjKind::Table
                            | ObjKind::TableExtension
                    )
                {
                    if let Some(e) = kids.get(1).and_then(|m| self.this_member(sc, node, m)) {
                        return self.field_member_type(sc, node, e);
                    }
                }
                // `CurrPage.<protected var of the base page>` in a page extension: the base page's variable, as the plain name
                // is (corpus:pageextension:"LT UP Protected Var Ext"/OnOpenPage with corpus:"LT UP Page Ext Tests"/UP_PageExt_AssignsProtectedVarUnqualified, a read; corpus PR 808 at branch commit 910da83e;
                // al-runner issue 6219). Lowering refuses it as an assignment target (not pinned).
                if self.ws.objects[sc.oi].kind == ObjKind::PageExtension
                    && kids[0].kind() == NameRef
                    && name_of(&kids[0]).eq_ignore_ascii_case("currpage")
                    && !sc.vars.iter().any(|frame| frame.contains_key("currpage"))
                {
                    let key = kids.get(1).map(name_of).unwrap_or_default().to_lowercase();
                    if sc.base_vars.contains(&key) {
                        if let Some(t) = sc.globals.get(&key).cloned() {
                            self.infer(sc, &kids[0]);
                            self.record(sc, node, Res::BaseGlobal(key));
                            return E::Val(t);
                        }
                    }
                }
                let base = self.member_receiver(sc, node, &kids[0]);
                let mname = kids.get(1).map(name_of).unwrap_or_default();
                if let E::PartialObj(k, mut parts) = base {
                    parts.push(mname);
                    return match self.ws.resolve_ref(sc.file, k, &parts) {
                        // `Enum::Ns.Name` names the enum type, as `Enum::Name` does.
                        Resolution::Found(i) if k == ObjKind::Enum => {
                            self.touch(i);
                            let qualified = self.ws.objects[i].name.clone();
                            E::TypeName(Ty::Enum(qualified.into()))
                        }
                        Resolution::Found(i) => {
                            self.use_named_object(sc, node, k, &parts, i);
                            let id = self.ws.objects[i].id.unwrap_or(0) as i32;
                            self.record(sc, node, Res::ObjectId(id));
                            E::Val(Ty::Integer)
                        }
                        _ => match (k, self.ws.unprovided_platform_table_id(sc.file, &parts)) {
                            (ObjKind::Table, Some(id)) => {
                                self.record(sc, node, Res::ObjectId(id));
                                E::Val(Ty::Integer)
                            }
                            _ => E::PartialObj(k, parts),
                        },
                    };
                }
                let base_ty = match base {
                    E::Val(t) => t,
                    E::Callable(c) => self.pick(sc, &kids[0], &c, &[], &member_name(&kids[0])),
                    E::TypeName(t) => {
                        // Static members of a type: `"ALT Status".FromInteger(1)`. Lowering reads
                        // the enum behind the type name from the receiver's recorded type.
                        let r = kids[0].text_range();
                        self.types
                            .insert((sc.file, r.start().into(), r.end().into()), t.clone());
                        return self.type_name_member(sc, node, &t, &mname);
                    }
                    E::ObjKeyword(k) => {
                        // `Codeunit.Run(...)`, `Page.RunModal(...)`, `Database.Commit()`.
                        let recv = match k {
                            ObjKind::Table => "Database",
                            other => kind_receiver(other),
                        };
                        let c = self.catalog_cands(recv, &mname, false, &Ty::Unknown);
                        return if c.is_empty() {
                            self.diag(sc, node, "AR1002", self.no_member(&mname, &Ty::Builtin(recv.into())));
                            E::Val(Ty::Unknown)
                        } else {
                            E::Callable(c)
                        };
                    }
                    E::EnumKeyword | E::PartialObj(..) => return E::Val(Ty::Unknown),
                };
                let r = kids[0].text_range();
                self.types
                    .insert((sc.file, r.start().into(), r.end().into()), base_ty.clone());
                if let Some(e) = self.called_builtin_over_member(sc, node, &base_ty, &mname) {
                    return e;
                }
                if let Some(e) = self.own_named_caption_member(sc, node, &kids[0], &base_ty, &mname) {
                    return e;
                }
                if let Some(r) = self.field_res(sc, &base_ty, &mname) {
                    self.record(sc, node, r);
                }
                // `Host.OpenView.Invoke()` is the control called OpenView, not the built-in method:
                // a member that is itself the receiver of another member can only be a control
                // (corpus:"ARPM Tests", corpus:"ARPM Precompiled Tests": actions named OpenView and OpenEdit).
                // `Part.Page` is the page the part shows, also when that page has a control called Page (Base
                // Application's Purch. Invoice Subform has a group "Page"): real BC compiles
                // `CurrPage.PurchLines.Page.ForceTotalsCalculation()`; no corpus test names a control Page.
                // Also `Other.<protected var>` in a table extension (al-runner issue 6984).
                if let Some(e) = self.control_or_protected_member(sc, node, &base_ty, &mname) {
                    return e;
                }
                self.currreport_request_options_page(sc, node, &kids[0], &base_ty, &mname);
                self.al_codeunit_access(sc, node, &base_ty, &mname);
                match self.member(sc, &base_ty, &mname) {
                    Some(e) => self.field_member_type(sc, node, e),
                    None if self.tdd_member(sc, node, &kids[0], &base_ty, &mname) => E::Val(Ty::Unknown),
                    None if self.tdd_field(sc, node, &kids[0], &base_ty, &mname) => E::Val(Ty::Unknown),
                    None => {
                        self.diag(sc, node, "AR1002", self.no_member(&mname, &base_ty));
                        self.al_unknown_member(sc, node, &kids[0], &base_ty, &mname);
                        // alc reports it at the member name (issue 5917: `(10,18)` for `Logic.NoSuch(1, 1)`).
                        self.al_unknown_codeunit_member(sc, kids.get(1).unwrap_or(node), &base_ty, &mname);
                        self.al_unknown_interface_member(sc, kids.get(1).unwrap_or(node), &base_ty, &mname);
                        E::Val(Ty::Unknown)
                    }
                }
            }
            ScopeExpr => {
                let rhs = kids.get(1).map(name_of).unwrap_or_default();
                let base = if kids[0].kind() == NameRef {
                    match self.lookup_name(sc, &kids[0]) {
                        // A bare field name of the current record: its enum as `Rec.Field` reads it (`field_enum.rs`).
                        Some(e) => self.field_member_type(sc, &kids[0], e),
                        None => {
                            // `"Some Enum"::Value` where the enum is outside the workspace.
                            self.diag(sc, node, "AR0002", format!("unresolved enum `{}`", name_of(&kids[0])));
                            return E::Val(Ty::Unknown);
                        }
                    }
                } else if let Some(e) = self.namespaced_enum(sc, &kids[0]) {
                    // `Ns.Sub."Enum"::Value`: the enum named through its namespace.
                    e
                } else {
                    self.infer(sc, &kids[0])
                };
                match base {
                    E::ObjKeyword(k) => match self.resolve_quiet(sc.file, k, &rhs) {
                        Some(i) => {
                            // `Database::"X"`, `Page::"X"`: the object's id. A codeunit named so can run.
                            self.use_named_object(sc, node, k, std::slice::from_ref(&rhs), i);
                            let id = self.ws.objects[i].id.unwrap_or(0) as i32;
                            self.record(sc, node, Res::ObjectId(id));
                            E::Val(Ty::Integer)
                        }
                        None => match (k, self.ws.unprovided_platform_table_id(sc.file, &split_qualified(&rhs))) {
                            // A platform table nothing provides: its id is still a constant.
                            (ObjKind::Table, Some(id)) => {
                                self.record(sc, node, Res::ObjectId(id));
                                E::Val(Ty::Integer)
                            }
                            _ => E::PartialObj(k, vec![rhs]),
                        },
                    },
                    E::PartialObj(k, parts) => E::PartialObj(k, parts),
                    E::EnumKeyword => match self.resolve(sc, ObjKind::Enum, &rhs) {
                        Some(i) => E::TypeName(Ty::Enum(self.ws.objects[i].name.as_str().into())),
                        // `Enum::Acme.Docs."Kind"`: the first segment is a namespace; the next
                        // `.` step resolves the whole name (the member branch above).
                        None if node.parent().is_some_and(|p| p.kind() == MemberExpr) => {
                            E::PartialObj(ObjKind::Enum, vec![rhs])
                        }
                        None => {
                            self.diag(sc, node, "AR0002", format!("unresolved enum `{rhs}`"));
                            E::TypeName(Ty::Unknown)
                        }
                    },
                    E::TypeName(t) | E::Val(t) => {
                        // `Kinds::Purchase` with `Kinds: array[3] of Option ...` names a member of
                        // the element's option (Microsoft's SCM Supply Planning tests).
                        // The member is then a plain Integer, not an Option: `Format(Kinds::Released)` is `1`
                        // (corpus:"LT PnC Option Array Name"/OptionArray_MemberOnArrayName).
                        let (t, via_array) = match t {
                            Ty::Array(_, el) if matches!(*el, Ty::Option(_)) => (*el, true),
                            t => (t, false),
                        };
                        // `Mode::Decompress` on a `DotNet CompressionMode` variable: a static member of the
                        // .NET type (a .NET enum's member), read like `Mode.Decompress`.
                        if matches!(&t, Ty::DotNet(alias) if !alias.is_empty()) {
                            self.record(sc, node, Res::DotNetMember(rhs.clone()));
                        }
                        self.scope_member_named(sc, node, &kids[0], &t, &rhs);
                        E::Val(if via_array { Ty::Integer } else { t })
                    }
                    // `Rec.ReadIsolation::ReadUncommitted`: the property name is also the way to name the
                    // members of the option it takes (Base Application writes it).
                    E::Callable(_) if system_option_of_property(&kids[0], &rhs).is_some() => {
                        let (enum_name, i) = system_option_of_property(&kids[0], &rhs).expect("checked");
                        self.record(sc, node, Res::OptionValue(i as i32));
                        E::Val(Ty::Builtin(enum_name.into()))
                    }
                    // `Graphics.SmoothingMode::AntiAlias` on a `DotNet Graphics` variable: the member of the .NET enum
                    // the property holds (System Application, ImageImpl.Codeunit.al:97 and :129). The property's
                    // type is known only at run time, so the type is an unnamed DotNet value.
                    E::Callable(c)
                        if !c.is_empty()
                            && c.iter().all(|c| matches!(c.target, Res::DotNetMember(_)))
                            && kids[0].kind() == MemberExpr =>
                    {
                        self.record(sc, &kids[0], c[0].target.clone());
                        self.record(sc, node, Res::DotNetMember(rhs.clone()));
                        E::Val(Ty::DotNet("".into()))
                    }
                    // `RecRef.SecurityFiltering::Ignored`: the member of the option a call answers
                    // (Base Application's "Find Record Management"). Its type is the option's.
                    E::Callable(c) => {
                        let t = self.pick(sc, &kids[0], &c, &[], &rhs);
                        self.scope_member(sc, node, None, &t, &rhs);
                        E::Val(t)
                    }
                }
            }
            _ => E::Val(Ty::Unknown),
        }
    }

    /// The receiver `recv` of member access `node`. `Ns.Sub."Enum".FromInteger(n)` names the enum through its namespace when
    /// the first name `Ns` is no variable, parameter, field or procedure in scope and no object of any kind in any app the
    /// file sees has that name (al-runner issue 7920, the reporter's alc 18.1 repro: alc compiles it;
    /// assumption `namespaced-enum-receiver` with probe corpus PR 1363, which lowering marks). Only `FromInteger` called on a chain of two or more names
    /// is taken; every other receiver is inferred as before.
    fn member_receiver(&mut self, sc: &mut Scope, node: &SyntaxNode, recv: &SyntaxNode) -> E {
        let called = node
            .parent()
            .is_some_and(|p| p.kind() == SyntaxKind::CallExpr && p.first_child().as_ref() == Some(node));
        let from_integer = node
            .children()
            .nth(1)
            .is_some_and(|m| name_of(&m).eq_ignore_ascii_case("FromInteger"));
        if called && from_integer && recv.kind() == SyntaxKind::MemberExpr {
            let mut first = recv.clone();
            while first.kind() == SyntaxKind::MemberExpr {
                let Some(c) = first.first_child() else { break };
                first = c;
            }
            if first.kind() == SyntaxKind::NameRef
                && self.lookup_name(sc, &first).is_none()
                && !self.ws.names_any_visible_object(sc.file, &name_of(&first))
                && let Some(ei) = self.namespaced_enum_index(sc, recv)
            {
                self.touch(ei);
                self.record(sc, recv, Res::NamespacedEnumReceiver(ei));
                return E::TypeName(Ty::Enum(self.ws.objects[ei].name.as_str().into()));
            }
        }
        self.infer(sc, recv)
    }

    /// `Ns.Sub."Enum"` before `::`: a chain of names that resolves to an enum through its namespace.
    pub(crate) fn namespaced_enum(&self, sc: &Scope, node: &SyntaxNode) -> Option<E> {
        let i = self.namespaced_enum_index(sc, node)?;
        self.touch(i);
        Some(E::TypeName(Ty::Enum(self.ws.objects[i].name.as_str().into())))
    }

    /// The enum a chain of names `Ns.Sub."Enum"` names through its namespace.
    fn namespaced_enum_index(&self, sc: &Scope, node: &SyntaxNode) -> Option<usize> {
        fn parts(n: &SyntaxNode, out: &mut Vec<String>) -> bool {
            match n.kind() {
                SyntaxKind::NameRef => {
                    out.push(name_of(n));
                    true
                }
                SyntaxKind::MemberExpr => {
                    let mut kids = n.children();
                    let (Some(base), Some(member), None) = (kids.next(), kids.next(), kids.next()) else {
                        return false;
                    };
                    parts(&base, out) && {
                        out.push(name_of(&member));
                        true
                    }
                }
                _ => false,
            }
        }
        if node.kind() != SyntaxKind::MemberExpr {
            return None;
        }
        let mut names = Vec::new();
        if !parts(node, &mut names) {
            return None;
        }
        match self.ws.resolve_ref(sc.file, ObjKind::Enum, &names) {
            Resolution::Found(i) => Some(i),
            _ => None,
        }
    }

    /// `T::Member` where `T` is the type of the left side `left`: records the enum value or option member. A left side that is
    /// a record field names a member of the field's own enum where the file reads the enum's name otherwise
    /// ([`Self::field_enum_reading`]).
    pub(crate) fn scope_member(
        &mut self,
        sc: &mut Scope,
        node: &SyntaxNode,
        left: Option<&SyntaxNode>,
        t: &Ty,
        rhs: &str,
    ) {
        match t {
            Ty::Enum(name) => {
                let reading = left.and_then(|l| self.field_enum_reading(sc, l));
                let enum_index = match &reading {
                    Some(super::field_enum::FieldEnumReading::Field { own, .. }) => {
                        self.touch(*own);
                        Some(*own)
                    }
                    // `field_member_type` noted AR1010 on the field, which refuses the routine.
                    Some(super::field_enum::FieldEnumReading::Unnameable(_)) => return,
                    None => self.resolve(sc, ObjKind::Enum, name),
                };
                let assumed = reading.is_some();
                if let Some(ei) = enum_index {
                    if let Some((v, _)) = self.members[ei]
                        .enum_values
                        .iter()
                        .find(|(_, n)| n.eq_ignore_ascii_case(rhs))
                    {
                        let value = *v as i32;
                        let res = Res::EnumValue { object: ei, value };
                        self.record(sc, node, Self::assumed_if(assumed, res));
                    } else if self.tdd_enum_value(sc, node, ei, rhs) {
                        // `--tdd` (ADR-051 decision 10): the next compile declares the value.
                    } else if let Some(super::field_enum::FieldEnumReading::Field { rejects: false, .. }) = reading {
                        let why = format!(
                            "the field's enum has no value `{rhs}`, and that this does not compile is not measured here \
                             (assumption enum-member-of-field-type)"
                        );
                        self.diag(sc, node, "AR1010", why);
                    } else if !self.ws.is_dependency(sc.oi) && !self.ws.is_dependency(ei) {
                        // AL0132 (corpus must-not-compile 0204): a value the enum, with the values of its
                        // extensions, does not have. Only an enum of the workspace is judged.
                        let shown = crate::alcodes::quoted_if_needed(&self.ws.objects[ei].name);
                        self.diag(
                            sc,
                            node,
                            "AL0132",
                            format!("'{shown}' does not contain a definition for '{rhs}'"),
                        );
                    }
                }
            }
            Ty::Option(members) => {
                if let Some(i) = members.iter().position(|m| m.eq_ignore_ascii_case(rhs)) {
                    self.record(sc, node, Res::OptionValue(i as i32));
                }
            }
            // `FieldClass::Normal`: platform option types.
            Ty::Builtin(n) => {
                if let Some(i) =
                    al_builtins::sysenum::members(n).and_then(|m| m.iter().position(|m| m.eq_ignore_ascii_case(rhs)))
                {
                    self.record(sc, node, Res::OptionValue(i as i32));
                }
                // AL0132 (corpus must-not-compile 0010 to 0013): members the compiler does not have.
                if !self.ws.is_dependency(sc.oi)
                    && ABSENT_ENUM_MEMBERS
                        .iter()
                        .any(|(e, ms)| e.eq_ignore_ascii_case(n) && ms.iter().any(|m| m.eq_ignore_ascii_case(rhs)))
                {
                    self.diag(
                        sc,
                        node,
                        "AL0132",
                        format!("'{n}' does not contain a definition for '{rhs}'"),
                    );
                }
            }
            _ => {}
        }
    }

    pub(crate) fn name(&mut self, sc: &mut Scope, node: &SyntaxNode) -> E {
        match self.lookup_name(sc, node) {
            Some(e) => self.field_member_type(sc, node, e),
            None if self.tdd_bare(sc, node) => E::Val(Ty::Unknown),
            None if self.tdd_bare_field(sc, node) => E::Val(Ty::Unknown),
            None => {
                self.diag(sc, node, "AR1000", format!("unresolved name `{}`", name_of(node)));
                self.al_unresolved_name(sc, node);
                E::Val(Ty::Unknown)
            }
        }
    }

    /// `Database::"X"`, `Database::Ns."X"`, `Page::"X"`: [`Self::reach_named_object`], and for a table named by name,
    /// AL0797 when `Workspace::moved_table_named` says so: a Moved stub named from an app that does not see the live
    /// table's app (must-not-compile 4121, 4130 and 4131 of corpus PR 1939), or a Moved table with no table of that name in
    /// view (assumption `moved-table-without-live-app`; a namespace-qualified name gives AL0797 here, as nowhere else).
    /// `Database::<id>` is a syntax error on BC (must-not-compile 4146 and 4147 of corpus PR 1939), which the runner does
    /// not report (al-runner issue 10318): no AL0797.
    fn use_named_object(&mut self, sc: &Scope, node: &SyntaxNode, k: ObjKind, parts: &[String], i: usize) {
        self.reach_named_object(sc, node, k, i);
        let naming = Naming::of_parts(parts).after_database().held_at(node);
        if k == ObjKind::Table
            && !naming.by_id
            && let Some(message) = self.ws.moved_table_named(sc.oi, i, &naming)
        {
            self.diag(sc, node, "AL0797", message);
        }
    }

    /// `Codeunit::"X"`, `Page::"X"`, ...: the object's id is used. A codeunit named so can run. A test
    /// hands `Report::"X"` to a helper that runs it
    /// (corpus:"Test Report Dataset HelpLink"/RenderDataset(Report::"G/L Register")), so the call that
    /// runs it names no constant: code of the workspace that passes a report's id to a call may run it. A
    /// dependency's mention (a report id in a setup table) does not, except in the app of a company data codeunit, which
    /// the install baseline runs as a root (the DemoTool's `RunReport(Report::"Create Conts. from Customers")`).
    pub(crate) fn reach_named_object(&self, sc: &Scope, node: &SyntaxNode, k: ObjKind, i: usize) {
        if k == ObjKind::Codeunit {
            self.reach_run(i);
        } else {
            self.touch_schema(i);
        }
        // Only as an argument of a call; `I := Report::"X"` just names the id (check/demand.rs pins that).
        let is_argument = node.parent().is_some_and(|p| p.kind() == SyntaxKind::ArgList);
        let reaches = !self.ws.is_dependency(sc.oi) || self.company_data_apps.contains(&self.ws.objects[sc.oi].app);
        if k == ObjKind::Report && is_argument && reaches {
            self.touch_full(i);
        }
    }

    /// `Page.Run(Page::"X")`, `Report.Run(Report::"X")`, `XmlPort.Import(XmlPort::"X", ...)`: the
    /// object named in the first argument runs, so its code is reached (not just its shape).
    pub(crate) fn reach_static_run(&self, sc: &Scope, callee: &SyntaxNode, args: &[SyntaxNode]) {
        if self.demand.borrow().is_none() || callee.kind() != SyntaxKind::MemberExpr {
            return;
        }
        let mut kids = callee.children();
        let (Some(base), Some(_)) = (kids.next(), kids.next()) else {
            return;
        };
        let kind = match base.text_string().trim().to_ascii_lowercase().as_str() {
            "page" => ObjKind::Page,
            "report" => ObjKind::Report,
            "xmlport" => ObjKind::XmlPort,
            _ => return,
        };
        let Some(first) = args.first().filter(|a| a.kind() == SyntaxKind::ScopeExpr) else {
            return;
        };
        // `Report::"X"`, `Report::Ns."X"`: the object's name in the form types carry.
        let mut kids = first.children();
        let (Some(lhs), Some(rhs)) = (kids.next(), kids.next()) else {
            return;
        };
        if !lhs
            .text()
            .to_string()
            .trim()
            .eq_ignore_ascii_case(base.text_string().trim())
        {
            return;
        }
        fn parts(n: &SyntaxNode, out: &mut Vec<String>) {
            if n.kind() == SyntaxKind::MemberExpr {
                for k in n.children() {
                    parts(&k, out);
                }
            } else {
                out.push(name_of(n));
            }
        }
        let mut p = Vec::new();
        parts(&rhs, &mut p);
        let name = p.join(crate::types::QUAL_SEP);
        if let Some(oi) = self.resolve_at(sc.file, kind, &name) {
            self.touch_full(oi);
        }
    }
}

/// A type of an object as the compiler shows it: `Codeunit "X"`, where `Ty` shows `codeunit "X"`.
fn capitalized_kind(t: &Ty) -> String {
    let s = t.to_string();
    let mut c = s.chars();
    c.next()
        .map_or(String::new(), |f| f.to_uppercase().collect::<String>() + c.as_str())
}

impl Checker<'_> {
    /// AL0135: a call of a procedure of a codeunit or table of the workspace, the only candidate of its name, with
    /// fewer arguments than the procedure has parameters, also on a path no test reaches. Pinned: a bare call in the
    /// same codeunit (must-not-compile 0242-own-proc-too-few.al:1, 0066; al-runner issue 5853), a call through a
    /// codeunit variable (2167, 2174-2188), through a record variable (2168), a bare and a `this.` call inside the table
    /// (2169, 2170; al-runner issue 5588). The text names the first parameter without an argument and the procedure's
    /// parameter types as alc renders them (`alc_param_type`); where a type's rendering is not pinned the text ends
    /// before the signature. Procedures of other object types, of dependency apps, and names with several candidates
    /// are not judged here (the overload choice keeps refusing them).
    pub(crate) fn al_too_few_arguments(&mut self, sc: &Scope, node: &SyntaxNode, cands: &[Cand], argc: usize) -> bool {
        let [c] = cands else { return false };
        let Res::Proc { object, offset } = c.target else {
            return false;
        };
        if self.ws.is_dependency(object)
            || !matches!(self.ws.objects[object].kind, ObjKind::Codeunit | ObjKind::Table)
            || argc >= c.min
        {
            return false;
        }
        let Some(p) = self.members[object]
            .procedures
            .iter()
            .find(|p| p.offset == offset && p.declared_in == object)
            .cloned()
        else {
            return false;
        };
        let Some(missing) = p.params.get(argc) else {
            return false;
        };
        let mut message = format!(
            "There is no argument given that corresponds to the required formal parameter '{}' of",
            missing.name
        );
        let sig: Option<Vec<String>> = p
            .params
            .iter()
            .map(|q| {
                let t = alc_param_type(&q.ty)?;
                Some(if q.by_var { format!("var {t}") } else { t })
            })
            .collect();
        if let Some(sig) = sig {
            message.push_str(&format!(" '{}({})'", p.name, sig.join(", ")));
        }
        self.diag(sc, node, "AL0135", message);
        true
    }
}

/// The text of AL0129, as must-not-compile 2365-2367, 2370 and 2371 record it.
const AL0129_TEXT: &str = "The left-hand side of an assignment must be a variable or field";

/// A parameter type as alc writes it in the signature of an AL0135 text, for the types the must-not-compile cases pin
/// (0242, 0066, 2167-2188); `None` for any other.
fn alc_param_type(t: &Ty) -> Option<String> {
    const BUILTINS: &[&str] = &[
        "RecordRef",
        "FieldRef",
        "JsonObject",
        "SecretText",
        "InStream",
        "ErrorInfo",
    ];
    Some(match t {
        Ty::Integer
        | Ty::BigInteger
        | Ty::Decimal
        | Ty::Boolean
        | Ty::Char
        | Ty::Date
        | Ty::Time
        | Ty::DateTime
        | Ty::Duration
        | Ty::DateFormula
        | Ty::Guid
        | Ty::Option(_)
        | Ty::Variant
        | Ty::Text(_)
        | Ty::Code(Some(_))
        | Ty::Enum(_) => t.to_string(),
        Ty::Record { temporary: true, .. } => format!("{t} temporary"),
        Ty::Record { .. } => t.to_string(),
        Ty::Object(ObjKind::Codeunit | ObjKind::Page | ObjKind::Interface, _) => capitalized_kind(t),
        Ty::Builtin(n) => BUILTINS.iter().find(|b| b.eq_ignore_ascii_case(n))?.to_string(),
        Ty::List(e) => format!("List of [{}]", alc_param_type(e)?),
        Ty::Dictionary(k, v) => format!("Dictionary of [{}, {}]", alc_param_type(k)?, alc_param_type(v)?),
        Ty::Array(d, e) if d.len() == 1 => format!("array[{}] of {}", d[0], alc_param_type(e)?),
        _ => return None,
    })
}

/// Whether `recv` is the bare name `CurrPage` and no variable of that name hides it.
pub(super) fn is_currpage(sc: &Scope, recv: &SyntaxNode) -> bool {
    recv.kind() == SyntaxKind::NameRef
        && name_of(recv).eq_ignore_ascii_case("CurrPage")
        && !sc.vars.iter().any(|frame| frame.contains_key("currpage"))
}

/// Whether `node` is inside the `requestpage` section of a report: its control, action and page triggers and its
/// procedures.
pub(crate) fn in_request_page(node: &SyntaxNode) -> bool {
    node.ancestors().any(|a| {
        a.kind() == SyntaxKind::Section
            && ast::Section::cast(a).is_some_and(|s| s.name().eq_ignore_ascii_case("requestpage"))
    })
}
