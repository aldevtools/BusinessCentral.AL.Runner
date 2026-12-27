// Rename of a record that ChangeCompany or RecordRef.Open moved to another company (al-runner issue 11499, corpus PR 2687,
// codeunit "WB6 Rename Company Tests"). One test per shape.
table 50100 "NRL Host"
{
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50101 "NRL Shared"
{
    DataPerCompany = false;
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50102 "NRL Temp Kind"
{
    TableType = Temporary;
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50103 "NRL Crm"
{
    TableType = CRM;
    fields
    {
        field(1; K; Guid) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 50110 "NRL Tests"
{
    Subtype = Test;

    local procedure OtherCo(): Text[30]
    begin
        exit('NRL OTHER CO');
    end;

    local procedure Setup()
    var
        C: Record Company;
        L: Record "Record Link";
        H: Record "NRL Host";
        S: Record "NRL Shared";
    begin
        if not C.Get(OtherCo()) then begin
            C.Name := OtherCo();
            C.Insert();
        end;
        L.DeleteAll();
        H.DeleteAll();
        S.DeleteAll();
        H.ChangeCompany(OtherCo());
        H.DeleteAll();
    end;

    local procedure NewOther(var H: Record "NRL Host"; No: Integer)
    begin
        H.ChangeCompany(OtherCo());
        H."No." := No;
        H.Insert();
    end;

    local procedure NewHome(var H: Record "NRL Host"; No: Integer)
    begin
        H."No." := No;
        H.Insert();
    end;

    local procedure Link(Id: RecordId; Tag: Text; Co: Text)
    var
        L: Record "Record Link";
    begin
        L."Link ID" := 0;
        L."Record ID" := Id;
        L.URL1 := Tag;
        L.Company := Co;
        L.Insert(true);
    end;

    local procedure Keys() T: Text
    var
        L: Record "Record Link";
    begin
        if L.FindSet() then
            repeat
                T += L.URL1 + '@' + Format(L."Record ID") + ';';
            until L.Next() = 0;
    end;

    local procedure Expect(Want: Text)
    begin
        if Keys() <> Want then
            Error('links %1', Keys());
    end;

    [Test]
    procedure PerCompany_NotSwitched_OtherLinksOnly()
    var
        Home: Record "NRL Host";
    begin
        Setup();
        NewHome(Home, 1);
        Link(Home.RecordId(), 'o', OtherCo());
        Home.Rename(2);
        Expect('o@NRL Host: 1;');
    end;

    [Test]
    procedure PerCompany_Switched_BackToTheSessionCompany()
    var
        H, Home : Record "NRL Host";
    begin
        Setup();
        NewHome(Home, 1);
        Link(Home.RecordId(), 'h', CompanyName());
        Link(Home.RecordId(), 'o', OtherCo());
        H.ChangeCompany(CompanyName());
        H.Get(1);
        H.Rename(2);
        Expect('h@NRL Host: 2;o@NRL Host: 1;');
    end;

    [Test]
    procedure Failed_Rename_KeyTaken()
    var
        H, Taken : Record "NRL Host";
    begin
        Setup();
        NewOther(Taken, 2);
        NewOther(H, 1);
        Link(H.RecordId(), 'o', OtherCo());
        Commit();
        asserterror H.Rename(2);
        Expect('o@NRL Host: 1;');
    end;

    [Test]
    procedure PerCompany_Switched_NoLinks()
    var
        H: Record "NRL Host";
    begin
        Setup();
        NewOther(H, 1);
        H.Rename(2);
        Expect('');
    end;

    [Test]
    procedure PerCompany_Switched_OtherLinksOnly()
    var
        H: Record "NRL Host";
    begin
        Setup();
        NewOther(H, 1);
        Link(H.RecordId(), 'o', OtherCo());
        H.Rename(2);
        Expect('o@NRL Host: 2;');
    end;

    [Test]
    procedure PerCompany_Switched_HomeLinksOnly()
    var
        H, Home : Record "NRL Host";
    begin
        Setup();
        NewOther(H, 1);
        NewHome(Home, 1);
        Home.AddLink('h', 'H');
        H.Rename(2);
        Expect('h@NRL Host: 1;');
    end;

    [Test]
    procedure PerCompany_Switched_LinksOfEveryCompany()
    var
        H, Home : Record "NRL Host";
    begin
        Setup();
        NewOther(H, 1);
        NewHome(Home, 1);
        Link(H.RecordId(), 'o1', OtherCo());
        Link(Home.RecordId(), 'h', CompanyName());
        Link(H.RecordId(), 'blank', '');
        Link(H.RecordId(), 'third', 'NRL NO SUCH CO');
        Link(H.RecordId(), 'o2', OtherCo());
        H.Rename(2);
        Expect('o1@NRL Host: 2;h@NRL Host: 1;blank@NRL Host: 1;third@NRL Host: 1;o2@NRL Host: 2;');
    end;

    [Test]
    procedure PerCompany_Switched_RenamedTwice()
    var
        H: Record "NRL Host";
    begin
        Setup();
        NewOther(H, 1);
        Link(H.RecordId(), 'o', OtherCo());
        H.Rename(2);
        H.Rename(3);
        Expect('o@NRL Host: 3;');
    end;

    [Test]
    procedure Shared_Switched_LinksOfEveryCompany()
    var
        S: Record "NRL Shared";
    begin
        Setup();
        S.ChangeCompany(OtherCo());
        S."No." := 1;
        S.Insert();
        Link(S.RecordId(), 'h', CompanyName());
        Link(S.RecordId(), 'o', OtherCo());
        Link(S.RecordId(), 'blank', '');
        S.Rename(2);
        Expect('h@NRL Shared: 2;o@NRL Shared: 2;blank@NRL Shared: 2;');
    end;

    [Test]
    procedure Shared_Switched_NoLinks()
    var
        S: Record "NRL Shared";
    begin
        Setup();
        S.ChangeCompany(OtherCo());
        S."No." := 1;
        S.Insert();
        S.Rename(2);
        Expect('');
    end;

    [Test]
    procedure RecordRef_OpenWithCompany()
    var
        H: Record "NRL Host";
        R: RecordRef;
        K: FieldRef;
    begin
        Setup();
        NewOther(H, 1);
        Link(H.RecordId(), 'o', OtherCo());
        R.Open(Database::"NRL Host", false, OtherCo());
        K := R.Field(1);
        K.Value := 1;
        R.Find('=');
        R.Rename(2);
        Expect('o@NRL Host: 2;');
    end;

    [Test]
    procedure RecordRef_ChangeCompany()
    var
        H: Record "NRL Host";
        R: RecordRef;
        K: FieldRef;
    begin
        Setup();
        NewOther(H, 1);
        Link(H.RecordId(), 'o', OtherCo());
        R.Open(Database::"NRL Host");
        R.ChangeCompany(OtherCo());
        K := R.Field(1);
        K.Value := 1;
        R.Find('=');
        R.Rename(2);
        Expect('o@NRL Host: 2;');
    end;

    [Test]
    procedure Temporary_Switched_NoLinks()
    var
        T: Record "NRL Host" temporary;
    begin
        Setup();
        T.ChangeCompany(OtherCo());
        T."No." := 1;
        T.Insert();
        T.Rename(2);
        Expect('');
    end;

    [Test]
    procedure Crm_Switched_NoLinks()
    begin
        Setup();
        Crm(true, 'none');
    end;

    [Test]
    procedure Temporary_Switched_WithLinks()
    var
        T: Record "NRL Host" temporary;
    begin
        Setup();
        T.ChangeCompany(OtherCo());
        T."No." := 1;
        T.Insert();
        Link(T.RecordId(), 'o', OtherCo());
        T.Rename(2);
        Expect('o@NRL Host: 1;');
    end;

    [Test]
    procedure TemporaryTableType_Switched_WithLinks()
    var
        T: Record "NRL Temp Kind";
    begin
        Setup();
        T.ChangeCompany(OtherCo());
        T."No." := 1;
        T.Insert();
        Link(T.RecordId(), 'o', OtherCo());
        T.Rename(2);
        Expect('o@NRL Temp Kind: 1;');
    end;

    [Test]
    procedure Crm_NotSwitched_WithLinks()
    begin
        Setup();
        Crm(false, CompanyName());
    end;

    [Test]
    procedure Crm_Switched_HomeLinks()
    begin
        Setup();
        Crm(true, CompanyName());
    end;

    [Test]
    procedure Crm_Switched_WithLinks()
    begin
        Setup();
        Crm(true, OtherCo());
    end;

    [Test]
    procedure AddLink_OtherCompany_StaysRefused()
    var
        H: Record "NRL Host";
    begin
        Setup();
        NewOther(H, 1);
        H.AddLink('a', 'A');
    end;

    local procedure Crm(Switched: Boolean; LinkCompany: Text)
    var
        C: Record "NRL Crm";
    begin
        if HasTableConnection(TableConnectionType::CRM, 'NRL') then
            UnregisterTableConnection(TableConnectionType::CRM, 'NRL');
        RegisterTableConnection(TableConnectionType::CRM, 'NRL', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'NRL');
        if Switched then
            C.ChangeCompany(OtherCo());
        C.K := '{11111111-1111-1111-1111-111111111111}';
        if not C.Insert() then;
        if LinkCompany <> 'none' then
            Link(C.RecordId(), 'c', LinkCompany);
        C.Rename('{22222222-2222-2222-2222-222222222222}');
    end;
}
