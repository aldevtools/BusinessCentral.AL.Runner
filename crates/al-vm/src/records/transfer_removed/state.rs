//! The cells of corpus PR 2309 (tests/al-language/record/transferfields-cross-app/TransferFieldsRemovedState.al, codeunit "REC TRS
//! State Tests") and of corpus PR 2629 (TransferFieldsRemovedStateMore.al, codeunits "REC TRS State More Tests", "REC TRS Key
//! Shape Tests" and "REC TRS Company ... Tests"), assumption transferfields-removed-state: TransferFields of a removed Code[10] source field into the live
//! Code[20] field of the same number. No cell raised and no result depended on the history of a record, so the rule reads the
//! types, the call form, the layout, Pending, the two primary keys and whether a partly loaded target keeps its key, never the
//! method trail, how a row was read or whether a Commit followed (`Rows`, which the cells of corpus PR 2067 needed). The corpus CI
//! measured the answers of 2309 and of 34 cells of 2629 on BC 27.5, 28.5 and 29.0; the source in another company (2629 :423) and
//! the keys of :995-:1325 have not run on BC yet, their expected values are derived from the other cells. Entry points: [`measured`], [`keys_measured`].

use super::{MoveState, TransferApps, layouts};
use al_builtins::value::{RecordState, RtType, Value};
use al_data::TableDef;

/// Whether the primary keys of the two records are of a measured shape. Both tables' keys have as many fields, each pair of
/// fields is of measured types ([`key_field`]) and of the same field number (every cell copies the whole key), and a partly
/// loaded target already holds the source's key (2629 `Target_PartiallyLoaded_LiveFieldKept` :214; one with another key is not
/// measured; the long keys' cells are 2629 :1055, :1153, :1243, :1325). `source` is the values TransferFields copies from, `target` the record before the call.
pub(super) fn keys_measured((from, source): (&TableDef, &[Value]), (to, target): (&TableDef, &RecordState)) -> bool {
    let types = |t: &TableDef| t.keys[0].iter().map(|&f| t.fields[f].ty.clone()).collect::<Vec<_>>();
    let numbers = |t: &TableDef| t.keys[0].iter().map(|&f| t.fields[f].id).collect::<Vec<_>>();
    let same_key =
        || al_builtins::ops::compare_keys(&from.primary_key(source), &to.primary_key(&target.fields)).unwrap_or(false);
    key_types(&types(from), &types(to)) && numbers(from) == numbers(to) && (!target.load.partial || same_key())
}

/// Whether the two keys have as many fields and every field of the source's goes into one of the target's that a cell ran. The
/// number of fields and the order of the types are not read: the cells ran keys of one, two, three, four and six fields, two of
/// them with the types of another in the other order.
fn key_types(source: &[RtType], target: &[RtType]) -> bool {
    source.len() == target.len() && source.iter().zip(target).all(|(s, t)| key_field(s, t))
}

/// The types of one key field of the source and of the target that a cell ran.
fn key_field(source: &RtType, target: &RtType) -> bool {
    use RtType as T;
    match (source, target) {
        // 2309: the Code[20] key of its tables and the Integer one (:4519). 2629 :527-:966 the others as single keys, a Code[10]
        // also into a Code[20], and keys of two and three fields; :995-:1325 keys of four and six fields and two more orders.
        (T::Code(Some(10)), T::Code(Some(10 | 20)))
        | (T::Code(Some(20)), T::Code(Some(20)))
        | (T::Code(Some(50)), T::Code(Some(50)))
        | (T::Text(Some(30)), T::Text(Some(30)))
        | (T::Integer, T::Integer)
        | (T::Guid, T::Guid)
        | (T::Date, T::Date) => true,
        // 2629, both Option fields with the same members.
        (T::Option(a), T::Option(b)) => a == b,
        _ => false,
    }
}

