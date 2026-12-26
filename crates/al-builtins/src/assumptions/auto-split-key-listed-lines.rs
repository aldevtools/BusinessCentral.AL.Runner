AutoSplitKeyListedLines => {
    id: "auto-split-key-listed-lines",
    assumed: "AutoSplitKey numbers a new line from the lines the client lists: the rows as the page last read them, in the order of the page, and the blank lines there. When the line gets its first value, line `place` of `blanks` consecutive blank ones between the listed rows `lower` and `upper` gets lower + place * min(10000, (upper - lower) div (blanks + 1)); below the last row lower + place * 10000, on an empty list place * 10000. A BigInteger key has no Integer limit, a Decimal key keeps the fraction. A number a stored row has, listed or not, goes half way to the next stored row; in primary key order a line below the last listed row, or one without a free number there, goes 10000 below the last stored row instead. Previous() from an untouched blank line between two rows goes to the line above it, Next() from a row to the blank line right below it, and the blank lines stay. Any other move, SetFilter, a host that moved and an action read the rows again; GoToKey and GoToRecord do not, so a line saved with a typed key stays where it was typed. After an action an untouched blank line is the one below the last row; on a Worksheet whose action stored the first rows New() starts the line after that blank one. Without room for the line, also where another order lists a lower number below it, New() raises, and the page then stands on the row below, or on the last one; In primary key order, Last() raises where 10000 after the last row passes the Integer limit. Two facts are measured and have no known reason: Delete of one row on an Integer key, by a Record or a RecordRef, takes the row out of the number, but RecordRef.Delete on a BigInteger key keeps it there; and DeleteAll keeps the rows in the number on every key. Marked where the listed rows, the blank lines or a taken number give another number than the rows stored at the insert, where a page in another order is a List page, or the part of a Card, that the test opened with OpenEdit and is not the pinned scenario (any other page in another order is refused at the insert, as before), and where the test uses the page after New() raised.",
    tests: "No Microsoft test: al-runner issues 11855, 11463 and 8344.",
    probe: "Corpus PR 2824 (open, branch probe-autosplitkey-numbering), tests/al-language/objects/page/properties/autosplitkey: blank lines in a row, other orders, Integer, BigInteger and Decimal keys, a two-field key, taken numbers, rows stored or deleted while the line is blank, New() and Last() without room and the row the page stands on after it, a line with a typed key followed by a move, SetFilter, an action or a host move, a Worksheet whose action stores rows. Measured on the 28 series, minor 5; the other versions come from the run of that pull request.",
    awaiting: Awaiting {
        issues: &[8344, 11463, 11855],
        cases: &[
            r#"corpus-pr2824:"ASN Numbering List""#,
            r#"corpus-pr2824:"ASN Numbering Card Part""#,
            r#"corpus-pr2824:"ASN Numbering Two Key List""#,
            r#"corpus-pr2824:"ASN Numbering Raising New""#,
            r#"corpus-pr2824:"ASN Numbering Other Order""#,
            r#"corpus-pr2824:"ASN Numbering Key Type""#,
            r#"corpus-pr2824:"ASN Numbering Saved Line""#,
            r#"corpus-pr2824:"ASN Numbering Rec Untouched""#,
            r#"corpus-pr2824:"ASN Numbering Temporary""#,
            r#"corpus-pr2824:"ASN Numbering Deleted Row""#,
        ],
        since: "2026-12-25",
    },
}
