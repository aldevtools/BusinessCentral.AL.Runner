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
}
