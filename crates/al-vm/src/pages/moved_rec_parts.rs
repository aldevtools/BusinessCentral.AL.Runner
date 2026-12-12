//! The sets of parts that opened on the row their OnOpenPage left Rec on (`open/part_rec_row.rs` `open_part_on_moved_rec`) that
//! a host can have, and the asks of their `Update` that a host's read can make, as probe PR 2186
//! (pages/parts/PartOpenMovedRecPartCounts.al, the same on 27.5, 28.5 and 29.0) measured them. One owner of the table: the second
//! read at the open (`part_refill_at_open.rs` `moved_rec_part_asked_at_open`), the host's moves (`moved_rec_part_after_host_read`)
//! and the close (`part_refill_from_host.rs` `read_refilled_parts_on_close`) go by it, so none of them has a count of its own. A
//! set of parts that is no row takes main's path past the open (review of runner PR 10543, rounds 7 and 8, HIGH 5).
//!
//! The rows, parts in the order of the host's controls, each part asking its `Update` from the host's OnAfterGetRecord
//! (`false` or `true` per part) or nothing:
//! - ListPlus host, OpenEdit: 1, 2, 3 and 4 ListParts over temporary sources, asking nothing or each `Update(false)`
//!   (`OpenEdit_ListPlus_{1,2,3,4}ListParts_{NoAsk,AskUpdateFalse}_HostNext`); two ListParts asking `Update(true)` or the first
//!   `Update(false)` and the second `Update(true)` (`OpenEdit_ListPlus_2ListParts_AskUpdateTrue_HostNext`, `..._AskFT_HostNext`);
//!   a ListPart and a CardPart, two CardParts, a stored linked ListPart and a temporary one, two stored linked ListParts,
//!   asking nothing or `Update(false)` (`OpenEdit_ListPlus_{ListPartAndCardPart,TwoCardParts,LinkedAndTemporary,TwoLinked}_
//!   {NoAsk,AskUpdateFalse}_HostNext`).
//! - Card, Document and Worksheet host, OpenEdit: two ListParts over temporary sources, asking nothing or each `Update(false)`
//!   (`OpenEdit_{Card,Document,Worksheet}_2ListParts_{NoAsk,AskUpdateFalse}_HostNext`). A Worksheet host asks each part four
//!   times at the open and not at its Next; the parts read once after the asks.
//!
//! One part is no row: it opens, reads again and follows its host's moves on every host the earlier probes measured it on, with
//! the gates of those cells (`part_refill_at_open.rs`).

use super::*;

/// What a moved-Rec part is, for the sets probe PR 2186 measured.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Shape {
    /// A ListPart over a temporary source without a link.
    ListTemp,
    /// A CardPart over a temporary source without a link.
    CardTemp,
    /// A ListPart over a stored source linked by fields.
    ListLinked,
}

/// Whether the host is a ListPlus page or one of the Card, Document and Worksheet pages.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum HostKind {
    ListPlus,
    Other,
}

use Shape::{CardTemp as C, ListLinked as S, ListTemp as T};

/// A set of parts a cell measured, and the asks of its parts (`Update` flags in part order) it measured.
struct Row {
    host: HostKind,
    shapes: &'static [Shape],
    asks: &'static [&'static [bool]],
}

const FF: &[&[bool]] = &[&[false, false]];

const ROWS: &[Row] = &[
    Row {
        host: HostKind::ListPlus,
        shapes: &[T, T],
        asks: &[&[false, false], &[true, true], &[false, true]],
    },
    Row {
        host: HostKind::ListPlus,
        shapes: &[T, T, T],
        asks: &[&[false, false, false]],
    },
    Row {
        host: HostKind::ListPlus,
        shapes: &[T, T, T, T],
        asks: &[&[false, false, false, false]],
    },
    Row {
        host: HostKind::ListPlus,
        shapes: &[T, C],
        asks: FF,
    },
    Row {
        host: HostKind::ListPlus,
        shapes: &[C, C],
        asks: FF,
    },
    Row {
        host: HostKind::ListPlus,
        shapes: &[S, T],
        asks: FF,
    },
    Row {
        host: HostKind::ListPlus,
        shapes: &[S, S],
        asks: FF,
    },
    Row {
        host: HostKind::Other,
        shapes: &[T, T],
        asks: FF,
    },
];

