// What a data item of a SaveValues report starts a run with (corpus pull request 2736, "RPT SVS Item Start Tests", BC 28.5).
table 50910 "SIS Row Plain"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Grp; Integer) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { }
        key(ByGrp; Grp) { }
    }
}

table 50911 "SIS Row Sorted"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Grp; Integer) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { }
        key(ByGrp; Grp) { }
    }
}

codeunit 50910 "SIS State"
{
    SingleInstance = true;

    var
        AtInit: Text;
        AtOpenPage: Text;
        AtPreReport: Text;
        InBody: Text;
        Rows: Text;
        SeenPlain: Text;
        SeenSorted: Text;

    procedure SetCode(NewAtInit: Text; NewAtPreReport: Text)
    begin
        AtInit := NewAtInit;
        AtOpenPage := '';
        AtPreReport := NewAtPreReport;
        InBody := '';
        Rows := '';
        SeenPlain := '';
        SeenSorted := '';
    end;

    procedure See(Item: Text; Group: Integer; Filters: Text)
    begin
        if Item = 'Plain' then
            SeenPlain := Format(Group) + '[' + Filters + ']'
        else
            SeenSorted := Format(Group) + '[' + Filters + ']';
    end;

    procedure Seen(): Text
    begin
        exit(SeenPlain + '/' + SeenSorted);
    end;

    procedure InitCode(): Text
    begin
        exit(AtInit);
    end;

    procedure SetOpenPageCode(NewAtOpenPage: Text)
    begin
        AtOpenPage := NewAtOpenPage;
    end;

    procedure OpenPageCode(): Text
    begin
        exit(AtOpenPage);
    end;

    procedure SetBodyCode(NewInBody: Text)
    begin
        InBody := NewInBody;
    end;

    procedure BodyCode(): Text
    begin
        exit(InBody);
    end;

    procedure PreReportCode(): Text
    begin
        exit(AtPreReport);
    end;

    procedure Add(NewRows: Text)
    begin
        Rows += NewRows;
    end;

    procedure GetRows(): Text
    begin
        exit(Rows);
    end;
}

report 50910 "SIS Report"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Plain; "SIS Row Plain")
        {
            RequestFilterFields = "No.";

            trigger OnPreDataItem()
            begin
                State.See('Plain', FilterGroup(), GetFilters());
                State.Add('|');
            end;

            trigger OnAfterGetRecord()
            begin
                State.Add(Format("No."));
            end;
        }
        dataitem(Sorted; "SIS Row Sorted")
        {
            DataItemTableView = sorting(Grp) where("No." = filter(<> 5));
            RequestFilterFields = "No.";

            trigger OnPreDataItem()
            begin
                State.See('Sorted', FilterGroup(), GetFilters());
                State.Add('|');
            end;

            trigger OnAfterGetRecord()
            begin
                State.Add(Format("No."));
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

        trigger OnOpenPage()
        begin
            SetItems(State.OpenPageCode());
        end;
    }

    trigger OnInitReport()
    begin
        SetItems(State.InitCode());
    end;

    trigger OnPreReport()
    begin
        SetItems(State.PreReportCode());
    end;

    var
        State: Codeunit "SIS State";
        Qty: Integer;

    procedure SetItems(What: Text)
    begin
        case What of
            'Key':
                begin
                    Plain.SetCurrentKey(Grp);
                    Sorted.SetCurrentKey(Grp);
                end;
            'AdHocKey':
                begin
                    Plain.SetCurrentKey(Qty);
                    Sorted.SetCurrentKey(Qty);
                end;
            'Descending':
                begin
                    Plain.Ascending(false);
                    Sorted.Ascending(false);
                end;
            'SetAscending':
                begin
                    Plain.SetAscending("No.", false);
                    Sorted.SetAscending("No.", false);
                end;
            'Filter':
                begin
                    Plain.SetRange("No.", 2, 4);
                    Sorted.SetRange("No.", 2, 4);
                end;
            'Group2':
                begin
                    Plain.FilterGroup(2);
                    Plain.SetRange(Grp, 2);
                    Plain.FilterGroup(0);
                    Sorted.FilterGroup(2);
                    Sorted.SetRange(Grp, 2);
                    Sorted.FilterGroup(0);
                end;
            'Group2OnNo':
                begin
                    Plain.FilterGroup(2);
                    Plain.SetRange("No.", 1, 3);
                    Plain.FilterGroup(0);
                    Sorted.FilterGroup(2);
                    Sorted.SetRange("No.", 1, 3);
                    Sorted.FilterGroup(0);
                end;
            'Leave2':
                begin
                    Plain.FilterGroup(2);
                    Sorted.FilterGroup(2);
                end;
            'Leave2Filtered':
                begin
                    Plain.FilterGroup(2);
                    Plain.SetRange(Grp, 2);
                    Sorted.FilterGroup(2);
                    Sorted.SetRange(Grp, 2);
                end;
            'Leave3':
                begin
                    Plain.FilterGroup(3);
                    Sorted.FilterGroup(3);
                end;
        end;
    end;

    procedure GetViews(): Text
    begin
        exit(Plain.GetView(false) + '/' + Sorted.GetView(false));
    end;
}

