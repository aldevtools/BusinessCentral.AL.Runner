DotnetWorkbookOpenInTry => {
    id: "dotnet-workbook-open-in-try",
    assumed: "The .NET exception System.InvalidOperationException that the static method `Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorkbookReader.Open` throws for a call that sent one InStream and no OutStream is an AL error that a TryFunction catches: when the only code on the stack that catches errors is one TryFunction call whose result its caller uses (no asserterror body, no guarded Codeunit.Run, no second TryFunction), that TryFunction returns false. The text and code of the error are not measured: GetLastErrorText and GetLastErrorCode refuse. Where the InStream stands after the call is not measured: every later use of that stream refuses (a new CreateInStream makes a new stream). Every other exception of the call, any other catching code (asserterror, Codeunit.Run, nested TryFunctions, a TryFunction whose result is not used) and an uncaught error keep the refusal of before.",
    tests: "No Microsoft test. An outside reporter's own run on a W1 BC (al-runner issue 8251, the repro in its body): Excel Buffer.GetSheetsNameListFromStream of a Temp Blob that holds plain text, inside a TryFunction whose result the test reads; the test passes.",
    probe: "Not written yet: cells for the .NET exception probe of al-runner issue 7924: the TryFunction around WorkbookReader.Open of plain text (Boolean only), asserterror around it with the text not read, GetLastErrorText and GetLastErrorCode after each, EOS, Position and ReadText of the InStream after the failed Open.",
    awaiting: Awaiting {
        issues: &[7924, 8251],
        files: &["tests/al-language-onprem-dotnet/dotnet/dotnet/DotNetWorkbookOpenInTry.al"],
        since: "2026-11-28",
    },
}
