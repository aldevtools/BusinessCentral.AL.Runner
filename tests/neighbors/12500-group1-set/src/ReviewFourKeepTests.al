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
}
