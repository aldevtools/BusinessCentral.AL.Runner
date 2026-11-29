RelationFieldNoKeyShapes => {
    id: "relation-field-no-key-shapes",
    assumed: "Field.RelationFieldNo is 0 (RelationTableNo the target table) for a TableRelation that names a table and no field, in these shapes only, each with no where, the target table of the source's app, and every other fact of the pinned no-field shapes (one unconditional arm, a Normal field the table itself declares, default ObsoleteState, Enabled and TestTableRelation, two different tables of TableType Normal), and NotBlank only where named: in a source table whose primary key is (Integer, Code[20]), a field outside that key, of type Code[20] onto a target keyed by (Code[20], Text[30]), (Integer, Code[20]) or (Code[20], Integer), or of type Integer onto one keyed by (Integer, Code[20]) or (Code[20], Integer) (corpus PR 1546, FieldRelationFieldNo.al:393-447), and the Code[20] second field of that key, onto a target keyed by one Code[20] field (:382); in a source table whose primary key is (Code[20], Integer), the Code[20] first field of that key, without or with NotBlank = true, onto a target keyed by one Code[20] field (corpus PR 1688, FieldTable_NoField_SourceFirstOfCodeIntegerKey, FieldTable_NoField_SourceFirstOfCodeIntegerKeyNotBlank), and the Integer second field of that key, onto a target keyed by one Integer field (FieldTable_NoField_SourceSecondOfCodeIntegerKey); a Code[20] field that is its table's whole primary key, onto a target keyed by one Code[20] field (FieldTable_NoField_SourceIsWholeCodeKey). Beyond the pinned shapes of `no_field_measured`, refused, as not measured: every other length (a Code[10] or Code[30] source, a Code[10] or Text[50] key field), every other source type (Text, BigInteger, ...), a key of three or more fields, a where on a two-field key, NotBlank = true in any other of these shapes, a field inside its own key in any other shape (of a (Code[20], Code[20]) or three-field key, an Integer whole key, or onto a two-field key), and a source table keyed otherwise.",
    tests: "No Microsoft test is the evidence. An outside report: al-runner issue 8592 (a Code field related to a table keyed by an Integer and a Code field, and \"No. Series Line\".\"Series Code\", the NotBlank first field of its (Code[20], Integer) key, read by the tests of Microsoft's Master Data Management test app), with the reporter's own measurement on a local Business Central.",
    probe: "Corpus PR 1546 (merged 2026-11-25, not yet pinned), tests/al-language/metadata/platform-tables/FieldRelationFieldNo.al:371-449 (codeunit 75930; tables :516-591), measured on a local Business Central and on every supported major by the corpus CI. Open corpus PR 1688, the same file at a05f12d6, the five tests at the end of codeunit 75930 (:485-534; tables 75932-75934, :652-701), measured on a local Business Central and alike on every supported major in its CI.",
    awaiting: Awaiting {
        issues: &[8592],
        files: &[
            "tests/al-language/metadata/platform-tables/FieldRelationFieldNo.al::FieldTable_NoField_SourceInsideOwnPrimaryKey",
            "tests/al-language/metadata/platform-tables/FieldRelationFieldNo.al::FieldTable_NoField_CodeToCodeTextKey",
            "tests/al-language/metadata/platform-tables/FieldRelationFieldNo.al::FieldTable_NoField_IntegerToIntegerCodeKey",
            "tests/al-language/metadata/platform-tables/FieldRelationFieldNo.al::FieldTable_NoField_CodeToIntegerCodeKey",
            "tests/al-language/metadata/platform-tables/FieldRelationFieldNo.al::FieldTable_NoField_CodeToCodeIntegerKey",
            "tests/al-language/metadata/platform-tables/FieldRelationFieldNo.al::FieldTable_NoField_IntegerToCodeIntegerKey",
            "tests/al-language/metadata/platform-tables/FieldRelationFieldNo.al::FieldTable_NoField_SourceFirstOfCodeIntegerKey",
            "tests/al-language/metadata/platform-tables/FieldRelationFieldNo.al::FieldTable_NoField_SourceFirstOfCodeIntegerKeyNotBlank",
            "tests/al-language/metadata/platform-tables/FieldRelationFieldNo.al::FieldTable_NoField_SourceSecondOfCodeIntegerKey",
            "tests/al-language/metadata/platform-tables/FieldRelationFieldNo.al::FieldTable_NoField_SourceIsWholeCodeKey",
        ],
        since: "2026-11-27",
    },
}
