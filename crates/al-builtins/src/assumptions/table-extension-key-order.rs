TableExtensionKeyOrder => {
    id: "table-extension-key-order",
    assumed: "The keys that the table extensions of one app add to a table come in the order of the extensions' source paths, compared byte by byte as the compiled package stores them and then upper-cased, with `/` between folders: every non-ASCII character and space # % ^ ` { } is percent-encoded from its UTF-8 bytes, letters, digits and ! $ & ' ( ) + , - ; = @ [ ] _ ~ . stay (not by object id, object name, Unicode order or linguistic order); no other character is encoded here (\" * : < > ? | and control characters are not measured; Windows cannot name a file with them); two extensions in one file come in the order they are written. In a table without a keys section the added primary key on the first field comes first, before every extension's key, and an extension's Removed key has its Key row after it. RecordRef.KeyIndex and the Key virtual table follow that order; a Removed key takes its place in it in the Key table, and counts in the number that the CurrentKeyIndex error of a disabled key names. The number RecordRef.CurrentKeyIndex() reads on a current declared key (removed-key-current-key-index) is flagged only when it differs between this order and the order of the extension objects.",
    tests: "No Microsoft test. Standalone apps on a local BC of the 28 series, minor 5: two and three extensions in different files (path against object id and name order, letter case, `_`, `-`, `.`, space, digits, a folder against a file, and non-ASCII names: ä against z, é against f, ß against t and st, Äb against äa, a folder ö/ against z, Д against б, ı against z, U+FF21 against U+1D400, each with the files created in both orders; pairs that differ at a space, # % ^ ` { against letters, $ ! - _ and ä), and tables without a keys section with an extension that declares a live key and then a Removed one, only a live key, only a Removed key, a Removed key and then a live one, and no extension. Standalone app on local BC of the 27 series, minor 5, the 28 series, minor 5, and the 29 series, minor 0: two extensions whose path order differs from their object order, where the first by path declares only a Removed key and the other a live, a Removed or a disabled key (Key rows, KeyIndex, and the number in the CurrentKeyIndex error of the disabled one). Standalone app on a local BC of the 28 series, minor 5, and the 29 series, minor 0: the number read on the table's own keys and on the extensions' keys with two extensions of one app in both path orders, one of them declaring only Removed keys. Not measured: three or more extensions of which more than one declares Removed keys, extensions of several apps.",
    probe: "Corpus PRs 2486 (merged, not yet pinned), 2575 (open) and 2972 (open).",
    awaiting: Awaiting {
        issues: &[10802],
        cases: &[
            r#"corpus-pr2486:"LT RKR Removed Key Rows"/TableWithoutKeys_ExtensionKeysFollowThePrimaryKey"#,
            r#"corpus-pr2486:"LT RKR Removed Key Rows"/ExtensionsInTwoFiles_KeysComeInPathOrder"#,
            r#"corpus-pr2575:"LT KEO Encoded Path Order""#,
            r#"corpus-pr2575:"LT KEO No Keys Readers""#,
            r#"corpus-pr2575:"LT KEO Removed Order""#,
            r#"corpus-pr2972:"LT CKR Next Key Row""#,
        ],
        since: "2026-12-23",
    },
}
