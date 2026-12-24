codeunit 78675 "SPM Sheet Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SheetNext()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Sheet";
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
    procedure SheetLast()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Sheet";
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
    procedure SheetGoToKeyMove()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Sheet";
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
    procedure SheetGoToKeyStay()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Sheet";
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
    procedure SheetGoToRecordMove()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Sheet";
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
    procedure SheetGoToRecordStay()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Sheet";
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
    procedure SheetFirst()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Sheet";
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
    procedure SheetPrevious()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Sheet";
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
    procedure SheetFindFirstField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Sheet";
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
    procedure SheetFindNextField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Sheet";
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
    procedure SheetFindPreviousField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Sheet";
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
    procedure SheetFilterKeeps()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Sheet";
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
    procedure SheetFilterNone()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Sheet";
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
