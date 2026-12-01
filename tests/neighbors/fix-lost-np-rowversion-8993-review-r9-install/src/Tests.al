// Review round 25 of al-runner PR 9787: OnInstallAppPerCompany builds the refused state. The runner's own commit after it sends first and refuses (`commit_world`), so the tests are not run, as on main.
table 89980 "R9 Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 89981 "R9 Flow"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Versioned; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("R9 Flow" where(SystemRowVersion = filter(> 0)));
        }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 89982 "R9 Other"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 89983 "R9 Carry"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; V; BigInteger) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// The refused state of the r8 app: a read showed the noted value of a row main refused to show (Row inserted first, sent after
// Other's row), the carried value is that read, then a send of rows of a table a FlowField aggregates is refused.
codeunit 89984 "R9 Build"
{
    procedure Refused()
    var
        Row: Record "R9 Row";
        Flow: Record "R9 Flow";
        Other: Record "R9 Other";
        Rd: Record "R9 Row";
        Carry: Record "R9 Carry";
    begin
        Row.Id := 1;
        Row.Insert();
        Flow.Id := 1;
        Flow.Insert();
        Flow.Id := 2;
        Flow.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.Get(1);
        Rd.Get(1);
        Carry.Id := 1;
        Carry.V := Rd.SystemRowVersion;
        Carry.Insert();
    end;
}

codeunit 89985 "R9 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
    end;

    [Test]
    procedure B_FlowRowAboveCarried()
    var
        Flow: Record "R9 Flow";
        Carry: Record "R9 Carry";
    begin
        Carry.Get(1);
        Flow.Get(1);
        if Flow.SystemRowVersion <= Carry.V then
            Error('flow row %1 not above row %2', Flow.SystemRowVersion, Carry.V);
    end;

    [Test]
    procedure C_CarryRowsSeen()
    var
        Carry: Record "R9 Carry";
    begin
        if Carry.Count() <> 0 then
            Error('carry rows %1', Carry.Count());
    end;
}

codeunit 89987 "R9 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Build: Codeunit "R9 Build";
    begin
        Build.Refused();
    end;
}
