RecordRefFieldIndexOrder => {
    id: "recordref-field-index-order",
    assumed: "RecordRef.FieldIndex(n) on a table of an app lists the fields of the primary key first, in the order of the key, then the other normal fields of the table in the order they are declared, then the fields that table extensions add, then the FlowFilters and then the FlowFields. The same for a database record, a temporary one and a RecordRef by GetTable; a secondary key, clustered or not, changes nothing. Marked when this rule gives another field at the index that is read than the order normal fields, FlowFilters, FlowFields, each by number; where both give the same field, and for FieldCount, nothing is assumed. Several fields of table extensions, several FlowFilters and several FlowFields stay in the order of their numbers, also when they are declared in another one: no cell has that. A platform table keeps its own pinned order (al-vm refs.rs `field_order`).",
    tests: "Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2321 (open, not yet pinned), recordref-fieldref/recordref/FieldIndexKeyOrder.al, measured by that PR's CI on 27.5, 28.5 and 29.0, the same on the three: Order_KeyLast, Order_KeyLastTemporary and Order_KeyLastGetTable (key 3 of fields 1 to 3, an extension field 59266: 3, 1, 2, 59266), Order_TwoKeys (key 4, 2: 4, 2, 1, 3), Order_DeclaredOrder (declared 5, 1, 3, 2, key 3: 3, 5, 1, 2), Order_FlowFields (a FlowFilter 2, a FlowField 3, key 4: 4, 1, 5, 2, 3), Order_ClusteredSecond (2, 1, 3), Order_DateSecond (2, 1, 3, 4, 5) and the control Order_KeyFirst (1, 2, 3). Al-runner issue 10886.",
    probe: "Pin corpus PR 2321 with the next corpus bump. Still to measure: FlowFilters and FlowFields declared out of order, several fields of one table extension declared out of order, two table extensions, an extension field with a lower number than a field of the table.",
    awaiting: Awaiting {
        issues: &[10886],
        cases: &[r#"corpus-pr2321:"LT FIX Field Index Tests""#],
        since: "2026-12-16",
    },
}
