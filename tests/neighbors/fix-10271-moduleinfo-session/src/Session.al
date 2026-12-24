// Review round 1 of PR 11311: the failed read inside a session StartSession started. A separate app because
// StartSession is served only under TestIsolation Disabled (flags.txt).
table 78630 "MI Ses Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 78632 "MI Ses Writes"
{
    procedure Add(C: Code[20])
    var
        R: Record "MI Ses Row";
    begin
        R."Code" := C;
        R.Insert();
    end;

    procedure Has(C: Code[20]): Boolean
    var
        R: Record "MI Ses Row";
    begin
        exit(R.Get(C));
    end;

    procedure FailedRead()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo('{0D6F1E2A-0000-4000-8000-0000000000AB}', Info) then;
        if Info.Name() = '' then;
    end;
}

codeunit 78633 "MI Session"
{
    trigger OnRun()
    var
        W: Codeunit "MI Ses Writes";
    begin
        W.Add('SES-KEPT');
        Commit();
        W.Add('SES-GONE');
        W.FailedRead();
        W.Add('SES-AFTER');
    end;
}

// Review round 2: an AL Error with the read's text is not the read's error, so this session stays refused.
codeunit 78635 "MI Session Same Text"
{
    trigger OnRun()
    begin
        Error('Unexpected CLR exception thrown.: System.NullReferenceException: Object reference not set to an instance of an object.');
    end;
}

// A number taken in the session, then the read's error: the number stays taken, as with Error.
codeunit 78636 "MI Session Number"
{
    TableNo = "MI Ses Row";

    trigger OnRun()
    var
        W: Codeunit "MI Ses Writes";
    begin
        W.Add('NUM-GONE');
        if NumberSequence.Next('MI-SES-NUMBERS') = 0 then;
        W.FailedRead();
    end;
}

codeunit 78634 "MI Session Tests"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Session_EndsAsWithAnError()
    var
        W: Codeunit "MI Ses Writes";
        Id: Integer;
    begin
        ClearLastError();
        if not StartSession(Id, Codeunit::"MI Session") then
            Error('not started');
        if GetLastErrorText() <> '' then
            Error('last error %1', GetLastErrorText());
        if not W.Has('SES-KEPT') then
            Error('the committed row is gone');
        if W.Has('SES-GONE') or W.Has('SES-AFTER') then
            Error('an uncommitted row stayed');
    end;

    [Test]
    procedure Session_NumberThenRead_NumberStaysTaken()
    var
        Row: Record "MI Ses Row";
        W: Codeunit "MI Ses Writes";
        Id: Integer;
        N: BigInteger;
    begin
        if NumberSequence.Exists('MI-SES-NUMBERS') then
            NumberSequence.Delete('MI-SES-NUMBERS');
        NumberSequence.Insert('MI-SES-NUMBERS', 1, 1);
        Commit();
        if not StartSession(Id, Codeunit::"MI Session Number", CompanyName(), Row) then
            Error('not started');
        if W.Has('NUM-GONE') then
            Error('the uncommitted row stayed');
        N := NumberSequence.Next('MI-SES-NUMBERS');
        if N <> 2 then
            Error('next %1', N);
    end;

    [Test]
    procedure Session_ErrorWithTheReadsText_StaysRefused()
    var
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"MI Session Same Text");
    end;
}
