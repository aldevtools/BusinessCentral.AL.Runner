//! TestFilter.GetFilter of an Enum field, the forms a typed filter takes (corpus master pages/view-filters/
//! corpus:"LT Y76 TF Tests", enum with ordinals 0, 1, 2, 4, 7):
//! - a range reads as its ordinals, open ends too (`Second..` = `1..`, `..Fifth` = `..4`, corpus:"LT Y76 TF Tests"/Y76_SetRange_ThreeAndMoreMembers, corpus:"LT Y76 TF Tests"/Y76_SetFilter_TextAndOpenRanges);
//! - `>`, `>=`, `<`, `<=` read as the list of the members they keep, by name (`>Second` = `Third|Fifth|Eighth`, corpus:"LT Y76 TF Tests"/Y76_SetFilter_TextAndOpenRanges);
//! - a list with a range in it reads every part as an ordinal (`First..Third|Eighth` = `0..2|7`, `First|Third..Fifth` =
//!   `0|2..4`, corpus:"LT Y76 TF Tests"/Y76_SetFilter_ListsAndNegations); a list of single values keeps the names (`First|Third|Fifth`), but a SourceTableView list reads as
//!   ordinals (`First|Third|Fifth` = `0|2|4`, Y76_SourceTableView_Range);
//! - `<>` parts joined by `&` read as ordinals (`<>0&<>1&<>2`, corpus:"LT Y76 TF Tests"/Y76_SetFilter_ListsAndNegations).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;

/// The group of a SourceTableView's filters.
pub(super) const VIEW_GROUP: i32 = 2;

/// The `<>` parts stand before the single values, and no other part is there. BC reads `Closed|<>Open` as `Closed` alone
/// (corpus PR 2713 `NeSecond_*`), which is not served: the default text applies.
fn ne_parts_first(parts: &[FilterExpr]) -> bool {
    parts
        .iter()
        .skip_while(|p| matches!(p, FilterExpr::Ne(_)))
        .all(|p| matches!(p, FilterExpr::Eq(_)))
}

impl Session {
    /// The text of `expr` on the Enum `id`, or `None` for a form this module does not read (the default text applies). `typed`:
    /// the test set the filter on a page of `enum_text_field` (`test_typed_enum_filter`).
    pub(super) fn enum_filter_text(
        &self,
        id: u32,
        expr: &FilterExpr,
        group: i32,
        typed: bool,
    ) -> Result<Option<String>, Signal> {
        let ord = |v: &Value| match v {
            Value::Enum(_, o) => Some(*o),
            _ => None,
        };
        let name = |o: i32| self.filter_text(&FilterExpr::Eq(Value::Enum(id, o)));
        Ok(match expr {
            FilterExpr::Range(Some(a), None) => ord(a).map(|x| format!("{x}..")),
            FilterExpr::Range(None, Some(b)) => ord(b).map(|y| format!("..{y}")),
            FilterExpr::Gt(v) | FilterExpr::Ge(v) | FilterExpr::Lt(v) | FilterExpr::Le(v) => {
                let Some(x) = ord(v) else { return Ok(None) };
                let keep = |o: i32| match expr {
                    FilterExpr::Gt(_) => o > x,
                    FilterExpr::Ge(_) => o >= x,
                    FilterExpr::Lt(_) => o < x,
                    _ => o <= x,
                };
                let mut members: Vec<i32> = self.engine.program.objects[id as usize]
                    .enum_values
                    .iter()
                    .map(|(o, _)| *o)
                    .filter(|o| keep(*o))
                    .collect();
                members.sort_unstable();
                if members.is_empty() {
                    return unsupported("TestFilter.GetFilter of an Enum comparison that keeps no member (not pinned)");
                }
                Some(members.into_iter().map(name).collect::<Result<Vec<_>, _>>()?.join("|"))
            }
            FilterExpr::Or(parts) => {
                let mut texts = Vec::new();
                let mut has_range = false;
                for p in parts {
                    match p {
                        FilterExpr::Eq(v) => match ord(v) {
                            Some(x) => texts.push(x.to_string()),
                            None => return Ok(None),
                        },
                        FilterExpr::Range(Some(a), Some(b)) => match (ord(a), ord(b)) {
                            (Some(x), Some(y)) if x == y => texts.push(x.to_string()),
                            (Some(x), Some(y)) => {
                                has_range = true;
                                texts.push(format!("{x}..{y}"));
                            }
                            _ => return Ok(None),
                        },
                        // `<>Open|=Closed` and `<>Open|Closed` read `<>0|1`, `<>Open|<>Closed` reads `<>0|<>1` (corpus PR
                        // 2713 `G4_*`, `NeList_*`).
                        FilterExpr::Ne(v) if typed && ne_parts_first(parts) => match ord(v) {
                            Some(x) => {
                                assume(Assumption::TestfilterEnumTextAtoms);
                                has_range = true;
                                texts.push(format!("<>{x}"));
                            }
                            None => return Ok(None),
                        },
                        _ => return Ok(None),
                    }
                }
                (has_range || group == VIEW_GROUP).then(|| texts.join("|"))
            }
            FilterExpr::And(parts) => {
                let ords: Option<Vec<i32>> = parts
                    .iter()
                    .map(|p| match p {
                        FilterExpr::Ne(v) => ord(v),
                        _ => None,
                    })
                    .collect();
                ords.map(|os| os.iter().map(|o| format!("<>{o}")).collect::<Vec<_>>().join("&"))
            }
            _ => None,
        })
    }
}
