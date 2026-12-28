// An OnCompanyOpenCompleted subscriber writes the group 1 set of a table through a variable that does not hold it: main refuses
// that call and runs no test. Each reader below takes rows and does not ask the set.
table 97960 "G1O Row"
{
    fields { field(1; Id; Code[10]) { } field(2; Flag; Boolean) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 97961 "G1O Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; RowId; Code[10]) { TableRelation = "G1O Row"; }
        field(3; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("G1O Row"); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

query 97960 "G1O Query"
{
    elements { dataitem(Rows; "G1O Row") { column(Id; Id) { } } }
}

codeunit 97960 "G1O Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var R: Record "G1O Row"; H: Record "G1O Host"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := 'R' + Format(I); R.Flag := I mod 2 = 0; R.Insert();
        end;
        H.Id := 1; H.Insert();
    end;
}

codeunit 97961 "G1O Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OpenCompleted()
    var Holder, Other : Record "G1O Row";
    begin
        Holder.FilterGroup(1); Holder.SetRange(Flag, false);
        Other.FilterGroup(1); Other.SetRange(Flag, true);
    end;
}

codeunit 97962 "G1O Reads"
{
    procedure FlowField()
    var H: Record "G1O Host";
    begin
        H.Get(1); H.CalcFields(Cnt);
        if H.Cnt <> 5 then Error('count %1', H.Cnt);
    end;

    procedure QueryRows()
    var Q: Query "G1O Query"; Seen: Integer;
    begin
        Q.Open(); while Q.Read() do Seen += 1; Q.Close();
        if Seen <> 5 then Error('query %1', Seen);
    end;

    procedure Relation()
    var H: Record "G1O Host";
    begin
        H.Get(1); H.Validate(RowId, 'R1');
    end;
}

codeunit 97970 "G1O First"
{
    Subtype = Test;

    [Test] procedure FlowField() var R: Codeunit "G1O Reads"; begin R.FlowField(); end;
    [Test] procedure QueryRows() var R: Codeunit "G1O Reads"; begin R.QueryRows(); end;
    [Test] procedure Relation() var R: Codeunit "G1O Reads"; begin R.Relation(); end;
}

// The next codeunit's session: its company open runs again or is taken over from the first.
codeunit 97971 "G1O Second"
{
    Subtype = Test;

    [Test] procedure FlowField() var R: Codeunit "G1O Reads"; begin R.FlowField(); end;
    [Test] procedure QueryRows() var R: Codeunit "G1O Reads"; begin R.QueryRows(); end;
    [Test] procedure Relation() var R: Codeunit "G1O Reads"; begin R.Relation(); end;
}
