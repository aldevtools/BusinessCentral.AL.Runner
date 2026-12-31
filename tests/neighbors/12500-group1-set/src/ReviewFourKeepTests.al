codeunit 79871 "NB G1 Review Four Keep Tests"
{
    Subtype = Test;

    // The export began under no set, so a set of a type no test changes leaves it its rows: the answer without the set.
    [Test]
    procedure Export_SetMadeByTheTrigger_Code_KeepsItsRows()
    var
        A: Record "NB G1 Rewrite Code";
        I: Integer;
        Target: Record "NB G1 Export" temporary;
        X: XmlPort "NB G1 Rewrite Code";
        Out: OutStream;
    begin
        for I := 1 to 6 do begin
            A.Id := I;
            A.Cd := 'A';
            A.Insert();
        end;
        Target.Bl.CreateOutStream(Out);
        X.SetDestination(Out);
        X.Export();
        if X.Exported() <> '123456' then
            Error('exported %1', X.Exported());
    end;

    // A temporary element reads no set, also after its trigger changed the set of the table.
    [Test]
    procedure Export_TemporaryElement_KeepsItsRows()
    var
        A: Record "NB G1 Rewrite Big";
        Target: Record "NB G1 Export" temporary;
        X: XmlPort "NB G1 Rewrite Temp";
        Out: OutStream;
    begin
        A.FilterGroup(1);
        A.SetView('WHERE(Field2=FILTER(1))');
        Target.Bl.CreateOutStream(Out);
        X.SetDestination(Out);
        X.Export();
        if X.Exported() <> '123' then
            Error('exported %1', X.Exported());
    end;

    // No cell merges a lookup of its own table into a set of SetRange: the set stays as SetRange left it.
    [Test]
    procedure SetView_UnservedOverSetRange_KeepsTheSet()
    var
        A: Record "NB G1 Range Lookup";
        I: Integer;
    begin
        for I := 1 to 3 do begin
            A.Id := I;
            A.Tag := I div 2;
            A.Grp := 7;
            A.Insert();
        end;
        A.FilterGroup(1);
        A.SetRange(Tag, 1);
        A.SetView('WHERE(Field4=FILTER(1))');
        A.FilterGroup(0);
        if A.Count() <> 2 then
            Error('count %1', A.Count());
    end;

    // The same write by a variable that does not hold the set.
    [Test]
    procedure SetView_UnservedOverSetRange_OtherVariable()
    var
        A: Record "NB G1 Range Lookup";
        B: Record "NB G1 Range Lookup";
        I: Integer;
    begin
        for I := 1 to 3 do begin
            A.Id := I;
            A.Tag := I div 2;
            A.Grp := 7;
            A.Insert();
        end;
        A.FilterGroup(1);
        A.SetRange(Tag, 1);
        A.FilterGroup(0);
        B.FilterGroup(1);
        B.SetView('WHERE(Field4=FILTER(1))');
        B.FilterGroup(0);
        if A.Count() <> 2 then
            Error('count %1', A.Count());
    end;
}

table 79877 "NB G1 Range Lookup"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
        field(3; Grp; Integer) { }
        field(4; FLook; Integer) { FieldClass = FlowField; CalcFormula = lookup("NB G1 Range Lookup".Id where(Grp = field(Grp))); }
    }
    keys { key(PK; Id) { } }
}
