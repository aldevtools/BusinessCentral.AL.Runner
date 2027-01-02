table 50102 "CL Key Class"
{
    fields
    {
        field(1; Typ; Code[10]) { }
        field(2; "Code"; Code[10]) { }
    }
    keys { key(PK; Typ, "Code") { Clustered = true; } }
}

table 50103 "CL Key User"
{
    fields
    {
        field(1; PK; Integer) { }
        field(11; K; Code[10]) { TableRelation = "CL Key Class".Code where(Typ = const('A')); }
        field(12; F; Code[10]) { TableRelation = "CL Key Class".Code where(Typ = filter('A')); }
    }
    keys { key(PK; PK) { Clustered = true; } }
}

table 50104 "CL Date Class"
{
    fields
    {
        field(1; Day; Date) { }
        field(2; "Code"; Code[10]) { }
    }
    keys { key(PK; Day, "Code") { Clustered = true; } }
}

table 50105 "CL Date User"
{
    fields
    {
        field(1; PK; Integer) { }
        field(11; F; Code[10]) { TableRelation = "CL Date Class".Code where(Day = filter(20260101D)); }
    }
    keys { key(PK; PK) { Clustered = true; } }
}

codeunit 50106 "CL Key Tests"
{
    Subtype = Test;

    local procedure Cell(OldTyp: Code[10]; NewTyp: Code[10]): Text
    var
        C: Record "CL Key Class";
        U: Record "CL Key User";
    begin
        C.DeleteAll();
        U.DeleteAll();
        C.Typ := OldTyp;
        C.Code := 'M';
        C.Insert();
        U.PK := 1;
        U.K := 'M';
        U.F := 'M';
        U.Insert();
        C.Rename(NewTyp, 'Z');
        U.Get(1);
        exit(U.K + ',' + U.F);
    end;

    [Test]
    procedure KeyConditionMatchesTheOldRow()
    begin
        Error(Cell('A', 'D'));
    end;

    [Test]
    procedure KeyConditionMatchesTheNewRow()
    begin
        Error(Cell('D', 'A'));
    end;

    [Test]
    procedure KeyConditionMatchesBothRows()
    begin
        Error(Cell('A', 'A'));
    end;

    [Test]
    procedure DateKeyConditionKeepsTheNewRow()
    var
        C: Record "CL Date Class";
        U: Record "CL Date User";
    begin
        C.Day := 20260101D;
        C.Code := 'M';
        C.Insert();
        U.PK := 1;
        U.F := 'M';
        U.Insert();
        C.Rename(20260202D, 'Z');
        U.Get(1);
        Error(U.F);
    end;
}
