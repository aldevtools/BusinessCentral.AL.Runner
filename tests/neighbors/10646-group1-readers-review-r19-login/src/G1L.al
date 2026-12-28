// An OnAfterLogin subscriber writes the group 1 set of a table through a variable that does not hold it: main refuses that call and
// runs no test. Each reader below takes rows and does not ask the set: main's rows (five) are not the set's (two).
table 97960 "G1L Row"
{
    fields { field(1; Id; Code[10]) { } field(2; Flag; Boolean) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 97961 "G1L Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; RowId; Code[10]) { TableRelation = "G1L Row"; }
        field(3; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("G1L Row"); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

query 97960 "G1L Query"
{
    elements { dataitem(Rows; "G1L Row") { column(Id; Id) { } } }
}

codeunit 97960 "G1L Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var R: Record "G1L Row"; H: Record "G1L Host"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := 'R' + Format(I); R.Flag := I mod 2 = 0; R.Insert();
        end;
        H.Id := 1; H.Insert();
    end;
}

codeunit 97961 "G1L Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var Holder, Other : Record "G1L Row";
    begin
        Holder.FilterGroup(1); Holder.SetRange(Flag, false);
        Other.FilterGroup(1); Other.SetRange(Flag, true);
    end;
}

codeunit 97962 "G1L Reads"
{
    procedure FlowField()
    var H: Record "G1L Host";
    begin
        H.Get(1); H.CalcFields(Cnt);
        if H.Cnt <> 5 then Error('count %1', H.Cnt);
    end;

    procedure QueryRows()
    var Q: Query "G1L Query"; Seen: Integer;
    begin
        Q.Open(); while Q.Read() do Seen += 1; Q.Close();
        if Seen <> 5 then Error('query %1', Seen);
    end;

    procedure Relation()
    var H: Record "G1L Host";
    begin
        H.Get(1); H.Validate(RowId, 'R1');
    end;
}

codeunit 97970 "G1L First"
{
    Subtype = Test;

    [Test] procedure FlowField() var R: Codeunit "G1L Reads"; begin R.FlowField(); end;
    [Test] procedure QueryRows() var R: Codeunit "G1L Reads"; begin R.QueryRows(); end;
    [Test] procedure Relation() var R: Codeunit "G1L Reads"; begin R.Relation(); end;
}

// The next codeunit's session: its login runs again or is taken over from the first.
codeunit 97971 "G1L Second"
{
    Subtype = Test;

    [Test] procedure FlowField() var R: Codeunit "G1L Reads"; begin R.FlowField(); end;
    [Test] procedure QueryRows() var R: Codeunit "G1L Reads"; begin R.QueryRows(); end;
    [Test] procedure Relation() var R: Codeunit "G1L Reads"; begin R.Relation(); end;
}
