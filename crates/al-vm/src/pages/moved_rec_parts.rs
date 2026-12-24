//! The sets of parts that opened on the row their OnOpenPage left Rec on (`open/part_rec_row.rs`
//! `open_part_on_moved_rec`) that a host can have, and the asks of their `Update` that a host's read can make, as probe
//! PR 2186 (pages/parts/PartOpenMovedRecPartCounts.al, the same on 27.5, 28.5 and 29.0) measured them. One owner of the
//! table: the second read at the open (`part_refill_at_open.rs` `moved_rec_part_asked_at_open`), the host's moves
//! (`moved_rec_part_after_host_read`) and the close (`part_refill_from_host.rs` `read_refilled_parts_on_close`) go by
//! it, so none of them has a count of its own. A set of parts that is no row takes main's path past the open (review of
//! runner PR 10543, rounds 7 and 8, HIGH 5).
//!
//! The rows, parts in the order of the host's controls, each part asking its `Update` from the host's OnAfterGetRecord
//! (`false` or `true` per part) or nothing:
//! - ListPlus host, OpenEdit: 1, 2, 3 and 4 ListParts over temporary sources, asking nothing or each `Update(false)`
//!   (`OpenEdit_ListPlus_{1,2,3,4}ListParts_{NoAsk,AskUpdateFalse}_HostNext`); two ListParts asking `Update(true)` or
//!   the first `Update(false)` and the second `Update(true)` (`OpenEdit_ListPlus_2ListParts_AskUpdateTrue_HostNext`,
//!   `..._AskFT_HostNext`); a ListPart and a CardPart, two CardParts, a stored linked ListPart and a temporary one, two
//!   stored linked ListParts, asking nothing or `Update(false)`
//!   (`OpenEdit_ListPlus_{ListPartAndCardPart,TwoCardParts,LinkedAndTemporary,TwoLinked}_
//!   {NoAsk,AskUpdateFalse}_HostNext`).
//! - Card, Document and Worksheet host, OpenEdit: two ListParts over temporary sources, asking nothing or each
//!   `Update(false)` (`OpenEdit_{Card,Document,Worksheet}_2ListParts_{NoAsk,AskUpdateFalse}_HostNext`). A Card or
//!   Document host asks each part once at the open and once at its Next; a Worksheet host asks each part four times at
//!   the open and not at its Next (`ask_rounds`); the parts read once after the asks.
//!
//! Each part of a set is in the primary key ascending without marks and declares no OnAfterGetCurrRecord (none of the
//! cells has one), and each cell closed after exactly one host Next (`moved_rec_set_calls_measured`). ListParts over
//! temporary sources on a ListPlus host also went through sequences of part and host moves, each step the same whatever
//! came before it (`moved_rec_steps_measured`, probe PR 2516).
//!
//! One part is no row: it opens, reads again and follows its host's moves on every host the earlier probes measured it
//! on, with the gates of those cells (`part_refill_at_open.rs`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::page_op::PageMethod;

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

/// The page type of a host the sets were measured on.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum HostKind {
    ListPlus,
    Card,
    Document,
    Worksheet,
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
        host: HostKind::Card,
        shapes: &[T, T],
        asks: FF,
    },
    Row {
        host: HostKind::Document,
        shapes: &[T, T],
        asks: FF,
    },
    Row {
        host: HostKind::Worksheet,
        shapes: &[T, T],
        asks: FF,
    },
];

impl Session {
    /// The shape of each of the moved-Rec parts `moved` of `host`, in part order; `None` when a part is none of the
    /// measured ones, is not in the primary key ascending without marks, or declares an OnAfterGetCurrRecord (its own
    /// or an extension's).
    fn moved_rec_shapes(&self, host: &St, moved: &[(usize, St)]) -> Option<Vec<Shape>> {
        let engine = self.engine();
        moved
            .iter()
            .map(|(idx, part)| {
                let linked = !page_of(&engine, host).controls[*idx].part_unlinked();
                let temporary = self.page_rec(part).borrow().temporary;
                let plain = Self::in_primary_key_ascending(&self.page_rec(part).borrow())
                    && !self.declares_or_ext_declares(part, "onaftergetcurrrecord");
                match (
                    &self.engine.object_facts[part.borrow().object as usize].page_type,
                    linked,
                    temporary,
                ) {
                    _ if !plain => None,
                    (Some(al_ir::PageType::Other(t)), false, true) if t == "listpart" => Some(Shape::ListTemp),
                    (Some(al_ir::PageType::Other(t)), false, true) if t == "cardpart" => Some(Shape::CardTemp),
                    (Some(al_ir::PageType::Other(t)), true, false) if t == "listpart" => Some(Shape::ListLinked),
                    _ => None,
                }
            })
            .collect()
    }

