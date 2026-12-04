//! The run time of a Record that binds a Moved stub (al-sema `Workspace::binds_moved_stub`): what BC does with it is
//! measured by corpus PR 1939 (MvMovedStubShapes.al StubOnlyAppNsRecord_*, with MvXvStubRuntime.al codeunits 95860 to
//! 95862; assumption `moved-table-stub-of-dependency`). The Record is the live table (`Lowerer::rt`), its fields the live
//! fields (`Checker::moved_stub_field`). This module gates its methods and lowers the assignment of a field only the stub
//! declares.
//!
//! Entry points: `moved_stub_method`, `moved_stub_field_assign`.
use super::*;

/// The methods the cells call on such a Record, with their argument count: Init(), Insert(), Reset(), Count() and Get with
/// one value (MvXvStubRuntime.al 95860 and 95861).
const MEASURED: [(&str, usize); 5] = [
    ("Record.Init#1", 0),
    ("Record.Insert#1", 0),
    ("Record.Reset#1", 0),
    ("Record.Count#1", 0),
    ("Record.Get#1", 1),
];

impl Lowerer<'_> {
    /// The Moved stub that the Record type of `receiver` binds, if it binds one.
    fn bound_moved_stub(&self, receiver: &SyntaxNode) -> Option<usize> {
        let Ty::Record { table, .. } = self.ty_of(receiver) else {
            return None;
        };
        let t = self.resolve_obj(ObjKind::Table, &table).ok()?;
        self.ws.moved_table_of_dependency(t).map(|_| t)
    }

    /// Refuses builtin `id` with `args` arguments on a Record that binds a Moved stub, unless the cells measure it
    /// ([`MEASURED`]).
    pub(crate) fn moved_stub_method(&self, id: &str, receiver: Option<&SyntaxNode>, args: usize) -> L<()> {
        let Some(stub) = receiver.and_then(|r| self.bound_moved_stub(r)) else {
            return Ok(());
        };
        if MEASURED.contains(&(id, args)) {
            return Ok(());
        }
        Err(format!(
            "{id} on a Record that binds the Moved stub of table \"{}\" (corpus PR 1939 measures only Init, Insert, Reset, Count and Get)",
            self.ws.objects[stub].name
        ))
    }

    /// `Rec.F := <literal>` where `F` is a field only the stub declares: BC fails with `The supplied field number '<id>'
    /// cannot be found in the '<name>' table.` (MvMovedStubShapes.al StubOnlyAppNsRecord_StubOnlyField_RunTimeError, a
    /// Text literal assigned to field 3 of tables without a Caption). Every other use of a [`Res::MovedStubField`] is
    /// refused. `None`: `target` is not such a field.
    pub(crate) fn moved_stub_field_assign(
        &self,
        n: &SyntaxNode,
        target: &SyntaxNode,
        value: &SyntaxNode,
    ) -> Option<L<ir::Stmt>> {
        let Some(Res::MovedStubField { stub, id }) = self.res(target).cloned() else {
            return None;
        };
        let live = self.ws.moved_table_of_dependency(stub)?;
        let plain = sig_tokens(n).iter().any(|t| t.kind() == SyntaxKind::Assign);
        let captioned = |t: usize| {
            self.ws
                .object_ast(t)
                .properties()
                .any(|p| p.name().eq_ignore_ascii_case("Caption") || p.name().eq_ignore_ascii_case("CaptionML"))
        };
        let measured = plain
            && target.kind() == SyntaxKind::MemberExpr
            && value.kind() == SyntaxKind::Literal
            && matches!(self.ty_of(value), Ty::Text(_))
            && self.field_pos(live, id).is_none()
            && !captioned(stub)
            && !captioned(live);
        Some(if measured {
            Ok(ir::Stmt::Expr(ir::Expr::Fail {
                message: al_builtins::refs::field_not_found_text(&id.to_string(), &self.ws.objects[live].name),
                code: "FieldNotFound".into(),
            }))
        } else {
            Err(moved_stub_field_refusal(self.ws, stub, id))
        })
    }
}

/// Why a use of field `id` of the Moved stub `stub` other than the measured assignment is refused.
pub(crate) fn moved_stub_field_refusal(ws: &Workspace, stub: usize, id: u32) -> String {
    format!(
        "field {id} of the Moved stub of table \"{}\" on a Record that binds the stub (corpus PR 1939 measures only the assignment of a Text literal to a field the live table lacks)",
        ws.objects[stub].name
    )
}
