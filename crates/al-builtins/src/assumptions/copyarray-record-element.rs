CopyArrayRecordElement => {
    id: "copyarray-record-element",
    assumed: "`CopyArray` between arrays declared of Record, temporary or not, copies into each destination element what `:=` between two record variables copies (al-vm `by_value.rs` `copyarray_elements`): the field values, so a later change of one side does not reach the other. The destination element keeps its own filters, current key, marks and temporary rows. An array, or a row, copied onto itself stays as it is, its filters and temporary rows included. A Record that a Variant element holds is copied as a by-value argument is: a later change of one side does not reach the other. The rows of a temporary one follow assumption variant-move-keeps-table.",
    tests: "No Microsoft test. Standalone probe apps on the 28 series, minor 5, and on the 27 and 29 series for marks, current key and filters.",
    probe: "Corpus PR 2672 (open), collections/array-result-element/ReturnedArraySourceSrc.al (\"COL RAX T Src 1\"). Corpus PR 2103 (merged, not pinned yet), tests/al-language/collections/array-reference-elements/: ArrayRecordFieldElements.al, ArrayRecordFilterElements.al and ArrayRecordTemporaryElements.al, CopyArray_Write (field values copied, filters not, temporary rows not). Corpus PR 2695 (open), tests/al-language/collections/array-result-element/ReturnedArrayByValueTypes.al: the mark, the current key, the destination's own filter and its own temporary rows.",
    awaiting: Awaiting {
        issues: &[9890],
        cases: &[r#"corpus-pr2103:"LRE RecordField Tests""#, r#"corpus-pr2103:"LRE RecordFilter Tests""#, r#"corpus-pr2103:"LRE RecordTemp Tests""#, r#"corpus-pr2695:"COL RABVT Tests""#, r#"corpus-pr2672:"COL RAX T Src 1""#],
        since: "2026-12-24",
    },
}
