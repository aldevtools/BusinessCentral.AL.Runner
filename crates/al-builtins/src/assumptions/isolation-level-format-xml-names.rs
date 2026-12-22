IsolationLevelFormatXmlNames => {
    id: "isolation-level-format-xml-names",
    assumed: "`Format(Value, 0, 9)` of a value whose declared type is IsolationLevel (a literal, a variable, `Record.ReadIsolation`, `RecordRef.ReadIsolation`, given as the first argument of `Format` itself), ReadCommitted, RepeatableRead or UpdLock, gives the member name: `ReadCommitted`, `RepeatableRead`, `UpdLock` (al-builtins `format::isolation_level_text`, gated on `sysenum::is_declared_isolation_level`). An Option with the same members, a return value or an array element of type IsolationLevel, and an IsolationLevel value read through a Variant or a format string, keep main's answer, unflagged. Only major 28 is measured; on majors 27 and 29 the answer is main's, now flagged. Runs only with Length 0. A Length other than 0 keeps main's answer, unflagged; format 9 of Default and ReadUncommitted and format 2 of every value are pinned (corpus:\"LT AX Format Option\"/IsolationLevel_Format, corpus:\"LT PnA PlatformOptions\"/IsolationLevel_Members).",
    tests: "No Microsoft test. An outside reporter's own run on a server of major 28 (minor 4): `Format(Row.ReadIsolation, 0, 9)` after `Row.ReadIsolation := IsolationLevel::ReadCommitted`, `RepeatableRead` or `UpdLock` answers the member name (al-runner issue 9685).",
    probe: "Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/1705 (open), format-evaluate/IsolationLevelFormatMatrix.al, codeunit 57561: every IsolationLevel value under Format without a number and 0, 1, 2 and 9, from a literal, a variable, Record.ReadIsolation and RecordRef.ReadIsolation (Literal, Variable, RecordReadIsolation, RecordRefReadIsolation), with Length 5, -20 and 20 (WithLength), and Evaluate back (EvaluateBack).",
    awaiting: Awaiting {
        issues: &[9685],
        cases: &[r#"corpus-pr1705:"FE Iso Format Matrix""#],
        since: "2026-11-29",
    },
}
