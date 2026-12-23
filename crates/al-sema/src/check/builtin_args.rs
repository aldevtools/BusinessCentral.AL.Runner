//! Arguments of builtin calls the AL compiler rejects, judged only in the measured shapes.
//!
//! - `Clear` of a constant or an expression: AL0130 (must-not-compile 2628-clear-of-constant-or-expression.al:1-5,
//!   18-22: a global Label, a global TextConst, an Integer literal, a bare call of the codeunit's own procedure that
//!   returns Integer, `I + 1`; 2640-clear-of-array-procedure-result.al:1,7,18: a call on a local variable of another
//!   codeunit of its procedure that returns array[2] of Guid; 2718-clear-this-keyword.al:1,10: the keyword `this`). Both
//!   procedure results only from a procedure of a codeunit with no `with` around. Any other argument (a local Label, a
//!   text literal, a builtin's result, a procedure result of another type, receiver or call site, another operator)
//!   compiles as before.
//! - `XmlDocument.ReadFrom` with an OutStream as its first argument: AL0133 (must-not-compile
//!   3878-xmldocument-readfrom-outstream.al:1): two arguments, a local OutStream and a local XmlDocument,
//!   the result assigned. The forms with XmlReadOptions and other argument types compile as before.
//! - `Record.ModifyAll`: AL0166 for a field of another record variable; with 2 to 5 pairs AL0937 for a field named
//!   twice and AL0166 for a variable or a literal where a field is named (compiler 30.0.47, the assumption
//!   `modifyall-several-pairs`).
use super::fold_overflow::literal_text;
use super::*;

