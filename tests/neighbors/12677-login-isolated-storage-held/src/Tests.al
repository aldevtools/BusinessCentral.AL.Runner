// The first codeunit requires Disabled isolation and sees a row of this app's own login subscriber, so its login runs
// through Microsoft's code and the hub holds it for the later codeunits, which start from the rows the first one left.
// Runner 130450 then runs one login of its own, which writes a second key because of such a row, for the two codeunits
// that require Codeunit isolation: the second one takes the login the first one ran.
table 81204 "LIH Own Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
}

codeunit 81205 "LIH Own Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure WriteAtLogin()
    var
        OwnRow: Record "LIH Own Row";
    begin
        if OwnRow.Get(1) then
            exit;
        OwnRow."Entry No." := 1;
        OwnRow.Name := 'own';
        OwnRow.Insert();
    end;
}

codeunit 81200 "LIH Disabled First"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Test_Held1_FirstCodeunitReads()
    var
        OwnRow: Record "LIH Own Row";
        Mark: Record "LIH Mark";
        Login: Codeunit "LIH Login";
    begin
        OwnRow.Get(1);
        if Login.ReadKey('LihKey') <> 'vLogin' then
            Error('read %1', Login.ReadKey('LihKey'));
        Mark."Entry No." := 1;
        Mark.Insert();
    end;
}

codeunit 81201 "LIH Function Later"
{
    Subtype = Test;
    RequiredTestIsolation = Function;

    [Test]
    procedure Test_Held2_LaterHubCodeunitReads()
    var
        Mark: Record "LIH Mark";
        Login: Codeunit "LIH Login";
    begin
        Mark.Get(1);
        if Login.ReadKey('LihKey') <> 'vLogin' then
            Error('read %1', Login.ReadKey('LihKey'));
    end;
}

codeunit 81202 "LIH Runner First"
{
    Subtype = Test;
    RequiredTestIsolation = Codeunit;

    // The next codeunit starts from what this trigger leaves, and with it from the login this codeunit ran.
    trigger OnRun()
    var
        Mark: Record "LIH Mark";
    begin
        Mark."Entry No." := 2;
        Mark.Insert();
    end;

    [Test]
    procedure Test_Held3_RunnerReads()
    var
        Mark: Record "LIH Mark";
        Login: Codeunit "LIH Login";
    begin
        Mark.Get(1);
        if Login.ReadKey('LihLater') <> 'vLogin' then
            Error('read %1', Login.ReadKey('LihLater'));
    end;
}

codeunit 81203 "LIH Runner Later"
{
    Subtype = Test;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Test_Held4_LaterRunnerCodeunitReads()
    var
        Mark: Record "LIH Mark";
        Login: Codeunit "LIH Login";
    begin
        Mark.Get(1);
        Mark.Get(2);
        if Login.ReadKey('LihLater') <> 'vLogin' then
            Error('read %1', Login.ReadKey('LihLater'));
    end;
}
