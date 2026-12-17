//! `Error(<global Text or Code variable>, ...)` read with `GetLastErrorText(true)`: which raise sites answer as a local Text
//! variable does, and which keep main's refusal. The owner of the one predicate; `call.rs` asks it for the catalog id.
//!
//! Two answers (al-builtins `ErrorTextForm`): `GlobalTextPinned` for the one shape the corpus pins, `GlobalText` for the shapes
//! the probe measures (assumption `error-global-text-forms`). Both answer the computed form's texts; the true reader of a
//! nonempty message marks the assumption (`AlError::text_read_hit`), except where the pinned shape's catch route holds at run
//! time (`Ctx::raised_in_own_used_try`). Every other raise keeps `Dialog.ErrorNotLiteral#1`, main's refusal.

use super::*;

/// The catalog id of `Error(args)` where its first argument is a global Text or Code variable of a measured shape; `None`
/// keeps main's id.
pub(super) fn global_text_error_id(lw: &Lowerer<'_>, args: &[SyntaxNode]) -> Option<&'static str> {
    let first = args.first()?;
    let routine = first.ancestors().find_map(ast::Routine::cast)?;
    if !measured_variable(lw, first) || !measured_operands(lw, &args[1..]) || !measured_site(lw) {
        return None;
    }
    Some(if pinned_shape(lw, args, &routine) {
        "Dialog.ErrorGlobalTextPinned#1"
    } else {
        "Dialog.ErrorGlobalText#1"
    })
}

/// The message is a variable of the object, of type Text or Code (probe `GlobalTextErrorForms.al`: Text, Text[20], Code[20]).
fn measured_variable(lw: &Lowerer<'_>, a: &SyntaxNode) -> bool {
    matches!(lw.res(a), Some(Res::Global(_))) && matches!(lw.ty_of(a), Ty::Text(_) | Ty::Code(_))
}

/// Every substitution operand is an Integer, a Decimal, a Boolean, a Date or a Text, in any number (probe: `RaiseAssignOneArg`,
/// `RaiseAssignTwoArgs`, `RaiseAssignThreeArgs`, `RaiseAssignFiveMixedArgs`, `RaiseAssignTenArgs`).
fn measured_operands(lw: &Lowerer<'_>, operands: &[SyntaxNode]) -> bool {
    operands.iter().all(|o| {
        matches!(
            lw.ty_of(o),
            Ty::Integer | Ty::Decimal | Ty::Boolean | Ty::Date | Ty::Text(_)
        )
    })
}

/// The raise stands in a routine of a table, a page, or a codeunit that states no Subtype or `Subtype = Normal` or `Test`: a
/// procedure, an `OnRun`, an event subscriber, a table, page or field trigger (probe: the library, `LT GTE Runner`,
/// `LT GTE Subscriber`, table `LT GTE Row`, page `LT GTE Card`). A codeunit of Subtype TestRunner, Install or Upgrade keeps
/// main's refusal: the error crosses a boundary no probe reaches.
fn measured_site(lw: &Lowerer<'_>) -> bool {
    match lw.ws.objects[lw.oi].kind {
        ObjKind::Table | ObjKind::Page => true,
        ObjKind::Codeunit => match object_properties(lw).iter().find(|(name, _)| name == "subtype") {
            None => true,
            Some((_, value)) => value == "normal" || value == "test",
        },
        _ => false,
    }
}

/// The properties of the raising object as (lowercase name, lowercase trimmed value), sorted.
fn object_properties(lw: &Lowerer<'_>) -> Vec<(String, String)> {
    let mut props: Vec<(String, String)> = lw
        .ws
        .object_ast(lw.oi)
        .properties()
        .map(|p| {
            (
                p.name().to_ascii_lowercase(),
                p.value_text().trim().to_ascii_lowercase(),
            )
        })
        .collect();
    props.sort();
    props
}

/// The shape of corpus:"LT SN LET More Forms"/ErrorOfGlobalFieldCallAndLocalLabel_ExcludeFlag (corpus:"LT SN LET More Forms"/TryGlobalText, corpus:"LT SN LET More Forms"/TryRecordField, corpus:"LT SN LET More Forms"/TryCallResult, corpus:"LT SN LET More Forms"/TryLocalLabel, corpus:"LT SN LET More Forms"/TryLocalLabelArg, corpus:"LT SN LET More Forms"/ErrorOfGlobalFieldCallAndLocalLabel_ExcludeFlag,
/// `TryGlobalText`): in a test codeunit that states `Subtype = Test` and `TestPermissions = Disabled` and nothing else, a local
/// TryFunction with no other attribute raises `Error(GlobalMsg)` for an unbounded Text `GlobalMsg`, which a statement of the same
/// body assigned before.
fn pinned_shape(lw: &Lowerer<'_>, args: &[SyntaxNode], routine: &ast::Routine) -> bool {
    let [a] = args else {
        return false;
    };
    let props = object_properties(lw);
    let test_codeunit = lw.ws.objects[lw.oi].kind == ObjKind::Codeunit
        && props
            == [
                ("subtype".to_string(), "test".to_string()),
                ("testpermissions".to_string(), "disabled".to_string()),
            ];
    let only_try_function = routine.is_local() && routine.attributes().count() == 1 && routine.is_try_function();
    test_codeunit && only_try_function && matches!(lw.ty_of(a), Ty::Text(None)) && assigned_before(a, routine)
}

/// A statement of the routine's own body, before the statement that holds `a`, assigns a literal to the variable `a` names with `:=`
/// (the pin assigns `'...'`; another source, a call or a `StrSubstNo`, is flagged).
fn assigned_before(a: &SyntaxNode, routine: &ast::Routine) -> bool {
    let Some(name) = sig_tokens(a).first().map(|t| t.text().to_string()) else {
        return false;
    };
    let Some(raise) = a.ancestors().find(|n| n.kind() == SyntaxKind::ExprStmt) else {
        return false;
    };
    if raise.parent() != routine.body() {
        return false;
    }
    std::iter::successors(raise.prev_sibling(), |s| s.prev_sibling()).any(|s| {
        let lhs = s
            .first_child()
            .map(|l| sig_tokens(&l).iter().map(|t| t.text().to_string()).collect::<Vec<_>>());
        s.kind() == SyntaxKind::AssignStmt
            && lhs.is_some_and(|l| matches!(l.as_slice(), [n] if n.eq_ignore_ascii_case(&name)))
            && sig_tokens(&s).first().is_some_and(|op| op.kind() == SyntaxKind::Assign)
            && s.children().nth(1).is_some_and(|rhs| rhs.kind() == SyntaxKind::Literal)
    })
}
