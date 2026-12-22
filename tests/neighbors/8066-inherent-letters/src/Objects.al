// The shapes next to the pinned cells of corpus:"LT IA Inherent Lower Case" (al-runner issue 8066): each test seeds row 1, lowers
// the session as Permissions Mock.Set does, runs one operation inside asserterror and fails with the error text and code
// ('NL ok|Dialog' when the operation went through).
dotnet
{
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper")
    {
        type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { }
    }
}

table 78900 "NL Row"
{
    fields { field(1; Id; Integer) { } field(2; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 78901 "NL Trigger Row"
{
    fields { field(1; Id; Integer) { } field(2; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnInsert()
    begin
        if Value < 0 then
            Error('NL negative');
    end;
}

table 78902 "NL Prop M"
{
    InherentPermissions = m;
    fields { field(1; Id; Integer) { } field(2; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 78903 "NL Prop I"
{
    InherentPermissions = i;
    fields { field(1; Id; Integer) { } field(2; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 78904 "NL Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

permissionset 78905 "All Objects"
{
    Assignable = true;
    Permissions = table * = X, report * = X, codeunit * = X, page * = X, xmlport * = X, query * = X;
}
permissionset 78906 "NL None" { Assignable = true; Permissions = tabledata "NL Other" = R; }
permissionset 78907 "NL R" { Assignable = true; Permissions = tabledata "NL Row" = R; }
permissionset 78908 "NL Ind I" { Assignable = true; Permissions = tabledata "NL Row" = i; }

codeunit 78910 "NL Writer"
{
    Permissions = tabledata "NL Row" = rimd, tabledata "NL Trigger Row" = rimd, tabledata "NL Prop M" = rimd, tabledata "NL Prop I" = rimd;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'i')]
    procedure InsertI()
    var
        Row: Record "NL Row";
    begin
        Row.Id := 5;
        Row.Insert();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'rimd')]
    procedure InsertRimd()
    var
        Row: Record "NL Row";
    begin
        Row.Id := 5;
        Row.Insert();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'Ri')]
    procedure InsertRi()
    var
        Row: Record "NL Row";
    begin
        Row.Id := 5;
        Row.Insert();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'm')]
    procedure ModifyGet()
    var
        Row: Record "NL Row";
    begin
        Row.Get(1);
        Row.Value := 7;
        Row.Modify();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'm')]
    procedure ModifyBlind()
    var
        Row: Record "NL Row";
    begin
        Row.Id := 1;
        Row.Value := 7;
        Row.Modify();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'd')]
    procedure DeleteGet()
    var
        Row: Record "NL Row";
    begin
        Row.Get(1);
        Row.Delete();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'm')]
    procedure ModifyFindEq()
    var
        Row: Record "NL Row";
    begin
        Row.Id := 1;
        Row.Find();
        Row.Modify();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'm')]
    procedure ModifyFindDash()
    var
        Row: Record "NL Row";
    begin
        Row.Find('-');
        Row.Modify();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'm')]
    procedure ModifyFindSet()
    var
        Row: Record "NL Row";
    begin
        Row.FindSet();
        Row.Modify();
    end;

    procedure ReadPlain()
    var
        Row: Record "NL Row";
    begin
        Row.Get(1);
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'M')]
    procedure ReadUpperM()
    var
        Row: Record "NL Row";
    begin
        Row.Get(1);
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Trigger Row", 'i')]
    procedure InsertTrigger()
    var
        Row: Record "NL Trigger Row";
    begin
        Row.Id := 5;
        Row.Insert();
    end;

    procedure PropMModify()
    var
        Row: Record "NL Prop M";
    begin
        Row.Get(1);
        Row.Value := 7;
        Row.Modify();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Prop I", 'm')]
    procedure PropIInsert()
    var
        Row: Record "NL Prop I";
    begin
        Row.Id := 5;
        Row.Insert();
    end;
}

codeunit 78911 "NL Writer None"
{
    procedure InsertI()
    var
        Row: Record "NL Row";
    begin
        Attr();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'i')]
    local procedure Attr()
    var
        Row: Record "NL Row";
    begin
        Row.Id := 5;
        Row.Insert();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'm')]
    procedure ModifyNoRead()
    var
        Row: Record "NL Row";
    begin
        Row.Id := 1;
        Row.Modify();
    end;
}

codeunit 78912 "NL Writer RI"
{
    Permissions = tabledata "NL Row" = ri;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'm')]
    procedure ModifyGet()
    var
        Row: Record "NL Row";
    begin
        Row.Get(1);
        Row.Modify();
    end;
}

codeunit 78913 "NL Entry"
{
    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'i')]
    procedure InsertViaPlain()
    var
        Plain: Codeunit "NL Plain";
    begin
        Plain.Insert();
    end;
}

codeunit 78914 "NL Plain"
{
    Permissions = tabledata "NL Row" = rimd;

    procedure Insert()
    var
        Row: Record "NL Row";
    begin
        Row.Id := 5;
        Row.Insert();
    end;
}

codeunit 78915 "NL Target"
{
    procedure Run()
    begin
    end;
}

codeunit 78916 "NL Caller"
{
    [InherentPermissions(PermissionObjectType::Codeunit, Codeunit::"NL Target", 'x')]
    procedure Call()
    var
        Target: Codeunit "NL Target";
    begin
        Target.Run();
    end;
}

page 78917 "NL Page"
{
    PageType = Card;
    SourceTable = "NL Other";
    Permissions = tabledata "NL Row" = rimd;

    trigger OnOpenPage()
    begin
        InsertI();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'i')]
    local procedure InsertI()
    var
        Row: Record "NL Row";
    begin
        Row.Id := 5;
        Row.Insert();
    end;
}

codeunit 78920 "NL Steps"
{
    var
        H: DotNet PermissionTestHelper;

    procedure Seed()
    var
        Row: Record "NL Row";
        PropM: Record "NL Prop M";
    begin
        Row.Id := 1;
        if Row.Insert() then;
        PropM.Id := 1;
        if PropM.Insert() then;
    end;

    procedure SetOnly(Role: Code[20])
    begin
        H := H.PermissionTestHelper();
        H.Clear();
        H.AddEffectivePermissionSet('All Objects');
        H.AddEffectivePermissionSet(Role);
    end;

    procedure SetBare(Role: Code[20])
    begin
        H := H.PermissionTestHelper();
        H.Clear();
        H.AddEffectivePermissionSet(Role);
    end;

    procedure Done(): Text
    var
        Observed: Text;
    begin
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        H.Clear();
        exit(Observed);
    end;
}
