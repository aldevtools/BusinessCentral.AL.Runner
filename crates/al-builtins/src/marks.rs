//! Marks (ADR-088): the facts the runtime keeps about one piece of AL state next to its BC-visible content, held by the
//! state that carries the content. Not AL's `Mark` method: that is `RecordState::marks`.
//!
//! - [`Mark`] is one mark, one variant per kind. No kind exists yet: the per-feature fields move here one kind per pull
//!   request (ADR-088, migration steps 3 to 6).
//! - [`Marks`] is the set of marks of one state. It reaches another state only through [`Marks::transfer`], and a change
//!   of its state reaches it only through [`Marks::raise`].
//! - [`on_transfer`] and [`on_event`] are the two tables: every kind against every [`Transfer`] and every [`Event`], with
//!   no wildcard arm, so a new kind, transfer or event does not compile until every pair has an answer. An arm cites
//!   the corpus case or the assumption that measures it. An arm nothing measures is `Carry` for a mark of assumed or
//!   unmeasured content and `Drop` for a measured-cell fact, never the reverse (ADR-088, risk 2).
//!
//! The set is private to this module: a reader gets a verdict from the resolver (ADR-088, decision 4), never the set.

/// Defines an enum and `EACH`, one value of each variant, so a test over `EACH` covers a variant from the commit that
/// adds it. A variant with data names its sample value after `=`.
macro_rules! listed_enum {
    ($(#[$meta:meta])* pub enum $name:ident {
        $($(#[$vmeta:meta])* $variant:ident $(($data:ty) = $sample:expr)?),* $(,)?
    }) => {
        $(#[$meta])*
        pub enum $name {
            $($(#[$vmeta])* $variant $(($data))?),*
        }

        impl $name {
            /// One value of each variant.
            pub const EACH: &'static [$name] = &[$($name::$variant $(($sample))?),*];
        }
    };
}

listed_enum! {
    /// One way AL state is copied or shared. The site that makes the other state names it.
    #[derive(Debug, Clone, Copy, PartialEq, Eq)]
    pub enum Transfer {
        /// `:=`. Also what `Clone` of a [`Marks`] means.
        Assign,
        /// `Record.Copy(x)`.
        RecordCopy,
        /// `Record.Copy(x, true)`.
        RecordCopyShared,
        TransferFields,
        ByValueParam,
        ReturnValue,
        /// A value put into a Variant.
        VariantBox,
        /// One element of an array passed by value.
        ArrayElement,
        RecordRefGetTable,
        RecordRefSetTable,
        RecordRefDuplicate,
        FieldRefRead,
        FieldRefWrite,
        PageSetRecord,
        PageGetRecord,
        PageRun,
        /// The xRec a trigger or an event gets.
        XRecSnapshot,
        EventArgument,
        /// The freeze and the thaw of the login image, and the baseline hand-over.
        SessionImage,
        JsonClone,
        XmlClone,
        BlobCopy,
        StreamCopy,
        /// The record of a Variant, or of the RecordRef in it, put into a Record.
        VariantUnbox,
        /// A copy the runtime makes for its own work: a search, a comparison, a state put back later. AL code does not
        /// hold it. Named by `RecordState::working_copy`.
        WorkingCopy,
    }
}

listed_enum! {
    /// One change of a state. The state's own method raises it.
    #[derive(Debug, Clone, Copy, PartialEq, Eq)]
    pub enum Event {
        Clear,
        Init,
        Reset,
        SetView,
        /// `SetRange`, `SetFilter` or `CopyFilters` changed the filters of this filter group.
        FilterChange(i32) = 0,
        /// A row was read into the buffer.
        Fetch,
        /// One field of the buffer was written.
        FieldWrite,
        /// A whole record was written into the buffer.
        WholeWrite,
        Insert,
        Modify,
        Delete,
        PageClose,
        TestEnd,
    }
}

/// One mark: one variant per kind, with the kind's data.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Mark {
    /// Test kind: every transfer carries it and no event ends it.
    #[cfg(test)]
    TestKept,
    /// Test kind: only `Assign` carries it and `Clear` ends it.
    #[cfg(test)]
    TestLost,
}

/// What a transfer does with a mark.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum OnTransfer {
    Carry,
    Drop,
}

/// What an event does with a mark.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum OnEvent {
    Keep,
    End,
}

/// The transfer table: whether the state a `transfer` makes holds `mark` too.
#[cfg_attr(not(test), expect(unused_variables, reason = "no kind exists until ADR-088 step 3"))]
pub fn on_transfer(mark: &Mark, transfer: Transfer) -> OnTransfer {
    match *mark {
        #[cfg(test)]
        Mark::TestKept => match transfer {
            Transfer::Assign
            | Transfer::RecordCopy
            | Transfer::RecordCopyShared
            | Transfer::TransferFields
            | Transfer::ByValueParam
            | Transfer::ReturnValue
            | Transfer::VariantBox
            | Transfer::ArrayElement
            | Transfer::RecordRefGetTable
            | Transfer::RecordRefSetTable
            | Transfer::RecordRefDuplicate
            | Transfer::FieldRefRead
            | Transfer::FieldRefWrite
            | Transfer::PageSetRecord
            | Transfer::PageGetRecord
            | Transfer::PageRun
            | Transfer::XRecSnapshot
            | Transfer::EventArgument
            | Transfer::SessionImage
            | Transfer::JsonClone
            | Transfer::XmlClone
            | Transfer::BlobCopy
            | Transfer::StreamCopy
            | Transfer::VariantUnbox
            | Transfer::WorkingCopy => OnTransfer::Carry,
        },
        #[cfg(test)]
        Mark::TestLost => match transfer {
            Transfer::Assign => OnTransfer::Carry,
            Transfer::RecordCopy
            | Transfer::RecordCopyShared
            | Transfer::TransferFields
            | Transfer::ByValueParam
            | Transfer::ReturnValue
            | Transfer::VariantBox
            | Transfer::ArrayElement
            | Transfer::RecordRefGetTable
            | Transfer::RecordRefSetTable
            | Transfer::RecordRefDuplicate
            | Transfer::FieldRefRead
            | Transfer::FieldRefWrite
            | Transfer::PageSetRecord
            | Transfer::PageGetRecord
            | Transfer::PageRun
            | Transfer::XRecSnapshot
            | Transfer::EventArgument
            | Transfer::SessionImage
            | Transfer::JsonClone
            | Transfer::XmlClone
            | Transfer::BlobCopy
            | Transfer::StreamCopy
            | Transfer::VariantUnbox
            | Transfer::WorkingCopy => OnTransfer::Drop,
        },
    }
}

/// The event table: whether `mark` is still a fact of its state after `event`.
#[cfg_attr(not(test), expect(unused_variables, reason = "no kind exists until ADR-088 step 3"))]
pub fn on_event(mark: &Mark, event: Event) -> OnEvent {
    match *mark {
        #[cfg(test)]
        Mark::TestKept => match event {
            Event::Clear
            | Event::Init
            | Event::Reset
            | Event::SetView
            | Event::FilterChange(_)
            | Event::Fetch
            | Event::FieldWrite
            | Event::WholeWrite
            | Event::Insert
            | Event::Modify
            | Event::Delete
            | Event::PageClose
            | Event::TestEnd => OnEvent::Keep,
        },
        #[cfg(test)]
        Mark::TestLost => match event {
            Event::Clear => OnEvent::End,
            Event::Init
            | Event::Reset
            | Event::SetView
            | Event::FilterChange(_)
            | Event::Fetch
            | Event::FieldWrite
            | Event::WholeWrite
            | Event::Insert
            | Event::Modify
            | Event::Delete
            | Event::PageClose
            | Event::TestEnd => OnEvent::Keep,
        },
    }
}

/// The marks of one state. A state without marks holds one null pointer.
#[derive(Debug, Default)]
pub struct Marks(Option<Box<Held>>);

/// The marks a state holds: never empty, and no mark twice.
#[derive(Debug)]
struct Held(Vec<Mark>);

impl Marks {
    /// The state has no mark.
    pub fn is_empty(&self) -> bool {
        self.0.is_none()
    }

    /// The heap behind the set.
    pub fn heap_bytes(&self) -> usize {
        self.0.as_ref().map_or(0, |held| {
            std::mem::size_of::<Held>() + held.0.len() * std::mem::size_of::<Mark>()
        })
    }

    /// The state has `mark` from now on.
    pub fn set(&mut self, mark: Mark) {
        match &mut self.0 {
            Some(held) if held.0.contains(&mark) => {}
            Some(held) => held.0.push(mark),
            None => self.0 = Some(Box::new(Held(vec![mark]))),
        }
    }

    /// The marks of the state `transfer` makes from this one: those [`on_transfer`] carries. The only way marks reach
    /// another state.
    #[must_use]
    pub fn transfer(&self, transfer: Transfer) -> Marks {
        let Some(held) = &self.0 else {
            return Marks(None);
        };
        Marks::of(
            held.0
                .iter()
                .filter(|mark| on_transfer(mark, transfer) == OnTransfer::Carry)
                .cloned()
                .collect(),
        )
    }

    /// The state changed by `event`: the marks [`on_event`] ends are gone.
    pub fn raise(&mut self, event: Event) {
        if let Some(held) = &mut self.0 {
            held.0.retain(|mark| on_event(mark, event) == OnEvent::Keep);
            if held.0.is_empty() {
                self.0 = None;
            }
        }
    }

    fn of(marks: Vec<Mark>) -> Marks {
        Marks((!marks.is_empty()).then(|| Box::new(Held(marks))))
    }
}

/// A clone that names no transfer is an `Assign`.
impl Clone for Marks {
    fn clone(&self) -> Marks {
        self.transfer(Transfer::Assign)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const KINDS: [Mark; 2] = [Mark::TestKept, Mark::TestLost];

    fn holding(marks: &[Mark]) -> Marks {
        let mut held = Marks::default();
        for mark in marks {
            held.set(mark.clone());
        }
        held
    }

    fn holds(marks: &Marks, mark: &Mark) -> bool {
        marks.0.as_ref().is_some_and(|held| held.0.contains(mark))
    }

    #[test]
    fn a_state_without_marks_costs_one_pointer() {
        assert_eq!(std::mem::size_of::<Marks>(), std::mem::size_of::<usize>());
        assert!(Marks::default().is_empty());
    }

    #[test]
    fn the_lists_name_every_transfer_and_event() {
        assert_eq!(Transfer::EACH.len(), 25);
        assert_eq!(Event::EACH.len(), 13);
        assert!(Event::EACH.contains(&Event::FilterChange(0)));
    }

    #[test]
    fn no_marks_stay_no_marks() {
        for &transfer in Transfer::EACH {
            assert!(Marks::default().transfer(transfer).is_empty(), "{transfer:?}");
        }
        for &event in Event::EACH {
            let mut marks = Marks::default();
            marks.raise(event);
            assert!(marks.is_empty(), "{event:?}");
        }
    }

    #[test]
    fn a_transfer_carries_what_the_table_carries() {
        for mark in &KINDS {
            for &transfer in Transfer::EACH {
                let to = holding(&KINDS).transfer(transfer);
                let carried = on_transfer(mark, transfer) == OnTransfer::Carry;
                assert_eq!(holds(&to, mark), carried, "{mark:?} through {transfer:?}");
            }
        }
    }

    #[test]
    fn a_transfer_leaves_the_source_as_it_was() {
        let from = holding(&KINDS);
        let _ = from.transfer(Transfer::PageRun);
        assert!(KINDS.iter().all(|mark| holds(&from, mark)));
    }

    #[test]
    fn an_event_ends_what_the_table_ends() {
        for mark in &KINDS {
            for &event in Event::EACH {
                let mut marks = holding(&KINDS);
                marks.raise(event);
                let kept = on_event(mark, event) == OnEvent::Keep;
                assert_eq!(holds(&marks, mark), kept, "{mark:?} at {event:?}");
            }
        }
    }

    #[test]
    fn a_clone_is_an_assign() {
        let marks = holding(&KINDS);
        let (clone, assigned) = (marks.clone(), marks.transfer(Transfer::Assign));
        for mark in &KINDS {
            assert_eq!(holds(&clone, mark), holds(&assigned, mark), "{mark:?}");
        }
    }

    #[test]
    fn a_mark_is_held_once() {
        let marks = holding(&[Mark::TestKept, Mark::TestKept]);
        assert_eq!(marks.0.map(|held| held.0), Some(vec![Mark::TestKept]));
    }

    #[test]
    fn the_last_mark_gone_frees_the_set() {
        let mut ended = holding(&[Mark::TestLost]);
        ended.raise(Event::Clear);
        assert!(ended.is_empty());
        assert!(holding(&[Mark::TestLost]).transfer(Transfer::ByValueParam).is_empty());
    }

    #[test]
    fn a_new_record_state_has_no_marks() {
        let crate::value::Value::Record(record) = crate::describe::tests::record(18, false) else {
            panic!("describe::tests::record gives a record");
        };
        assert!(record.borrow().value_marks.is_empty());
        assert!(record.borrow().working_copy().value_marks.is_empty());
    }
}
