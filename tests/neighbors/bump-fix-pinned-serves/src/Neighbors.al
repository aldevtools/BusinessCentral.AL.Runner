// Neighbors of the Company insert events: Rec.Id in the After event of a plain insert and of Database.CopyCompany, and the
// subscribers of the copy (corpus session-system/company/LtCsCombinedTests.al:109-139, LtCsModeTests.al, Y22CopyCompany.al).
table 97990 "NB CS Row"
{
    fields { field(1; "No."; Integer) { } field(2; Note; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 97991 "NB CS Log"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Clear()
    begin
        Lines := '';
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Take(): Text
    begin
        exit(Lines);
    end;
}

codeunit 97992 "NB CS Subs"
{
    [EventSubscriber(ObjectType::Table, Database::Company, 'OnBeforeInsertEvent', '', false, false)]
    local procedure Before(var Rec: Record Company; RunTrigger: Boolean)
    var
        Log: Codeunit "NB CS Log";
    begin
        if Rec.Name.StartsWith('NB CS') then
            Log.Add('before ' + Rec.Name + ' id empty ' + Format(IsNullGuid(Rec.Id)) + ' rt ' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::Company, 'OnAfterInsertEvent', '', false, false)]
    local procedure After(var Rec: Record Company; RunTrigger: Boolean)
    var
        Log: Codeunit "NB CS Log";
    begin
        if Rec.Name.StartsWith('NB CS') then
            Log.Add('after ' + Rec.Name + ' id empty ' + Format(IsNullGuid(Rec.Id)) + ' rt ' + Format(RunTrigger));
    end;
}

codeunit 97993 "NB CS Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB CS Log";

    local procedure Drop(Name: Text)
    var
        Company: Record Company;
    begin
        if Company.Get(Name) then
            Company.Delete(true);
    end;

    local procedure Check(Expected: Text)
    begin
        if Log.Take() <> Expected then
            Error('expected [%1] but was [%2]', Expected, Log.Take());
    end;

    [Test]
    procedure PlainInsert_IdSetInAfterEvent()
    var
        Company: Record Company;
    begin
        // PINNED LtCsCombinedTests.al:109,112 (setup log 2, 5)
        Drop('NB CS Plain');
        Log.Clear();
        Company.Name := 'NB CS Plain';
        Company.Insert();
        Check('before NB CS Plain id empty Yes rt No;after NB CS Plain id empty No rt No;');
        Drop('NB CS Plain');
    end;

    [Test]
    procedure PlainInsert_RunTriggerTrue_KeepsRunTrigger()
    var
        Company: Record Company;
    begin
        // Neighbor: the plain insert with RunTrigger true passes it as it is; the Id rule is the one of the plain insert.
        Drop('NB CS Plain True');
        Log.Clear();
        Company.Name := 'NB CS Plain True';
        Company.Insert(true);
        Check('before NB CS Plain True id empty Yes rt Yes;after NB CS Plain True id empty No rt Yes;');
        Drop('NB CS Plain True');
    end;

    [Test]
    procedure PlainInsert_PresetId_IsKept()
    var
        Company: Record Company;
        Preset: Guid;
    begin
        // Neighbor: an Id set by the caller is not replaced.
        Drop('NB CS Preset');
        Preset := CreateGuid();
        Company.Name := 'NB CS Preset';
        Company.Id := Preset;
        Company.Insert();
        Company.Get('NB CS Preset');
        if Company.Id <> Preset then
            Error('the preset Id was replaced');
        Drop('NB CS Preset');
    end;

    [Test]
    procedure CopyCompany_WithSubscribers_RaisesBothEventsWithRunTriggerTrue()
    var
        Source: Record Company;
        Row: Record "NB CS Row";
    begin
        // PINNED LtCsCombinedTests.al:123-124, :132-133 (copy log 2, 3, 11, 12)
        Drop('NB CS Src');
        Drop('NB CS Dst');
        Source.Name := 'NB CS Src';
        Source.Insert();
        Row.ChangeCompany('NB CS Src');
        Row."No." := 1;
        Row.Insert();
        Commit();
        Log.Clear();
        Database.CopyCompany('NB CS Src', 'NB CS Dst');
        Check('before NB CS Dst id empty Yes rt Yes;after NB CS Dst id empty No rt Yes;');
        Row.ChangeCompany('NB CS Dst');
        if Row.Count() <> 1 then
            Error('the rows were not copied');
        Drop('NB CS Src');
        Drop('NB CS Dst');
        Commit();
    end;

    [Test]
    procedure DeletedCompany_ChangeCompanyAnswersFalse()
    var
        Company: Record Company;
        Row: Record "NB CS Row";
    begin
        // PINNED record/TestRecordChangeCompanyRows.al:167 (the answer follows the Company table), with an inserted company.
        Drop('NB CS Gone');
        Company.Name := 'NB CS Gone';
        Company.Insert();
        Commit();
        if not Row.ChangeCompany('NB CS Gone') then
            Error('the company exists');
        Company.Get('NB CS Gone');
        Company.Delete();
        Commit();
        if Row.ChangeCompany('NB CS Gone') then
            Error('the company is deleted');
    end;
}