    /// The kind of host `host` is, for the sets of `ROWS`: a page of a type the cells measured, opened by the test's
    /// OpenEdit.
    fn moved_rec_host_kind(&self, host: &St) -> Option<HostKind> {
        let h = host.borrow();
        match self.engine.object_facts[h.object as usize].page_type {
            Some(al_ir::PageType::ListPlus) if h.test_open_edit() => Some(HostKind::ListPlus),
            Some(al_ir::PageType::Card) if h.test_open_edit() => Some(HostKind::Card),
            Some(al_ir::PageType::Document) if h.test_open_edit() => Some(HostKind::Document),
            Some(al_ir::PageType::Worksheet) if h.test_open_edit() => Some(HostKind::Worksheet),
            _ => None,
        }
    }

    /// The moved-Rec parts `moved` of `host` are a set a cell measured, and the asks of their `Update` that the host's
    /// read made (`asks`: the part's control index and `save`, in order; empty for none) are ones it measured: each
    /// part once in part order with one flag per part (`ask_flags`). One part: on any host, as the cells before probe
    /// PR 2186 measured it.
    pub(super) fn moved_rec_parts_measured(&self, host: &St, moved: &[(usize, St)], asks: &[(usize, bool)]) -> bool {
        if moved.len() == 1 {
            return true;
        }
        let Some(kind) = self.moved_rec_host_kind(host) else {
            return false;
        };
        let Some(shapes) = self.moved_rec_shapes(host, moved) else {
            return false;
        };
        let Some(row) = ROWS.iter().find(|r| r.host == kind && r.shapes == shapes) else {
            return false;
        };
        let order: Vec<usize> = moved.iter().map(|(i, _)| *i).collect();
        asks.is_empty() || ask_flags(asks, &order).is_some_and(|flags| row.asks.contains(&flags.as_slice()))
    }

    /// The part's Next or Previous `call` on control `part` of a host with the parts `parts` is a step probe PR 2516
    /// measured (pages/parts/PartOpenMovedRecPartCounts.al:40): the first part's Next and Previous and the second
    /// part's Next; not the third part's Next, nor the second or third part's Previous.
    pub(super) fn moved_rec_part_step_measured(parts: &[(usize, St)], part: Option<usize>, call: TestCall) -> bool {
        match parts.iter().position(|(i, _)| Some(*i) == part) {
            Some(0) => true,
            Some(1) => call == TestCall::Page(PageMethod::Next),
            _ => false,
        }
    }

    /// The host `host`, its moved-Rec parts `moved` and the test's calls so far are ones probe PR 2516 composed from
    /// single steps (pages/parts/PartOpenMovedRecPartCounts.al:42-48, the same on 27.5, 28.5 and 29.0): a ListPlus host
    /// the test's OpenEdit opened, whose parts are all of them ListParts over temporary sources that opened on the row
    /// their OnOpenPage left Rec on, one part or a set of two or three `ROWS` lists (four parts were measured on one
    /// host Next only, the set path); every call a value read, a part's Next or Previous that landed, the host's First,
    /// Last, Next or GoToRecord that landed, its Previous, or its Close (`CallsAfterOpen::only_steps`). Each step gives
    /// the same whatever came before it: a part's moves that part and reads nothing; a host move that lands reads
    /// nothing on a host that asks nothing, and on one whose read asks each part's `Update(false)` reads each part
    /// again from the row it stands on; the close reads each part's row, the last part first, and nothing for a part on
    /// row 1. The caller checks the asks.
    pub(super) fn moved_rec_steps_measured(&self, host: &St, moved: &[(usize, St)]) -> bool {
        let tree = {
            let h = host.borrow();
            h.host.is_none()
                && h.hidden_parts.is_empty()
                && h.parts.len() == moved.len()
                && h.calls_after_open.only_steps()
        };
        tree && !moved.is_empty()
            && self.moved_rec_host_kind(host) == Some(HostKind::ListPlus)
            && self.moved_rec_shapes(host, moved).is_some_and(|shapes| {
                shapes.iter().all(|s| *s == Shape::ListTemp)
                    && (shapes.len() == 1
                        || shapes.len() <= 3 && ROWS.iter().any(|r| r.host == HostKind::ListPlus && r.shapes == shapes))
            })
    }

