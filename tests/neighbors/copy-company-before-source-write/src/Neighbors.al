// Neighbors of Database.CopyCompany where a subscriber of the Company OnBeforeInsert event writes a row. Pinned: the copy of an
// untouched source (corpus session-system/company/LtCsCombinedTests.al:109-139), and a write of the session company (LtCsModeTests.al
// Before_AllEffects). The write into the source company is not
// measured, so the head refuses it; a write into another company, or no write, copies as on main.
table 97900 "NB CB Row"
{
    fields { field(1; "No."; Integer) { } field(2; Note; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 97901 "NB CB Mode"
{
    SingleInstance = true;

    var
        TargetCompany: Text;
        Armed: Boolean;

    procedure Arm(Target: Text)
    begin
        TargetCompany := Target;
        Armed := true;
    end;

    procedure Disarm()
    begin
        Armed := false;
    end;

    procedure Fire()
    var
        W: Record "NB CB Row";
    begin
        if not Armed then
            exit;
        Armed := false;
        if TargetCompany <> '' then
            W.ChangeCompany(TargetCompany);
        W."No." := 99;
        W.Insert();
    end;
}

codeunit 97902 "NB CB Subs"
{
    [EventSubscriber(ObjectType::Table, Database::Company, 'OnBeforeInsertEvent', '', false, false)]
    local procedure CompanyBefore()
    var
        Mode: Codeunit "NB CB Mode";
    begin
        Mode.Fire();
    end;
}

codeunit 97903 "NB CB Tests"
{
    Subtype = Test;

    local procedure Drop(Name: Text)
    var
        C: Record Company;
    begin
        if C.Get(Name) then
            C.Delete();
    end;

    local procedure Seed()
    var
        Source: Record Company;
        Row: Record "NB CB Row";
    begin
        Drop('NB CB Src');
        Drop('NB CB Dst');
        Source.Name := 'NB CB Src';
        Source.Insert();
        Row.ChangeCompany('NB CB Src');
        Row."No." := 1;
        Row.Insert();
        Commit();
    end;

    local procedure Cleanup()
    begin
        Drop('NB CB Src');
        Drop('NB CB Dst');
        Commit();
    end;

    local procedure RowsOf(Name: Text): Integer
    var
        Row: Record "NB CB Row";
    begin
        Row.ChangeCompany(Name);
        exit(Row.Count());
    end;

    [Test]
    procedure NoWrite_Pinned()
    begin
        Seed();
        Database.CopyCompany('NB CB Src', 'NB CB Dst');
        if RowsOf('NB CB Dst') <> 1 then
            Error('rows %1', RowsOf('NB CB Dst'));
        Cleanup();
    end;

    [Test]
    procedure BeforeWritesIntoSessionCompany()
    var
        Mode: Codeunit "NB CB Mode";
    begin
        Seed();
        Mode.Arm('');
        Database.CopyCompany('NB CB Src', 'NB CB Dst');
        Mode.Disarm();
        if RowsOf('NB CB Dst') <> 1 then
            Error('rows %1', RowsOf('NB CB Dst'));
        Cleanup();
    end;

    [Test]
    procedure BeforeWritesIntoSource()
    var
        Mode: Codeunit "NB CB Mode";
    begin
        Seed();
        Mode.Arm('NB CB Src');
        Database.CopyCompany('NB CB Src', 'NB CB Dst');
        Mode.Disarm();
        Message('dst rows %1', RowsOf('NB CB Dst'));
        Cleanup();
    end;
}
