//! What a find of one primary key under a lookup FlowField key left in a record variable: which find it was, and the looked
//! up values it left out of the buffer. Business Central's next `Next` depends on the find. Entry points:
//! [`OneKeyFind`], a field of `RecordState`; the rules are in al-vm `records/one_key_next.rs`.

use crate::value::Value;

/// The find that left the lookups of the key blank.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FoundBy {
    FindFirst,
    /// FindSet, FindLast, `Find('-')` or `Find('+')`.
    Another,
    /// Something ran on the variable since the find, or the buffer is a copy: no cell measures `Next` there.
    Unknown,
}

#[derive(Debug, Clone)]
pub struct BlankLookups {
    pub by: FoundBy,
    /// A filter was written since the find.
    pub filter_written: bool,
    /// A method that did not run under the key before the key was followed ran since the find: `Next` refuses.
    pub past_refusal: bool,
    /// The looked up values the find did not put into the buffer, by field position.
    pub looked_up: Vec<(usize, Value)>,
}

/// `None` inside: no find of one key left the buffer as it is. `Clone` gives [`FoundBy::Unknown`], so every copy of a record
/// state (assignment, by value, GetTable, a Variant) loses the find by construction.
#[derive(Debug, Default)]
pub struct OneKeyFind(Option<Box<BlankLookups>>);

impl OneKeyFind {
    pub fn new(by: FoundBy, looked_up: Vec<(usize, Value)>) -> OneKeyFind {
        OneKeyFind(Some(Box::new(BlankLookups {
            by,
            filter_written: false,
            past_refusal: false,
            looked_up,
        })))
    }

    pub fn get(&self) -> Option<&BlankLookups> {
        self.0.as_deref()
    }

    pub fn get_mut(&mut self) -> Option<&mut BlankLookups> {
        self.0.as_deref_mut()
    }

    /// Something no cell measures ran on the variable.
    #[inline]
    pub fn forget(&mut self) {
        if let Some(left) = self.get_mut() {
            left.by = FoundBy::Unknown;
        }
    }
}

impl Clone for OneKeyFind {
    fn clone(&self) -> OneKeyFind {
        let mut copy = OneKeyFind(self.0.clone());
        copy.forget();
        copy
    }
}
