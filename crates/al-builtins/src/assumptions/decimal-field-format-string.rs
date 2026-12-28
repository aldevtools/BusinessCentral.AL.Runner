DecimalFieldFormatString => {
    id: "decimal-field-format-string",
    assumed: "Format(Rec.Field, Length, FormatString) of a Decimal field that has places (DecimalPlaces, AutoFormatType 1 or 2 without an expression, or an AutoFormatExpression) is the text of the same call on a Decimal variable that holds the value rounded half away from zero to the field's most places, with three differences. (1) Every <Decimals> without a width and every <Standard Format,N> of 0, 1, 2, 3, 4 and 9 shows at least the field's fewest places; under 3 and 4 the zeros stand before the sign at the end. (2) A negative value that rounds to zero keeps its minus in <Sign>, <Sign,N> and in those standard formats, and in no other code. (3) <Decimals,N> keeps its own width, and a Length applies to the text that has the fewest places. A string that a Decimal variable rejects raises the variable's error, and a string that the runner refuses on a variable stays refused on the field. Marked: every string outside the corpus cases LT AT Precision Std Format 2 and LT R6901 Dec Field Format; a lone <Standard Format,0>, <Standard Format,1> or <Standard Format,9> with a Length or of a negative value that rounds to zero; <Standard Format,N> beside other codes or text where the fewest places or the minus change its text; on a field of AutoFormatType 2 without an expression a string outside LT AT Precision Std Format 2 only where the text is not the variable's. Outside this entry: a string with a <Precision,..> code and format numbers.",
    tests: "No Microsoft test: al-runner issue 12400 (the reporter's strings) and the corpus codeunit LT Dec Field Fmt Strings (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/datatypes/system/format/LTDecimalFieldFmtStrings.Codeunit.al.",
    probe: "Corpus PR 0 (PLACEHOLDER, not opened yet: branch probe-decimal-field-format-strings): codeunit \"LT Dec Field Fmt Strings\".",
    awaiting: Awaiting {
        issues: &[12400],
        cases: &[r#"corpus-pr0:"LT Dec Field Fmt Strings""#],
        since: "2026-12-28",
    },
}
