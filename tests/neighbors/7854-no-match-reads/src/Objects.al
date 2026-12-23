// Reads that match no row of a table with rows, under sets without Read on the table (al-runner issue 7854). Each test codeunit
// holds one cell: it seeds, lowers the session as Permissions Mock.Set does ('All Objects', then the sets), reads inside
// asserterror, and fails with the error text and code: 'NMN ok <result>|Dialog' when the read went through.
dotnet
{
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper")
    {
        type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { }
    }
}

table 78710 "NMN Row"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Active; Boolean) { } field(3; Amount; Decimal) { } }
    keys { key(PK; "Code") { Clustered = true; } key(K2; Active) { } }
}

// Its OnInsert reads NMN Row.
table 78711 "NMN Trigger"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnInsert()
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.FindSet());
    end;
}

table 78712 "NMN Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

// A property that gives a right on the data, though not Read.
table 78713 "NMN Inherent"
{
    InherentPermissions = I;
    fields { field(1; "Code"; Code[10]) { } field(2; Active; Boolean) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

// A property that gives Execute only, as many tables have it.
table 78714 "NMN Inherent X"
{
    InherentPermissions = X;
    fields { field(1; "Code"; Code[10]) { } field(2; Active; Boolean) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

// The table of the shape corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete pins: one Integer key, two rows, a filter on 100.
table 78724 "NMN Int" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 78725 "NMN Int Inherent"
{
    InherentPermissions = I;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

permissionset 78715 "All Objects"
{
    Assignable = true;
    Permissions = table * = X, report * = X, codeunit * = X, page * = X, xmlport * = X, query * = X;
}
permissionset 78716 "NMN None" { Assignable = true; Permissions = tabledata "NMN Other" = R, tabledata "NMN Trigger" = RI; }
permissionset 78717 "NMN None Two" { Assignable = true; Permissions = tabledata "NMN Other" = RI; }
permissionset 78718 "NMN Indirect" { Assignable = true; Permissions = tabledata "NMN Row" = r; }
permissionset 78719 "NMN Insert Only" { Assignable = true; Permissions = tabledata "NMN Row" = I; }

codeunit 78720 "NMN Granted"
{
    Permissions = tabledata "NMN Row" = rm;

    procedure Read(Method: Text; Value: Boolean): Text
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, Value);
        case Method of
            'isempty':
                exit(Format(R.IsEmpty()));
            'findfirst':
                exit(Format(R.FindFirst()));
            'findset':
                exit(Format(R.FindSet()));
            'find-':
                exit(Format(R.Find('-')));
        end;
    end;
}

// The same reads with another grant, and in a procedure of a page that is not open.
codeunit 78726 "NMN Granted Low R"
{
    Permissions = tabledata "NMN Row" = r;

    procedure Read(Method: Text; Value: Boolean): Text
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, Value);
        case Method of
            'isempty':
                exit(Format(R.IsEmpty()));
            'findfirst':
                exit(Format(R.FindFirst()));
            'findset':
                exit(Format(R.FindSet()));
            'find-':
                exit(Format(R.Find('-')));
        end;
    end;
}

codeunit 78727 "NMN Granted Up R"
{
    Permissions = tabledata "NMN Row" = R;

    procedure Read(Method: Text; Value: Boolean): Text
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, Value);
        case Method of
            'isempty':
                exit(Format(R.IsEmpty()));
            'findfirst':
                exit(Format(R.FindFirst()));
            'findset':
                exit(Format(R.FindSet()));
            'find-':
                exit(Format(R.Find('-')));
        end;
    end;
}

page 78728 "NMN Granted Page"
{
    PageType = Card;
    Permissions = tabledata "NMN Row" = rm;
    actions
    {
        area(Processing)
        {
            action(ReadRows)
            {
                trigger OnAction()
                var
                    Current: Codeunit "NMN Current Read";
                begin
                    Error('NMN ok %1', Read(Current.GetMethod(), Current.GetValue()));
                end;
            }
        }
    }

    procedure Read(Method: Text; Value: Boolean): Text
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, Value);
        case Method of
            'isempty':
                exit(Format(R.IsEmpty()));
            'findfirst':
                exit(Format(R.FindFirst()));
            'findset':
                exit(Format(R.FindSet()));
            'findlast':
                exit(Format(R.FindLast()));
            'find-':
                exit(Format(R.Find('-')));
            'count':
                exit(Format(R.Count()));
        end;
    end;
}

page 78729 "NMN Granted Page r"
{
    PageType = Card;
    Permissions = tabledata "NMN Row" = r;
    actions
    {
        area(Processing)
        {
            action(ReadRows)
            {
                trigger OnAction()
                var
                    Current: Codeunit "NMN Current Read";
                begin
                    Error('NMN ok %1', Read(Current.GetMethod(), Current.GetValue()));
                end;
            }
        }
    }

    procedure Read(Method: Text; Value: Boolean): Text
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, Value);
        case Method of
            'isempty':
                exit(Format(R.IsEmpty()));
            'findfirst':
                exit(Format(R.FindFirst()));
            'findset':
                exit(Format(R.FindSet()));
            'findlast':
                exit(Format(R.FindLast()));
            'find-':
                exit(Format(R.Find('-')));
            'count':
                exit(Format(R.Count()));
        end;
    end;
}

