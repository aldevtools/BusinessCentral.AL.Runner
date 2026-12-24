//! The record methods the VM runs (`Ctx::record`, `Session::record_op`), as an enum instead of the method name
//! (ADR-032 step 3). The compiler now tells where a new method must be handled.

/// A record method. `name()` is the AL spelling, for messages.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum RecordOp {
    AddLink,
    AddLoadFields,
    AreFieldsLoaded,
    Ascending,
    CalcFields,
    CalcSums,
    ChangeCompany,
    Clear,
    ClearMarks,
    Consistent,
    Copy,
    CopyFilter,
    CopyFilters,
    CopyLinks,
    Count,
    CountApprox,
    CurrentCompany,
    CurrentKey,
    Delete,
    DeleteAll,
    DeleteLink,
    DeleteLinks,
    FieldActive,
    FieldCaption,
    FieldError,
    FieldName,
    FieldNo,
    FilterGroup,
    Find,
    FindFirst,
    FindLast,
    FindSet,
    Get,
    GetAscending,
    GetBySystemId,
    GetFilter,
    GetFilters,
    GetPosition,
    GetRangeMax,
    GetRangeMin,
    GetView,
    HasFilter,
    HasLinks,
    Init,
    Insert,
    IsDirty,
    IsEmpty,
    IsTemporary,
    LoadFields,
    LockTable,
    Mark,
    MarkedOnly,
    Modify,
    ModifyAll,
    Next,
    ReadConsistency,
    ReadIsolation,
    ReadPermission,
    RecordId,
    RecordLevelLocking,
    Relation,
    Rename,
    Reset,
    SecurityFiltering,
    SetAscending,
    SetAutoCalcFields,
    SetBaseLoadFields,
    SetCurrentKey,
    SetFilter,
    SetLoadFields,
    SetPosition,
    SetRange,
    SetRecFilter,
    SetView,
    TableCaption,
    TableName,
    TestField,
    TransferFields,
    Truncate,
    Validate,
    WritePermission,
}

impl RecordOp {
    /// Whether the method writes the filters of the record it is called on (`SetRange`, `SetFilter`, `SetRecFilter`, `Reset`,
    /// `SetView`, `CopyFilters`, `FilterGroup`, `Copy`, `Clear`): al-vm `record_op` bumps `RecordState::filter_generation` of it. A
    /// `CopyFilter` writes its target argument, not the receiver, and bumps that one.
    pub fn writes_filters(self) -> bool {
        matches!(
            self,
            RecordOp::SetRange
                | RecordOp::SetFilter
                | RecordOp::Reset
                | RecordOp::SetView
                | RecordOp::SetRecFilter
                | RecordOp::CopyFilters
                | RecordOp::FilterGroup
                | RecordOp::Copy
                | RecordOp::Clear
        )
    }

    /// Whether the method, called with `args` arguments, writes the key or direction of the record it is called on
    /// (`Ascending()` only reads): al-vm `record_op` notes it on `RecordState::filter_generation`.
    pub fn writes_order(self, args: usize) -> bool {
        match self {
            RecordOp::SetCurrentKey
            | RecordOp::SetAscending
            | RecordOp::Reset
            | RecordOp::SetView
            | RecordOp::Copy
            | RecordOp::Clear => true,
            RecordOp::Ascending => args > 0,
            _ => false,
        }
    }

    pub const ALL: [RecordOp; 81] = [
        RecordOp::AddLink,
        RecordOp::AddLoadFields,
        RecordOp::AreFieldsLoaded,
        RecordOp::Ascending,
        RecordOp::CalcFields,
        RecordOp::CalcSums,
        RecordOp::ChangeCompany,
        RecordOp::Clear,
        RecordOp::ClearMarks,
        RecordOp::Consistent,
        RecordOp::Copy,
        RecordOp::CopyFilter,
        RecordOp::CopyFilters,
        RecordOp::CopyLinks,
        RecordOp::Count,
        RecordOp::CountApprox,
        RecordOp::CurrentCompany,
        RecordOp::CurrentKey,
        RecordOp::Delete,
        RecordOp::DeleteAll,
        RecordOp::DeleteLink,
        RecordOp::DeleteLinks,
        RecordOp::FieldActive,
        RecordOp::FieldCaption,
        RecordOp::FieldError,
        RecordOp::FieldName,
        RecordOp::FieldNo,
        RecordOp::FilterGroup,
        RecordOp::Find,
        RecordOp::FindFirst,
        RecordOp::FindLast,
        RecordOp::FindSet,
        RecordOp::Get,
        RecordOp::GetAscending,
        RecordOp::GetBySystemId,
        RecordOp::GetFilter,
        RecordOp::GetFilters,
        RecordOp::GetPosition,
        RecordOp::GetRangeMax,
        RecordOp::GetRangeMin,
        RecordOp::GetView,
        RecordOp::HasFilter,
        RecordOp::HasLinks,
        RecordOp::Init,
        RecordOp::Insert,
        RecordOp::IsDirty,
        RecordOp::IsEmpty,
        RecordOp::IsTemporary,
        RecordOp::LoadFields,
        RecordOp::LockTable,
        RecordOp::Mark,
        RecordOp::MarkedOnly,
        RecordOp::Modify,
        RecordOp::ModifyAll,
        RecordOp::Next,
        RecordOp::ReadConsistency,
        RecordOp::ReadIsolation,
        RecordOp::ReadPermission,
        RecordOp::RecordId,
        RecordOp::RecordLevelLocking,
        RecordOp::Relation,
        RecordOp::Rename,
        RecordOp::Reset,
        RecordOp::SecurityFiltering,
        RecordOp::SetAscending,
        RecordOp::SetAutoCalcFields,
        RecordOp::SetBaseLoadFields,
        RecordOp::SetCurrentKey,
        RecordOp::SetFilter,
        RecordOp::SetLoadFields,
        RecordOp::SetPosition,
        RecordOp::SetRange,
        RecordOp::SetRecFilter,
        RecordOp::SetView,
        RecordOp::TableCaption,
        RecordOp::TableName,
        RecordOp::TestField,
        RecordOp::TransferFields,
        RecordOp::Truncate,
        RecordOp::Validate,
        RecordOp::WritePermission,
    ];

