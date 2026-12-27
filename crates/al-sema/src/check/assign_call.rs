//! The assignment form of a builtin method that is no property: `Row.FindSet := true` is the call `Row.FindSet(true)` with
//! its result dropped (al-runner issue 9465).
//!
//! Entry point: `measured_assign_call`. It resolves the target as the call with the right side as the one argument and
//! marks it (`Res::AssignCall`); `lower/assign_call.rs` lowers a marked target as that call statement. It decides for the
//! members of its table (`measured_value`) and for no other: the members of `is_assign_call` and `is_property_setter`
//! (`lower/mod.rs`) go by their name alone, with no check of the value or the target. Every form that neither serves keeps
//! its result (`assign_target_ty`).
use super::infer::is_currpage;
use super::*;
use al_builtins::assumptions::Assumption;

/// The members whose assignment form the corpus measures, each with the test of the right side's type. `None` for every
/// other member.
fn measured_value(receiver: &str, method: &str) -> Option<fn(&Ty) -> bool> {
    Some(match (receiver, method) {
        // corpus:"Probe Property Assign Forms"/Y29_Record_AssignForms (an Integer; no such row raises),
        // corpus:"REC GetFewer Key Values"/Get_AssignmentForm_OneValueOfTwo (a Text literal and a Code).
        ("Record", "Get") => |value| matches!(value, Ty::Integer | Ty::Text(_) | Ty::Code(_)),
        // corpus:"Probe Property Assign Forms"/AssignCall_FindSet_RowsAndEmptyTable (an empty table raises).
        ("Record", "FindSet") => |value| matches!(value, Ty::Boolean),
        // corpus:"Probe Property Assign Forms"/AssignCall_FieldRefFieldError_TextAndErrorInfo.
        ("FieldRef", "FieldError") => |value| matches!(value, Ty::Text(_)) || is_builtin(value, "ErrorInfo"),
        // corpus:"Probe Property Assign Forms"/AssignCall_TextSplit_TextAndListOfText (on a Text variable). `Text` also names
        // the methods of a Code and a Char variable; they are served too, as the dropped result leaves nothing to read.
        ("Text", "Split") => |value| match value {
            Ty::Text(_) => true,
            Ty::List(element) => matches!(**element, Ty::Text(None)),
            _ => false,
        },
        // corpus:"Probe Property Assign Forms"/Y29_TextBuilder_AssignForms.
        ("TextBuilder", "Capacity" | "Length") => |value| matches!(value, Ty::Integer),
        // corpus:"Probe Property Assign Forms"/Y29_XmlDocument_GetRoot_AssignForm (a document with no root raises).
        ("XmlDocument", "GetRoot") => |value| is_builtin(value, "XmlElement"),
        // corpus:"Probe Property Assign Forms"/AssignCall_CodeunitRun_RecordArgument.
        ("Codeunit", "Run") => |value| matches!(value, Ty::Record { .. }),
        // corpus:"Probe Property Assign Forms"/AssignCall_StaticMemberWithTypePrefix.
        ("Session", "BindSubscription" | "UnbindSubscription") => {
            |value| matches!(value, Ty::Object(ObjKind::Codeunit, _))
        }
        // corpus:"Probe Property Assign Forms"/AssignCall_BarePageMembers_Update.
        ("Page", "Update") => |value| matches!(value, Ty::Boolean),
        _ => return None,
    })
}

fn is_builtin(ty: &Ty, name: &str) -> bool {
    matches!(ty, Ty::Builtin(t) if t.as_ref() == name)
}

/// The members whose measured right side is a variable: the call writes it back or keeps it.
fn takes_a_variable(receiver: &str, method: &str) -> bool {
    matches!(
        (receiver, method),
        ("XmlDocument", "GetRoot") | ("Codeunit", "Run") | ("Session", _)
    )
}

