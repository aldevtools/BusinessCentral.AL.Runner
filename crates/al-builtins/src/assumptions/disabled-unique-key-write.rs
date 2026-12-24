DisabledUniqueKeyWrite => {
    id: "disabled-unique-key-write",
    assumed: "A key with `Unique = true` and `Enabled = false` refuses no duplicate on stored rows: an Insert or Modify that repeats the key's value in another row succeeds, its result is true, and the duplicate is stored. This holds for a secondary key of one Code field that has exactly those two properties and that the table itself declares, a non-blank value, a stored record of a table with a Blob field and no AutoIncrement field, and the Insert or Modify statement of AL code on a Record variable without the trigger (Insert(), Modify(), its result used or not). A temporary record still refuses the duplicate, as for an enabled key (the runner already does). Every other write keeps refusing: Rename, RecordRef, Insert(true) and Modify(true), ModifyAll, a key of two fields, a blank value, a table without a Blob field or with an AutoIncrement field.",
    tests: "No Microsoft test. Corpus PR 2226 (tests/al-language/record/crud/DisabledUniqueKeyWrites.al, codeunit 73673 LT DKU Disabled Unique Key, CI run 49148109158, the three majors of the corpus CI identical): DisabledKey_Insert_Stored and DisabledKey_Modify_Stored store the duplicate; DisabledKey_Insert_Temporary and DisabledKey_Modify_Temporary and the three EnabledKey tests refuse it. The reporter of al-runner issue 10796 measured the same. A standalone app on a local BC of the 28 series, minor 5: BC stores the duplicate also when the same value is written again after a row repeats it, and on a table with triggers and a database event subscriber; the runner answers those writes the same way.",
    probe: "Corpus PR 2226 for the shapes above. Not measured: a table without a Blob field (a buffered Insert), Rename, Insert(true) and Modify(true), ModifyAll, a key with two fields, a duplicate stored before the key was disabled, a blank value. A unique key in a table extension does not compile (AL0404).",
    awaiting: Awaiting {
        issues: &[10796],
        cases: &[r#"corpus-pr2226:"LT DKU Disabled Unique Key""#],
        since: "2026-12-13",
    },
}
