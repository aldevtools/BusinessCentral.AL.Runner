DotNetRegexParseException => {
    id: "dotnet-regex-parse-exception",
    assumed: "The RegexParseException of the System.Text.RegularExpressions.Regex constructor, as System Application's Regex codeunit meets it for a pattern that does not parse, reaches AL as `A call to System.Text.RegularExpressions.Regex failed with this message: <.NET message>` with code `DotNetInvoke:RegexParse`: a TryFunction answers false, asserterror catches it and a plain call fails with it.",
    tests: "No corpus test. A local probe on a DE container of the newest supported major, 2026-12-04, through System Application's Regex.IsMatch: a TryFunction answered false with that code and text for a pattern with an unterminated character class, asserterror caught it for `[invalid(` (`... at offset 9. Unterminated [] set.`), and a plain call failed with `(unclosed` (`... at offset 9. Not enough )'s.`).",
    probe: "A corpus test of the three shapes (plain call, asserterror, TryFunction) through the Regex codeunit and through `DotNet Regex` directly, on the three supported majors.",
}
