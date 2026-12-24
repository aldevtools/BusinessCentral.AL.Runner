codeunit 78672 "SPM Card Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CardNext()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Card";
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
    procedure CardLast()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Card";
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
    procedure CardGoToKeyMove()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Card";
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
    procedure CardGoToKeyStay()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Card";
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
    procedure CardGoToRecordMove()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Card";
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
    procedure CardGoToRecordStay()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Card";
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
    procedure CardFirst()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Card";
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
    procedure CardPrevious()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Card";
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
    procedure CardFindFirstField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Card";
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
    procedure CardFindNextField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Card";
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
    procedure CardFindPreviousField()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Card";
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
    procedure CardFilterKeeps()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Card";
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
    procedure CardFilterNone()
    var
        Head: Record "SP Head";
        Trace: Codeunit "SP Trace";
        H: TestPage "SPM Card";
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