impl Checker<'_> {
    /// Resolves `target` of `target := rhs` as the call `target(rhs)` where the corpus measures that form; `cands` is what
    /// the target names. False leaves the target as it was.
    pub(crate) fn measured_assign_call(
        &mut self,
        sc: &mut Scope,
        target: &SyntaxNode,
        rhs: &SyntaxNode,
        cands: &[Cand],
    ) -> bool {
        let Some((receiver, method, instance)) = self.one_builtin_member(cands) else {
            return false;
        };
        let Some(accepts) = measured_value(&receiver, &method) else {
            return false;
        };
        if !self.measured_target(sc, target, &receiver, &method, instance) {
            return false;
        }
        // The caller's walk types the right side again and reports what is wrong in it.
        let before = self.diags.len();
        let value = self.ty(sc, rhs);
        self.diags.truncate(before);
        if !accepts(&value)
            || takes_a_variable(&receiver, &method) && !self.measured_variable(sc, rhs, &receiver, &method)
            || receiver == "Codeunit" && !self.is_record_of_table_no(sc, target, &value)
        {
            return false;
        }
        self.pick(sc, target, cands, &[value], &method);
        if let Some(Res::Builtin(id)) = self.res_at(sc, target).cloned() {
            let mut call = Res::Builtin(id);
            if self.awaits_probe(sc, target, rhs, &receiver) {
                call = Res::Assumed {
                    assumption: Assumption::BuiltinAssignOwnRecord,
                    inner: Box::new(call),
                };
            }
            self.record(sc, target, Res::AssignCall(Box::new(call)));
        }
        true
    }

    /// The receiver type and the name of the one catalog member that every visible candidate is an overload of, and
    /// whether it is an instance method. `None` for a procedure among them, or a name a `with` statement supplied.
    fn one_builtin_member(&self, cands: &[Cand]) -> Option<(String, String, bool)> {
        let mut members = cands
            .iter()
            .filter(|c| c.hidden.is_none())
            .map(|c| match (&c.target, c.with_off) {
                (Res::Builtin(id), None) => {
                    let s = self.catalog.by_id(id)?;
                    Some((s.receiver.as_str(), s.name.as_str(), s.instance))
                }
                _ => None,
            });
        let first = members.next()??;
        members
            .all(|m| m == Some(first))
            .then(|| (first.0.to_string(), first.1.to_string(), first.2))
    }

    /// Whether `target` is written as the corpus writes it: a member of a variable, for a page `CurrPage.M` or the bare
    /// name in the page's own code, for a static method the name with or without its type.
    fn measured_target(&self, sc: &Scope, target: &SyntaxNode, receiver: &str, method: &str, instance: bool) -> bool {
        let base = (target.kind() == SyntaxKind::MemberExpr)
            .then(|| target.first_child())
            .flatten();
        match (receiver, base) {
            ("Page", Some(base)) => is_currpage(sc, &base),
            ("Page", None) => self.ws.objects[sc.oi].kind == ObjKind::Page,
            (_, Some(base)) => !instance || self.measured_variable(sc, &base, receiver, method),
            (_, None) => !instance,
        }
    }

    /// Whether `node`, which is typed and is the target's receiver or the right side, is the name of a declared variable or
    /// parameter (no field, element, call result or `this`), or the implicit `Rec` or `xRec` where the forms are measured.
    fn measured_variable(&self, sc: &Scope, node: &SyntaxNode, receiver: &str, method: &str) -> bool {
        let Some(own) = self.own_record(sc, node) else {
            return node.kind() == SyntaxKind::NameRef
                && match self.res_at(sc, node) {
                    Some(Res::Local(_)) => true,
                    Some(Res::Global(name)) => self.declares_variable(sc, name),
                    _ => false,
                };
        };
        // Corpus PR 2737, the `RecTarget_`, `XRecTarget_` and `RunTarget_` tests of codeunit 69451.
        matches!(
            (own, receiver, method, self.ws.objects[sc.oi].kind),
            (
                "rec",
                "Record",
                "Get" | "FindSet",
                ObjKind::Table | ObjKind::Codeunit | ObjKind::Page
            ) | ("xrec", "Record", "Get", ObjKind::Table | ObjKind::Page)
                | ("rec", "Codeunit", "Run", ObjKind::Page)
        )
    }

    /// Whether the object's own `var` sections declare `name` (lower case). The other globals are implicit: a report's data
    /// item, an XMLport's element, a request page's variable. Nothing measures the forms on them.
    fn declares_variable(&self, sc: &Scope, name: &str) -> bool {
        self.ws
            .object_ast(sc.oi)
            .var_decls()
            .any(|v| v.names().iter().any(|n| n.to_lowercase() == name))
    }

    /// `rec` or `xrec` when `node` is the implicit record of the object's code.
    fn own_record(&self, sc: &Scope, node: &SyntaxNode) -> Option<&'static str> {
        match self.res_at(sc, node) {
            Some(Res::Global(g)) if sc.rec.is_some() && node.kind() == SyntaxKind::NameRef => {
                ["rec", "xrec"].into_iter().find(|n| g == n)
            }
            _ => None,
        }
    }

    /// Whether the served form is one that only the open probe measures: the implicit record as the target or the value, or
    /// a page extension's `CurrPage.Update`.
    fn awaits_probe(&self, sc: &Scope, target: &SyntaxNode, rhs: &SyntaxNode, receiver: &str) -> bool {
        self.own_record(sc, rhs).is_some_and(|_| receiver == "Codeunit")
            || target
                .first_child()
                .is_some_and(|base| self.own_record(sc, &base).is_some())
            || receiver == "Page" && self.ws.objects[sc.oi].kind == ObjKind::PageExtension
    }

    /// Whether `value` is a record of the table that the codeunit of `target` (`Cu.Run`) names as its TableNo, as in the
    /// measured form. The runner compiles `Cu.Run(Other)` with a record of another table, so the gate is here.
    fn is_record_of_table_no(&self, sc: &Scope, target: &SyntaxNode, value: &Ty) -> bool {
        let Some(base) = target.first_child().map(|b| b.text_range()) else {
            return false;
        };
        let (Some(Ty::Object(ObjKind::Codeunit, codeunit)), Ty::Record { table, .. }) = (
            self.types.get(&(sc.file, base.start().into(), base.end().into())),
            value,
        ) else {
            return false;
        };
        let Some(codeunit) = self.resolve_quiet(sc.file, ObjKind::Codeunit, codeunit) else {
            return false;
        };
        let table_no = self
            .ws
            .object_ast(codeunit)
            .properties()
            .find(|p| p.name().eq_ignore_ascii_case("TableNo"))
            .map(|p| crate::types::property_object_name(&p.value_text()));
        let wanted = table_no.and_then(|t| self.resolve_quiet(self.ws.objects[codeunit].file, ObjKind::Table, &t));
        wanted.is_some() && wanted == self.resolve_quiet(sc.file, ObjKind::Table, table)
    }
}
