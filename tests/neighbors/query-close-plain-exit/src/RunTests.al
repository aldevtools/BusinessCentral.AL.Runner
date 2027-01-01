// The expected values are those corpus PR 3194 ("QCL Run Tests") measured; four shapes without a cell are marked.
codeunit 61093 "QPR Tests"
{
    Subtype = Test;

    var
        State: Codeunit "QPE State";

    [Test]
    [HandlerFunctions('Leave')]
    procedure Language_InTheRun()
    begin
        Ran('language', '1031;k=Id;1;2;Post;', 'SORTING(Field1)');
    end;

    // The language of that run is gone in the next test.
    [Test]
    [HandlerFunctions('Leave')]
    procedure Language_InALaterTest()
    begin
        if Format(1234.5) <> '1,234.5' then
            Error('format %1', Format(1234.5));
        Ran('variable', '1033;k=Id;1;2;Post;', 'SORTING(Field1)');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Language_OfTheVariable()
    var
        Rep: Report "QPR Steps";
        Text: Text;
    begin
        Start('variable');
        Rep.Language := 1031;
        Text := Rep.RunRequestPage();
        Check(Text, '1031;k=Id;1;2;Post;', 'SORTING(Field1)');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Quit_InTheItem()
    begin
        Quits('quit', 'k=Id;1;');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Quit_InOnPreReport()
    begin
        Quits('quit-pre', '');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Range_InOnPreReport()
    begin
        Ran('range-pre', 'k=Id;1;2;Post;', 'SORTING(Field1)');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Range_InOnPreDataItem()
    begin
        Ran('range-item', 'k=Id;1;Post;', 'SORTING(Field1) WHERE(Field1=1(1))');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Range_InOnPostReport()
    begin
        Ran('range-post', 'k=Id;1;2;Post;', 'SORTING(Field1) WHERE(Field1=1(1))');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Group2_InOnPreDataItem()
    begin
        Ran('group2-item', 'k=Id;1;Post;', 'SORTING(Field1)');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Key_InOnPreReport()
    begin
        Ran('key-pre', 'k=Id;1;2;Post;', 'SORTING(Field1)');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Key_InOnPreDataItem()
    begin
        Ran('key-item', 'k=Id;2;1;Post;', 'SORTING(Field2)');
    end;

    [Test]
    [HandlerFunctions('LeaveSnapshot')]
    procedure Snapshot_ReportWrites()
    var
        Text: Text;
    begin
        Start('report');
        asserterror Text := Report.RunRequestPage(Report::"QPR Snapshot");
        if GetLastErrorText() <> 'Write operations in the database (INSERT, DELETE, and MODIFY) are not allowed for the selected transaction type.' then
            Error('text %1, trace %2', GetLastErrorText(), State.GetTrace());
    end;

    // No cell: refused, as on main.
    [Test]
    [HandlerFunctions('LeaveSnapshot')]
    procedure Snapshot_PageWrites()
    var
        Text: Text;
    begin
        Start('page');
        Text := Report.RunRequestPage(Report::"QPR Snapshot");
    end;

    // No cell: refused, as on main.
    [Test]
    [HandlerFunctions('LeaveSnapshot')]
    procedure Snapshot_PageInitWrites()
    var
        Text: Text;
    begin
        Start('init');
        Text := Report.RunRequestPage(Report::"QPR Snapshot");
    end;

    // The parameters name the nested data item.
    [Test]
    [HandlerFunctions('LeaveNested')]
    procedure Nested_Items()
    var
        Text: Text;
    begin
        Start('');
        Text := Report.RunRequestPage(Report::"QPR Nested");
        if StrPos(Text, '"Inner"') = 0 then
            Error('parameters %1', Text);
    end;

    // The parameters name the data item the reportextension adds.
    [Test]
    [HandlerFunctions('LeaveAdded')]
    procedure Extension_AddsItem()
    var
        Text: Text;
    begin
        Start('');
        Text := Report.RunRequestPage(Report::"QPR Added");
        if StrPos(Text, '"Second"') = 0 then
            Error('parameters %1', Text);
    end;

    local procedure Ran(Form: Text; Expected: Text; View: Text)
    begin
        Start(Form);
        Check(Report.RunRequestPage(Report::"QPR Steps"), Expected, View);
    end;

    local procedure Quits(Form: Text; Expected: Text)
    var
        Text: Text;
    begin
        Start(Form);
        Text := Report.RunRequestPage(Report::"QPR Steps");
        if (Text <> '') or (State.GetTrace() <> Expected) then
            Error('parameters %1, trace %2', Text, State.GetTrace());
    end;

    local procedure Check(Parameters: Text; Expected: Text; View: Text)
    begin
        if (State.GetTrace() <> Expected) or (StrPos(Parameters, '>VERSION(1) ' + View + '</DataItem>') = 0) then
            Error('parameters %1, trace %2', Parameters, State.GetTrace());
    end;

    local procedure Start(Form: Text)
    var
        Row: Record "QPR Row";
    begin
        State.Start(Form, '');
        Row.DeleteAll();
        Row.Id := 1;
        Row.Name := 'B';
        Row.Insert();
        Row.Id := 2;
        Row.Name := 'A';
        Row.Insert();
        Commit();
    end;

    [RequestPageHandler]
    procedure Leave(var R: TestRequestPage "QPR Steps")
    begin
    end;

    [RequestPageHandler]
    procedure LeaveSnapshot(var R: TestRequestPage "QPR Snapshot")
    begin
    end;

    [RequestPageHandler]
    procedure LeaveNested(var R: TestRequestPage "QPR Nested")
    begin
    end;

    [RequestPageHandler]
    procedure LeaveAdded(var R: TestRequestPage "QPR Added")
    begin
    end;
}