page 78730 "NMN Granted Page R U"
{
    PageType = Card;
    Permissions = tabledata "NMN Row" = R;
    actions
    {
        area(Processing)
        {
            action(ReadRows)
            {
                trigger OnAction()
                var
                    Current: Codeunit "NMN Current Read";
                begin
                    Error('NMN ok %1', Read(Current.GetMethod(), Current.GetValue()));
                end;
            }
        }
    }

    procedure Read(Method: Text; Value: Boolean): Text
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, Value);
        case Method of
            'isempty':
                exit(Format(R.IsEmpty()));
            'findfirst':
                exit(Format(R.FindFirst()));
            'findset':
                exit(Format(R.FindSet()));
            'findlast':
                exit(Format(R.FindLast()));
            'find-':
                exit(Format(R.Find('-')));
            'count':
                exit(Format(R.Count()));
        end;
    end;
}

page 78731 "NMN Granted Page RM U"
{
    PageType = Card;
    Permissions = tabledata "NMN Row" = RM;
    actions
    {
        area(Processing)
        {
            action(ReadRows)
            {
                trigger OnAction()
                var
                    Current: Codeunit "NMN Current Read";
                begin
                    Error('NMN ok %1', Read(Current.GetMethod(), Current.GetValue()));
                end;
            }
        }
    }

    procedure Read(Method: Text; Value: Boolean): Text
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, Value);
        case Method of
            'isempty':
                exit(Format(R.IsEmpty()));
            'findfirst':
                exit(Format(R.FindFirst()));
            'findset':
                exit(Format(R.FindSet()));
            'findlast':
                exit(Format(R.FindLast()));
            'find-':
                exit(Format(R.Find('-')));
            'count':
                exit(Format(R.Count()));
        end;
    end;
}

codeunit 78777 "NMN Granted RM U"
{
    Permissions = tabledata "NMN Row" = RM;

    procedure Read(Method: Text; Value: Boolean): Text
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, Value);
        case Method of
            'isempty':
                exit(Format(R.IsEmpty()));
            'findfirst':
                exit(Format(R.FindFirst()));
            'findset':
                exit(Format(R.FindSet()));
            'findlast':
                exit(Format(R.FindLast()));
            'find-':
                exit(Format(R.Find('-')));
            'count':
                exit(Format(R.Count()));
        end;
    end;
}

codeunit 78778 "NMN Granted RIMD U"
{
    Permissions = tabledata "NMN Row" = RIMD;

    procedure Read(Method: Text; Value: Boolean): Text
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, Value);
        case Method of
            'isempty':
                exit(Format(R.IsEmpty()));
            'findfirst':
                exit(Format(R.FindFirst()));
            'findset':
                exit(Format(R.FindSet()));
            'findlast':
                exit(Format(R.FindLast()));
            'find-':
                exit(Format(R.Find('-')));
            'count':
                exit(Format(R.Count()));
        end;
    end;
}

// What the action of an open page and a page handler read.
codeunit 78779 "NMN Current Read"
{
    SingleInstance = true;

    var
        CurrentMethod: Text;
        CurrentValue: Boolean;

    procedure Put(Method: Text; Value: Boolean)
    begin
        CurrentMethod := Method;
        CurrentValue := Value;
    end;

    procedure GetMethod(): Text
    begin
        exit(CurrentMethod);
    end;

    procedure GetValue(): Boolean
    begin
        exit(CurrentValue);
    end;
}

codeunit 78721 "NMN Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnAsk(var Result: Text)
    begin
    end;
}

codeunit 78722 "NMN Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NMN Publisher", 'OnAsk', '', false, false)]
    local procedure ReadOnAsk(var Result: Text)
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, true);
        Result := Format(R.IsEmpty());
    end;
}

