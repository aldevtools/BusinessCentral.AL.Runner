codeunit 81251 "OR Request Tests"
{
    Subtype = Test;

    var
        Seen: Codeunit "OR Seen";

    local procedure SeedDb()
    var
        Row: Record "OR Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 5 do begin
            Row.Id := i;
            if i in [2, 3, 4] then
                Row.Grp := 'A'
            else
                Row.Grp := 'B';
            Row.Insert();
        end;
        Commit();
    end;

    local procedure Expect(Expected: Integer; Actual: Integer; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;

    [Test]
    [HandlerFunctions('RequestFirstHandler')]
    procedure RequestPage_FirstThenOK()
    begin
        SeedDb();
        Seen.Reset();
        Report.RunModal(Report::"OR Request Rec", true, false);
        Expect(2, Seen.Get('pre'), 'pre');
    end;

    [Test]
    [HandlerFunctions('RequestOKHandler')]
    procedure RequestPage_OKWithoutMove()
    begin
        SeedDb();
        Seen.Reset();
        Report.RunModal(Report::"OR Request Rec", true, false);
    end;

    [RequestPageHandler]
    procedure RequestFirstHandler(var RP: TestRequestPage "OR Request Rec")
    begin
        RP.First();
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure RequestOKHandler(var RP: TestRequestPage "OR Request Rec")
    begin
        RP.OK().Invoke();
    end;
}
