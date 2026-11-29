//! Arguments of builtin calls the AL compiler rejects, judged only in the measured shapes.
//!
//! - `Clear` of a constant or an expression: AL0130 (must-not-compile 2628-clear-of-constant-or-expression.al:1-5,
//!   18-22: a global Label, a global TextConst, an Integer literal, a bare call of the codeunit's own procedure that
//!   returns Integer, `I + 1`; 2640-clear-of-array-procedure-result.al:1,7,18: a call of another codeunit's procedure
//!   that returns array[2] of Guid; 2718-clear-this-keyword.al:1,10: the keyword `this`). Any other argument (a local
//!   Label, a text literal, a builtin's result, a procedure result of another type or call form, another operator)
//!   compiles as before.
//! - `XmlDocument.ReadFrom` with an OutStream as its first argument: AL0133 (the assumption
//!   `xmldocument-readfrom-outstream`, al-runner issue 9586): two arguments, a local OutStream and a local XmlDocument,
//!   the result assigned. The forms with XmlReadOptions and other argument types compile as before.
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
            _ => {}
        }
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
            // 2628:21: a bare call of the codeunit's own procedure returning Integer. 2640:7,18: a call of another
            // codeunit's procedure returning array[2] of Guid. Other return types and call forms are not measured.
            SyntaxKind::CallExpr => {
                let r = arg.text_range();
                let proc = matches!(
                    self.resolutions
                        .get(&(sc.file, r.start().into(), r.end().into()))
                        .map(Res::inner),
                    Some(Res::Proc { .. })
                );
                let callee = arg.children().next().map(|c| c.kind());
                let guids = Ty::Array(vec![2], Box::new(Ty::Guid));
                proc && match callee {
                    Some(SyntaxKind::NameRef) => *ty == Ty::Integer,
                    Some(SyntaxKind::MemberExpr) => *ty == guids,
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