    /// The operation writes rows of the table (the impact index's "table written", ADR-043 section 2.2).
    pub fn writes(self) -> bool {
        matches!(
            self,
            RecordOp::Insert
                | RecordOp::Modify
                | RecordOp::ModifyAll
                | RecordOp::Delete
                | RecordOp::DeleteAll
                | RecordOp::Rename
                | RecordOp::Truncate
        )
    }

    pub fn name(self) -> &'static str {
        match self {
            RecordOp::AddLink => "AddLink",
            RecordOp::AddLoadFields => "AddLoadFields",
            RecordOp::AreFieldsLoaded => "AreFieldsLoaded",
            RecordOp::Ascending => "Ascending",
            RecordOp::CalcFields => "CalcFields",
            RecordOp::CalcSums => "CalcSums",
            RecordOp::ChangeCompany => "ChangeCompany",
            RecordOp::Clear => "Clear",
            RecordOp::ClearMarks => "ClearMarks",
            RecordOp::Consistent => "Consistent",
            RecordOp::Copy => "Copy",
            RecordOp::CopyFilter => "CopyFilter",
            RecordOp::CopyFilters => "CopyFilters",
            RecordOp::CopyLinks => "CopyLinks",
            RecordOp::Count => "Count",
            RecordOp::CountApprox => "CountApprox",
            RecordOp::CurrentCompany => "CurrentCompany",
            RecordOp::CurrentKey => "CurrentKey",
            RecordOp::Delete => "Delete",
            RecordOp::DeleteAll => "DeleteAll",
            RecordOp::DeleteLink => "DeleteLink",
            RecordOp::DeleteLinks => "DeleteLinks",
            RecordOp::FieldActive => "FieldActive",
            RecordOp::FieldCaption => "FieldCaption",
            RecordOp::FieldError => "FieldError",
            RecordOp::FieldName => "FieldName",
            RecordOp::FieldNo => "FieldNo",
            RecordOp::FilterGroup => "FilterGroup",
            RecordOp::Find => "Find",
            RecordOp::FindFirst => "FindFirst",
            RecordOp::FindLast => "FindLast",
            RecordOp::FindSet => "FindSet",
            RecordOp::Get => "Get",
            RecordOp::GetAscending => "GetAscending",
            RecordOp::GetBySystemId => "GetBySystemId",
            RecordOp::GetFilter => "GetFilter",
            RecordOp::GetFilters => "GetFilters",
            RecordOp::GetPosition => "GetPosition",
            RecordOp::GetRangeMax => "GetRangeMax",
            RecordOp::GetRangeMin => "GetRangeMin",
            RecordOp::GetView => "GetView",
            RecordOp::HasFilter => "HasFilter",
            RecordOp::HasLinks => "HasLinks",
            RecordOp::Init => "Init",
            RecordOp::Insert => "Insert",
            RecordOp::IsEmpty => "IsEmpty",
            RecordOp::IsDirty => "IsDirty",
            RecordOp::IsTemporary => "IsTemporary",
            RecordOp::LoadFields => "LoadFields",
            RecordOp::LockTable => "LockTable",
            RecordOp::Mark => "Mark",
            RecordOp::MarkedOnly => "MarkedOnly",
            RecordOp::Modify => "Modify",
            RecordOp::ModifyAll => "ModifyAll",
            RecordOp::Next => "Next",
            RecordOp::ReadConsistency => "ReadConsistency",
            RecordOp::ReadIsolation => "ReadIsolation",
            RecordOp::ReadPermission => "ReadPermission",
            RecordOp::RecordId => "RecordId",
            RecordOp::RecordLevelLocking => "RecordLevelLocking",
            RecordOp::Relation => "Relation",
            RecordOp::Rename => "Rename",
            RecordOp::Reset => "Reset",
            RecordOp::SecurityFiltering => "SecurityFiltering",
            RecordOp::SetAscending => "SetAscending",
            RecordOp::SetAutoCalcFields => "SetAutoCalcFields",
            RecordOp::SetBaseLoadFields => "SetBaseLoadFields",
            RecordOp::SetCurrentKey => "SetCurrentKey",
            RecordOp::SetFilter => "SetFilter",
            RecordOp::SetLoadFields => "SetLoadFields",
            RecordOp::SetPosition => "SetPosition",
            RecordOp::SetRange => "SetRange",
            RecordOp::SetRecFilter => "SetRecFilter",
            RecordOp::SetView => "SetView",
            RecordOp::TableCaption => "TableCaption",
            RecordOp::TableName => "TableName",
            RecordOp::TestField => "TestField",
            RecordOp::TransferFields => "TransferFields",
            RecordOp::Truncate => "Truncate",
            RecordOp::Validate => "Validate",
            RecordOp::WritePermission => "WritePermission",
        }
    }

    /// The method with this AL spelling, if the VM has it.
    pub fn from_name(name: &str) -> Option<RecordOp> {
        RecordOp::ALL.into_iter().find(|o| o.name() == name)
    }
}

