// The text of a failed Record.Get under GlobalLanguage(1031) in a test codeunit under Codeunit isolation. Nobody measured
// this shape: it keeps main's English text. An app of its own, because main does not run a codeunit that follows a
// failed codeunit under Disabled isolation (the app record-get-miss-language has one).
table 50100 "NB GI Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; PK; Code[20]) { } }
    keys { key(PK; PK) { Clustered = true; } }
}

codeunit 50110 "NB GI Codeunit Isolation Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Main_OtherIsolation()
    var
        Actual: Text;
        Expected: Text;
    begin
        Expected := 'The NB GI Row does not exist. Identification fields and values: PK=''NOPE''';
        GlobalLanguage(1031);
        if TryMiss() then;
        Actual := GetLastErrorText();
        GlobalLanguage(1033);
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    [TryFunction]
    local procedure TryMiss()
    var
        Row: Record "NB GI Row";
    begin
        Row.Get('NOPE');
    end;
}