codeunit 78723 "NMN Steps"
{
    var
        H: DotNet PermissionTestHelper;

    // A test that opens a page with a handler commits its rows: the next one finds them.
    procedure Seed()
    var
        R: Record "NMN Row";
        D: Record "NMN Dep";
        I: Record "NMN Inherent";
        X: Record "NMN Inherent X";
    begin
        R."Code" := 'A';
        if R.Insert() then;
        D."Code" := 'A';
        if D.Insert() then;
        I."Code" := 'A';
        if I.Insert() then;
        X."Code" := 'A';
        if X.Insert() then;
    end;

    procedure SeedInt()
    var
        I: Record "NMN Int";
        H2: Record "NMN Int Inherent";
        D: Record "NMN Dep Int";
        n: Integer;
    begin
        for n := 1 to 2 do begin
            I.Id := n;
            I.Insert();
            H2.Id := n;
            H2.Insert();
            D.Id := n;
            D.Insert();
        end;
        I.ChangeCompany('Contoso');
        for n := 1 to 2 do begin
            I.Id := n;
            I.Insert();
        end;
    end;

    procedure SetOnly(Role: Code[20])
    begin
        H := H.PermissionTestHelper();
        H.Clear();
        H.AddEffectivePermissionSet('All Objects');
        H.AddEffectivePermissionSet(Role);
    end;

    procedure Assign(Role: Code[20])
    begin
        H.AddEffectivePermissionSet(Role);
    end;

    procedure Restore()
    begin
        H.Clear();
    end;

    // The text of corpus PR 2329, cells OC_get_match, OC_findfirst_match, OC_findset_match and OC_count_match. Ends the set that SetOnly gave.
    procedure CheckOtherCompany()
    var
        Observed: Text;
        Expected: Text;
    begin
        Observed := GetLastErrorText().Replace('''' + Format(SessionId()) + '''', '<session>') + '|' + GetLastErrorCode();
        Restore();
        Expected := 'You do not have the following permissions on TableData ' + Format(Database::"NMN Int") + ' NMN Int: Read for company Contoso.\\To view details about your permissions, see the Effective Permissions page. To report a problem, refer to the following server session ID: <session>.|DB:ClientReadDenied';
        if Observed <> Expected then
            Error('expected %1 but was %2', Expected, Observed);
    end;
}

// Cell 64 (review of PR 10879, round 3): a table with a primary key of two fields, and a set with an indirect Read on "NMN Int".
table 78802 "NMN Pair" { fields { field(1; A; Integer) { } field(2; B; Integer) { } } keys { key(PK; A, B) { Clustered = true; } } }

permissionset 78803 "NMN Int Indirect" { Assignable = true; Permissions = tabledata "NMN Int" = r; }

// Cell 65 (review of PR 10879, round 3): grants and rights the cells do not measure. A page with RIMD, a Card page whose source table is
// the read one, a List page, a RecordRef under a codeunit's grant, and tables whose InherentPermissions give Modify or Delete.
page 78804 "NMN Granted Page RIMD U"
{
    PageType = Card;
    Permissions = tabledata "NMN Row" = RIMD;

    procedure Read(Method: Text; Value: Boolean): Text
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, Value);
        case Method of
            'isempty':
                exit(Format(R.IsEmpty()));
            'findset':
                exit(Format(R.FindSet()));
        end;
    end;
}

page 78805 "NMN Granted Page Src"
{
    PageType = Card;
    SourceTable = "NMN Row";
    Permissions = tabledata "NMN Row" = rm;

    procedure Read(Method: Text; Value: Boolean): Text
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, Value);
        case Method of
            'isempty':
                exit(Format(R.IsEmpty()));
            'findset':
                exit(Format(R.FindSet()));
        end;
    end;
}

page 78806 "NMN Granted List"
{
    PageType = List;
    Permissions = tabledata "NMN Row" = rm;

    procedure Read(Method: Text; Value: Boolean): Text
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, Value);
        case Method of
            'isempty':
                exit(Format(R.IsEmpty()));
            'findset':
                exit(Format(R.FindSet()));
        end;
    end;
}

codeunit 78807 "NMN Granted Ref"
{
    Permissions = tabledata "NMN Row" = rm;

    procedure Read(Method: Text; Value: Boolean): Text
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NMN Row");
        RR.Field(2).SetRange(Value);
        case Method of
            'isempty':
                exit(Format(RR.IsEmpty()));
            'findset':
                exit(Format(RR.FindSet()));
        end;
    end;
}

table 78808 "NMN Inherent M"
{
    InherentPermissions = M;
    fields { field(1; "Code"; Code[10]) { } field(2; Active; Boolean) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 78809 "NMN Inherent D"
{
    InherentPermissions = D;
    fields { field(1; "Code"; Code[10]) { } field(2; Active; Boolean) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

// Cell 66 (review of PR 10879, round 3): read denials out of an action that are not the read a page's grant gives its own procedure.
page 78811 "NMN Action Controls"
{
    PageType = Card;
    SourceTable = "NMN Other";
    Permissions = tabledata "NMN Row" = rm;

    actions
    {
        area(Processing)
        {
            action(FindFirstMatch)
            {
                trigger OnAction()
                var
                    R: Record "NMN Row";
                begin
                    R.SetRange(Active, false);
                    Error('NMN ok %1', R.FindFirst());
                end;
            }
            action(FlowRead)
            {
                trigger OnAction()
                var
                    F: Record "NMN Flow";
                begin
                    F.Id := 1;
                    F.CalcFields(Rows);
                    Error('NMN ok %1', F.Rows);
                end;
            }
            action(NoBody)
            {
            }
        }
    }
}

table 78812 "NMN Flow"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Rows; Integer) { FieldClass = FlowField; CalcFormula = count("NMN Row"); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 78813 "NMN Action Subscriber"
{
    Permissions = tabledata "NMN Row" = rm;

    [EventSubscriber(ObjectType::Page, Page::"NMN Action Controls", 'OnAfterActionEvent', 'NoBody', false, false)]
    local procedure OnNoBody(var Rec: Record "NMN Other")
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.FindSet());
    end;
}
