codeunit 77172 "NB CIA Walk_Plain"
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

codeunit 77173 "NB CIA Unsaved"
{
    Subtype = Test;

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

codeunit 77174 "NB CIA FilterWalk"
{
    Subtype = Test;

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

codeunit 77175 "NB CIA SetAscending"
{
    Subtype = Test;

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

codeunit 77176 "NB CIA DeletedShown"
{
    Subtype = Test;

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

codeunit 77177 "NB CIA RenamedShown"
{
    Subtype = Test;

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

codeunit 77178 "NB CIA NoClose"
{
    Subtype = Test;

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

codeunit 77179 "NB CIA CloseThenError"
{
    Subtype = Test;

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

codeunit 77180 "NB CIA CloseTwice"
{
    Subtype = Test;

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

codeunit 77181 "NB CIA Veto"
{
    Subtype = Test;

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

codeunit 77182 "NB CIA FindTrigger"
{
    Subtype = Test;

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

codeunit 77183 "NB CIA PageExtension"
{
    Subtype = Test;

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

codeunit 77184 "NB CIA SubscriberShape"
{
    Subtype = Test;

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

codeunit 77185 "NB CIA CardPage"
{
    Subtype = Test;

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

codeunit 77186 "NB CIA PartOfCard"
{
    Subtype = Test;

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

codeunit 77187 "NB CIA TestFilter"
{
    Subtype = Test;

    [Test]
    procedure TestFilter()
    var
        Page1: TestPage "NB CIA Plain";
    begin
        Initialize();
        Page1.OpenEdit();
        Page1.Filter.SetFilter(Name, '<>Q');
        Log.Take();
        Page1.Walk.Invoke();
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

codeunit 77188 "NB CIA SaveThenClose"
{
    Subtype = Test;

    [Test]
    procedure SaveThenClose()
    var
        Page1: TestPage "NB CIA Save";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.Walk.Invoke();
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

codeunit 77189 "NB CIA QueryCloseError"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CloseMessage')]
    procedure QueryCloseError()
    var
        Page1: TestPage "NB CIA QueryError";
    begin
        Initialize();
        Page1.OpenView();
        Log.Take();
        Page1.Walk.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
        Log.Add('M ' + Message);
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

codeunit 77190 "NB CIA ErrorThenAllow"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CloseMessage')]
    procedure ErrorThenAllow()
    var
        Page1: TestPage "NB CIA ErrorOnce";
    begin
        Initialize();
        Page1.OpenView();
        Log.Take();
        Page1.Walk.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
        Log.Add('M ' + Message);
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

codeunit 77191 "NB CIA PageRunError"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('Ran,CloseMessage')]
    procedure PageRunError()
    begin
        Initialize();
        Log.Take();
        Page.Run(Page::"NB CIA QueryError");
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [PageHandler]
    procedure Ran(var Page1: TestPage "NB CIA QueryError")
    begin
        Page1.Walk.Invoke();
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
        Log.Add('M ' + Message);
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

codeunit 77192 "NB CIA PageRunDrop"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('Ran,CloseMessage')]
    procedure PageRunDrop()
    begin
        Initialize();
        Log.Take();
        Page.Run(Page::"NB CIA Gone");
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [PageHandler]
    procedure Ran(var Page1: TestPage "NB CIA Gone")
    begin
        Page1.Drop.Invoke();
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
        Log.Add('M ' + Message);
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

codeunit 77193 "NB CIA ErrorThenAllowEdit"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CloseMessage')]
    procedure ErrorThenAllowEdit()
    var
        Page1: TestPage "NB CIA ErrorOnce";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.Walk.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
        Log.Add('M ' + Message);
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

codeunit 77194 "NB CIA SortedDrop"
{
    Subtype = Test;

    [Test]
    procedure SortedDrop()
    var
        Page1: TestPage "NB CIA Gone";
    begin
        Initialize();
        Page1.OpenView();
        Page1.Filter.Ascending(false);
        Log.Take();
        Page1.Drop.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
        Log.Add('M ' + Message);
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

codeunit 77195 "NB CIA ErrorNoRead"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CloseMessage')]
    procedure ErrorNoRead()
    var
        Page1: TestPage "NB CIA ErrorNoRead";
    begin
        Initialize();
        Page1.OpenView();
        Log.Take();
        Page1.Walk.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
        Log.Add('M ' + Message);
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

codeunit 77196 "NB CIA MarkedDrop"
{
    Subtype = Test;

    [Test]
    procedure MarkedDrop()
    var
        Page1: TestPage "NB CIA Gone";
    begin
        Initialize();
        Page1.OpenView();
        Page1.GoToKey('B');
        Log.Take();
        Page1.DropMarked.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
        Log.Add('M ' + Message);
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

codeunit 77197 "NB CIA ErrorThenAllowStay"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CloseMessage')]
    procedure ErrorThenAllowStay()
    var
        Page1: TestPage "NB CIA ErrorOnce";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.CloseOnly.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
        Log.Add('M ' + Message);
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

codeunit 77198 "NB CIA WalkDrop"
{
    Subtype = Test;

    [Test]
    procedure WalkDrop()
    var
        Page1: TestPage "NB CIA Gone";
    begin
        Initialize();
        Page1.OpenView();
        Page1.Filter.Ascending(false);
        Log.Take();
        Page1.WalkDrop.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
        Log.Add('M ' + Message);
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

codeunit 77199 "NB CIA BothDrop"
{
    Subtype = Test;

    [Test]
    procedure BothDrop()
    var
        Page1: TestPage "NB CIA Both";
    begin
        Initialize();
        Page1.OpenView();
        Page1.Filter.Ascending(false);
        Log.Take();
        Page1.FilterDrop.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
        Log.Add('M ' + Message);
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

codeunit 77200 "NB CIA BothCloseDrop"
{
    Subtype = Test;

    [Test]
    procedure BothCloseDrop()
    var
        Page1: TestPage "NB CIA BothClose";
    begin
        Initialize();
        Page1.OpenView();
        Page1.Filter.Ascending(false);
        Log.Take();
        Page1.FilterDrop.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
        Log.Add('M ' + Message);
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

codeunit 77201 "NB CIA CloseFails"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CloseMessage')]
    procedure CloseFails()
    var
        Page1: TestPage "NB CIA CloseFails";
    begin
        Initialize();
        Page1.OpenEdit();
        Log.Take();
        Page1.CloseOnly.Invoke();
        Error('OBS %1 stored=%2', Log.Take(), Stored());
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
        Log.Add('M ' + Message);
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