/// Whether TransferFields of a removed Code[10] source field into the live Code[20] field of the same number, default call, is a
/// cell: the field stays as it was and nothing raises. Layout: two tables of one app, both fields table extension fields of
/// another app on them. Every pair of kinds of record on the two sides (a buffer, a stored row, a temporary record) has a cell,
/// so no kind is read. The primary keys are of a shape of [`keys_measured`]. The cells of 2309:
/// - each side against a buffer on the other :523-:1335, the Rec of the triggers :1355-:1402, the chain of an inserted source
///   :1548-:1795, the real Customer and Contact :2170-:2218;
/// - a stored row on both sides :2791 seeded, :3600 unseeded; stored and temporary :2811, :2833, both temporary :2853; unseeded :4175-:4215;
/// - the chains of a Modify trigger :3619-:3664 and the real Customer.Modify(true) :3732, :3758;
/// - frames: the Rec or xRec of a trigger as the source or the target, a page's Rec, the Rec of a codeunit with TableNo,
///   a by-value parameter (:2915-:3253, :3785-:4160), a report, an XMLport, a table extension, another subscriber (:4446-:4500);
/// - the origins RecordRef, Page and Variant :4238-:4350, a caught error before the call :4372-:4421.
///
/// The cells of 2629 "REC TRS State More Tests" and "REC TRS Company ... Tests" add histories: a target read by FindFirst, FindLast, FindSet or Next
/// (:93-:144), after Modify, Delete or Rename (:162-:197), partly loaded (:214), read before a Commit or another variable's
/// write (:231, :249), in another company (:365, :395); a source read by GetBySystemId, a marked read, LockTable,
/// ReadIsolation (:269-:334) or in another company (:423).
///
/// Only stored fields are asked: a FlowField or FlowFilter field of either side is no stored field and never reaches this rule
/// (`transfer_fields` has its own rule for them).
///
/// Not served, left to a follow-up that measures the histories of a stored source for them: the forms `(Src, false)` and
/// `(Src, true, true)`, the grid of other type pairs, the same-type pairs and the own tables (cells :1416-:1533, :1816-:2155,
/// :2875-:2894, :3274-:3599).
pub(super) fn measured(
    removed: (bool, bool),
    (from, to): (&RtType, &RtType),
    args: (bool, bool),
    state: MoveState,
    apps: TransferApps<'_>,
) -> bool {
    use RtType as T;
    !state.target_pending
        && state.keys_measured
        && removed == (true, false)
        && matches!((from, to), (T::Code(Some(10)), T::Code(Some(20))))
        && args == (false, true)
        && (apps.layout)() == layouts::ONE_APP_EXT_FIELDS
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
        keys: bool,
    }

    /// Removed sides x the types of the cells and their neighbors x the four call forms x the layouts x Pending x the keys.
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
                        for (pending, keys) in [(false, true), (false, false), (true, true), (true, false)] {
                            out.push(Combo {
                                removed,
                                types: (from.clone(), to.clone()),
                                args,
                                layout,
                                pending,
                                keys,
                            });
                        }
                    }
                }
            }
        }
        out
    }

    /// `measured` for one combination.
    fn served(c: &Combo) -> bool {
        let layout = || c.layout;
        let apps = TransferApps {
            one: false,
            table_apps: (1, 1),
            layout: &layout,
        };
        let state = MoveState {
            rows: Rows::Other,
            target_pending: c.pending,
            keys_measured: c.keys,
        };
        measured(c.removed, (&c.types.0, &c.types.1), c.args, state, apps)
    }

    /// Written from the probe's table, not from `measured`: the removed Code[10] into the live Code[20], default call, the layout
    /// of two extension fields, a target that is not Pending, measured primary keys.
    fn is_a_cell(c: &Combo) -> bool {
        c.removed == (true, false)
            && c.types == (T::Code(Some(10)), T::Code(Some(20)))
            && c.args == (false, true)
            && c.layout == layouts::ONE_APP_EXT_FIELDS
            && !c.pending
            && c.keys
    }

    /// Nothing is served without a cell, and the cell is served.
    #[test]
    fn the_served_combinations_are_the_cells() {
        let mut served_combos = 0;
        for c in combos() {
            assert_eq!(served(&c), is_a_cell(&c), "{c:?}");
            served_combos += usize::from(is_a_cell(&c));
        }
        assert_eq!(served_combos, 1);
    }

    /// Every pair of primary keys of one and two fields over the types of the cells and their neighbors, and long keys: served
    /// when both keys have as many fields and each pair of fields is one the probes ran, written here as their AL types.
    #[test]
    fn the_served_keys_are_the_cells() {
        let option = |m: &str| T::Option(std::sync::Arc::from(vec![String::from(m)]));
        let code = |n| T::Code(Some(n));
        let singles = [
            code(10),
            code(20),
            code(30),
            code(50),
            T::Text(Some(20)),
            T::Text(Some(30)),
            T::Integer,
            T::BigInteger,
            T::Guid,
            T::Date,
            T::DateTime,
            T::Enum(1),
            option("A"),
            option("B"),
        ];
        let measured: Vec<(RtType, RtType)> = [
            code(20),
            T::Integer,
            code(10),
            code(50),
            T::Text(Some(30)),
            T::Guid,
            T::Date,
            option("A"),
            option("B"),
        ]
        .into_iter()
        .map(|t| (t.clone(), t))
        .chain([(code(10), code(20))])
        .collect();
        let served = |source: &[RtType], target: &[RtType]| {
            source.len() == target.len()
                && source
                    .iter()
                    .zip(target)
                    .all(|(s, t)| measured.contains(&(s.clone(), t.clone())))
        };
        let mut keys: Vec<Vec<RtType>> = singles.iter().map(|t| vec![t.clone()]).collect();
        for a in &singles {
            keys.extend(singles.iter().map(|b| vec![a.clone(), b.clone()]));
        }
        // Long keys: every measured type, sixteen fields, and each with one field of a type no cell ran, at either end.
        let all: Vec<RtType> = measured.iter().map(|(s, _)| s.clone()).collect();
        let sixteen: Vec<RtType> = all.iter().cycle().take(16).cloned().collect();
        for long in [all[..4].to_vec(), all[..6].to_vec(), all, sixteen] {
            for unmeasured in [code(30), T::BigInteger] {
                for at in [0, long.len() - 1] {
                    let mut other = long.clone();
                    other[at] = unmeasured.clone();
                    keys.push(other);
                }
            }
            keys.push(long);
        }
        for source in &keys {
            for target in &keys {
                assert_eq!(
                    key_types(source, target),
                    served(source, target),
                    "{source:?} {target:?}"
                );
            }
        }
    }
}
