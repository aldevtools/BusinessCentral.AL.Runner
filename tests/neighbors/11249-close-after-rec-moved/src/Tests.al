codeunit 77172 "NB CIA Tests"
{
    Subtype = Test;

    [Test]
    procedure Walk_Plain()
    var
        Page1: TestPage "NB CIA Plain";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.Walk.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure Unsaved()
    var
        Page1: TestPage "NB CIA Plain";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.Unsaved.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure FilterWalk()
    var
        Page1: TestPage "NB CIA Plain";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.FilterWalk.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure SetAscending()
    var
        Page1: TestPage "NB CIA Plain";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.Ascend.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure DeletedShown()
    var
        Page1: TestPage "NB CIA Plain";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.Deleted.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure RenamedShown()
    var
        Page1: TestPage "NB CIA Plain";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.Renamed.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure NoClose()
    var
        Page1: TestPage "NB CIA Plain";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.NoClose.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure CloseThenError()
    var
        Page1: TestPage "NB CIA Plain";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.CloseError.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure CloseTwice()
    var
        Page1: TestPage "NB CIA Plain";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.Twice.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure Veto()
    var
        Page1: TestPage "NB CIA Veto";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.Walk.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure FindTrigger()
    var
        Page1: TestPage "NB CIA Find";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.Walk.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure PageExtension()
    var
        Page1: TestPage "NB CIA Ext";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.Walk.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure Subscriber()
    var
        Page1: TestPage "NB CIA Subscribed";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.Walk.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure CardPage()
    var
        Page1: TestPage "NB CIA Card";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.Walk.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [Test]
    procedure PartOfCard()
    var
        Host: TestPage "NB CIA Host";
    begin
        Initialize();
        Host.OpenEdit();
        Log.Take();
        Host.Lines.Walk.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    local procedure Initialize()
    var
        Row: Record "NB CIA Row";
        No: Text;
    begin
        Row.DeleteAll();
        foreach No in 'A,B,C'.Split(',') do begin
            Row."No." := CopyStr(No, 1, 10);
            Row.Name := CopyStr(No, 1, 30);
            Row.Insert();
        end;
        Log.Take();
    end;

    local procedure Stored() Result: Text
    var
        Row: Record "NB CIA Row";
    begin
        if Row.FindSet() then
            repeat
                Result += Row."No." + '.' + Row.Name + ' ';
            until Row.Next() = 0;
    end;

    var
        Log: Codeunit "NB CIA Log";
}
