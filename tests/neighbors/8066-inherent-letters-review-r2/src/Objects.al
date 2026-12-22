// The shapes of the round 2 review of pull request 11117 (al-runner issue 8066), as corpus PR 2487 measures them. Each test
// seeds row 1, lowers the session as Permissions Mock.Set does, runs one operation inside asserterror and fails with the
// error text and code ('NR ok|Dialog' when the operation went through).
dotnet
{
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper")
    {
        type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { }
    }
}

table 78950 "NR Row"
{
    fields { field(1; Id; Integer) { } field(2; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 78951 "NR Prop R"
{
    InherentPermissions = r;
    fields { field(1; Id; Integer) { } field(2; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 78952 "NR Empty" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

table 78953 "NR Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

table 78961 "NR Trig"
{
    fields { field(1; Id; Integer) { } field(2; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnDelete()
    begin
    end;
}

permissionset 78954 "All Objects"
{
    Assignable = true;
    Permissions = table * = X, report * = X, codeunit * = X, page * = X, xmlport * = X, query * = X;
}
permissionset 78955 "NR None" { Assignable = true; Permissions = tabledata "NR Other" = R; }

codeunit 78956 "NR Writer"
{
    Permissions = tabledata "NR Row" = rimd;

    procedure Insert()
    var
        Row: Record "NR Row";
    begin
        Row.Id := 5;
        Row.Insert();
    end;
}

page 78957 "NR Page Caller"
{
    SourceTable = "NR Other";

    [InherentPermissions(PermissionObjectType::TableData, Database::"NR Row", 'i')]
    procedure Run()
    var
        W: Codeunit "NR Writer";
    begin
        W.Insert();
    end;
}

xmlport 78958 "NR Port"
{
    schema
    {
        textelement(Root) { }
    }

    [InherentPermissions(PermissionObjectType::TableData, Database::"NR Row", 'i')]
    procedure Run()
    var
        W: Codeunit "NR Writer";
    begin
        W.Insert();
    end;
}

codeunit 78959 "NR Steps"
{
    var
        H: DotNet PermissionTestHelper;

    procedure OtherCompany(): Text
    var
        C: Record Company;
    begin
        C.SetFilter(Name, '<>%1', CompanyName());
        C.FindFirst();
        exit(C.Name);
    end;

    procedure Seed(Company: Text)
    var
        Row: Record "NR Row";
        Prop: Record "NR Prop R";
        Trig: Record "NR Trig";
    begin
        if Company <> '' then begin
            Row.ChangeCompany(Company);
            Prop.ChangeCompany(Company);
        end;
        Row.DeleteAll();
        Row.Id := 1;
        Row.Value := 10;
        Row.Insert();
        Prop.DeleteAll();
        Prop.Id := 1;
        Prop.Insert();
        Trig.DeleteAll();
        Trig.Id := 1;
        Trig.Insert();
    end;

    procedure Lower()
    begin
        H := H.PermissionTestHelper();
        H.Clear();
        H.AddEffectivePermissionSet('All Objects');
        H.AddEffectivePermissionSet('NR None');
    end;

    procedure Done(Company: Text): Text
    var
        Observed: Text;
        At: Integer;
    begin
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        At := StrPos(Observed, 'session ID:');
        if At > 0 then
            Observed := CopyStr(Observed, 1, At - 1) + '|' + GetLastErrorCode();
        if Company <> '' then
            Observed := Observed.Replace(Company, '<OTHER>');
        H.Clear();
        exit(Observed);
    end;
}
