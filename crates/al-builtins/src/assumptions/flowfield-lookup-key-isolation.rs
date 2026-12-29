FlowfieldLookupKeyIsolation => {
    id: "flowfield-lookup-key-isolation",
    assumed: "On a record that is not temporary, sorted by a key with one or more Lookup FlowFields of a Date, Code, Integer, Text, Decimal, Boolean or DateTime field (and otherwise stored fields), declared by the table or a table extension, in any place, outside a page background task: ReadIsolation at any level, set at any point, and LockTable() without an argument change no row, order or value read. Only what ReadIsolation reads back changes, by the rules of any record (level set; Default when none, after Reset and after LockTable; UpdLock after FindSet(true)). Next and Find go on after such a call that follows a read only on a Record variable, outside a page background task, when the read was FindFirst, FindSet, FindLast or Get, no Next and no write of the table or of a lookup source came between that read and the call, and the call is LockTable(), a read of ReadIsolation, or a set to UpdLock, ReadCommitted or ReadUncommitted. A write after the call is served as without the call (both steps measured, not together). Every other call after a read (on a RecordRef, after a Next, so from the second round of a loop, a set to RepeatableRead or Default, after another read) keeps the answer it had. Get, and Find without argument or with =, =>, =<, > or <, also run; under Code lookups all but =< are served by flowfield-lookup-key-order. Find runs only from the buffer of a measured read under the key whose key fields are not assigned since, or from a variable that no row and no other variable's fields went into and whose lookups are blank; after a read, Find('>'), Find('<') and Find('=<') do not run once the record's own table was written; after a write of a lookup source since the read, or the variable's own Modify that moved its row, Find runs only under Code lookups and only without argument or with = or =>. Find() and Find('=') on blank lookups that no measured read filled are refused when they would find a row. A temporary record, the Rec of a page, a page background task (except Get and Find under Code lookups other than =<), filters that leave one primary key, LockTable with arguments and a lookup of a Code field stored as a number are not part of this entry and keep the answer they had.",
    tests: "al-runner issue 7427.",
    probe: "Corpus PR 3013 (KeyLookupFlowFieldIsolation.al, KeyLookupFlowFieldIsolationCalls.al and KeyLookupFlowFieldLockAfterRead.al), measured on a local BC of the 28 series.",
    awaiting: Awaiting {
        issues: &[7427],
        cases: &[
            r#"corpus-pr3013:"RIF Read Tests""#,
            r#"corpus-pr3013:"RIF Call Order Tests""#,
            r#"corpus-pr3013:"RIF Matrix Tests""#,
            r#"corpus-pr3013:"RIF Lock After Read Tests""#,
        ],
        since: "2026-12-28",
    },
}
