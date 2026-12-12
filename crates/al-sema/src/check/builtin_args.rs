//! Arguments of builtin calls the AL compiler rejects, judged only in the measured shapes.
//!
//! - `Clear` of a constant or an expression: AL0130 (must-not-compile 2628-clear-of-constant-or-expression.al:1-5,
//!   18-22: a global Label, a global TextConst, an Integer literal, a bare call of the codeunit's own procedure that
//!   returns Integer, `I + 1`; 2640-clear-of-array-procedure-result.al:1,7,18: a call on a local variable of another
//!   codeunit of its procedure that returns array[2] of Guid; 2718-clear-this-keyword.al:1,10: the keyword `this`). Both
//!   procedure results only from a procedure of a codeunit with no `with` around. Any other argument (a local Label, a
//!   text literal, a builtin's result, a procedure result of another type, receiver or call site, another operator)
//!   compiles as before.
//! - `XmlDocument.ReadFrom` with an OutStream as its first argument: AL0133 (the assumption
//!   `xmldocument-readfrom-outstream`, al-runner issue 9586): two arguments, a local OutStream and a local XmlDocument,
//!   the result assigned. The forms with XmlReadOptions and other argument types compile as before.
//! - `ArrayLen` with a Boolean variable, a Boolean literal or a text literal as its dimension: AL0133 (must-not-compile
//!   3961-arraylen-dimension-boolean-and-text.al:1-3, 13-15 on corpus pull request 1881). A Text or Code variable as the
//!   dimension is not measured and stays a lowering refusal (lower/array_len.rs).
use super::fold_overflow::literal_text;
use super::*;
use al_builtins::assumptions::Assumption;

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
            "System.ArrayLen#1" if args.len() == 2 => {
                if let Some(nodes) = arg_nodes() {
                    self.al_array_len_dimension(sc, &nodes[1], &args[1])
                }
            }
            _ => {}
        }
    }

    /// AL0133 for the dimension of `ArrayLen` in the shapes 3961 measures: a local Boolean variable, the literal `true` and the literal `'a'`; `false`, `''`, `'ab'` and the other
    /// shapes are not measured and compile as on main.
    fn al_array_len_dimension(&mut self, sc: &Scope, arg: &SyntaxNode, ty: &Ty) {
        let from = match arg.kind() {
            SyntaxKind::NameRef if *ty == Ty::Boolean && is_local_var_ref(arg) => "Boolean",
            SyntaxKind::Literal if *ty == Ty::Boolean && super::literal_text(arg).as_deref() == Some("true") => {
                "Boolean"
            }
            SyntaxKind::Literal if literal_text(arg, SyntaxKind::StringLit).as_deref() == Some("'a'") => "Text",
            _ => return,
        };
        let _rests_on = Assumption::ArrayLenRuntimeDimension;
        self.diag(
            sc,
            arg,
            "AL0133",
            format!("Argument 2: cannot convert from '{from}' to 'Integer'"),
        );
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
            let _rests_on = Assumption::XmldocumentReadfromOutstream;
            self.diag(
                sc,
                first,
                "AL0133",
                "Argument 1: cannot convert from 'OutStream' to 'Text'".into(),
            );
        }
    }
}
