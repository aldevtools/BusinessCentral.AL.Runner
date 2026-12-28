// An OnAfterLogin subscriber sets a group 1 filter and takes it back with the variable that holds it, and sets one on a second table
// that stays. Main runs every call here, so every test runs as on main: no reader ignores a set (first table), and no call main
// refuses ran (second table).
table 97960 "G1C Row"
{
    fields { field(1; Id; Code[10]) { } field(2; Flag; Boolean) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 97962 "G1C Kept"
{
    fields { field(1; Id; Code[10]) { } field(2; Flag; Boolean) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 97961 "G1C Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; RowId; Code[10]) { TableRelation = "G1C Row"; }
        field(3; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("G1C Row"); }
        field(4; KeptCnt; Integer) { FieldClass = FlowField; CalcFormula = count("G1C Kept"); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

query 97960 "G1C Query"
{
    elements { dataitem(Rows; "G1C Row") { column(Id; Id) { } } }
}

codeunit 97960 "G1C Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var R: Record "G1C Row"; K: Record "G1C Kept"; H: Record "G1C Host"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := 'R' + Format(I); R.Flag := I mod 2 = 0; R.Insert();
            K.Id := R.Id; K.Flag := R.Flag; K.Insert();
        end;
        H.Id := 1; H.Insert();
    end;
}

codeunit 97961 "G1C Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var Holder: Record "G1C Row"; Kept: Record "G1C Kept"; H: Record "G1C Host";
    begin
        // The install session has a login too: main refuses the install code's Insert under a set.
        if not H.Get(1) then exit;
        Holder.FilterGroup(1); Holder.SetRange(Flag, true); Holder.SetRange(Flag);
        Kept.FilterGroup(1); Kept.SetRange(Flag, true);
    end;
}

codeunit 97970 "G1C Tests"
{
    Subtype = Test;

    [Test]
    procedure FlowField()
    var H: Record "G1C Host";
    begin
        H.Get(1); H.CalcFields(Cnt);
        if H.Cnt <> 5 then Error('count %1', H.Cnt);
    end;

    [Test]
    procedure QueryRows()
    var Q: Query "G1C Query"; Seen: Integer;
    begin
        Q.Open(); while Q.Read() do Seen += 1; Q.Close();
        if Seen <> 5 then Error('query %1', Seen);
    end;

    [Test]
    procedure Relation()
    var H: Record "G1C Host";
    begin
        H.Get(1); H.Validate(RowId, 'R1');
    end;

    [Test]
    procedure KeptFlowField()
    var H: Record "G1C Host";
    begin
        H.Get(1); H.CalcFields(KeptCnt);
        if H.KeptCnt <> 5 then Error('count %1', H.KeptCnt);
    end;
}
