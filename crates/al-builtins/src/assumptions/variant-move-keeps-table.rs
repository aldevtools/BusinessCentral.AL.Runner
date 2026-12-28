VariantMoveKeepsTable => {
    id: "variant-move-keeps-table",
    assumed: "A Variant that takes a temporary record from another Variant holds a record of its own over the same temporary table (al-vm variant_copy.rs). Sources: a Variant local, global, array element, by-value or var parameter, the result of a procedure or interface method that returns a Variant, and a ternary of these. Targets: a Variant local, global, array element, by-value or var parameter and named return value; the value a var Variant parameter hands back to the caller's Variant moves the same way. A row written through one holder shows through the other; Clear of one holder keeps the rows. Filters of every filter group, the filter group, key, sort order, marks, position and ReadIsolation go along, and each holder changes its own afterwards. It is the same in every kind of object. Flagged is a read or a write of the rows through the record that was moved, not the move alone. A Blob field of the moved record keeps the rules of a by-value copy.",
    tests: "None: no Microsoft test run on BC for these moves here.",
    probe: "The probe app tests/neighbors/variant-temp-record-moves, run on a local BC of the 28 series: 51 tests, one per source, target, holder and record state. The moves in a test codeunit that corpus:\"LT VFV Tests\" has are pinned and not flagged.",
    awaiting: Awaiting {
        issues: &[12399],
        cases: &[],
        since: "2026-12-28",
    },
}
