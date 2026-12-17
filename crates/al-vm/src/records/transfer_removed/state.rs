//! The cells of corpus PR 2309 (tests/al-language/record/transferfields-cross-app/TransferFieldsRemovedState.al, codeunit "REC TRS
//! State Tests", assumption transferfields-removed-state): TransferFields of a removed Code[10] source field into the live
//! Code[20] field of the same number, whatever was done to either record. No cell raised and no result depended on the history of a
//! record, so the rule reads the types, the call form, the layout and Pending, never the method trail, how a row was read or
//! whether a Commit followed (`Rows`, which the cells of corpus PR 2067 needed). Measured on one major only: the answer waits for
//! `state_cells` (`al_version::transferfields_removed_state_measured`). Entry point: [`measured`].

use super::{MoveState, TransferApps, layouts};
use al_builtins::value::RtType;

/// Whether TransferFields of a removed Code[10] source field into the live Code[20] field of the same number, default call, is a
/// cell: the field stays as it was and nothing raises. Layout: two tables of one app, both fields table extension fields of
/// another app on them. Every pair of kinds of record on the two sides (a buffer, a stored row, a temporary record) has a cell,
/// so no kind is read. The cells:
/// - each side against a buffer on the other :525-:1549, the Rec of the triggers :1573-:1638, the chain of an inserted source
///   :1834-:2163, the real Customer and Contact :2688-:2754;
/// - a stored row on both sides :3333 seeded, :4549 unseeded; stored and temporary :3362, :3393, both temporary :3422; unseeded :5401-:5459;
/// - the chains of a Modify trigger :4577-:4658 and the real Customer.Modify(true) :4685-:4794;
/// - frames: the Rec or xRec of a trigger as the source or the target, a page's Rec, the Rec of a codeunit with TableNo,
///   a by-value parameter (:3511-:3993, :4831-:5374).
///
/// Only stored fields are asked: a FlowField or FlowFilter field of either side is no stored field and never reaches this rule
/// (`transfer_fields` has its own rule for them).
///
/// Not served, left to a follow-up that measures the histories of a stored source for them: the forms `(Src, false)` and
/// `(Src, true, true)`, the grid of other type pairs, the same-type pairs and the own tables (cells :1658-:1813, :2190-:2667,
/// :3453-:3481, :4023-:4548).
pub(super) fn measured(
    removed: (bool, bool),
    (from, to): (&RtType, &RtType),
    args: (bool, bool),
    state: MoveState<'_>,
    apps: TransferApps<'_>,
) -> bool {
    use RtType as T;
    !state.target_pending
        && removed == (true, false)
        && matches!((from, to), (T::Code(Some(10)), T::Code(Some(20))))
        && args == (false, true)
        && (apps.layout)() == layouts::ONE_APP_EXT_FIELDS
        && (state.state_cells)()
}

#[cfg(test)]
mod tests {
    use super::super::{Layout, Rows};
    use super::*;
    use RtType as T;

    /// One combination the matrix asks `measured` about.
    #[derive(Debug, Clone)]
    struct Combo {
        removed: (bool, bool),
        types: (RtType, RtType),
        args: (bool, bool),
        layout: Layout,
        pending: bool,
    }

    /// Removed sides x the types of the cells and their neighbors x the four call forms x the layouts x Pending.
    fn combos() -> Vec<Combo> {
        let sized = |n: u32| [T::Code(Some(n)), T::Text(Some(n))];
        let universe: Vec<RtType> = [
            T::Boolean,
            T::Integer,
            T::Decimal,
            T::Date,
            T::DateTime,
            T::Enum(1),
            T::Code(None),
            T::Text(None),
            T::Option(std::sync::Arc::from(vec![String::from("A")])),
        ]
        .into_iter()
        .chain([5, 10, 20, 30, 100, 140, 250, 2048].into_iter().flat_map(sized))
        .collect();
        let layouts = [
            layouts::ONE_APP,
            layouts::ONE_APP_EXT_FIELDS,
            layouts::TARGET_DEPENDS,
            layouts::SOURCE_FIELD_IN_OTHER_APP,
            layouts::SOURCE_FIELD_IN_TARGET_APP,
            layouts::BOTH_FIELDS_IN_THIRD_APP,
            layouts::SOURCE_DEPENDS,
            layouts::SOURCE_DEPENDS_EXT_FIELDS,
            layouts::UNRELATED,
            layouts::UNRELATED_EXT_FIELDS,
        ];
        let mut out = Vec::new();
        for removed in [(true, false), (true, true), (false, true), (false, false)] {
            for (from, to) in universe.iter().flat_map(|f| universe.iter().map(move |t| (f, t))) {
                for args in [(false, true), (false, false), (true, true), (true, false)] {
                    for layout in layouts {
                        for pending in [false, true] {
                            out.push(Combo {
                                removed,
                                types: (from.clone(), to.clone()),
                                args,
                                layout,
                                pending,
                            });
                        }
                    }
                }
            }
        }
        out
    }

    /// `measured` for one combination, with the version's cells on or off.
    fn served(c: &Combo, state_cells: bool) -> bool {
        let layout = || c.layout;
        let apps = TransferApps {
            one: false,
            table_apps: (1, 1),
            layout: &layout,
        };
        let on = || state_cells;
        let state = MoveState {
            rows: Rows::Other,
            target_pending: c.pending,
            state_cells: &on,
        };
        measured(c.removed, (&c.types.0, &c.types.1), c.args, state, apps)
    }

    /// Written from the probe's table, not from `measured`: the removed Code[10] into the live Code[20], default call, the layout
    /// of two extension fields, a target that is not Pending.
    fn is_a_cell(c: &Combo) -> bool {
        c.removed == (true, false)
            && c.types == (T::Code(Some(10)), T::Code(Some(20)))
            && c.args == (false, true)
            && c.layout == layouts::ONE_APP_EXT_FIELDS
            && !c.pending
    }

    /// Nothing is served without a cell, the cell is served, and nothing is served while the version's cells are off.
    #[test]
    fn the_served_combinations_are_the_cells() {
        let mut served_combos = 0;
        for c in combos() {
            assert_eq!(served(&c, true), is_a_cell(&c), "{c:?}");
            assert!(
                !served(&c, false),
                "served on a major the probe has not measured: {c:?}"
            );
            served_combos += usize::from(is_a_cell(&c));
        }
        assert_eq!(served_combos, 1);
    }
}
