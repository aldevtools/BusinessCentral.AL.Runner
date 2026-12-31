EvaluateFormatOneTwo => {
    id: "evaluate-format-one-two",
    assumed: "`Evaluate` with the format number 1 or 2 under GlobalLanguage 1033, where no other citation gives the number (al-builtins `evaluate/format_number.rs`): into an Integer, BigInteger, Decimal, Boolean, Time, DateTime, Enum, DateFormula, Guid, Char, Byte or RecordId, an Option variable of the app's own members, TextEncoding or one of the measured platform option types, the call reads as with format number 0: the same return value, variable and statement error. Into a Date or DateTime local variable or parameter that includes the short US date texts `evaluate/short_us_date.rs` reads with 0 (a Date text without a time stays on the default reader). Into a RecordId a table name that no table has exactly picks the lowest table id whose name starts with the text. For the format numbers 0, 1, 2 and 9, the empty text into TextEncoding, TableConnectionType, ExecutionMode, IsolationLevel or ClientType is the first member, and a number past the members of TextEncoding is rejected (the statement form is refused). Into a Duration in an en-US session (al-builtins `evaluate/duration.rs`, `evaluate/duration_forms.rs`): the texts `Name`, `1:30`, `P1DT2H3M4.005S` and `-P0DT0H1M1.0S` are rejected by 0, 1 and 2. For 0 and 1, one signed number counts hours, two numbers count days and hours, three and more, a second sign, or a comma after the sign are rejected, and the word texts (also with a blank after the sign or a decimal number of days) read as measured. For 2, one number counts hours, a text of numbers is pairs of a value and a unit code (codes 0 and 1 day, 2 and 3 hour, 4 and 5 minute, 6 and 7 second, 8 and 9 millisecond, any order, a unit given twice or a blank around the text is rejected), word texts and `1,5` are rejected, and every other text is refused. In a report document in an en-US session whose trigger set `CurrReport.FormatRegion` to de-DE, a Decimal, Integer, Time or Boolean reads with 1 and 2 as with 0, and a Date or DateTime does where the region's reader of 0 reads the text; every other target or text there, and every other region shape, keeps its earlier answer. A FieldRef, an Option field with an OptionCaption, a platform option type outside the measured ones, another language and the other format numbers keep their readings or refuse.",
    tests: "No Microsoft test. Al-runner issue 12491 (an outside reporter).",
    probe: "Corpus PR 3064 (open), tests/al-language/datatypes/system/evaluate/: codeunit \"Eval Format Numbers\", codeunit \"Eval Format Region\", codeunit \"Eval Format Duration Texts\", codeunit \"Eval Format Option Types\" and codeunit \"Eval Format RecordId Names\"; a standalone app on a local BC (the unit codes of `Format(Duration, 0, 2)` for days, hours, minutes, seconds and milliseconds, singular and plural, negative, and `Evaluate` of each with format number 2).",
    awaiting: Awaiting {
        issues: &[12491],
        cases: &[
            r#"corpus-pr3064:"Eval Format Numbers""#,
            r#"corpus-pr3064:"Eval Format Region""#,
            r#"corpus-pr3064:"Eval Format Duration Texts""#,
            r#"corpus-pr3064:"Eval Format Option Types""#,
            r#"corpus-pr3064:"Eval Format RecordId Names""#,
        ],
        since: "2026-12-29",
    },
}
