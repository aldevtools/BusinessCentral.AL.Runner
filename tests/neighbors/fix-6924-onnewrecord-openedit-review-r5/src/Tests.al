// One codeunit per test, so that a test main refuses does not taint the next one on main.

codeunit 79520 "R5 T 79520"
{
    Subtype = Test;

    var
        Log: Codeunit "R5 Log";
        Row: Record "R5 Row";

    [Test]
    procedure CardQuiet_OpenEdit_First()
    var
        P: TestPage "R5 CardQuiet";
    begin
        Log.Start('');
        P.OpenEdit(); if P.First() then Error('First answered Yes');
    end;
}

codeunit 79521 "R5 T 79521"
{
    Subtype = Test;

    var
        Log: Codeunit "R5 Log";
        Row: Record "R5 Row";

    [Test]
    procedure CardNotEditable_RunsNoNewRecord()
    var
        P: TestPage "R5 CardNotEd";
    begin
        Log.Start('');
        P.OpenEdit(); if Log.NewRecords() <> 0 then Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79522 "R5 T 79522"
{
    Subtype = Test;

    var
        Log: Codeunit "R5 Log";
        Row: Record "R5 Row";

    [Test]
    procedure ListNoInsert_EditableRepeater_OneRun()
    var
        P: TestPage "R5 ListNoIns";
    begin
        Log.Start('');
        P.OpenEdit(); if Log.NewRecords() <> 1 then Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79523 "R5 T 79523"
{
    Subtype = Test;

    var
        Log: Codeunit "R5 Log";
        Row: Record "R5 Row";

    [Test]
    procedure WsNoInsert_DeniedRepeater_OneRun()
    var
        P: TestPage "R5 WsNoInsDenied";
    begin
        Log.Start('');
        P.OpenEdit(); if Log.NewRecords() <> 1 then Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79524 "R5 T 79524"
{
    Subtype = Test;

    var
        Log: Codeunit "R5 Log";
        Row: Record "R5 Row";

    [Test]
    procedure WsWithPart_DeniedRepeater_MainsCount()
    var
        P: TestPage "R5 WsPart";
    begin
        Log.Start('');
        P.OpenEdit(); if Log.NewRecords() <> 0 then Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79525 "R5 T 79525"
{
    Subtype = Test;

    var
        Log: Codeunit "R5 Log";
        Row: Record "R5 Row";

    [Test]
    procedure CardRaise_OpenNewWithRow_RawError()
    var
        P: TestPage "R5 Card";
    begin
        Log.Start('error');
        Row.Id := 1; Row.Insert(); asserterror P.OpenNew(); if GetLastErrorText() <> 'r5 raised' then Error('text %1', GetLastErrorText());
    end;
}

codeunit 79526 "R5 T 79526"
{
    Subtype = Test;

    var
        Log: Codeunit "R5 Log";
        Row: Record "R5 Row";

    [Test]
    procedure CardRaise_Held_RowInserted_First_SetValue()
    var
        P: TestPage "R5 Card";
    begin
        Log.Start('error');
        P.OpenEdit(); Row.Id := 7; Row.Insert(); if not P.First() then Error('First answered No'); P.Name.SetValue('x'); P.Close();
    end;
}

codeunit 79527 "R5 T 79527"
{
    Subtype = Test;

    var
        Log: Codeunit "R5 Log";
        Row: Record "R5 Row";

    [Test]
    procedure CardRaise_Held_PageVariableSetValue()
    var
        P: TestPage "R5 Card";
    begin
        Log.Start('error');
        P.OpenEdit(); P.Pv.SetValue('a'); if P.Pv.Value() <> 'a' then Error('Pv %1', P.Pv.Value()); P.Close();
    end;
}

codeunit 79528 "R5 T 79528"
{
    Subtype = Test;

    var
        Log: Codeunit "R5 Log";
        Row: Record "R5 Row";

    [Test]
    procedure ListTestField_AfterFilter_MainsRefusal()
    var
        P: TestPage "R5 List";
    begin
        Log.Start('testfield');
        Row.Id := 1; Row.Insert(); P.OpenEdit(); P.Filter.SetFilter(Id, '99'); P.Close();
    end;
}

codeunit 79529 "R5 T 79529"
{
    Subtype = Test;

    var
        Log: Codeunit "R5 Log";
        Row: Record "R5 Row";

    [Test]
    procedure ListRaise_Held_Previous()
    var
        P: TestPage "R5 List";
    begin
        Log.Start('error');
        P.OpenEdit(); if P.Previous() then Error('Previous answered Yes'); P.Close();
    end;
}

codeunit 79530 "R5 T 79530"
{
    Subtype = Test;

    var
        Log: Codeunit "R5 Log";
        Row: Record "R5 Row";

    [Test]
    procedure WsDelayedNoInsert_MainsCount()
    var
        P: TestPage "R5 WsDelayedNoIns";
    begin
        Log.Start('');
        P.OpenEdit(); if Log.NewRecords() <> 1 then Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79531 "R5 T 79531"
{
    Subtype = Test;

    var
        Log: Codeunit "R5 Log";
        Row: Record "R5 Row";

    [Test]
    procedure ListFind_RunModal_Quiet()
    begin
        Log.Start('');
        Page.RunModal(Page::"R5 ListFind"); if Log.NewRecords() <> 2 then Error('runs %1', Log.NewRecords());
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "R5 ListFind")
    begin
        P.OK().Invoke();
    end;
}
