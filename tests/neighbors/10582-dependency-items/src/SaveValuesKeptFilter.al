// A SaveValues report whose variable was used before the run: the data item filters stored then stay. And the three ways a
// caller gives a view. SVK Data renders a dataset, SVK Proc is processing only.
codeunit 50885 "SVK Log"
{
    SingleInstance = true;
    var
        Events: Text;

    procedure Add(Entry: Text)
    begin
        Events += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Events;
        Events := '';
    end;
}

report 50885 "SVK Proc"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = sorting(Number);
            RequestFilterFields = Number;
            trigger OnPreDataItem()
            begin
                Log.Add('filter ' + GetFilter(Number));
                if GetFilter(Number) = '' then
                    SetRange(Number, 1, 5);
            end;
            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + Format(Number));
            end;
        }
    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(Qty; Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnPreReport()
    begin
        Log.Add('own ' + Format(Qty));
    end;

    var
        Log: Codeunit "SVK Log";
        Qty: Integer;

    procedure GetQty(): Integer
    begin
        exit(Qty);
    end;
}

report 50886 "SVK Data"
{
    DefaultLayout = RDLC;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = sorting(Number);
            RequestFilterFields = Number;
            column(RowNo; Number) { }
            trigger OnPreDataItem()
            begin
                Log.Add('filter ' + GetFilter(Number));
                if GetFilter(Number) = '' then
                    SetRange(Number, 1, 5);
            end;
        }
    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(Qty; Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnPreReport()
    begin
        Log.Add('own ' + Format(Qty));
    end;

    var
        Log: Codeunit "SVK Log";
        Qty: Integer;

    procedure GetQty(): Integer
    begin
        exit(Qty);
    end;
}

