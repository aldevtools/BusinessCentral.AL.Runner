codeunit 79980 "NB TG FlowFieldFilter"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TG Row" temporary;
        Setup: Codeunit "NB TG Setup";
        P: TestPage "NB TG FlowField";
    begin
        Setup.Set(29, 30);
        P.OpenView();
        P.Filter.SetFilter(Look, 'YES');
        Row."No." := 29;
        if not P.GoToRecord(Row) then
            Error('row 29 not found');
        if P."No.".AsInteger() <> 29 then
            Error('expected 29, on %1', P."No.".Value());
        Row."No." := 30;
        if not P.GoToRecord(Row) then
            Error('row 30 not found');
        if P."No.".AsInteger() <> 30 then
            Error('expected 30, on %1', P."No.".Value());
        P.Close();
    end;
}
