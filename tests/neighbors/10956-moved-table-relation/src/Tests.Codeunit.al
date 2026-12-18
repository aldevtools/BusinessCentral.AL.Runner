codeunit 50150 "NB Moved Relation Tests"
{
    Subtype = Test;

    [Test]
    procedure RelationOntoMovedTablesTheCheckDoesNotJudge()
    var
        S: Record "NB Source";
    begin
        S.Id := 1;
        S.Insert();
        S.CalcFields(TotalSelf);
    end;

    [Test]
    procedure RecordVariablesOfMovedTablesTheCheckDoesNotJudge()
    var
        A: Record "NB Moved To Self";
        B: Record "NB Moved To Dependency";
        C: Record "NB Moved No Reason";
        D: Record "NB Pending";
    begin
        A.Code := 'A';
        A.Insert();
        B.Code := 'B';
        B.Insert();
        C.Code := 'C';
        C.Insert();
        D.Code := 'D';
        D.Insert();
    end;
}
