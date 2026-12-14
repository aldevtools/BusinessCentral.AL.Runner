// Neighbors of the failed-step mark (new-line-failed-step-blank): the pinned cell, its readers, and the facts
// the mark does not read (a view with rows, another page code, a write before the failing one).
codeunit 73690 "NL FS Neighbor Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT FU Log";

    local procedure Seed(B3Row: Boolean; Second: Integer)
    var
        Line: Record "LT FU Line";
    begin
        Line.DeleteAll();
        AddLine('B2', 10000, 'B');
        AddLine('B2', 20000, 'D');
        if B3Row then
            AddLine('B3', 10000, 'C');
        Log.SetSteps(false, Second, false, 0);
        Log.Take();
    end;

    local procedure AddLine(Batch: Code[10]; LineNo: Integer; No: Code[20])
    var
        Line: Record "LT FU Line";
    begin
        Line."Batch Name" := Batch;
        Line."Line No." := LineNo;
        Line."No." := No;
        Line.Insert();
    end;

    [TryFunction]
    local procedure TryBoom(var P: TestPage "LT FU Worksheet")
    begin
        P.Boom.SetValue(1);
    end;

    [TryFunction]
    local procedure TryBoomOther(var P: TestPage "LT FU Worksheet Other")
    begin
        P.Boom.SetValue(1);
    end;

    local procedure Check(What: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected [%2] but was [%3]', What, Expected, Actual);
    end;

    // The pinned cell: the line reads blank after the failed step (StaleUpdateNewLine.al:522 `after boom` `/:`).
    [Test]
    procedure Cell_LineNoBlank()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Seed(false, 0);
        P.OpenEdit();
        Check('boom', 'No', Format(TryBoom(P)));
        Check('after boom', '/', P."Line No.".Value() + '/' + P."No.".Value());
    end;

    // Reader: Next answers No (:526 `next` `No//:`).
    [Test]
    procedure Reader_Next()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Seed(false, 0);
        P.OpenEdit();
        if TryBoom(P) then;
        Check('next', 'No', Format(P.Next()));
        P.Close();
    end;

    // Reader: a page-code CurrPage.Update(false) reads the view again (:722 ff., as without the failed step).
    [Test]
    procedure Reader_UpdateFalseRefreshes()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Seed(false, 3);
        P.OpenEdit();
        if TryBoom(P) then;
        P.CurrentBatch.SetValue('B2');
        Check('current', '10000/B', P."Line No.".Value() + '/' + P."No.".Value());
    end;

    // Neighbor: the view has a row (the page stands on it, not on an untouched new-row line): main's result.
    [Test]
    procedure Neighbor_ViewWithRow()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Seed(true, 0);
        P.OpenEdit();
        if TryBoom(P) then;
        Log.Take();
        Check('after boom', '10000', P."Line No.".Value());
    end;

    // Neighbor: another page code (one more line in OnOpenPage): blank, page code is not read (StaleUpdateNewLineFacts.al:657).
    [Test]
    procedure Neighbor_OtherPageCode()
    var
        P: TestPage "LT FU Worksheet Other";
    begin
        Seed(false, 0);
        P.OpenEdit();
        if TryBoomOther(P) then;
        Check('after boom', '', P."Line No.".Value());
    end;

    // Neighbor: a successful write before the failing one: blank (StaleUpdateNewLine.al:2971 Fact_Ws_EarlierBatchWrite).
    [Test]
    procedure Neighbor_EarlierWrite()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Seed(false, 0);
        P.OpenEdit();
        P.CurrentBatch.SetValue('B3');
        if TryBoom(P) then;
        Check('after boom', '', P."Line No.".Value());
    end;

    // Reader: First() answers No after the failed step (StaleUpdateNewLine.al:2034 Method_Ws_First).
    [Test]
    procedure Reader_First()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Seed(false, 0);
        P.OpenEdit();
        if TryBoom(P) then;
        Check('first', 'No', Format(P.First()));
    end;
}
