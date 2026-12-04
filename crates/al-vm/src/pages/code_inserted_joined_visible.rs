//! An action Visible that joins two comparisons on a page of the page-with-code shape with other code (al-runner issues 9731,
//! 9732 and 10169): which Visible is one (`joined_visible`, the forms of ListNewLineExtraCodeCodedActionVisibleJoined.al) and
//! at which calls of the test it may be true (`refuse_joined_visible_true`). Which pages take such an action is
//! `code_inserted_coded.rs` (`coded_extra_shape_as`) and, beside the facts of corpus pull request 1908,
//! `code_inserted_joined_beside.rs`.

use super::code_inserted_coded::{PropertyKinds, unconverted};
use super::pinned_shape::TestCall;
use super::state::CodedLine;
use super::*;

impl Session {
    /// Whether host `st` has an action whose Visible joins two comparisons (`joined_visible`).
    pub(super) fn coded_joined_visible_page(engine: &crate::Engine, st: &St) -> bool {
        !Self::coded_joined_actions(engine, st).is_empty()
    }

    /// The actions of host `st` whose Visible joins two comparisons (`joined_visible`).
    pub(super) fn coded_joined_actions(engine: &crate::Engine, st: &St) -> Vec<usize> {
        let object = st.borrow().object as usize;
        page_of(engine, st)
            .controls
            .iter()
            .enumerate()
            .filter(|(_, c)| {
                c.kind == ir::ControlKind::Action
                    && c.prop("visible")
                        .is_some_and(|v| Self::joined_visible(engine, object, v))
            })
            .map(|(i, _)| i)
            .collect()
    }

    /// Whether host action property Visible `value` of object `object` is one of the two forms of
    /// ListNewLineExtraCodeCodedActionVisibleJoined.al (corpus pull request 1720, merged at cc583dc5, not pinned yet,
    /// al-runner issues 9731 and 9732; no cell touches the action), over fields of Rec with any constants:
    /// `(Rec.<enum field> = <value>) and (Rec.<Integer field> <> <number>)`, false on the new line :553 and true :581;
    /// `(Rec.<enum field> = <value>) or (Rec.<the same field> = <value>)`,
    /// false :567 and true :595. The expression may change while the page is open, through Rec or through another record, at
    /// the landing or at the later SetValue (ListNewLineExtraCodeCodedActionVisibleJoinedChanged.al, corpus pull request 1809,
    /// open, the cells :564-800, both forms both ways at each of the four; reviews of al-runner PR 9735, 2026-12-01 16:28Z,
    /// and of corpus pull request 1809, 2026-12-02 00:37Z). With every property kind of
    /// ListNewLineExtraCodeCodedPageProperties.al, and with the sorted view with or without them:
    /// ListNewLineExtraCodeCodedPagePropertiesActionVisibleJoined.al (corpus pull request 1853, open), :570, :584, :1721,
    /// :1735 and :2864-:2906; beside an array-element control, a cue-group part, a FactBox enqueuing its task through a procedure
    /// or a control with a TableRelation it keeps main's way (`coded_extra_shape_as`). Off 1720's page without a view it runs
    /// only false at every call (`refuse_joined_visible_true`). Three comparisons, an `or` of an enum and an Integer comparison,
    /// an `and` of two enum comparisons, an Integer field compared with an enum value and a variable operand keep main's way
    /// (the neighbors, reviews of al-runner PR 9735, 2026-11-30 and 2026-12-01 16:28Z). A page with such an action runs under
    /// `list-new-line-extra-code-coded-joined-visible` from its open on.
    pub(super) fn joined_visible(engine: &crate::Engine, object: usize, value: &ir::PropVal) -> bool {
        let ir::PropVal::Routine(r) = value else {
            return false;
        };
        let Some(o) = engine.program.objects.get(object) else {
            return false;
        };
        let Some(rec) = o.rec_slot else {
            return false;
        };
        let table = match o.globals.get(rec).map(|g| &g.ty) {
            Some(RtType::Record(t, _)) => engine.tables.get(*t as usize).and_then(Option::as_ref),
            _ => None,
        };
        // `Rec.<field> <op> <constant>`: the field's position and the constant.
        let compare = |e: &ir::Expr, op: ir::BinOp| -> Option<(usize, ir::Const)> {
            let ir::Expr::Binary(found, a, b) = e else {
                return None;
            };
            let field = match unconverted(a) {
                ir::Expr::Load(ir::Place::Field(base, f)) if **base == ir::Place::Global(rec) => *f,
                ir::Expr::FieldOf(x, f) if **x == ir::Expr::Load(ir::Place::Global(rec)) => *f,
                _ => return None,
            };
            match unconverted(b) {
                ir::Expr::Const(c) if *found == op => Some((field, c.clone())),
                _ => None,
            }
        };
        // The declared type of field `f` of Rec.
        let field_ty = |f: usize| table.and_then(|t| t.fields.get(f)).map(|x| &x.ty);
        // The field is of the constant's enum, as `integer_ne` checks the Integer side (review of al-runner PR 9735, 2026-12-01
        // 16:28Z): an Integer field compared with an enum value, which BC compiles with warning AL0603, is the neighbor
        // NewLine_ActionVisibleOrOfAnIntegerFieldComparedWithEnumValues.
        let enum_eq = |e: &ir::Expr| {
            compare(e, ir::BinOp::Eq).filter(|(f, c)| {
                matches!((c, field_ty(*f)), (ir::Const::Enum(value_enum, _), Some(RtType::Enum(field_enum))) if field_enum == value_enum)
            })
        };
        let integer_ne = |e: &ir::Expr| {
            compare(e, ir::BinOp::Ne)
                .filter(|(f, c)| matches!((c, field_ty(*f)), (ir::Const::Integer(_), Some(RtType::Integer))))
        };
        match Self::exit_expression(engine, object, *r) {
            Some(ir::Expr::Binary(ir::BinOp::And, a, b)) => enum_eq(a).is_some() && integer_ne(b).is_some(),
            Some(ir::Expr::Binary(ir::BinOp::Or, a, b)) => {
                matches!((enum_eq(a), enum_eq(b)), (Some((x, _)), Some((y, _))) if x == y)
            }
            _ => false,
        }
    }

