codeunit 78671 "SPM Doc Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DocGoToKeyMove()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Doc";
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
    procedure DocGoToKeyStay()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Doc";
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
    procedure DocGoToRecordMove()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Doc";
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
    procedure DocGoToRecordStay()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Doc";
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
    procedure DocFirst()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Doc";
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
    procedure DocNext()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Doc";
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
    procedure DocLast()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Doc";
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
    procedure DocPrevious()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Doc";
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
    procedure DocFindFirstField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Doc";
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
    procedure DocFindNextField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Doc";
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
    procedure DocFindPreviousField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Doc";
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
    procedure DocFilterKeeps()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Doc";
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
    procedure DocFilterNone()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Doc";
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