impl Session {
    /// The shape of each of the moved-Rec parts `moved` of `host`, in part order; `None` when a part is none of the measured
    /// ones.
    fn moved_rec_shapes(&self, host: &St, moved: &[(usize, St)]) -> Option<Vec<Shape>> {
        let engine = self.engine();
        moved
            .iter()
            .map(|(idx, part)| {
                let linked = page_of(&engine, host).controls[*idx]
                    .part_link
                    .as_ref()
                    .is_some_and(|l| !l.entries.is_empty() || l.view.is_some() || l.provider.is_some());
                let temporary = self.page_rec(part).borrow().temporary;
                match (
                    &self.engine.object_facts[part.borrow().object as usize].page_type,
                    linked,
                    temporary,
                ) {
                    (Some(al_ir::PageType::Other(t)), false, true) if t == "listpart" => Some(Shape::ListTemp),
                    (Some(al_ir::PageType::Other(t)), false, true) if t == "cardpart" => Some(Shape::CardTemp),
                    (Some(al_ir::PageType::Other(t)), true, false) if t == "listpart" => Some(Shape::ListLinked),
                    _ => None,
                }
            })
            .collect()
    }

    /// The moved-Rec parts `moved` of `host` are a set a cell measured, and the asks of their `Update` that the host's read made
    /// (`asks`: the part's control index and `save`, in order; empty for none) are ones it measured: the same round of asks,
    /// each part once in part order with one flag per part, made once or more (`ask_flags`: a Worksheet host's read asks four
    /// times at the open). One part: on any host, as the cells before probe PR 2186 measured it.
    pub(super) fn moved_rec_parts_measured(&self, host: &St, moved: &[(usize, St)], asks: &[(usize, bool)]) -> bool {
        let kind = {
            let h = host.borrow();
            match self.engine.object_facts[h.object as usize].page_type {
                Some(al_ir::PageType::ListPlus) if h.test_open_edit() => HostKind::ListPlus,
                Some(al_ir::PageType::Card | al_ir::PageType::Document | al_ir::PageType::Worksheet)
                    if h.test_open_edit() =>
                {
                    HostKind::Other
                }
                _ => return moved.len() == 1,
            }
        };
        if moved.len() == 1 {
            return true;
        }
        let Some(shapes) = self.moved_rec_shapes(host, moved) else {
            return false;
        };
        let Some(row) = ROWS.iter().find(|r| r.host == kind && r.shapes == shapes) else {
            return false;
        };
        let order: Vec<usize> = moved.iter().map(|(i, _)| *i).collect();
        asks.is_empty() || ask_flags(asks, &order).is_some_and(|flags| row.asks.contains(&flags.as_slice()))
    }
}

/// The `save` flag each part of `order` (control indexes, in part order) asked with, when `asks` is the same round of asks (one
/// per part in part order) made once or more with the same flag each time; `None` for any other asks.
pub(super) fn ask_flags(asks: &[(usize, bool)], order: &[usize]) -> Option<Vec<bool>> {
    if order.is_empty() || asks.is_empty() || asks.len() % order.len() != 0 {
        return None;
    }
    let mut flags = Vec::new();
    for (round, chunk) in asks.chunks(order.len()).enumerate() {
        for (i, (idx, save)) in chunk.iter().enumerate() {
            if *idx != order[i] {
                return None;
            }
            if round == 0 {
                flags.push(*save);
            } else if flags[i] != *save {
                return None;
            }
        }
    }
    Some(flags)
}

#[cfg(test)]
mod tests {
    use super::ask_flags;

    #[test]
    fn rounds_of_one_ask_per_part_in_part_order_give_the_flags() {
        assert_eq!(ask_flags(&[(3, false), (5, true)], &[3, 5]), Some(vec![false, true]));
        let four = [(3, false), (5, false)].repeat(4);
        assert_eq!(ask_flags(&four, &[3, 5]), Some(vec![false, false]));
    }

    #[test]
    fn any_other_asks_give_none() {
        assert_eq!(ask_flags(&[(5, false), (3, false)], &[3, 5]), None);
        assert_eq!(ask_flags(&[(3, false)], &[3, 5]), None);
        assert_eq!(
            ask_flags(&[(3, false), (5, false), (3, true), (5, false)], &[3, 5]),
            None
        );
        assert_eq!(ask_flags(&[], &[3]), None);
    }
}
