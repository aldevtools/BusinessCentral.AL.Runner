// Probe app of al-runner issue 11933: stored request page values after a run that ended in an error.
table 50820 "ERP Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50820 "ERP Log"
{
    SingleInstance = true;

    var
        Seen: Text;
        Fail: Text;
        Close: Text;
        NewNote: Text;

    procedure Start(NewFail: Text; NewClose: Text)
    begin
        Seen := '';
        Start2(NewFail, NewClose, 'c');
    end;

    procedure Start2(NewFail: Text; NewClose: Text; NewValue: Text)
    begin
        Fail := NewFail;
        Close := NewClose;
        NewNote := NewValue;
    end;

    procedure Reads()
    begin
        Fail := '';
        Close := '';
    end;

    procedure ClosesWith(): Text
    begin
        exit(Close);
    end;

    procedure Value(): Text
    begin
        exit(NewNote);
    end;

    procedure Add(Entry: Text)
    begin
        if Close <> 'S' then
            Seen += Entry;
    end;

    procedure AddError()
    begin
        Seen += '!' + CopyStr(GetLastErrorText(), 1, 70) + '/';
    end;

    procedure Take(): Text
    begin
        exit(Seen);
    end;

    procedure FailAt(Place: Text)
    var
        Row: Record "ERP Row";
    begin
        if (Place = 'E') and (Fail = 'W') then begin
            Row.Id := 99;
            Row.Insert();
            Place := 'W';
        end;
        if Fail <> Place then
            exit;
        Fail := '';
        Error('at %1', Place);
    end;
}

report 50821 "ERP Own Report"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "ERP Row")
        {
            trigger OnPreDataItem()
            begin
                Log.FailAt('D');
            end;

            trigger OnAfterGetRecord()
            begin
                Log.FailAt('A');
            end;

            trigger OnPostDataItem()
            begin
                Log.FailAt('T');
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
                field(Base; Base) { ApplicationArea = All; }
                field(Note; Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInitReport()
    begin
        Log.FailAt('I');
    end;

    trigger OnPreReport()
    begin
        Log.Add('r' + BaseValues());
        Log.FailAt('E');
    end;

    trigger OnPostReport()
    begin
        Log.FailAt('P');
    end;

    var
        Base: Integer;
        Note: Text[30];
        Log: Codeunit "ERP Log";

    procedure BaseValues(): Text
    begin
        exit('[' + Format(Base) + ';' + Note + ']');
    end;
}

report 50822 "ERP Ext Report"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "ERP Row")
        {
            trigger OnPreDataItem()
            begin
                Log.FailAt('D');
            end;

            trigger OnAfterGetRecord()
            begin
                Log.FailAt('A');
            end;

            trigger OnPostDataItem()
            begin
                Log.FailAt('T');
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
                field(Base; Base) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInitReport()
    begin
        Log.FailAt('I');
    end;

    trigger OnPreReport()
    begin
        Log.Add('r' + BaseValues());
        Log.FailAt('E');
    end;

    trigger OnPostReport()
    begin
        Log.FailAt('P');
    end;

    var
        Base: Integer;
        Log: Codeunit "ERP Log";

    procedure BaseValues(): Text
    begin
        exit('[' + Format(Base) + ']');
    end;
}

reportextension 50822 "ERP Ext Report Ext" extends "ERP Ext Report"
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(Note; Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnPreReport()
    begin
        Log.Add('[' + Note + ']');
    end;

    var
        Note: Text[30];
        Log: Codeunit "ERP Log";
}

