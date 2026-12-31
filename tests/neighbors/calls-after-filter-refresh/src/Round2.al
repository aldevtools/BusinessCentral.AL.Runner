// Round 2: the thresholds, the second filters, the calls after Next, errors, RunObject and the deleted rows.
codeunit 77402 "CFR Round2 Tests"
{
    Subtype = Test;

    local procedure Seed(Rows: Integer)
    var
        Row: Record "CFR Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to Rows do
            Add(I, 1, 0);
        Commit();
    end;

    local procedure Add(No: Integer; Batch: Integer; Flag: Integer)
    var
        Row: Record "CFR Row";
    begin
        Row."No." := No;
        Row.Batch := Batch;
        Row.Flag := Flag;
        Row.Insert();
    end;

    local procedure Open(var P: TestPage "CFR Measured"; Rows: Integer)
    begin
        Seed(Rows);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
    end;

    // 41 rows of batch 1, then a second filter on Flag: Before rows sort before row 1, After rows behind it.
    local procedure Second(var P: TestPage "CFR Measured"; Kept: Boolean; Before: Integer; After: Integer)
    var
        Row: Record "CFR Row";
        I: Integer;
    begin
        Seed(41);
        for I := 1 to Before do
            Add(-I, 5, 7);
        for I := 1 to After do
            Add(100 + I, 5, 7);
        if Kept then begin
            Row.Get(1);
            Row.Flag := 7;
            Row.Modify();
        end;
        Commit();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
    end;

    local procedure Shows(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got %1, want %2', Actual, Expected);
    end;

    local procedure Insert(Rows: Integer; Count: Integer; Expected: Text)
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, Rows);
        case Count of
            4:
                P.InsFour.Invoke();
            5:
                P.InsFive.Invoke();
            6:
                P.InsSix.Invoke();
            10:
                P.InsTen.Invoke();
            40:
                P.InsForty.Invoke();
        end;
        Shows(P.NoCtl.Value(), Expected);
    end;

    [Test]
    procedure Insert5_39Rows()
    begin
        // The new-row line shows 0.
        Insert(39, 5, '0');
    end;

    [Test]
    procedure Insert6_39Rows()
    begin
        Insert(39, 6, '1');
    end;

    [Test]
    procedure Insert40_39Rows()
    begin
        Insert(39, 40, '1');
    end;

    [Test]
    procedure Insert4_41Rows()
    begin
        Insert(41, 4, '1');
    end;

    [Test]
    procedure Insert5_41Rows()
    begin
        Insert(41, 5, '1');
    end;

    [Test]
    procedure Insert10_20Rows()
    begin
        Insert(20, 10, '0');
    end;

    [Test]
    procedure Insert5_SecondaryKeyOnTheLine()
    var
        P: TestPage "CFR Key";
    begin
        Seed(39);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.InsFive.Invoke();
        // No measurement: main's answer.
        Shows(P.NoCtl.Value(), '1');
    end;

    local procedure SecondShows(Kept: Boolean; Before: Integer; After: Integer; Expected: Text)
    var
        P: TestPage "CFR Measured";
    begin
        Second(P, Kept, Before, After);
        P.BatchCtl.SetValue(7);
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), Expected);
    end;

    [Test]
    procedure Gone_3Before_0After()
    begin
        SecondShows(false, 3, 0, '-1');
    end;

    [Test]
    procedure Gone_42Before_0After()
    begin
        SecondShows(false, 42, 0, '-1');
    end;

    [Test]
    procedure Gone_42Before_40After()
    begin
        SecondShows(false, 42, 40, '101');
    end;

    [Test]
    procedure Gone_0Before_42After()
    begin
        SecondShows(false, 0, 42, '101');
    end;

    [Test]
    procedure Kept_0Before_42After()
    begin
        SecondShows(true, 0, 42, '1');
    end;

    [Test]
    procedure Kept_42Before_0After()
    begin
        SecondShows(true, 42, 0, '1');
    end;

    [Test]
    procedure Kept_42Before_19After()
    begin
        SecondShows(true, 42, 19, '1');
    end;

    [Test]
    procedure KeptAfterNext()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 41);
        P.Next();
        P.BatchCtl.SetValue(4);
        Shows(P.NoCtl.Value(), '2');
    end;

    [Test]
    procedure ActionAfterNext()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 41);
        P.Next();
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '2');
    end;

    [Test]
    procedure ActionAfterNextAndPrevious()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 41);
        P.Next();
        P.Next();
        P.Previous();
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '2');
    end;

    local procedure ErrorThenAction(Rows: Integer)
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, Rows);
        asserterror P.Fail.Invoke();
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '0');
    end;

    [Test]
    procedure ErrorThenAction_3Rows()
    begin
        ErrorThenAction(3);
    end;

    [Test]
    procedure ErrorThenAction_39Rows()
    begin
        ErrorThenAction(39);
    end;

    [Test]
    [HandlerFunctions('AnyCardHandler')]
    procedure RunCardThenAction_3Rows()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 3);
        P.RunCard.Invoke();
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '0');
    end;

    [Test]
    [HandlerFunctions('AnyCardHandler')]
    procedure RunCardThenAction_39Rows()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 39);
        P.RunCard.Invoke();
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '0');
    end;

    [Test]
    [HandlerFunctions('AnyCardHandler')]
    procedure RunCardOnRecThenAction_39Rows()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 39);
        P.RunCardOnRec.Invoke();
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '0');
    end;

    [PageHandler]
    procedure AnyCardHandler(var Card: TestPage "CFR Card")
    begin
        Card.Close();
    end;

    [Test]
    procedure Delete3_WithCurrRecord()
    var
        P: TestPage "CFR Current";
    begin
        Seed(41);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.RemoveThree.Invoke();
        Shows(P.NoCtl.Value(), '4');
    end;

    [Test]
    procedure Delete30_WithCurrRecord()
    var
        P: TestPage "CFR Current";
    begin
        Seed(41);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.RemoveThirty.Invoke();
        Shows(P.NoCtl.Value(), '31');
    end;

    [Test]
    procedure Delete30_WithoutCurrRecord()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 41);
        P.DelThirty.Invoke();
        Shows(P.NoCtl.Value(), '31');
    end;

    // The refusals.
    [Test]
    procedure Delete6_WithCurrRecord()
    var
        P: TestPage "CFR Current";
    begin
        Seed(41);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.RemoveSix.Invoke();
        Shows(P.NoCtl.Value(), '7');
    end;

    [Test]
    procedure Delete29_WithCurrRecord()
    var
        P: TestPage "CFR Current";
    begin
        Seed(41);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.RemoveTwentyNine.Invoke();
        Shows(P.NoCtl.Value(), '30');
    end;

    [Test]
    procedure ErrorAfterNext()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 41);
        P.Next();
        asserterror P.Fail.Invoke();
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '2');
    end;

    [Test]
    [HandlerFunctions('AnyCardHandler')]
    procedure RunCardAfterNext()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 41);
        P.Next();
        P.RunCard.Invoke();
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '2');
    end;

    [Test]
    [HandlerFunctions('AnyCardHandler')]
    procedure SetValueAfterRunCard()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.RunCard.Invoke();
        P.BatchCtl.SetValue(4);
        Shows(P.NoCtl.Value(), '1');
    end;
}