codeunit 50886 "SVK Proc Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SVK Log";
        Mode: Option Store23,Store45,Read;

    local procedure Store(NewMode: Option Store23,Store45,Read)
    begin
        Commit();
        Mode := NewMode;
        Report.RunModal(Report::"SVK Proc");
        Commit();
        Mode := Mode::Read;
        Log.Take();
    end;

    local procedure DeleteRows()
    var
        ObjectOptions: Record "Object Options";
    begin
        ObjectOptions.SetRange("Object Type", ObjectOptions."Object Type"::Report);
        ObjectOptions.SetRange("Object ID", Report::"SVK Proc");
        ObjectOptions.DeleteAll();
        Commit();
    end;

    local procedure Same(Expected: Text)
    var
        Logged: Text;
    begin
        Logged := Log.Take();
        if Logged <> Expected then
            Error('log "%1", expected "%2"', Logged, Expected);
    end;

    [RequestPageHandler]
    procedure Handler(var RP: TestRequestPage "SVK Proc")
    begin
        case Mode of
            Mode::Store23:
                begin
                    RP.Row.SetFilter(Number, '2..3');
                    RP.Qty.SetValue(7);
                end;
            Mode::Store45:
                begin
                    RP.Row.SetFilter(Number, '4..5');
                    RP.Qty.SetValue(9);
                end;
            Mode::Read:
                Log.Add('page ' + RP.Row.GetFilter(Number) + ' / ' + Format(RP.Qty.Value()));
        end;
        RP.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_Store45_Page()
    var
        Rep: Report "SVK Proc";
    begin
        Store(Mode::Store23);
        Rep.UseRequestPage(false);
        Store(Mode::Store45);
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Same('page 2..3 / 7;own 7;filter 2..3;row 2;row 3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_Store45_NoPage()
    var
        Rep: Report "SVK Proc";
    begin
        Store(Mode::Store23);
        Rep.UseRequestPage(false);
        Store(Mode::Store45);
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Same('own 7;filter 2..3;row 2;row 3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_Store45_Execute()
    var
        Rep: Report "SVK Proc";
    begin
        Store(Mode::Store23);
        Rep.UseRequestPage(false);
        Store(Mode::Store45);
        Rep.Execute('');
        Same('own 7;filter 2..3;row 2;row 3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_DeleteAll_Page()
    var
        Rep: Report "SVK Proc";
    begin
        Store(Mode::Store23);
        Rep.UseRequestPage(false);
        DeleteRows();
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Same('page 2..3 / 7;own 7;filter 2..3;row 2;row 3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_DeleteAll_NoPage()
    var
        Rep: Report "SVK Proc";
    begin
        Store(Mode::Store23);
        Rep.UseRequestPage(false);
        DeleteRows();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Same('own 7;filter 2..3;row 2;row 3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_DeleteAll_Execute()
    var
        Rep: Report "SVK Proc";
    begin
        Store(Mode::Store23);
        Rep.UseRequestPage(false);
        DeleteRows();
        Rep.Execute('');
        Same('own 7;filter 2..3;row 2;row 3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_Store45_Page()
    var
        Rep: Report "SVK Proc";
    begin
        Store(Mode::Store23);
        Rep.GetQty();
        Store(Mode::Store45);
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Same('page 2..3 / 7;own 7;filter 2..3;row 2;row 3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_Store45_NoPage()
    var
        Rep: Report "SVK Proc";
    begin
        Store(Mode::Store23);
        Rep.GetQty();
        Store(Mode::Store45);
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Same('own 7;filter 2..3;row 2;row 3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_Store45_Execute()
    var
        Rep: Report "SVK Proc";
    begin
        Store(Mode::Store23);
        Rep.GetQty();
        Store(Mode::Store45);
        Rep.Execute('');
        Same('own 7;filter 2..3;row 2;row 3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_DeleteAll_Page()
    var
        Rep: Report "SVK Proc";
    begin
        Store(Mode::Store23);
        Rep.GetQty();
        DeleteRows();
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Same('page 2..3 / 7;own 7;filter 2..3;row 2;row 3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_DeleteAll_NoPage()
    var
        Rep: Report "SVK Proc";
    begin
        Store(Mode::Store23);
        Rep.GetQty();
        DeleteRows();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Same('own 7;filter 2..3;row 2;row 3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_DeleteAll_Execute()
    var
        Rep: Report "SVK Proc";
    begin
        Store(Mode::Store23);
        Rep.GetQty();
        DeleteRows();
        Rep.Execute('');
        Same('own 7;filter 2..3;row 2;row 3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Static_RunModal_NoRecord()
    var
        Rep: Report "SVK Proc";
    begin
        Store(Mode::Store23);
        Report.RunModal(Report::"SVK Proc", false, false);
        Same('own 7;filter 2..3;row 2;row 3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Static_RunModal_UnfilteredRecord()
    var
        Rep: Report "SVK Proc";
        Row: Record Integer;
    begin
        Store(Mode::Store23);
        Report.RunModal(Report::"SVK Proc", false, false, Row);
        Same('own 7;filter ;row 1;row 2;row 3;row 4;row 5;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Static_Run_UnfilteredRecord()
    var
        Rep: Report "SVK Proc";
        Row: Record Integer;
    begin
        Store(Mode::Store23);
        Report.Run(Report::"SVK Proc", false, false, Row);
        Same('own 7;filter ;row 1;row 2;row 3;row 4;row 5;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Var_SetTableViewUnfiltered_RunModal()
    var
        Rep: Report "SVK Proc";
        Row: Record Integer;
    begin
        Store(Mode::Store23);
        Rep.SetTableView(Row);
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Same('own 7;filter ;row 1;row 2;row 3;row 4;row 5;');
    end;
}

codeunit 50852 "SVK Data Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SVK Log";
        Mode: Option Store23,Store45,Read;

    local procedure Store(NewMode: Option Store23,Store45,Read)
    begin
        Commit();
        Mode := NewMode;
        Report.RunModal(Report::"SVK Data");
        Commit();
        Mode := Mode::Read;
        Log.Take();
    end;

    local procedure DeleteRows()
    var
        ObjectOptions: Record "Object Options";
    begin
        ObjectOptions.SetRange("Object Type", ObjectOptions."Object Type"::Report);
        ObjectOptions.SetRange("Object ID", Report::"SVK Data");
        ObjectOptions.DeleteAll();
        Commit();
    end;

    local procedure Same(Expected: Text)
    var
        Logged: Text;
    begin
        Logged := Log.Take();
        if Logged <> Expected then
            Error('log "%1", expected "%2"', Logged, Expected);
    end;

    [RequestPageHandler]
    procedure Handler(var RP: TestRequestPage "SVK Data")
    begin
        case Mode of
            Mode::Store23:
                begin
                    RP.Row.SetFilter(Number, '2..3');
                    RP.Qty.SetValue(7);
                end;
            Mode::Store45:
                begin
                    RP.Row.SetFilter(Number, '4..5');
                    RP.Qty.SetValue(9);
                end;
            Mode::Read:
                Log.Add('page ' + RP.Row.GetFilter(Number) + ' / ' + Format(RP.Qty.Value()));
        end;
        RP.SaveAsXml('svkp.xml', 'svkd.xml');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_Store45_Page()
    var
        Rep: Report "SVK Data";
    begin
        Store(Mode::Store23);
        Rep.UseRequestPage(false);
        Store(Mode::Store45);
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Same('page 2..3 / 7;own 7;filter 2..3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_Store45_SaveAs()
    var
        Rep: Report "SVK Data";
        Sink: Record "SVX Row";
        Output: OutStream;
    begin
        Store(Mode::Store23);
        Rep.UseRequestPage(false);
        Store(Mode::Store45);
        Sink.Data.CreateOutStream(Output);
        if Rep.SaveAs('', ReportFormat::Xml, Output) then;
        Same('own 7;filter 2..3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_DeleteAll_Page()
    var
        Rep: Report "SVK Data";
    begin
        Store(Mode::Store23);
        Rep.UseRequestPage(false);
        DeleteRows();
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Same('page 2..3 / 7;own 7;filter 2..3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_DeleteAll_SaveAs()
    var
        Rep: Report "SVK Data";
        Sink: Record "SVX Row";
        Output: OutStream;
    begin
        Store(Mode::Store23);
        Rep.UseRequestPage(false);
        DeleteRows();
        Sink.Data.CreateOutStream(Output);
        if Rep.SaveAs('', ReportFormat::Xml, Output) then;
        Same('own 7;filter 2..3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_Store45_Page()
    var
        Rep: Report "SVK Data";
    begin
        Store(Mode::Store23);
        Rep.GetQty();
        Store(Mode::Store45);
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Same('page 2..3 / 7;own 7;filter 2..3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_Store45_SaveAs()
    var
        Rep: Report "SVK Data";
        Sink: Record "SVX Row";
        Output: OutStream;
    begin
        Store(Mode::Store23);
        Rep.GetQty();
        Store(Mode::Store45);
        Sink.Data.CreateOutStream(Output);
        if Rep.SaveAs('', ReportFormat::Xml, Output) then;
        Same('own 7;filter 2..3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_DeleteAll_Page()
    var
        Rep: Report "SVK Data";
    begin
        Store(Mode::Store23);
        Rep.GetQty();
        DeleteRows();
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Same('page 2..3 / 7;own 7;filter 2..3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_DeleteAll_SaveAs()
    var
        Rep: Report "SVK Data";
        Sink: Record "SVX Row";
        Output: OutStream;
    begin
        Store(Mode::Store23);
        Rep.GetQty();
        DeleteRows();
        Sink.Data.CreateOutStream(Output);
        if Rep.SaveAs('', ReportFormat::Xml, Output) then;
        Same('own 7;filter 2..3;');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Var_SaveAs_UnfilteredRecordRef()
    var
        Rep: Report "SVK Data";
        Row: Record Integer;
        RecRef: RecordRef;
        Sink: Record "SVX Row";
        Output: OutStream;
    begin
        Store(Mode::Store23);
        RecRef.GetTable(Row);
        Sink.Data.CreateOutStream(Output);
        if Rep.SaveAs('', ReportFormat::Xml, Output, RecRef) then;
        Same('own 7;filter ;');
    end;
}