report 50823 "ERP Print Report"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "ERP Row")
        {
            column(Id; Id) { }
            trigger OnPreDataItem()
            begin
                Log.FailAt('D');
            end;

            trigger OnAfterGetRecord()
            begin
                Log.FailAt('A');
            end;

            trigger OnPostDataItem()
            begin
                Log.FailAt('T');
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
                field(Base; Base) { ApplicationArea = All; }
                field(Note; Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInitReport()
    begin
        Log.FailAt('I');
    end;

    trigger OnPreReport()
    begin
        Log.Add('r' + BaseValues());
        Log.FailAt('E');
    end;

    trigger OnPostReport()
    begin
        Log.FailAt('P');
    end;

    var
        Base: Integer;
        Note: Text[30];
        Log: Codeunit "ERP Log";

    procedure BaseValues(): Text
    begin
        exit('[' + Format(Base) + ';' + Note + ']');
    end;
}

codeunit 50831 "ERP Runner S"
{
    trigger OnRun()
    begin
        Report.RunModal(Report::"ERP Own Report");
    end;
}

codeunit 50821 "ERP Tests S"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "ERP Log";

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Run_Ok_E()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Run_Ok_D()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('D', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Run_Ok_A()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('A', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Run_Ok_T()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('T', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Run_Ok_P()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('P', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Run_Ok_N()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('N', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Modal_Ok_E()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Modal_Ok_D()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('D', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Modal_Ok_A()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('A', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Modal_Ok_T()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('T', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Modal_Ok_P()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('P', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Modal_Ok_N()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('N', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_SRun_Ok_E()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror begin Report.Run(Report::"ERP Own Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_SRun_Ok_D()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('D', 'O'); asserterror begin Report.Run(Report::"ERP Own Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_SRun_Ok_A()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('A', 'O'); asserterror begin Report.Run(Report::"ERP Own Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_SRun_Ok_T()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('T', 'O'); asserterror begin Report.Run(Report::"ERP Own Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_SRun_Ok_P()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('P', 'O'); asserterror begin Report.Run(Report::"ERP Own Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_SRun_Ok_N()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('N', 'O'); asserterror begin Report.Run(Report::"ERP Own Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_SModal_Ok_E()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror begin Report.RunModal(Report::"ERP Own Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_SModal_Ok_D()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('D', 'O'); asserterror begin Report.RunModal(Report::"ERP Own Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_SModal_Ok_A()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('A', 'O'); asserterror begin Report.RunModal(Report::"ERP Own Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_SModal_Ok_T()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('T', 'O'); asserterror begin Report.RunModal(Report::"ERP Own Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_SModal_Ok_P()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('P', 'O'); asserterror begin Report.RunModal(Report::"ERP Own Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_SModal_Ok_N()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('N', 'O'); asserterror begin Report.RunModal(Report::"ERP Own Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Run_Ok_I()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('I', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Modal_Ok_I()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('I', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Run_Ok_H()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('H', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Run_Cancel_H()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('H', 'C'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Run_Left_H()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('H', 'L'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Modal_Ok_H()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('H', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Modal_Cancel_H()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('H', 'C'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Modal_Left_H()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('H', 'L'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Run_Cancel_N()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('N', 'C'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_Modal_Cancel_N()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('N', 'C'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_NothingStored_Modal()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('E', 'O'); DeleteRows(); asserterror V.RunModal(); Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_NothingStored_Run()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('E', 'O'); DeleteRows(); asserterror V.Run(); Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RowCount_Modal()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('E', 'O'); DeleteRows(); asserterror V.RunModal(); Log.AddError(); Log.Add(Format(RowCount()));
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RowCount_NoError()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('', 'O'); DeleteRows(); V.RunModal(); Log.Add(Format(RowCount()));
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_WriteInPre_Modal()
    var
        V: Report "ERP Own Report";
        Row: Record "ERP Row";
    begin
        Prepare(); Log.Start('W', 'O'); asserterror V.RunModal(); Log.AddError(); ReadPage(); Log.Add(Format(Row.Get(99)));
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_PendingWrite_Run()
    var
        V: Report "ERP Own Report";
        Row: Record "ERP Row";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror begin InsertRow(98); V.Run(); Error('done'); end; Log.AddError(); ReadPage(); Log.Add(Format(Row.Get(98)));
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_PendingWrite_RunNoError()
    var
        V: Report "ERP Own Report";
        Row: Record "ERP Row";
    begin
        Prepare(); Log.Start('', 'O'); asserterror begin InsertRow(98); V.Run(); Error('done'); end; Log.AddError(); ReadPage(); Log.Add(Format(Row.Get(98)));
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_PendingWrite_Modal()
    var
        V: Report "ERP Own Report";
        Row: Record "ERP Row";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror begin InsertRow(98); V.RunModal(); Error('done'); end; Log.AddError(); ReadPage(); Log.Add(Format(Row.Get(98)));
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_TryFunction_Fails()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('E', 'O'); Log.Add(Format(TryRun())); Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_CodeunitRun_Fails()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('E', 'O'); Log.Add(Format(Codeunit.Run(Codeunit::"ERP Runner S"))); Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_DeleteThenError()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('', ''); asserterror begin DeleteOnly(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_OkDeleteThenError()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('', 'O'); V.RunModal(); asserterror begin DeleteOnly(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_FailedRunThenDelete()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror V.RunModal(); Log.AddError(); DeleteRows(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_TwoFailedRuns()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror V.RunModal(); Log.Start2('E', 'O', 'd'); asserterror V.RunModal(); Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_FailedThenOkRun()
    var
        V: Report "ERP Own Report";
        V2: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror V.RunModal(); Log.Start2('', 'O', 'd'); V2.RunModal(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RequestOnly_ThenError()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('', 'O'); asserterror begin if V.RunRequestPage() <> '' then; Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [HandlerFunctions('PageHandler')]
    procedure S_A1_AutoRollback_Stores()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); DeleteOnly(); Log.Start('', 'O'); V.RunModal(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_A2_AutoRollback_NextTest()
    var
        V: Report "ERP Own Report";
    begin
        Log.Start('', ''); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_B1_FailedRun_LastOfTheTest()
    var
        V: Report "ERP Own Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror V.RunModal(); Log.AddError();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_B2_FailedRun_NextTest()
    var
        V: Report "ERP Own Report";
    begin
        Log.Start('', ''); ReadPage();
        Check('?');
    end;

    [TryFunction]
    local procedure TryRun()
    begin
        Report.RunModal(Report::"ERP Own Report");
    end;

    local procedure Prepare()
    var
        Row: Record "ERP Row";
    begin
        Row.DeleteAll();
        InsertRow(1);
        DeleteRows();
        Log.Start2('', 'S', 'x');
        Report.RunModal(Report::"ERP Own Report");
        Commit();
    end;

    local procedure InsertRow(Id: Integer)
    var
        Row: Record "ERP Row";
    begin
        Row.Id := Id;
        Row.Insert();
    end;

    local procedure DeleteRows()
    begin
        DeleteOnly();
        Commit();
    end;

    local procedure DeleteOnly()
    var
        ObjectOptions: Record "Object Options";
    begin
        SetFilters(ObjectOptions);
        ObjectOptions.DeleteAll();
    end;

    local procedure RowCount(): Integer
    var
        ObjectOptions: Record "Object Options";
    begin
        SetFilters(ObjectOptions);
        exit(ObjectOptions.Count());
    end;

    local procedure SetFilters(var ObjectOptions: Record "Object Options")
    begin
        ObjectOptions.SetRange("Object Type", ObjectOptions."Object Type"::Report);
        ObjectOptions.SetRange("Object ID", Report::"ERP Own Report");
    end;

    local procedure ReadPage()
    begin
        Log.Reads();
        asserterror begin
            Report.RunModal(Report::"ERP Own Report");
            Error('end');
        end;
        if GetLastErrorText() <> 'end' then
            Log.AddError();
    end;

    local procedure Check(Expected: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Expected then
            Error('[[%1]]', Got);
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "ERP Own Report")
    begin
        Log.Add('H[' + RequestPage.Base.Value() + ';' + RequestPage.Note.Value() + ']');
        if Log.ClosesWith() <> '' then
            RequestPage.Note.SetValue(Log.Value());
        case Log.ClosesWith() of
            '',
            'C':
                RequestPage.Cancel().Invoke();
            'S':
                begin
                    RequestPage.Base.SetValue(7);
                    RequestPage.OK().Invoke();
                end;
            'O':
                RequestPage.OK().Invoke();
        end;
        Log.FailAt('H');
    end;
}

codeunit 50832 "ERP Runner X"
{
    trigger OnRun()
    begin
        Report.RunModal(Report::"ERP Ext Report");
    end;
}

codeunit 50822 "ERP Tests X"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "ERP Log";

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Run_Ok_E()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Run_Ok_D()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('D', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Run_Ok_A()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('A', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Run_Ok_T()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('T', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Run_Ok_P()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('P', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Run_Ok_N()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('N', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Modal_Ok_E()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Modal_Ok_D()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('D', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Modal_Ok_A()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('A', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Modal_Ok_T()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('T', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Modal_Ok_P()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('P', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Modal_Ok_N()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('N', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_SRun_Ok_E()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror begin Report.Run(Report::"ERP Ext Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_SRun_Ok_D()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('D', 'O'); asserterror begin Report.Run(Report::"ERP Ext Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_SRun_Ok_A()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('A', 'O'); asserterror begin Report.Run(Report::"ERP Ext Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_SRun_Ok_T()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('T', 'O'); asserterror begin Report.Run(Report::"ERP Ext Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_SRun_Ok_P()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('P', 'O'); asserterror begin Report.Run(Report::"ERP Ext Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_SRun_Ok_N()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('N', 'O'); asserterror begin Report.Run(Report::"ERP Ext Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_SModal_Ok_E()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror begin Report.RunModal(Report::"ERP Ext Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_SModal_Ok_D()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('D', 'O'); asserterror begin Report.RunModal(Report::"ERP Ext Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_SModal_Ok_A()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('A', 'O'); asserterror begin Report.RunModal(Report::"ERP Ext Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_SModal_Ok_T()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('T', 'O'); asserterror begin Report.RunModal(Report::"ERP Ext Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_SModal_Ok_P()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('P', 'O'); asserterror begin Report.RunModal(Report::"ERP Ext Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_SModal_Ok_N()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('N', 'O'); asserterror begin Report.RunModal(Report::"ERP Ext Report"); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Run_Ok_I()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('I', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Modal_Ok_I()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('I', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Run_Ok_H()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('H', 'O'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Run_Cancel_H()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('H', 'C'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Run_Left_H()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('H', 'L'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Modal_Ok_H()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('H', 'O'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Modal_Cancel_H()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('H', 'C'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Modal_Left_H()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('H', 'L'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Run_Cancel_N()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('N', 'C'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_Modal_Cancel_N()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('N', 'C'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_NothingStored_Modal()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('E', 'O'); DeleteRows(); asserterror V.RunModal(); Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_NothingStored_Run()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('E', 'O'); DeleteRows(); asserterror V.Run(); Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RowCount_Modal()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('E', 'O'); DeleteRows(); asserterror V.RunModal(); Log.AddError(); Log.Add(Format(RowCount()));
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RowCount_NoError()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('', 'O'); DeleteRows(); V.RunModal(); Log.Add(Format(RowCount()));
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_WriteInPre_Modal()
    var
        V: Report "ERP Ext Report";
        Row: Record "ERP Row";
    begin
        Prepare(); Log.Start('W', 'O'); asserterror V.RunModal(); Log.AddError(); ReadPage(); Log.Add(Format(Row.Get(99)));
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_PendingWrite_Run()
    var
        V: Report "ERP Ext Report";
        Row: Record "ERP Row";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror begin InsertRow(98); V.Run(); Error('done'); end; Log.AddError(); ReadPage(); Log.Add(Format(Row.Get(98)));
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_PendingWrite_RunNoError()
    var
        V: Report "ERP Ext Report";
        Row: Record "ERP Row";
    begin
        Prepare(); Log.Start('', 'O'); asserterror begin InsertRow(98); V.Run(); Error('done'); end; Log.AddError(); ReadPage(); Log.Add(Format(Row.Get(98)));
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_PendingWrite_Modal()
    var
        V: Report "ERP Ext Report";
        Row: Record "ERP Row";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror begin InsertRow(98); V.RunModal(); Error('done'); end; Log.AddError(); ReadPage(); Log.Add(Format(Row.Get(98)));
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_TryFunction_Fails()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('E', 'O'); Log.Add(Format(TryRun())); Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_CodeunitRun_Fails()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('E', 'O'); Log.Add(Format(Codeunit.Run(Codeunit::"ERP Runner X"))); Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_DeleteThenError()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('', ''); asserterror begin DeleteOnly(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_OkDeleteThenError()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('', 'O'); V.RunModal(); asserterror begin DeleteOnly(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_FailedRunThenDelete()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror V.RunModal(); Log.AddError(); DeleteRows(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_TwoFailedRuns()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror V.RunModal(); Log.Start2('E', 'O', 'd'); asserterror V.RunModal(); Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_FailedThenOkRun()
    var
        V: Report "ERP Ext Report";
        V2: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror V.RunModal(); Log.Start2('', 'O', 'd'); V2.RunModal(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RequestOnly_ThenError()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('', 'O'); asserterror begin if V.RunRequestPage() <> '' then; Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [HandlerFunctions('PageHandler')]
    procedure X_A1_AutoRollback_Stores()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); DeleteOnly(); Log.Start('', 'O'); V.RunModal(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_A2_AutoRollback_NextTest()
    var
        V: Report "ERP Ext Report";
    begin
        Log.Start('', ''); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_B1_FailedRun_LastOfTheTest()
    var
        V: Report "ERP Ext Report";
    begin
        Prepare(); Log.Start('E', 'O'); asserterror V.RunModal(); Log.AddError();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_B2_FailedRun_NextTest()
    var
        V: Report "ERP Ext Report";
    begin
        Log.Start('', ''); ReadPage();
        Check('?');
    end;

    [TryFunction]
    local procedure TryRun()
    begin
        Report.RunModal(Report::"ERP Ext Report");
    end;

    local procedure Prepare()
    var
        Row: Record "ERP Row";
    begin
        Row.DeleteAll();
        InsertRow(1);
        DeleteRows();
        Log.Start2('', 'S', 'x');
        Report.RunModal(Report::"ERP Ext Report");
        Commit();
    end;

    local procedure InsertRow(Id: Integer)
    var
        Row: Record "ERP Row";
    begin
        Row.Id := Id;
        Row.Insert();
    end;

    local procedure DeleteRows()
    begin
        DeleteOnly();
        Commit();
    end;

    local procedure DeleteOnly()
    var
        ObjectOptions: Record "Object Options";
    begin
        SetFilters(ObjectOptions);
        ObjectOptions.DeleteAll();
    end;

    local procedure RowCount(): Integer
    var
        ObjectOptions: Record "Object Options";
    begin
        SetFilters(ObjectOptions);
        exit(ObjectOptions.Count());
    end;

    local procedure SetFilters(var ObjectOptions: Record "Object Options")
    begin
        ObjectOptions.SetRange("Object Type", ObjectOptions."Object Type"::Report);
        ObjectOptions.SetRange("Object ID", Report::"ERP Ext Report");
    end;

    local procedure ReadPage()
    begin
        Log.Reads();
        asserterror begin
            Report.RunModal(Report::"ERP Ext Report");
            Error('end');
        end;
        if GetLastErrorText() <> 'end' then
            Log.AddError();
    end;

    local procedure Check(Expected: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Expected then
            Error('[[%1]]', Got);
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "ERP Ext Report")
    begin
        Log.Add('H[' + RequestPage.Base.Value() + ';' + RequestPage.Note.Value() + ']');
        if Log.ClosesWith() <> '' then
            RequestPage.Note.SetValue(Log.Value());
        case Log.ClosesWith() of
            '',
            'C':
                RequestPage.Cancel().Invoke();
            'S':
                begin
                    RequestPage.Base.SetValue(7);
                    RequestPage.OK().Invoke();
                end;
            'O':
                RequestPage.OK().Invoke();
        end;
        Log.FailAt('H');
    end;
}

codeunit 50823 "ERP Tests L"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "ERP Log";

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Preview_N()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('N', 'V'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Preview_E()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('E', 'V'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Preview_A()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('A', 'V'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Preview_P()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('P', 'V'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Print_N()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('N', 'R'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Print_E()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('E', 'R'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Print_A()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('A', 'R'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Print_P()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('P', 'R'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Xml_N()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('N', 'X'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Xml_E()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('E', 'X'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Xml_A()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('A', 'X'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Xml_P()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('P', 'X'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Pdf_N()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('N', 'P'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Pdf_E()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('E', 'P'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Pdf_A()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('A', 'P'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Pdf_P()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('P', 'P'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Preview_N()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('N', 'V'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Preview_E()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('E', 'V'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Preview_A()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('A', 'V'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Preview_P()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('P', 'V'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Print_N()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('N', 'R'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Print_E()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('E', 'R'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Print_A()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('A', 'R'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Print_P()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('P', 'R'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Xml_N()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('N', 'X'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Xml_E()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('E', 'X'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Xml_A()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('A', 'X'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Xml_P()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('P', 'X'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Pdf_N()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('N', 'P'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Pdf_E()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('E', 'P'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Pdf_A()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('A', 'P'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Pdf_P()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('P', 'P'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Preview_H()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('H', 'V'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Run_Xml_H()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('H', 'X'); asserterror begin V.Run(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Preview_H()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('H', 'V'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure L_Modal_Xml_H()
    var
        V: Report "ERP Print Report";
    begin
        Prepare(); Log.Start('H', 'X'); asserterror begin V.RunModal(); Error('done'); end; Log.AddError(); ReadPage();
        Check('?');
    end;

    [TryFunction]
    local procedure TryRun()
    begin
        Report.RunModal(Report::"ERP Print Report");
    end;

    local procedure Prepare()
    var
        Row: Record "ERP Row";
    begin
        Row.DeleteAll();
        InsertRow(1);
        DeleteRows();
        Log.Start2('', 'S', 'x');
        Report.RunModal(Report::"ERP Print Report");
        Commit();
    end;

    local procedure InsertRow(Id: Integer)
    var
        Row: Record "ERP Row";
    begin
        Row.Id := Id;
        Row.Insert();
    end;

    local procedure DeleteRows()
    begin
        DeleteOnly();
        Commit();
    end;

    local procedure DeleteOnly()
    var
        ObjectOptions: Record "Object Options";
    begin
        SetFilters(ObjectOptions);
        ObjectOptions.DeleteAll();
    end;

    local procedure RowCount(): Integer
    var
        ObjectOptions: Record "Object Options";
    begin
        SetFilters(ObjectOptions);
        exit(ObjectOptions.Count());
    end;

    local procedure SetFilters(var ObjectOptions: Record "Object Options")
    begin
        ObjectOptions.SetRange("Object Type", ObjectOptions."Object Type"::Report);
        ObjectOptions.SetRange("Object ID", Report::"ERP Print Report");
    end;

    local procedure ReadPage()
    begin
        Log.Reads();
        asserterror begin
            Report.RunModal(Report::"ERP Print Report");
            Error('end');
        end;
        if GetLastErrorText() <> 'end' then
            Log.AddError();
    end;

    local procedure Check(Expected: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Expected then
            Error('[[%1]]', Got);
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "ERP Print Report")
    begin
        Log.Add('H[' + RequestPage.Base.Value() + ';' + RequestPage.Note.Value() + ']');
        if Log.ClosesWith() <> '' then
            RequestPage.Note.SetValue(Log.Value());
        case Log.ClosesWith() of
            '',
            'C':
                RequestPage.Cancel().Invoke();
            'S':
                begin
                    RequestPage.Base.SetValue(7);
                    RequestPage.SaveAsXml(TemporaryPath() + 'erp-parameters.xml', TemporaryPath() + 'erp-data.xml');
                end;
            'V':
                RequestPage.Preview().Invoke();
            'R':
                RequestPage.Print().Invoke();
            'X':
                RequestPage.SaveAsXml(TemporaryPath() + 'erp-parameters.xml', TemporaryPath() + 'erp-data.xml');
            'P':
                RequestPage.SaveAsPdf(TemporaryPath() + 'erp.pdf');
        end;
        Log.FailAt('H');
    end;
}

page 50820 "ERP Page"
{
    PageType = StandardDialog;
    SaveValues = true;
    layout
    {
        area(Content)
        {
            field(Note; Note) { ApplicationArea = All; }
        }
    }

    var
        Note: Text[30];
}

codeunit 50824 "ERP Page Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "ERP Log";

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure G_Page_OkThenError()
    begin
        Prepare();
        Log.Start('', 'O');
        asserterror begin
            Page.RunModal(Page::"ERP Page");
            Error('done');
        end;
        ReadPage();
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure G_Page_OkCommitThenError()
    begin
        Prepare();
        Log.Start('', 'O');
        asserterror begin
            Page.RunModal(Page::"ERP Page");
            Commit();
            Error('done');
        end;
        ReadPage();
        Check('?');
    end;

    local procedure Prepare()
    begin
        Log.Start2('', 'S', 'x');
        Page.RunModal(Page::"ERP Page");
        Commit();
    end;

    local procedure ReadPage()
    begin
        Log.Reads();
        Page.RunModal(Page::"ERP Page");
    end;

    local procedure Check(Expected: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Expected then
            Error('[[%1]]', Got);
    end;

    [ModalPageHandler]
    procedure PageHandler(var TestDialog: TestPage "ERP Page")
    begin
        Log.Add('H[' + TestDialog.Note.Value() + ']');
        if Log.ClosesWith() = '' then
            TestDialog.Cancel().Invoke()
        else begin
            TestDialog.Note.SetValue(Log.Value());
            TestDialog.OK().Invoke();
        end;
    end;
}
