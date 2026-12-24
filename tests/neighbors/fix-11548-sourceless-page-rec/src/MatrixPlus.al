codeunit 78673 "SPM Plus Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PlusGoToKeyMove()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Plus";
        i: Integer;
    begin
        Head.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
        end;
        H.OpenEdit();
        
        H.Lines.V.SetValue('kept');
        Trace.Take();
        H.GoToKey(2);
        Error('log=%1 v=%2', Trace.Take(), H.Lines.V.Value());
    end;

    [Test]
    procedure PlusGoToKeyStay()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Plus";
        i: Integer;
    begin
        Head.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
        end;
        H.OpenEdit();
        H.GoToKey(2);
        H.Lines.V.SetValue('kept');
        Trace.Take();
        H.GoToKey(2);
        Error('log=%1 v=%2', Trace.Take(), H.Lines.V.Value());
    end;

    [Test]
    procedure PlusGoToRecordMove()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Plus";
        i: Integer;
    begin
        Head.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
        end;
        H.OpenEdit();
        
        H.Lines.V.SetValue('kept');
        Trace.Take();
        Head.Get(2); H.GoToRecord(Head);
        Error('log=%1 v=%2', Trace.Take(), H.Lines.V.Value());
    end;

    [Test]
    procedure PlusGoToRecordStay()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Plus";
        i: Integer;
    begin
        Head.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
        end;
        H.OpenEdit();
        H.GoToKey(2);
        H.Lines.V.SetValue('kept');
        Trace.Take();
        Head.Get(2); H.GoToRecord(Head);
        Error('log=%1 v=%2', Trace.Take(), H.Lines.V.Value());
    end;

    [Test]
    procedure PlusFirst()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Plus";
        i: Integer;
    begin
        Head.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
        end;
        H.OpenEdit();
        H.GoToKey(2);
        H.Lines.V.SetValue('kept');
        Trace.Take();
        H.First();
        Error('log=%1 v=%2', Trace.Take(), H.Lines.V.Value());
    end;

    [Test]
    procedure PlusNext()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Plus";
        i: Integer;
    begin
        Head.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
        end;
        H.OpenEdit();
        
        H.Lines.V.SetValue('kept');
        Trace.Take();
        H.Next();
        Error('log=%1 v=%2', Trace.Take(), H.Lines.V.Value());
    end;

    [Test]
    procedure PlusLast()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Plus";
        i: Integer;
    begin
        Head.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
        end;
        H.OpenEdit();
        
        H.Lines.V.SetValue('kept');
        Trace.Take();
        H.Last();
        Error('log=%1 v=%2', Trace.Take(), H.Lines.V.Value());
    end;

    [Test]
    procedure PlusPrevious()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Plus";
        i: Integer;
    begin
        Head.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
        end;
        H.OpenEdit();
        H.GoToKey(2);
        H.Lines.V.SetValue('kept');
        Trace.Take();
        H.Previous();
        Error('log=%1 v=%2', Trace.Take(), H.Lines.V.Value());
    end;

    [Test]
    procedure PlusFindFirstField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Plus";
        i: Integer;
    begin
        Head.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
        end;
        H.OpenEdit();
        
        H.Lines.V.SetValue('kept');
        Trace.Take();
        H.FindFirstField(H."No.", 2);
        Error('log=%1 v=%2', Trace.Take(), H.Lines.V.Value());
    end;

    [Test]
    procedure PlusFindNextField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Plus";
        i: Integer;
    begin
        Head.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
        end;
        H.OpenEdit();
        
        H.Lines.V.SetValue('kept');
        Trace.Take();
        H.FindNextField(H."No.", 2);
        Error('log=%1 v=%2', Trace.Take(), H.Lines.V.Value());
    end;

    [Test]
    procedure PlusFindPreviousField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Plus";
        i: Integer;
    begin
        Head.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
        end;
        H.OpenEdit();
        H.GoToKey(3);
        H.Lines.V.SetValue('kept');
        Trace.Take();
        H.FindPreviousField(H."No.", 2);
        Error('log=%1 v=%2', Trace.Take(), H.Lines.V.Value());
    end;

    [Test]
    procedure PlusFilterKeeps()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Plus";
        i: Integer;
    begin
        Head.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
        end;
        H.OpenEdit();
        H.GoToKey(2);
        H.Lines.V.SetValue('kept');
        Trace.Take();
        H.Filter.SetFilter("No.", '2..3');
        Error('log=%1 v=%2', Trace.Take(), H.Lines.V.Value());
    end;

    [Test]
    procedure PlusFilterNone()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Plus";
        i: Integer;
    begin
        Head.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
        end;
        H.OpenEdit();
        H.GoToKey(2);
        H.Lines.V.SetValue('kept');
        Trace.Take();
        H.Filter.SetFilter("No.", '9');
        Error('log=%1 v=%2', Trace.Take(), H.Lines.V.Value());
    end;

}