table 50913 "SIS Blob"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Content; Blob) { }
    }
}

report 50911 "SIS Xml Report"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Plain; "SIS Row Plain")
        {
            column(No; "No.") { }

            trigger OnPreDataItem()
            begin
                State.See('Plain', FilterGroup(), GetFilters());
                case State.BodyCode() of
                    'FilterInGroup2':
                        begin
                            FilterGroup(2);
                            SetRange(Grp, 2);
                        end;
                    'Leave2':
                        FilterGroup(2);
                    'FilterThenLeave2':
                        begin
                            SetRange("No.", 2, 4);
                            FilterGroup(2);
                        end;
                    'FilterInBothGroups':
                        begin
                            SetRange("No.", 2, 4);
                            FilterGroup(2);
                            SetRange(Grp, 2);
                            FilterGroup(0);
                        end;
                    'Nothing':
                        ;
                    else
                        SetRange("No.", 2, 4);
                end;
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

    trigger OnInitReport()
    begin
        if State.InitCode() in ['FilterInGroup2', 'FilterInGroup2Back0'] then begin
            Plain.FilterGroup(2);
            Plain.SetRange(Grp, 2);
        end;
        if State.InitCode() = 'FilterInGroup2Back0' then
            Plain.FilterGroup(0);
    end;

    var
        State: Codeunit "SIS State";
        Qty: Integer;
}

// Processing-only: its request page has an OK.
report 50912 "SIS Xml OK Report"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Plain; "SIS Row Plain")
        {
            trigger OnPreDataItem()
            begin
                State.See('Plain', FilterGroup(), GetFilters());
                SetRange("No.", 2, 4);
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

    var
        State: Codeunit "SIS State";
        Qty: Integer;
}

