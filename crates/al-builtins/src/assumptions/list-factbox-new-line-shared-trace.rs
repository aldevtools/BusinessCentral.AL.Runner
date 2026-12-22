ListFactboxNewLineSharedTrace => {
    id: "list-factbox-new-line-shared-trace",
    assumed: "The list host with a FactBox part around the new line (al-vm pages/list_factbox_new_line.rs, the pages of ListHostFactBoxNewLine.al) answers as it does with the private text log when the log procedure its pages call is the Add of the shared trace codeunit (SHTrace.Codeunit.al, codeunit \"SH Trace\"): a SingleInstance codeunit whose Add of one Text parameter appends the line to a List of Text and, when a Boolean global is on, inserts a row into its own entry table; the entry table declared as the trace declares it (an AutoIncrement Integer key field and a Text[250] field the Add assigns, cut to 250), a table none of the pages read and with no trigger and no subscriber; every write of the Boolean is the constant false or a setter (a procedure of one by-value Boolean parameter, without attribute, whose only statement assigns the parameter to the global) that every call in the program, direct or through an interface, passes the constant false (no pinned case calls WriteTable(true)). Every other log procedure, and a program with any other write of the Boolean, keeps the earlier answer.",
    tests: "No Microsoft test is known to read it. The corpus cases of codeunit 97054 \"LT FB Tests\" in corpus PR 2278 (LTFBLog.Codeunit.al:136 at corpus b9d177abd, merged on corpus master, not yet in the pin): the same asserts as at the private log.",
    probe: "Corpus PR 2278 (merged on corpus master, not yet in the pin), tests/al-language/objects/page/properties/subpagelink/LTFBLog.Codeunit.al, codeunit 97054 \"LT FB Tests\", every test whose pages log through the shared trace. No case turns the trace's Boolean on (WriteTable(true)): the shared trace with it on is a shape no probe measures.",
    awaiting: Awaiting {
        issues: &[11008],
        cases: &[r#"corpus-pr2278:"LT FB Tests""#, r#"corpus-pr2278:"SH Trace""#],
        since: "2026-12-20",
    },
}