impl std::fmt::Display for RecordOp {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str(self.name())
    }
}

/// The record methods a record variable ran, noted by al-vm `record_op_gated` as each one returns (every record method AL
/// code calls on the variable, and every one the platform calls on it, passes there). Read only by al-vm
/// `consistent_marks/set_site.rs`: the cells of corpus PR 1709 measure a variable that ran no method but `Consistent`, or
/// `Init` and `Insert` before it, and a lift that is the variable's next method after its set (a method after a variable's
/// `Consistent` is noted by `note_method_after_consistent` there).
///
/// Every copy of the record state keeps it. It is not the record's content: the state comparisons leave it out of the view
/// they compare (al-vm `state_render.rs` and `state_stamp.rs`), and al-vm `run_restore.rs`, which writes a saved copy back
/// into the same variable, keeps the live one.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub struct MethodTrail {
    /// Every record method the variable ran, `Consistent` included.
    pub calls: u32,
    /// How many of them were not `Consistent`.
    others: u32,
    /// The first four of those, in order.
    first: [Option<RecordOp>; 4],
}

impl MethodTrail {
    /// The variable ran `m`.
    pub fn note(&mut self, m: RecordOp) {
        self.calls = self.calls.saturating_add(1);
        if m == RecordOp::Consistent {
            return;
        }
        if let Some(slot) = self.first.get_mut(self.others as usize) {
            *slot = Some(m);
        }
        self.others = self.others.saturating_add(1);
    }

    /// Whether the methods other than `Consistent` the variable ran are exactly `ops`, in that order (at most four).
    pub fn others_are(&self, ops: &[RecordOp]) -> bool {
        ops.len() <= self.first.len()
            && self.others as usize == ops.len()
            && self.first.iter().zip(ops).all(|(f, o)| *f == Some(*o))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn method_trail_keeps_the_methods_other_than_consistent() {
        let mut t = MethodTrail::default();
        assert!(t.others_are(&[]));
        t.note(RecordOp::Consistent);
        assert!(t.others_are(&[]) && t.calls == 1);
        t.note(RecordOp::Init);
        t.note(RecordOp::Insert);
        assert!(t.others_are(&[RecordOp::Init, RecordOp::Insert]) && !t.others_are(&[RecordOp::Init]));
        t.note(RecordOp::Rename);
        assert!(!t.others_are(&[RecordOp::Init, RecordOp::Insert]) && t.calls == 4);
        let mut u = MethodTrail::default();
        u.note(RecordOp::Insert);
        u.note(RecordOp::Init);
        assert!(!u.others_are(&[RecordOp::Init, RecordOp::Insert]));
        assert_eq!(u.clone(), u);
    }

    #[test]
    fn names_round_trip_and_are_unique() {
        for op in RecordOp::ALL {
            assert_eq!(RecordOp::from_name(op.name()), Some(op));
            assert_eq!(op.to_string(), op.name());
        }
        let mut names: Vec<&str> = RecordOp::ALL.iter().map(|o| o.name()).collect();
        names.sort_unstable();
        names.dedup();
        assert_eq!(names.len(), RecordOp::ALL.len());
        assert_eq!(RecordOp::from_name("NoSuchMethod"), None);
    }
}