impl Checker<'_> {
    /// The argument checks of the builtin call `node`, resolved to `id`, with argument types `args`.
    pub(crate) fn al_builtin_arguments(&mut self, sc: &Scope, node: &SyntaxNode, id: &str, args: &[Ty]) {
        if node.kind() != SyntaxKind::CallExpr || self.ws.is_dependency(sc.oi) {
            return;
        }
        // The id is matched first: most builtin calls are none of these, and they collect no argument nodes.
        let arg_nodes = || -> Option<Vec<SyntaxNode>> {
            let list = node.children().nth(1).filter(|l| l.kind() == SyntaxKind::ArgList)?;
            let nodes: Vec<SyntaxNode> = list.children().collect();
            (nodes.len() == args.len()).then_some(nodes)
        };
        match id {
            "System.Clear#1" | "System.Clear#2" if args.len() == 1 => {
                if let Some(nodes) = arg_nodes() {
                    self.al_clear_constant(sc, &nodes[0], &args[0])
                }
            }
            "XmlDocument.ReadFrom#1"
            | "XmlDocument.ReadFrom#2"
            | "XmlDocument.ReadFrom#3"
            | "XmlDocument.ReadFrom#4" => {
                if let Some(nodes) = arg_nodes() {
                    self.al_xml_read_from_outstream(sc, node, &nodes, args)
                }
            }
            // `#1` is the one-pair form.
            "Record.ModifyAll#1" => {
                if let Some(nodes) = arg_nodes() {
                    self.al_modify_all_receiver(sc, node, &nodes)
                }
            }
            "Record.ModifyAll#2" | "Record.ModifyAll#3" | "Record.ModifyAll#4" | "Record.ModifyAll#5" => {
                if let Some(nodes) = arg_nodes() {
                    self.al_modify_all_receiver(sc, node, &nodes);
                    self.al_modify_all_pairs(sc, &nodes)
                }
            }
            _ => {}
        }
    }

    /// AL0166 for a `ModifyAll` field that is not a field of the receiver, one pair or several. The rule is on the
    /// resolved field, so no shape of receiver or argument passes it: the field is the receiver table's own field, and a
    /// qualified one is named through the receiver itself. Measured with the compilers 16.2, 17.0, 18.0 and 30.0 (local
    /// compiles of al-runner issue 10437; corpus PR 2498, cases 6093 to 6095): AL0166 for a variable or a function result
    /// of another table or of the same table, as receiver or as base, for a `with` receiver, and for a bare name that only
    /// the enclosing table or an outer `with` has. The receiver's own name, the same parameterless function and another
    /// element of the receiver's array compile and write the receiver's rows. A base or receiver that is none of these
    /// names keeps its result when the tables are equal.
    fn al_modify_all_receiver(&mut self, sc: &Scope, node: &SyntaxNode, nodes: &[SyntaxNode]) {
        let Some(callee) = node.children().next() else { return };
        let (ty, receiver) = match callee.kind() {
            SyntaxKind::MemberExpr => {
                let Some(base) = callee.children().next() else { return };
                let r = base.text_range();
                let ty = self.types.get(&(sc.file, r.start().into(), r.end().into())).cloned();
                (ty, variable_name(&base))
            }
            // The implicit receiver: the record of the innermost `with` that has one, else `Rec`.
            _ => match sc.withs.iter().rev().find(|(t, _)| matches!(t, Ty::Record { .. })) {
                Some((t, start)) => (Some(t.clone()), with_base(node, *start).and_then(|b| variable_name(&b))),
                None => (sc.rec.clone(), Some("rec".to_string())),
            },
        };
        let Some(Ty::Record { table, .. }) = ty else { return };
        let Some(receiver_table) = self.resolve(sc, ObjKind::Table, &table) else {
            return;
        };
        for i in (0..nodes.len() - 1).step_by(2) {
            let arg = &nodes[i];
            let Some(&Res::Field { table, id }) = self.res_at(sc, arg) else {
                continue;
            };
            let of_receiver_table = self.table_field(receiver_table, id) == Res::Field { table, id };
            let base = match arg.kind() {
                SyntaxKind::MemberExpr => arg.children().next().and_then(|b| variable_name(&b)),
                _ => receiver.clone(),
            };
            let through_receiver = match (&base, &receiver) {
                (Some(b), Some(r)) => b == r,
                _ => true,
            };
            if !of_receiver_table || !through_receiver {
                self.diag_not_a_member(sc, arg, i);
            }
        }
    }

    /// The field positions of a `ModifyAll` with several pairs: each names a field, and no field twice.
    fn al_modify_all_pairs(&mut self, sc: &Scope, nodes: &[SyntaxNode]) {
        let mut seen: Vec<(usize, u32)> = Vec::new();
        for i in (0..nodes.len() - 1).step_by(2) {
            let node = &nodes[i];
            match self.res_at(sc, node) {
                Some(&Res::Field { table, id }) if seen.contains(&(table, id)) => {
                    let field = self.members[table].fields.iter().find(|f| f.id == id);
                    let name = field.map(|f| f.name.clone()).unwrap_or_default();
                    let text =
                        format!("The field '{name}' cannot be specified more than once in a Record.ModifyAll call.");
                    self.diag(sc, node, "AL0937", text);
                }
                Some(&Res::Field { table, id }) => seen.push((table, id)),
                // A name that resolves to nothing is reported by the name's own check.
                None if matches!(node.kind(), SyntaxKind::NameRef | SyntaxKind::MemberExpr) => {}
                _ => self.diag_not_a_member(sc, node, i),
            }
        }
    }

    fn diag_not_a_member(&mut self, sc: &Scope, node: &SyntaxNode, i: usize) {
        let text = format!(
            "Argument {}: must be a member (field, property, or variable), not an expression or constant.",
            i + 1
        );
        self.diag(sc, node, "AL0166", text);
    }

    /// AL0130 for the argument of `Clear` in the shapes 2628, 2640 and 2718 pin.
    fn al_clear_constant(&mut self, sc: &Scope, arg: &SyntaxNode, ty: &Ty) {
        let name = || name_of(arg).to_lowercase();
        let global = |n: &str| sc.globals.contains_key(n) && !sc.vars.iter().any(|f| f.contains_key(n));
        let pinned = match arg.kind() {
            // 2718:10.
            SyntaxKind::NameRef if super::is_this_keyword(arg) => true,
            // 2628:18-19 (a Label and a TextConst declared in the codeunit's var section are both Ty::Label).
            SyntaxKind::NameRef => *ty == Ty::Label && global(&name()),
            // 2628:20.
            SyntaxKind::Literal => literal_text(arg, SyntaxKind::Integer).is_some(),
            // 2628:14,21,25: from a procedure of a codeunit, no `with` around, a bare call of that codeunit's own procedure
            // returning Integer. 2640:7,14,16,18: the same site, a call on a local variable of another codeunit of that
            // codeunit's procedure returning array[2] of Guid. Other return types, receivers and call sites are not
            // measured.
            SyntaxKind::CallExpr => {
                let owner = match self.res_at(sc, arg) {
                    Some(Res::Proc { object, .. }) => Some(*object),
                    _ => None,
                };
                let site = super::in_codeunit_procedure_without_with(self.ws, sc, arg);
                site && match (owner, arg.children().next()) {
                    (Some(o), Some(c)) if c.kind() == SyntaxKind::NameRef => o == sc.oi && *ty == Ty::Integer,
                    (Some(o), Some(c)) if c.kind() == SyntaxKind::MemberExpr => {
                        self.local_codeunit_receiver(sc, &c) == Some(o)
                            && o != sc.oi
                            && matches!(ty, Ty::Array(dims, el) if dims.as_slice() == [2] && **el == Ty::Guid)
                    }
                    _ => false,
                }
            }
            // 2628:22: `I + 1`, a variable plus an Integer literal.
            SyntaxKind::BinExpr => {
                let ops: Vec<SyntaxNode> = arg.children().collect();
                *ty == Ty::Integer
                    && ast::significant_green_tokens(arg).any(|t| t.kind == SyntaxKind::Plus)
                    && matches!(ops.as_slice(), [l, r] if l.kind() == SyntaxKind::NameRef
                        && literal_text(r, SyntaxKind::Integer).is_some())
            }
            _ => false,
        };
        if pinned {
            self.diag(sc, arg, "AL0130", super::conv::VAR_NOT_ASSIGNABLE.into());
        }
    }

    /// The codeunit (object index) of the receiver of the member call `callee` when the receiver is a bare local variable
    /// of a codeunit type, as `Provider` in 2640:16,18.
    fn local_codeunit_receiver(&self, sc: &Scope, callee: &SyntaxNode) -> Option<usize> {
        let recv = callee.children().next().filter(super::is_local_var_ref)?;
        let name = name_of(&recv).to_lowercase();
        match sc.vars.iter().find_map(|f| f.get(&name))? {
            Ty::Object(ObjKind::Codeunit, cu) => self.resolve(sc, ObjKind::Codeunit, cu),
            _ => None,
        }
    }

    /// AL0133 for an OutStream as the first argument of `XmlDocument.ReadFrom` (issue 9586's measured shape).
    fn al_xml_read_from_outstream(&mut self, sc: &Scope, node: &SyntaxNode, arg_nodes: &[SyntaxNode], args: &[Ty]) {
        let is = |t: &Ty, n: &str| matches!(t, Ty::Builtin(b) if b.eq_ignore_ascii_case(n));
        let assigned = node.parent().is_some_and(|p| {
            p.kind() == SyntaxKind::AssignStmt
                && ast::significant_green_tokens(&p).any(|t| t.kind == SyntaxKind::Assign)
                && p.children().nth(1).as_ref() == Some(node)
        });
        // The static form `XmlDocument.ReadFrom(...)`, as measured.
        let static_form = node
            .children()
            .next()
            .filter(|c| c.kind() == SyntaxKind::MemberExpr)
            .and_then(|c| c.children().next())
            .is_some_and(|r| r.kind() == SyntaxKind::NameRef && name_of(&r).eq_ignore_ascii_case("XmlDocument"));
        let [first, second] = arg_nodes else { return };
        if assigned
            && static_form
            && is(&args[0], "OutStream")
            && is(&args[1], "XmlDocument")
            && is_local_var_ref(first)
            && is_local_var_ref(second)
        {
            self.diag(
                sc,
                first,
                "AL0133",
                "Argument 1: cannot convert from 'OutStream' to 'Text'".into(),
            );
        }
    }
}

