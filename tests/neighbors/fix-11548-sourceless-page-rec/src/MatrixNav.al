codeunit 78676 "SPM Nav Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NavNext()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Nav";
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
    procedure NavLast()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Nav";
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
    procedure NavGoToKeyMove()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Nav";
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
    procedure NavGoToKeyStay()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Nav";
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
    procedure NavGoToRecordMove()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Nav";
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
    procedure NavGoToRecordStay()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Nav";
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
    procedure NavFirst()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Nav";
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
    procedure NavPrevious()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Nav";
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
    procedure NavFindFirstField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Nav";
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
    procedure NavFindNextField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Nav";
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
    procedure NavFindPreviousField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Nav";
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
    procedure NavFilterKeeps()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Nav";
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
    procedure NavFilterNone()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Nav";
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
