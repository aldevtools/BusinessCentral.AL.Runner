// Neighbors of Database.CopyCompany with a subscriber of the Company OnAfterInsertEvent and none of OnBeforeInsertEvent. Main
// runs these (it refuses only a Before subscriber); the bump must run them too: an After subscriber that copies another
// company, one that inserts a Company row, and one that only reads the copy.
codeunit 97950 "NB CA Mode"
{
    SingleInstance = true;

    var
        Mode: Integer;

    procedure Arm(NewMode: Integer)
    begin
        Mode := NewMode;
    end;

    procedure Take(): Integer
    var
        M: Integer;
    begin
        M := Mode;
        Mode := 0;
        exit(M);
    end;
}

codeunit 97951 "NB CA Subs"
{
    [EventSubscriber(ObjectType::Table, Database::Company, 'OnAfterInsertEvent', '', false, false)]
    local procedure CompanyAfter(var Rec: Record Company)
    var
        Mode: Codeunit "NB CA Mode";
        Other: Record Company;
        M: Integer;
    begin
        M := Mode.Take();
        if M = 1 then
            Database.CopyCompany('NB CA Src', 'NB CA Nested');
        if M = 2 then begin
            Other.Name := 'NB CA Plain';
            Other.Insert();
        end;
    end;
}

codeunit 97953 "NB CA Tests"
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
    begin
        Drop('NB CA Src');
        Drop('NB CA Dst');
        Drop('NB CA Nested');
        Drop('NB CA Plain');
        Source.Name := 'NB CA Src';
        Source.Insert();
        Commit();
    end;

    local procedure Cleanup()
    begin
        Drop('NB CA Src');
        Drop('NB CA Dst');
        Drop('NB CA Nested');
        Drop('NB CA Plain');
        Commit();
    end;

    local procedure Exists(Name: Text): Boolean
    var
        C: Record Company;
    begin
        exit(C.Get(Name));
    end;

    [Test]
    procedure AfterSubscriber_Reads()
    begin
        Seed();
        Database.CopyCompany('NB CA Src', 'NB CA Dst');
        if not Exists('NB CA Dst') then
            Error('no copy');
        Cleanup();
    end;

    [Test]
    procedure AfterSubscriber_CopiesAnotherCompany()
    var
        Mode: Codeunit "NB CA Mode";
    begin
        Seed();
        Mode.Arm(1);
        Database.CopyCompany('NB CA Src', 'NB CA Dst');
        if not (Exists('NB CA Dst') and Exists('NB CA Nested')) then
            Error('dst %1 nested %2', Exists('NB CA Dst'), Exists('NB CA Nested'));
        Cleanup();
    end;

    [Test]
    procedure AfterSubscriber_InsertsACompany()
    var
        Mode: Codeunit "NB CA Mode";
    begin
        Seed();
        Mode.Arm(2);
        Database.CopyCompany('NB CA Src', 'NB CA Dst');
        if not (Exists('NB CA Dst') and Exists('NB CA Plain')) then
            Error('dst %1 plain %2', Exists('NB CA Dst'), Exists('NB CA Plain'));
        Cleanup();
    end;
}