/// The variable or parameterless function `node` names, lower case: a bare name, `this.` name, an element of a named
/// array, or a call without arguments. `None` for every other expression.
fn variable_name(node: &SyntaxNode) -> Option<String> {
    match node.kind() {
        SyntaxKind::NameRef => Some(name_of(node).to_lowercase()),
        SyntaxKind::IndexExpr => variable_name(&node.children().next()?),
        SyntaxKind::MemberExpr if node.children().next().is_some_and(|b| super::is_this_keyword(&b)) => {
            variable_name(&node.children().nth(1)?)
        }
        SyntaxKind::CallExpr
            if node
                .children()
                .nth(1)
                .is_none_or(|l| l.kind() == SyntaxKind::ArgList && l.children().next().is_none()) =>
        {
            node.children()
                .next()
                .filter(|c| c.kind() == SyntaxKind::NameRef)
                .and_then(|c| variable_name(&c))
        }
        _ => None,
    }
}

/// The record expression of the `with` statement that starts at `start` and encloses `node`.
fn with_base(node: &SyntaxNode, start: usize) -> Option<SyntaxNode> {
    node.ancestors()
        .find(|a| a.kind() == SyntaxKind::WithStmt && usize::from(a.text_range().start()) == start)
        .and_then(|w| w.children().next())
}
