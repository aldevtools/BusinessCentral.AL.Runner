//! The assumption mark of a record's buffer (`value::RecordState::buffer_assumption`): the id a read marks and the fields it
//! stands for.

use crate::value::FieldSet;

/// The assumption a read of a record's buffer marks (`RecordState::buffer_assumption`), and the fields whose value it stands
/// for: a read of another field marks nothing, a read of the whole buffer always does.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BufferAssumption {
    pub under: crate::assumptions::Assumption,
    pub fields: FieldSet,
}

impl BufferAssumption {
    /// The assumption a read marks: of field `pos`, or of the whole buffer (`None`).
    pub fn read(&self, pos: Option<usize>) -> Option<crate::assumptions::Assumption> {
        pos.is_none_or(|p| self.fields.contains(p)).then_some(self.under)
    }

    /// Marks `fields` under `under`, beside the fields the same assumption already marks. A mark of another assumption stays.
    pub fn mark(mark: &mut Option<Self>, under: crate::assumptions::Assumption, fields: FieldSet) {
        match mark {
            None if !fields.is_empty() => *mark = Some(Self { under, fields }),
            Some(m) if m.under == under => m.fields.add_all(fields),
            _ => {}
        }
    }
}

/// Every field of the buffer.
impl From<crate::assumptions::Assumption> for BufferAssumption {
    fn from(under: crate::assumptions::Assumption) -> Self {
        Self {
            under,
            fields: FieldSet::All,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::assumptions::Assumption::{CardOpensOnHandedRecord, ModalBuiltinOkCancelShapes};

    #[test]
    fn a_mark_keeps_another_assumptions_fields() {
        let mut mark = None;
        BufferAssumption::mark(
            &mut mark,
            CardOpensOnHandedRecord,
            FieldSet::Of(vec![0].into_iter().collect()),
        );
        let earlier = mark.clone();
        BufferAssumption::mark(&mut mark, ModalBuiltinOkCancelShapes, FieldSet::All);
        assert_eq!(mark, earlier);
        BufferAssumption::mark(
            &mut mark,
            CardOpensOnHandedRecord,
            FieldSet::Of(vec![1].into_iter().collect()),
        );
        assert_eq!(mark.and_then(|m| m.read(Some(1))), Some(CardOpensOnHandedRecord));
    }
}
