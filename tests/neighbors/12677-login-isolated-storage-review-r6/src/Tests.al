/// A codeunit that starts from what another one's OnRun left (Microsoft's runner 130450 keeps it for the later
/// codeunits): that data already holds what the login stored, so the second login changes no entry and only the mark of
/// the data says that the value counts the logins.
codeunit 81330 "LCR OnRun First"
{
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "LCR Row";
    begin
        Row."Entry No." := 1;
        Row.Insert();
    end;

    [Test]
    procedure Test_Left1_ReadsAnotherKey()
    var
        Once: Codeunit "LCR Once";
    begin
        // It reaches isolated storage, so the other logins run. The key `First` holds the id of the first of them: not run.
        if Once.HasOther() then
            Error('other');
    end;
}

/// Reads no isolated storage: it runs beside the login of the other two codeunits.
codeunit 81333 "LCR No Storage"
{
    Subtype = Test;

    [Test]
    procedure Test_Left3_NoStorage()
    var
        Row: Record "LCR Row";
    begin
        Row."Entry No." := 2;
        if Row."Entry No." <> 2 then
            Error('row');
    end;
}

codeunit 81331 "LCR After OnRun"
{
    Subtype = Test;

    // Must not end with a value.
    [Test]
    procedure Test_Left2_FirstSession()
    var
        Row: Record "LCR Row";
        Once: Codeunit "LCR Once";
    begin
        Error('First %1 row %2', Once.First(), Row.Get(1));
    end;
}
