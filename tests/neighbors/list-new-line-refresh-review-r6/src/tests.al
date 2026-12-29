codeunit 50139 "R6 Tests"
{
    Subtype = Test;

    [Test]
    procedure SetValue_New_Close()
    var
        P: TestPage "HF New Rows";
    begin
        KeyRows(3, 1, 2);
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.New();
        P.Close();
    end;

    [Test]
    procedure SetValue_New_OK()
    var
        P: TestPage "HF New Rows";
    begin
        KeyRows(3, 1, 2);
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.New();
        P.OK().Invoke();
    end;

    [Test]
    procedure SetValue_New_New_Close()
    var
        P: TestPage "HF New Rows";
    begin
        KeyRows(3, 1, 2);
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.New();
        P.New();
        P.Close();
    end;

    [Test]
    procedure SetValue_New_HeaderValue_Close()
    var
        P: TestPage "HF New Rows";
    begin
        KeyRows(3, 1, 2);
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.New();
        P.PlainCtl.SetValue(1);
        P.Close();
    end;

    [Test]
    procedure SetValue_New_TypedValue_Close()
    var
        P: TestPage "HF New Rows";
    begin
        KeyRows(3, 1, 2);
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.New();
        P.NoteCtl.SetValue('zz');
        P.Close();
    end;

    [Test]
    procedure SetValue_Close()
    var
        P: TestPage "HF New Rows";
    begin
        KeyRows(3, 1, 2);
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.Close();
    end;

    [Test]
    procedure SetValue_TypedValue_Close()
    var
        P: TestPage "HF New Rows";
    begin
        KeyRows(3, 1, 2);
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoteCtl.SetValue('zz');
        P.Close();
    end;

    [Test]
    [HandlerFunctions('Said')]
    procedure XRecRead_FirstFilter_OneRow()
    var
        P: TestPage "HF XRec Rows";
        Trace: Codeunit "HF Trace";
    begin
        KeyRows(3, 1, 1);
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        Message(Trace.Take());
    end;

    [Test]
    [HandlerFunctions('Said')]
    procedure XRecRead_FirstFilter_FourRows()
    var
        P: TestPage "HF XRec Rows";
        Trace: Codeunit "HF Trace";
    begin
        KeyRows(3, 1, 4);
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        Message(Trace.Take());
    end;

    [Test]
    procedure PreviousOntoALeftRow()
    var
        P: TestPage "HS Plain";
        Row: Record "HS Row";
        Trace: Codeunit "HS Trace";
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Rank := I;
            Row.Insert();
        end;
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        Trace.Start('SaveRank');
        P.Act.Invoke();
        P.First();
        P.Previous();
    end;

    [Test]
    procedure AssignThenClose()
    var
        P: TestPage "HS Plain";
        Row: Record "HS Row";
        Trace: Codeunit "HS Trace";
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Rank := I;
            Row.Insert();
        end;
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        Trace.Start('SaveSetClose');
        P.Act.Invoke();
    end;

    [Test]
    procedure StoreEmptiesTheView()
    var
        P: TestPage "HS Moved";
        Row: Record "HS Moved Row";
        Trace: Codeunit "HS Trace";
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Rank := I;
            Row.Insert();
        end;
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        Trace.Start('Empty');
        P.Act.Invoke();
    end;

    [Test]
    procedure Store_Close()
    var
        P: TestPage "HS Plain";
        Row: Record "HS Row";
        Trace: Codeunit "HS Trace";
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Rank := I;
            Row.Insert();
        end;
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        Trace.Start('SaveClose');
        P.Act.Invoke();
    end;

    [Test]
    procedure Store_Close_OnQueryClosePage()
    var
        P: TestPage "HS Closing";
        Row: Record "HS Row";
        Trace: Codeunit "HS Trace";
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Rank := I;
            Row.Insert();
        end;
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        Trace.Start('SaveClose');
        P.Act.Invoke();
    end;

    [Test]
    procedure Store_Close_OnClosePage()
    var
        P: TestPage "HS Closed";
        Row: Record "HS Row";
        Trace: Codeunit "HS Trace";
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Rank := I;
            Row.Insert();
        end;
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        Trace.Start('SaveClose');
        P.Act.Invoke();
    end;

    local procedure KeyRows(Batch: Integer; First: Integer; Last: Integer)
    var
        Row: Record "HF Row";
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := Batch;
        for I := First to Last do begin
            Row."No." := CopyStr(Format(1000 + I), 2);
            Row.Insert();
        end;
    end;

    [MessageHandler]
    procedure Said(Message: Text[1024])
    begin
    end;
}