    /// At a TestPage call `call` of the test on page `st` or on a part of it, while the page-with-code steps of its host run
    /// (`CodedLine::EmptyOpen`, `LineRead` or `Landed`): the cells measure an action Visible that joins two comparisons
    /// (`joined_visible`) true on the new line (ListNewLineExtraCodeCodedActionVisibleJoined.al:581, :595) and changing while the
    /// page is open (ListNewLineExtraCodeCodedActionVisibleJoinedChanged.al:564-800) only on 1720's page
    /// (`PropertyKinds::PlainJoined`). On any other page it runs only false at every call of the test, a page call (`New`, `OK`)
    /// or a field or action call (review of al-runner PR 9735, 2026-12-03 00:2x): true there is refused, even on 1720's page with
    /// the sorted view, whose cells ListNewLineExtraCodeCodedPagePropertiesActionVisibleJoined.al:2892 and :2906 measure it true
    /// on the new line but none changing (the neighbors NewLine_EveryPropertyKindActionVisibleAndTrueOnTheNewLine,
    /// NewLine_SortedEveryPropertyKindActionVisibleOrTrueOnTheNewLine, NewLine_EveryPropertyKindActionVisibleAndTurnsTrueAtTheLanding
    /// and NewLine_EveryPropertyKindActionVisibleAndTurnsTrueAtTheLaterSetValue, which BC shows and saves, 3 runs of 3). No cell
    /// calls the action; a call on it ends the steps before the landing and is refused after it (`refuse_off_factbox_row`; the
    /// neighbor NewLine_ActionVisibleJoinedTrueReadAfterTheLanding, which BC reads as Yes, 3 runs of 3). Page code's own calls
    /// (`call` None) are no step of the test.
    pub(super) fn refuse_joined_visible_true(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        if call.is_none() {
            return Ok(());
        }
        let (root, _) = Self::tree_root(st);
        let steps = {
            let r = root.borrow();
            r.coded_objects == super::state::CodedObjects::Extra
                && matches!(
                    r.coded_line,
                    CodedLine::EmptyOpen | CodedLine::LineRead | CodedLine::Landed
                )
        };
        if !steps {
            return Ok(());
        }
        let joined = Self::coded_joined_actions(&self.engine(), &root);
        if joined.is_empty() || self.coded_extra_shape_as(&root, PropertyKinds::PlainJoined)? {
            return Ok(());
        }
        for idx in joined {
            if self.prop_bool_now(&root, idx, "visible", true)? {
                return unsupported(
                    "an action Visible that joins two comparisons true at a call on a List page of the shape of the page with \
                     code other than the page of ListNewLineExtraCodeCodedActionVisibleJoined.al without a view (not measured)",
                );
            }
        }
        Ok(())
    }
}
