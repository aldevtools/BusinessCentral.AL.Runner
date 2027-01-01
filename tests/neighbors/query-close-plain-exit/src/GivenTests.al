// A start with parameters: the view of a data item they name, and of one they do not name (al-vm/src/reports/item_restart.rs).
codeunit 61095 "QPG Tests"
{
    Subtype = Test;

    var
        State: Codeunit "QPE State";

    [Test]
    procedure Range_Execute()
    var
        Rep: Report "QPG Items";
    begin
        Start('');
        Rep.Change();
        Rep.Execute(Parameters('Second'));
        Check('first VERSION(1) SORTING(Field1);second VERSION(1) SORTING(Field1) WHERE(Field1=1(1));');
    end;

    [Test]
    [HandlerFunctions('PressOK')]
    procedure Range_Leave()
    var
        Rep: Report "QPG Items";
    begin
        Start('leave');
        Rep.Change();
        Rep.RunRequestPage(Parameters('Second'));
        Check('first VERSION(1) SORTING(Field1) WHERE(Field1=1(2));second VERSION(1) SORTING(Field1) WHERE(Field1=1(1));');
    end;

    [Test]
    [HandlerFunctions('PressOK')]
    procedure Range_NamedItem_Leave()
    var
        Rep: Report "QPG Items";
    begin
        Start('leave');
        Rep.Change();
        Rep.RunRequestPage(Parameters('First'));
        Check('first VERSION(1) SORTING(Field1) WHERE(Field1=1(1));second VERSION(1) SORTING(Field1);');
    end;

    [Test]
    [HandlerFunctions('PressOK')]
    procedure View_Leave()
    var
        Row: Record "QPR Row";
        Rep: Report "QPG Items";
    begin
        Start('leave');
        Row.SetRange(Name, 'A');
        Rep.SetTableView(Row);
        Rep.RunRequestPage(Parameters('Second'));
        Check('first VERSION(1) SORTING(Field1);second VERSION(1) SORTING(Field1) WHERE(Field1=1(1));');
    end;

    [Test]
    [HandlerFunctions('PressOK')]
    procedure ViewRange_Ok()
    var
        Row: Record "QPR Row";
        Rep: Report "QPG Items";
        Answer: Text;
    begin
        Start('');
        Row.SetRange(Name, 'A');
        Rep.SetTableView(Row);
        Rep.Change();
        Answer := Rep.RunRequestPage(Parameters('Second'));
        if StrPos(Answer, '<DataItem name="First">VERSION(1) SORTING(Field1) WHERE(Field1=1(2))</DataItem>') = 0 then
            Error('answer %1', Answer);
    end;

    // No cell measured the next two: main and the head refuse them.
    [Test]
    [HandlerFunctions('PressOK')]
    procedure ViewKey_Leave()
    var
        Row: Record "QPR Row";
        Rep: Report "QPG Items";
    begin
        Start('leave');
        Row.SetCurrentKey(Name);
        Rep.SetTableView(Row);
        Rep.RunRequestPage(Parameters('Second'));
        Error('trace %1', State.GetTrace());
    end;

    [Test]
    [HandlerFunctions('PressOK')]
    procedure RangeView_Leave()
    var
        Row: Record "QPR Row";
        Rep: Report "QPG Items";
    begin
        Start('leave');
        Row.SetRange(Name, 'A');
        Rep.Change();
        Rep.SetTableView(Row);
        Rep.RunRequestPage(Parameters('Second'));
        Error('trace %1', State.GetTrace());
    end;

    [RequestPageHandler]
    procedure PressOK(var Request: TestRequestPage "QPG Items")
    begin
        Request.OK().Invoke();
    end;

    local procedure Start(Form: Text)
    var
        Row: Record "QPR Row";
    begin
        State.Start(Form, '');
        Row.DeleteAll();
        State.AddRow(1);
        State.AddRow(2);
        Commit();
    end;

    // Item: the only data item the parameters name.
    local procedure Parameters(Item: Text): Text
    begin
        exit(StrSubstNo('<?xml version="1.0" standalone="yes"?><ReportParameters name="QPG Items" id="61041"><DataItems><DataItem name="%1">VERSION(1) SORTING(Field1) WHERE(Field1=1(1))</DataItem></DataItems></ReportParameters>', Item));
    end;

    local procedure Check(Expected: Text)
    begin
        if State.GetTrace() <> Expected then
            Error('trace %1', State.GetTrace());
    end;
}