    /// The test's calls so far, for a set of two parts or more that are no steps, are the one the cells made: one host
    /// `Next` that landed, then value reads and a Close (probe PR 2186
    /// `OpenEdit_{ListPlus,Card,Document,Worksheet}_*_HostNext`). Told at the host's read of that Next and at the
    /// close.
    pub(super) fn moved_rec_set_calls_measured(host: &St) -> bool {
        Self::moved_rec_one_host_move(host, PageMethod::Next)
    }

    /// The GoToRecord or GoToKey that starts on host `host` goes to `want`. Among the steps only the host's second row
    /// was measured (probe PR 2516 pages/parts/PartOpenMovedRecPartCounts.al:41, "a host GoToRecord to another row than
    /// B" is not): any other target ends the steps.
    pub(super) fn note_go_to_target(&mut self, host: &St, want: &[Value]) -> Result<(), Signal> {
        let moved = (host.borrow().parts.iter()).any(|(_, p)| p.borrow().part_opened_on_moved_rec.is_some());
        if !moved {
            return Ok(());
        }
        let rec = self.page_rec(host);
        let table = self.table(&rec)?;
        let rows = self.view_rows(&rec, 2)?;
        if !rows.get(1).is_some_and(|r| Self::same_key(&table.primary_key(r), want)) {
            host.borrow_mut().calls_after_open.leave_steps();
        }
        Ok(())
    }

    /// The test's calls so far are one move `method` of the host that landed, then value reads and a Close: nothing
    /// else (`moved_rec_set_calls_measured` for the Next; `moved_rec_linked.rs` for the GoToRecord).
    pub(super) fn moved_rec_one_host_move(host: &St, method: PageMethod) -> bool {
        let h = host.borrow();
        let calls: Vec<_> = (h.tree_calls.iter())
            .filter(|c| !matches!(c.call, TestCall::Read | TestCall::Page(PageMethod::Close)))
            .collect();
        !h.tree_calls_unknown
            && matches!(calls.as_slice(), [c] if c.part.is_none() && c.call == TestCall::Page(method) && !c.no)
            && h.calls_after_open.moves().is_some_and(|m| m.only_host_moves(1))
    }
}

/// The `save` flag each part of `order` (control indexes, in part order) asked with, when `asks` is one round of one
/// ask per part in part order; `None` for any other asks (a part asked twice, a part out of order or missing).
pub(super) fn ask_flags(asks: &[(usize, bool)], order: &[usize]) -> Option<Vec<bool>> {
    (!order.is_empty() && asks.iter().map(|(i, _)| *i).eq(order.iter().copied()))
        .then(|| asks.iter().map(|(_, save)| *save).collect())
}

#[cfg(test)]
mod tests {
    use super::ask_flags;

    #[test]
    fn one_round_of_one_ask_per_part_in_part_order_gives_the_flags() {
        assert_eq!(ask_flags(&[(3, false), (5, true)], &[3, 5]), Some(vec![false, true]));
    }

    #[test]
    fn any_other_asks_give_none() {
        assert_eq!(ask_flags(&[(5, false), (3, false)], &[3, 5]), None);
        assert_eq!(ask_flags(&[(3, false)], &[3, 5]), None);
        let twice = [(3, false), (5, false)].repeat(2);
        assert_eq!(ask_flags(&twice, &[3, 5]), None);
        assert_eq!(ask_flags(&[], &[3]), None);
    }
}
