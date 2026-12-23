TableExtensionKeyOrder => {
    id: "table-extension-key-order",
    assumed: "The keys that the table extensions of one app add to a table come in the order of the extensions' source paths, compared character by character after upper-casing, with `/` between folders (not by object id, object name or byte value); two extensions in one file come in the order they are written. In a table without a keys section the added primary key on the first field comes first, before every extension's key, and an extension's Removed key has its Key row after it. RecordRef.KeyIndex and the Key virtual table follow that order.",
    tests: "No Microsoft test. Standalone apps on a local BC of the 28 series, minor 5: two and three extensions in different files (path against object id and name order, letter case, `_`, `-`, `.`, space, digits, a folder against a file), and tables without a keys section with an extension that declares a live key and then a Removed one, only a live key, only a Removed key, a Removed key and then a live one, and no extension.",
    probe: "Corpus PR 2486. Not measured: non-ASCII characters in a path.",
    awaiting: Awaiting {
        issues: &[10802],
        cases: &[
            r#"corpus-pr2486:"LT RKR Removed Key Rows"/TableWithoutKeys_ExtensionKeysFollowThePrimaryKey"#,
            r#"corpus-pr2486:"LT RKR Removed Key Rows"/ExtensionsInTwoFiles_KeysComeInPathOrder"#,
        ],
        since: "2026-12-23",
    },
}
