// Neighbor shapes that keep main's reading, apart from the tests main refuses so no refusal flags them.
codeunit 130406 "NOT Kept"
{
    Subtype = Test;

    var
        Helper: Codeunit "NOT Helper";

    [Test]
    procedure Filter_Caption_NamesOtherMember()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Swap, 'Closed');
        Error('R=%1|%2', Row.Count(), Row.GetFilter(Swap));
    end;

    [Test]
    procedure NumberLength_OnInteger()
    var
        I: Integer;
    begin
        I := 2;
        Error('R=[%1]', Format(I, 5, '<Number>'));
    end;
}
