EvaluateFormatOneTwo => {
    id: "evaluate-format-one-two",
    assumed: "`Evaluate` with the format number 1 or 2 under GlobalLanguage 1033, where no other citation gives the number (al-builtins `evaluate/format_number.rs`): into an Integer, BigInteger, Decimal, Boolean, Time, DateTime, Enum, DateFormula, Guid, Char, Byte or RecordId, or an Option variable of an app's own members, the call reads as with format number 0: the same return value, variable and statement error; a text refused with 0 is refused; the text `Name` into a RecordId is refused (0 answers it wrongly). Into a Date or DateTime local variable or parameter that includes the short US date texts `evaluate/short_us_date.rs` reads with 0 (a Date text without a time stays on the default reader). Into a Duration the texts `Name`, `1:30`, `P1DT2H3M4.005S` and `-P0DT0H1M1.0S` are rejected by the format numbers 0, 1 and 2, and `1 0 2 3 3 5 4 7 5 9` and `-1 4 1 6` by 0 and 1. Else into a Duration (al-builtins `evaluate/duration.rs`) a text that is not a plain unsigned whole number: format 1 reads as 0; format 2 reads a plain number (hours) and the empty text as 0 does, the text of `Format(Duration, 0, 2)` (pairs of a value and a unit code, the code twice the rank of day, hour, minute, second, millisecond, plus one for a value that is not 1, larger unit first, one leading `-` for a negative value), rejects `1,5` and the word texts 0 reads, and refuses every other text. A FieldRef, an Option field with an OptionCaption, a platform option type, another language and the other format numbers keep their readings or refuse.",
    tests: "No Microsoft test. Al-runner issue 12491 (an outside reporter).",
    probe: "Corpus PR 3064 (open), tests/al-language/datatypes/system/evaluate/EvalFormatNumbers.al, codeunit \"Eval Format Numbers\"; a standalone app on a local BC (the unit codes of `Format(Duration, 0, 2)` for days, hours, minutes, seconds and milliseconds, singular and plural, negative, and `Evaluate` of each with format number 2).",
    awaiting: Awaiting {
        issues: &[12491],
        cases: &[r#"corpus-pr3064:"Eval Format Numbers""#],
        since: "2026-12-29",
    },
}