codeunit 50912 "T"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        State: Codeunit "SIS State";
        Storing: Boolean;
        CloseByOK: Boolean;
        PageFilter: Text;
        Shown: Text;

    // Cell Proc_KG_V_U.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Procedure_Key()
    var
        Saved: Report "SIS Report";
    begin
        Store('Default');
        State.SetCode('', '');
        Saved.SetItems('Key');
        Shows(Saved, false, '|12345|2413');
    end;

    // Cell Proc_AD_V_P.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Procedure_Descending()
    var
        Saved: Report "SIS Report";
    begin
        Store('Default');
        State.SetCode('', '');
        Saved.SetItems('Descending');
        Shows(Saved, true, '|12345|2413');
    end;

    // Cell Proc_SR_F_U.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Procedure_FilterOverAStoredOne()
    var
        Saved: Report "SIS Report";
    begin
        Store('Filter');
        State.SetCode('', '');
        Saved.SetItems('Filter');
        Shows(Saved, false, '|345|43');
    end;

    // Cell Proc_SR_D_P.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Procedure_FilterOverAStoredDescending_Page()
    var
        Saved: Report "SIS Report";
    begin
        Store('Descending');
        State.SetCode('', '');
        Saved.SetItems('Filter');
        Shows(Saved, true, '|54321|3142');
    end;

    // Cell Proc_SR_D_P of the reader cells.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Procedure_ReadsAStoredDescending_Page()
    var
        Saved: Report "SIS Report";
    begin
        Store('Descending');
        State.SetCode('', '');
        Saved.SetItems('Filter');
        if Saved.GetViews() <> 'VERSION(1) SORTING(Field1) ORDER(1) WHERE(Field1=1(2..4))/VERSION(1) SORTING(Field2) ORDER(1) WHERE(Field1=1(2..4))' then
            Error('the data items hold %1', Saved.GetViews());
        Shows(Saved, true, '|54321|3142');
    end;

    // Cell Pre_KG_F_U.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure OnPreReport_Key()
    var
        Saved: Report "SIS Report";
    begin
        Store('Filter');
        State.SetCode('', 'Key');
        Shows(Saved, false, '|345|43');
    end;

    // Cell Init_KG_V_U.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure OnInitReport_KeyUnderAStoredOne()
    var
        Saved: Report "SIS Report";
    begin
        Store('Default');
        State.SetCode('Key', '');
        Shows(Saved, false, '|12345|2413');
    end;

    // Cell Init_KQ_V_U.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure OnInitReport_AdHocKeyUnderAStoredOne()
    var
        Saved: Report "SIS Report";
    begin
        Store('Default');
        State.SetCode('AdHocKey', '');
        Shows(Saved, false, '|12345|2413');
    end;

    // Cell Init_AD_V_U.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure OnInitReport_Descending()
    var
        Saved: Report "SIS Report";
    begin
        Store('Default');
        State.SetCode('Descending', '');
        Shows(Saved, false, '|54321|3142');
    end;

    // Cell Init_SP_V_U: the DataItemTableView sorts, so SetAscending does not count there.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure OnInitReport_SetAscending()
    var
        Saved: Report "SIS Report";
    begin
        Store('Default');
        State.SetCode('SetAscending', '');
        Shows(Saved, false, '|54321|2413');
    end;

    // Cell Init_SR_F_U.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure OnInitReport_FilterUnderAStoredOne()
    var
        Saved: Report "SIS Report";
    begin
        Store('Filter');
        State.SetCode('Filter', '');
        Shows(Saved, false, '|345|43');
    end;

    // Cell Init_G2_F_U.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure OnInitReport_Group2WithAStoredFilter()
    var
        Saved: Report "SIS Report";
    begin
        Store('Filter');
        State.SetCode('Group2', '');
        Shows(Saved, false, '|35|3');
    end;

    // Cell Init_N_GF_P.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_ShowsTheStoredFilter_NotTheDataItemTableView()
    var
        Saved: Report "SIS Report";
    begin
        Store('Filter');
        State.SetCode('', '');
        Shows(Saved, true, '|345|43');
        if Shown <> '3..5/3..5' then
            Error('the page shows %1', Shown);
    end;

    // Cell Init_G2_GF_P.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_ShowsTheDataItemTableView_AfterAGroup2Filter()
    var
        Saved: Report "SIS Report";
    begin
        Store('Filter');
        State.SetCode('Group2', '');
        Shows(Saved, true, '|35|3');
        if Shown <> '3..5/<>5' then
            Error('the page shows %1', Shown);
    end;

    // Cell Init_G2_GF_P: the stored view holds a group 2 filter too, so only the order of the filters tells the two runs apart.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_ShowsTheDataItemTableView_AfterAGroup2Filter_StoredGroup2()
    var
        Saved: Report "SIS Report";
    begin
        Store('FilterGroup2');
        State.SetCode('Group2', '');
        Shows(Saved, true, '|35|3');
        if Shown <> '3..5/<>5' then
            Error('the page shows %1', Shown);
    end;

    // Cell Init_G2B_GF_P: the DataItemTableView replaces the filter of code on its field, and the page shows the view first.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure OnInitReport_Group2OnTheViewsField_Page()
    var
        Saved: Report "SIS Report";
    begin
        Store('Filter');
        State.SetCode('Group2OnNo', '');
        Shows(Saved, true, '|3|43');
        if Shown <> '1..3/<>5' then
            Error('the page shows %1', Shown);
    end;

    // Cell Init_G2B_GF_U.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure OnInitReport_Group2OnTheViewsField_NoPage()
    var
        Saved: Report "SIS Report";
    begin
        Store('Filter');
        State.SetCode('Group2OnNo', '');
        Shows(Saved, false, '|3|43');
    end;

    // Cell Proc_SP_D_U.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Procedure_SetAscending_OverAStoredDescending()
    var
        Saved: Report "SIS Report";
    begin
        Store('Descending');
        State.SetCode('', '');
        Saved.SetItems('SetAscending');
        Shows(Saved, false, '|54321|3142');
    end;

    // Cell Proc_SP_D_P.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Procedure_SetAscending_OverAStoredDescending_Page()
    var
        Saved: Report "SIS Report";
    begin
        Store('Descending');
        State.SetCode('', '');
        Saved.SetItems('SetAscending');
        Shows(Saved, true, '|54321|3142');
    end;

    // Cell Proc_SP_V_U.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Procedure_SetAscending_OverAStoredSorting()
    var
        Saved: Report "SIS Report";
    begin
        Store('Default');
        State.SetCode('', '');
        asserterror Saved.SetItems('SetAscending');
        if GetLastErrorText() <> 'The specified sorting could not be set on field ''No.'' with the key consisting of ''Grp''.' then
            Error('another error: %1', GetLastErrorText());
    end;

    // Cell Proc_G_N_U: a group a procedure left active does not stay active in the run.
    [Test]
    procedure Procedure_LeavesGroup2()
    var
        Saved: Report "SIS Report";
    begin
        Store('');
        State.SetCode('', '');
        Saved.SetItems('Leave2');
        Saved.UseRequestPage(false);
        Saved.RunModal();
        if State.Seen() <> '0[]/0[]' then
            Error('the data items start with %1', State.Seen());
    end;

    // Cell Init_G_N_U.
    [Test]
    procedure OnInitReport_LeavesGroup2()
    var
        Saved: Report "SIS Report";
    begin
        Store('');
        State.SetCode('Leave2', '');
        Saved.UseRequestPage(false);
        Saved.RunModal();
        if State.Seen() <> '2[]/2[No.: <>5]' then
            Error('the data items start with %1', State.Seen());
    end;

    // Cell Pre_G_N_U.
    [Test]
    procedure OnPreReport_LeavesGroup2()
    var
        Saved: Report "SIS Report";
    begin
        Store('');
        State.SetCode('', 'Leave2');
        Saved.UseRequestPage(false);
        Saved.RunModal();
        if State.Seen() <> '0[]/0[]' then
            Error('the data items start with %1', State.Seen());
    end;

    // Cell Open_G_N_P.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure OnOpenPage_LeavesGroup2()
    var
        Saved: Report "SIS Report";
    begin
        Store('');
        State.SetCode('', '');
        State.SetOpenPageCode('Leave2');
        Saved.UseRequestPage(true);
        Saved.RunModal();
        if State.Seen() <> '2[]/2[No.: <>5]' then
            Error('the data items start with %1', State.Seen());
    end;

    // Cell Stored_IGS_U: stored with group 2 active, loaded into group 0.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure StoredFromGroup2_LoadedIntoGroup0()
    var
        Saved: Report "SIS Report";
    begin
        Store('LeftInGroup2');
        State.SetCode('', '');
        Saved.UseRequestPage(false);
        Saved.RunModal();
        if State.Seen() <> '0[Grp: 2]/0[No.: <>5, Grp: 2]' then
            Error('the data items start with %1', State.Seen());
    end;

    // Cell Stored_WGF_U: the caller filters in group 0 and leaves group 2 active, so nothing is stored.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure StoredWithGroup2Active_StoresNothing()
    var
        Saved: Report "SIS Report";
    begin
        Store('CallerLeftInGroup2');
        State.SetCode('', '');
        Saved.UseRequestPage(false);
        Saved.RunModal();
        if State.Seen() <> '0[]/0[No.: <>5]' then
            Error('the data items start with %1', State.Seen());
    end;

    // Cell Proc_G_V_P: the run shows what it shows without the assumption.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Procedure_LeavesGroup2_UnfilteredStore_Page()
    var
        Saved: Report "SIS Report";
    begin
        Store('Default');
        State.SetCode('', '');
        Saved.SetItems('Leave2');
        Saved.UseRequestPage(true);
        Saved.RunModal();
        if State.Seen() <> '0[]/0[]' then
            Error('the data items start with %1', State.Seen());
    end;

    // Cell Init_G_F_U. Sorted: BC also shows its DataItemTableView filter there (issue 11881).
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure StoredFilter_LoadedIntoGroup2()
    var
        Saved: Report "SIS Report";
    begin
        Store('Filter');
        State.SetCode('Leave2', '');
        Saved.UseRequestPage(false);
        Saved.RunModal();
        if StrPos(State.Seen(), '2[No.: 3..5]/') <> 1 then
            Error('the data items start with %1', State.Seen());
    end;

    // Cell Init_G3_F_U.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure StoredFilter_LoadedIntoGroup3()
    var
        Saved: Report "SIS Report";
    begin
        Store('Filter');
        State.SetCode('Leave3', '');
        Saved.UseRequestPage(false);
        Saved.RunModal();
        if State.Seen() <> '3[No.: 3..5]/3[No.: 3..5]' then
            Error('the data items start with %1', State.Seen());
    end;

    // Not measured: the page holds no filter as SaveAsXml stores it, the report body sets one. BC stores what the page held.
    [Test]
    [HandlerFunctions('XmlPageHandler')]
    procedure SaveAsXml_BodySetsAFilter_NextSaveAsStartsEmpty()
    begin
        ForgetXmlReports();
        RunXmlReport('', '');
        XmlReportStartsWith('', '0[]/');
    end;

    // Not measured: the second page opens with the filter of the first report body, and the second body sets it again.
    [Test]
    [HandlerFunctions('XmlPageHandler')]
    procedure SaveAsXml_Twice_BodySetsAFilter_NextSaveAsStartsEmpty()
    begin
        ForgetXmlReports();
        RunXmlReport('', '');
        RunXmlReport('', '');
        XmlReportStartsWith('', '0[]/');
    end;

    // Cell None_V_S: the report body leaves another filter group active than the one it set the filter in.
    [Test]
    [HandlerFunctions('XmlPageHandler')]
    procedure SaveAsXml_BodySetsAFilterAndLeavesGroup2_NextSaveAsStartsEmpty()
    begin
        ForgetXmlReports();
        RunXmlReport('', 'FilterThenLeave2');
        XmlReportStartsWith('', '0[]/');
    end;

    // Cell Init_GS_V_S: the page stored no filter, and that replaces the one OnInitReport set in the active group.
    [Test]
    [HandlerFunctions('XmlPageHandler')]
    procedure SaveAsXml_BodySetsAFilterAndLeavesGroup2_StoresThePagesEmptyView()
    begin
        ForgetXmlReports();
        RunXmlReport('', 'FilterThenLeave2');
        XmlReportStartsWith('FilterInGroup2', '2[]/');
    end;

    // Not measured: the filter of the first report body in group 2 is not on the second page, that in group 0 is.
    [Test]
    [HandlerFunctions('XmlPageHandler')]
    procedure SaveAsXml_Twice_FirstBodyAlsoFiltersInGroup2_NextSaveAsStartsEmpty()
    begin
        ForgetXmlReports();
        RunXmlReport('', 'FilterInBothGroups');
        RunXmlReport('', '');
        XmlReportStartsWith('', '0[]/');
    end;

    // Not measured: the first body leaves group 2 active, and OnInitReport of the second run sets a filter in it. No page held one in
    // its own group.
    [Test]
    [HandlerFunctions('XmlPageHandler')]
    procedure SaveAsXml_BodyLeavesGroup2_ThenOnInitReportFiltersInIt_NextSaveAsStartsEmpty()
    begin
        ForgetXmlReports();
        RunXmlReport('', 'Leave2');
        RunXmlReportWithInit('FilterInGroup2Back0', '', 'Nothing');
        XmlReportStartsWith('', '0[]/');
    end;

    // Not measured: the second page opens with the filter of the first report body, and OK stores it again.
    [Test]
    [HandlerFunctions('XmlOKPageHandler')]
    procedure SaveAsXml_BodySetsAFilter_ThenOK_NextRunStartsEmpty()
    var
        First: Report "SIS Xml OK Report";
        Second: Report "SIS Xml OK Report";
        Third: Report "SIS Xml OK Report";
    begin
        ForgetXmlReports();
        Store('');
        State.SetCode('', '');
        CloseByOK := false;
        First.RunModal();
        CloseByOK := true;
        Second.RunModal();
        State.SetCode('', '');
        Third.UseRequestPage(false);
        Third.RunModal();
        if State.Seen() <> '0[]/' then
            Error('the data item starts with %1', State.Seen());
    end;

    // The page stored the filter of its user, whatever group the report body leaves active.
    [Test]
    [HandlerFunctions('XmlPageHandler')]
    procedure SaveAsXml_BodyFiltersInGroup2_NextPageShowsThePagesFilter()
    begin
        ForgetXmlReports();
        RunXmlReport('3..5', 'FilterInGroup2');
        RunXmlReport('', 'FilterInGroup2');
        if Shown <> '3..5' then
            Error('the page shows %1', Shown);
    end;

    // The run starts in the group the page had, without the filter of the report body: BC stores what the page held (None_F_S).
    [Test]
    [HandlerFunctions('XmlPageHandler')]
    procedure SaveAsXml_BodyFiltersInGroup2_NextPageRunStartsInGroup0()
    begin
        ForgetXmlReports();
        RunXmlReport('3..5', 'FilterInGroup2');
        RunXmlReport('', 'FilterInGroup2');
        if State.Seen() <> '0[No.: 3..5]/' then
            Error('the data item starts with %1', State.Seen());
    end;

    [Test]
    [HandlerFunctions('XmlPageHandler')]
    procedure SaveAsXml_BodyLeavesGroup2_NextPageRunStartsInGroup0()
    begin
        ForgetXmlReports();
        RunXmlReport('3..5', 'Leave2');
        RunXmlReport('', 'Leave2');
        if State.Seen() <> '0[No.: 3..5]/' then
            Error('the data item starts with %1', State.Seen());
    end;

    local procedure ForgetXmlReports()
    var
        ObjectOptions: Record "Object Options";
    begin
        ObjectOptions.SetFilter("Object ID", '%1|%2', Report::"SIS Xml Report", Report::"SIS Xml OK Report");
        ObjectOptions.DeleteAll();
        Commit();
    end;

    local procedure RunXmlReport(NewPageFilter: Text; InBody: Text)
    begin
        RunXmlReportWithInit('', NewPageFilter, InBody);
    end;

    local procedure RunXmlReportWithInit(AtInit: Text; NewPageFilter: Text; InBody: Text)
    var
        Saved: Report "SIS Xml Report";
    begin
        Store('');
        PageFilter := NewPageFilter;
        State.SetCode(AtInit, '');
        State.SetBodyCode(InBody);
        Saved.RunModal();
        Commit();
    end;

    local procedure XmlReportStartsWith(AtInit: Text; Expected: Text)
    var
        Saved: Report "SIS Xml Report";
        Holder: Record "SIS Blob";
        Output: OutStream;
    begin
        State.SetCode(AtInit, '');
        Holder.Content.CreateOutStream(Output);
        Saved.SaveAs('', ReportFormat::Xml, Output);
        if State.Seen() <> Expected then
            Error('the data item starts with %1', State.Seen());
    end;

    [RequestPageHandler]
    procedure XmlPageHandler(var RequestPage: TestRequestPage "SIS Xml Report")
    begin
        Shown := RequestPage.Plain.GetFilter("No.");
        if PageFilter <> '' then
            RequestPage.Plain.SetFilter("No.", PageFilter);
        RequestPage.SaveAsXml('sis.xml', 'sisd.xml');
    end;

    [RequestPageHandler]
    procedure XmlOKPageHandler(var RequestPage: TestRequestPage "SIS Xml OK Report")
    begin
        if CloseByOK then
            RequestPage.OK().Invoke()
        else
            RequestPage.SaveAsXml('sis.xml', 'sisd.xml');
    end;

    // Cell Pre_SPC_D_U: BC accepts it. Refused here; main raises an error.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure OnPreReport_SetAscending_OverAStoredDescending()
    var
        Saved: Report "SIS Report";
    begin
        Store('Descending');
        State.SetCode('', 'SetAscending');
        Shows(Saved, false, '|54321|3142');
    end;

    // Not measured.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure SetAscending_OnInitReportDescending_StoredDescending()
    var
        Saved: Report "SIS Report";
    begin
        Store('Descending');
        State.SetCode('Descending', '');
        Saved.SetItems('SetAscending');
        Shows(Saved, false, '|54321|3142');
    end;

    // Not measured.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure SetAscending_AfterRunRequestPage_StoredDescending()
    var
        Saved: Report "SIS Report";
    begin
        Store('Descending');
        State.SetCode('', '');
        Saved.RunRequestPage();
        Saved.SetItems('SetAscending');
        Shows(Saved, false, '|54321|3142');
    end;

    // Not measured.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure SetAscending_CallersDescendingView()
    var
        SortedRow: Record "SIS Row Sorted";
        Saved: Report "SIS Report";
    begin
        Store('Descending');
        State.SetCode('', '');
        SortedRow.SetCurrentKey(Grp);
        SortedRow.Ascending(false);
        Saved.SetTableView(SortedRow);
        Saved.SetItems('SetAscending');
        Shows(Saved, false, '|54321|3142');
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "SIS Report")
    begin
        if not Storing then
            Shown := RequestPage.Plain.GetFilter("No.") + '/' + RequestPage.Sorted.GetFilter("No.");
        RequestPage.OK().Invoke();
    end;

    // Stores a request page whose caller gave both data items a view.
    local procedure Store(What: Text)
    var
        PlainRow: Record "SIS Row Plain";
        SortedRow: Record "SIS Row Sorted";
        Saved: Report "SIS Report";
        ObjectOptions: Record "Object Options";
        No: Integer;
    begin
        ObjectOptions.SetRange("Object ID", Report::"SIS Report");
        ObjectOptions.DeleteAll();
        for No := 1 to 5 do begin
            PlainRow."No." := No;
            PlainRow.Grp := 1 + No mod 2;
            PlainRow.Qty := No * 3 mod 5;
            if PlainRow.Insert() then;
            SortedRow."No." := No;
            SortedRow.Grp := 1 + No mod 2;
            SortedRow.Qty := No * 3 mod 5;
            if SortedRow.Insert() then;
        end;
        Commit();
        if What = '' then
            exit;
        State.SetCode('', '');
        case What of
            'LeftInGroup2':
                State.SetCode('Leave2Filtered', '');
            'CallerLeftInGroup2':
                begin
                    PlainRow.SetRange("No.", 3, 5);
                    SortedRow.SetRange("No.", 3, 5);
                    PlainRow.FilterGroup(2);
                    SortedRow.FilterGroup(2);
                end;
            'Descending':
                begin
                    PlainRow.Ascending(false);
                    SortedRow.Ascending(false);
                end;
            'Filter', 'FilterGroup2':
                begin
                    PlainRow.SetRange("No.", 3, 5);
                    SortedRow.SetRange("No.", 3, 5);
                    if What = 'FilterGroup2' then
                        State.SetOpenPageCode('Group2');
                end;
        end;
        if not (What in ['Default', 'LeftInGroup2']) then begin
            Saved.SetTableView(PlainRow);
            Saved.SetTableView(SortedRow);
        end;
        Storing := true;
        Saved.RunModal();
        Storing := false;
        Commit();
    end;

    local procedure Shows(var Saved: Report "SIS Report"; WithPage: Boolean; Expected: Text)
    begin
        Saved.UseRequestPage(WithPage);
        Saved.RunModal();
        if State.GetRows() <> Expected then
            Error('rows %1, expected %2', State.GetRows(), Expected);
    end;
}
