VariantMoveKeepsTable => {
    id: "variant-move-keeps-table",
    assumed: "Which temporary table a Variant holds after it takes a temporary record (the table in the header of al-vm variant_copy.rs). (1) A Variant that is assigned a record variable holds an empty table of its own and is called \"assigned\". (2) A record variable that goes into a Variant parameter of a procedure or event, or into a Variant result, gives its own table; that Variant is not \"assigned\", also when the variable is a var Record parameter bound to an \"assigned\" Variant. (3) A Variant that is not \"assigned\" gives its own table to the Variant that takes the record from it. (4) An \"assigned\" Variant gives a new empty table, and the taker is \"assigned\" too. (5) A var Variant parameter, and what it hands back to the caller's Variant, has the same content. Takers in (3) and (4): an assignment to a Variant local, global, array element, parameter or named return value; a by-value Variant parameter of a procedure or event; a Variant result; an array of Variant passed by value; CopyArray. Sources: a Variant local, global, array element or parameter, the result of a procedure or interface method, a protected Variant variable of the base page or base table in an extension, and a ternary with a Variant in one arm or both (a record variable of the other arm gives its own table when that arm is taken). Over one table a row written through one holder shows through the other, and Clear of one holder keeps the rows. Filters of every filter group, the filter group, key, sort order, marks, position and ReadIsolation go along, and each holder changes its own afterwards. It is the same in every kind of object. Flagged is a use of the rows through a record taken by (3), or by (4) from an \"assigned\" Variant whose table was written to before; for (4) from a table nobody wrote to, an Insert into either table. After a flagged write every later use of the table is flagged, through whichever record and in a later test too. The move alone is not flagged. A Blob field of the moved record keeps the rules of a by-value copy.",
    tests: "None: no Microsoft test run on BC for these moves here.",
    probe: "Corpus PR 3030 (open), tests/al-language/datatypes/variant/data-type/: LTVTMMoveTests, LTVTMStateTests, LTVTMArrayTests, LTVTMAssignedTests and LTVTMBaseTests. The same cells ran before as the probe app tests/neighbors/variant-temp-record-moves on a local BC of the 28 series: 107 tests, one per source, target, holder and record state. The moves in a test codeunit that corpus:\"LT VFV Tests\" has are pinned and not flagged.",
    awaiting: Awaiting {
        issues: &[12399],
        cases: &[
            r#"corpus-pr3030:"LT VTM Move Tests""#,
            r#"corpus-pr3030:"LT VTM State Tests""#,
            r#"corpus-pr3030:"LT VTM Array Tests""#,
            r#"corpus-pr3030:"LT VTM Assigned Tests""#,
            r#"corpus-pr3030:"LT VTM Base Tests""#,
        ],
        since: "2026-12-28",
    },
}
