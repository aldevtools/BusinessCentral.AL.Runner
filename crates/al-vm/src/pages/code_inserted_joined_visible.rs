//! An action Visible that joins two comparisons on a page of the page-with-code shape with other code (al-runner issues 9731,
//! 9732 and 10169): which Visible is one (`joined_visible`, the forms of ListNewLineExtraCodeCodedActionVisibleJoined.al) and
//! at which calls of the test it may be true (`refuse_joined_visible_true`). Which pages take such an action is
//! `code_inserted_coded.rs` (`coded_extra_shape_as`) and, beside the facts of corpus pull request 1908,
//! `code_inserted_joined_beside.rs`.

use super::code_inserted_coded::{PropertyKinds, unconverted};
use super::code_inserted_joined_beside::JoinedBeside;
use super::pinned_shape::TestCall;
use super::state::CodedLine;
use super::*;

/// The form of a Visible of `joined_visible`.
pub(super) enum JoinedForm {
    /// `(Rec.<enum field> = <value>) and (Rec.<Integer field> <> <number>)`.
    And,
    /// `(Rec.<enum field> = <value>) or (Rec.<the same field> = <value>)`: the field's position and the first value.
    Or { field: usize, first: ir::Const },
}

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
    /// merged at f99e2b21b, not pinned yet, the cells :564-800, both forms both ways at each of the four; reviews of al-runner
    /// PR 9735, 2026-12-01 16:28Z, and of corpus pull request 1809, 2026-12-02 00:37Z). With every property kind of
    /// ListNewLineExtraCodeCodedPageProperties.al, and with the sorted view with or without them:
    /// ListNewLineExtraCodeCodedPagePropertiesActionVisibleJoined.al (corpus pull request 1853, merged at 8e111d5a0, not pinned yet), :570, :584, :1721,
    /// :1735 and :2864-:2906; beside an array-element control, a cue-group part, a FactBox enqueuing its task through a procedure
    /// or a control with a TableRelation it keeps main's way (`coded_extra_shape_as`), but on the sorted page with every
    /// property kind it runs beside the shapes 1908 measures (`coded_joined_beside`, code_inserted_joined_beside.rs).
    /// Off 1720's page without a view it runs
    /// only false at every call, and on 1908's pages also true at every call (`refuse_joined_visible_true`). Three
    /// comparisons, an `or` of an enum and an Integer comparison, an `and` of two enum comparisons, an Integer field
    /// compared with an enum value and a variable operand keep main's way
    /// (the neighbors, reviews of al-runner PR 9735, 2026-11-30 and 2026-12-01 16:28Z). A page with such an action runs under
    /// `list-new-line-extra-code-coded-joined-visible` from its open on.
    pub(super) fn joined_visible(engine: &crate::Engine, object: usize, value: &ir::PropVal) -> bool {
        Self::joined_form(engine, object, value).is_some()
    }

    /// The form of `joined_visible` that Visible `value` of object `object` has.
    pub(super) fn joined_form(engine: &crate::Engine, object: usize, value: &ir::PropVal) -> Option<JoinedForm> {
        let ir::PropVal::Routine(r) = value else {
            return None;
        };
        let o = engine.program.objects.get(object)?;
        let rec = o.rec_slot?;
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
            Some(ir::Expr::Binary(ir::BinOp::And, a, b)) => {
                (enum_eq(a).is_some() && integer_ne(b).is_some()).then_some(JoinedForm::And)
            }
            Some(ir::Expr::Binary(ir::BinOp::Or, a, b)) => match (enum_eq(a), enum_eq(b)) {
                (Some((field, first)), Some((y, _))) if field == y => Some(JoinedForm::Or { field, first }),
                _ => None,
            },
            _ => None,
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
    ///
    /// On 1908's pages of `JoinedBeside::true_measured` the joined Visible may also be true, the same at every call:
    /// ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedTrue.al (the corpus follow-up of pull request
    /// 1908, corpus pull request 1936, merged at 38bbc90dd, not pinned yet; al-runner issue 10169, review of corpus pull
    /// request 1908, 2026-12-04 05:56Z) copies those pages
    /// with each true form of 1720 (:581, :595) and every cell of 1908 onto them (:1961-:2059, :2570-:2804), and BC 29.1 shows
    /// and saves the rows as 1908 does and reads the action's Visible() Yes after each SetValue, 3 runs of 3. A value that
    /// changes between two calls there, and an `or` true only by its second comparison, are its "Not measured" (:22-:24) and
    /// are refused (`PageState::coded_joined_visible`; the neighbors
    /// NewLine_ActionVisibleJoinedTurnsFalseAtTheLandingBesideArrayElementControl, which BC reads No after each SetValue, and
    /// NewLine_ActionVisibleOrTrueOnlyByItsSecondComparisonBesideArrayElementControl, which BC reads Yes; BC shows and saves
    /// the row in both, 3 runs of 3).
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
        let true_measured = self
            .coded_joined_beside(&root)?
            .is_some_and(JoinedBeside::true_measured);
        for idx in joined {
            let now = self.prop_bool_now(&root, idx, "visible", true)?;
            if !true_measured {
                if now {
                    return unsupported(
                        "an action Visible that joins two comparisons true at a call on a List page of the shape of the page \
                         with code other than the page of ListNewLineExtraCodeCodedActionVisibleJoined.al without a view (not \
                         measured)",
                    );
                }
                continue;
            }
            let was = root.borrow_mut().coded_joined_visible.replace(now);
            if was.is_some_and(|was| was != now) {
                return unsupported(
                    "an action Visible that joins two comparisons changing while a page of the shape of corpus pull request \
                     1908 is open (not measured)",
                );
            }
            if now && self.joined_or_by_second(&root, idx)? {
                return unsupported(
                    "an action Visible that joins two comparisons with or true only by its second comparison on a page of the \
                     shape of corpus pull request 1908 (not measured)",
                );
            }
        }
        Ok(())
    }

    /// Whether the joined Visible of host `st` was false at the test's last call. `refuse_joined_visible_true` records it
    /// on the pages of `JoinedBeside::true_measured` only, so on any other page this is false.
    pub(super) fn joined_visible_was_false(st: &St) -> bool {
        st.borrow().coded_joined_visible == Some(false)
    }

    /// Whether the joined Visible of action `idx` of host `st` is an `or` whose first comparison is false for Rec now.
    fn joined_or_by_second(&self, st: &St, idx: usize) -> Result<bool, Signal> {
        let form = {
            let engine = self.engine();
            let object = st.borrow().object as usize;
            let visible = page_of(&engine, st).controls[idx].prop("visible").cloned();
            visible.and_then(|v| Self::joined_form(&engine, object, &v))
        };
        let Some(JoinedForm::Or {
            field,
            first: ir::Const::Enum(e, ordinal),
        }) = form
        else {
            return Ok(false);
        };
        let rec = self.page_rec(st)?;
        let r = rec.borrow();
        Ok(!matches!(r.fields.get(field), Some(Value::Enum(x, o)) if *x == e && *o == ordinal))
    }
}
