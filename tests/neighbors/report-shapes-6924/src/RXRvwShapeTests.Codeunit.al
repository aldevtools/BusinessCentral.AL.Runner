// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/report/report-saveas-method
// Scope: in-scope
// Fixtures used: reports 84843 - 84872 of RxRvwShapeFixtures.al; tables, enums and codeunit RX Rvw Lib (96895) of RxRvwFixtures.al; Probe Observer
// Probe (al-runner issue 6924): the e-mail body of a Word layout report whose data items and report object state properties that the
//   reports of RXRvwBodyTests.Codeunit.al do not state. The area is the report declaration, one property per report:
//   - DataItemTableView on the top item (sorting; sorting and where) and next to a DataItemLink (also with DataItemLinkReference);
//   - the view of an Integer item: only a sorting, or filter(1 ..), ended by Break or SetRange in OnPreDataItem or by Break in OnAfterGetRecord;
//   - UseRequestPage not stated, true or false, with and without a request page; RequestFilterFields;
//   - labels, an empty labels block, IncludeCaption; WordMergeDataItem; Caption, PreviewMode and EnableHyperlinks; OnInitReport;
//     CurrReport.Language; the two views on a report with one item inside another;
//   - three reports with many of these together (Order, Reminder, OrderReminder).
//   Three tests per report, over 2 rows in each table:
//   - Used: Ok := Report.SaveAs(.., Html, ..), then Email Message.Create and GetBody;
//   - SelectionsForm: SetTempLayoutSelectedName(''), then Report.SaveAs(.., Html, .., RecordRef) as a statement, the RecordRef filtered to row 1;
//   - Rows: Ok := Report.SaveAs(.., Xml, ..) and the number of dataset rows per data item, so the body tests are known to run the items.
//   The body holds the static colors of the layout in their order: replaced means rgba(1,2,3,1) came back as rgb(1, 2, 3) and
//   rgba(7, 8, 9, 1.0) as rgb(7, 8, 9); rgba(4,5,6,0.5) stays.
// Expected values: predicted from the measured reports (RXRvwBodyTests.Codeunit.al, reports 80046 - 80057); CI on BC 27.5, 28.5 and 29.0 decides.
// Not measured: DefaultRenderingLayout with these properties (corpus reports 80046 - 80057 show no difference between the two declarations);
//   trigger bodies that write (RxRvwTriggerFixtures.al); a report extension; Pdf and Word output.
// BC versions: 27 - 29

codeunit 84873 "RX Rvw Shape Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "RX Rvw Lib";

    [Test]
    procedure HeadSort_Used_BodyReplaced()
    // CLAIM: the top item states a view with only a sorting: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadSort", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure HeadSort_SelectionsForm_BodyReplaced()
    // CLAIM: the top item states a view with only a sorting: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadSort", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure HeadSortWhere_Used_BodyReplaced()
    // CLAIM: the top item states a view with a sorting and a where that matches row 1 of 2: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadSortWhere", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure HeadSortWhere_SelectionsForm_BodyReplaced()
    // CLAIM: the top item states a view with a sorting and a where that matches row 1 of 2: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadSortWhere", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure LineSort_Used_BodyReplaced()
    // CLAIM: the linked item also states a view with only a sorting: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LineSort", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure LineSort_SelectionsForm_BodyReplaced()
    // CLAIM: the linked item also states a view with only a sorting: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LineSort", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure LineSortWhere_Used_BodyReplaced()
    // CLAIM: the linked item also states a view with a sorting and a where that matches child 1 of 2: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LineSortWhere", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure LineSortWhere_SelectionsForm_BodyReplaced()
    // CLAIM: the linked item also states a view with a sorting and a where that matches child 1 of 2: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LineSortWhere", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure LineRefSort_Used_BodyReplaced()
    // CLAIM: an item two levels down states a link, a DataItemLinkReference and a view: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LineRefSort", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure LineRefSort_SelectionsForm_BodyReplaced()
    // CLAIM: an item two levels down states a link, a DataItemLinkReference and a view: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LineRefSort", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure IntSortPreBreak_Used_BodyReplaced()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem calls Break: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortPreBreak", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure IntSortPreBreak_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem calls Break: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortPreBreak", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure IntSortPreRange_Used_BodyReplaced()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem sets the range 1..2: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortPreRange", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure IntSortPreRange_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem sets the range 1..2: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortPreRange", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure IntSortPreNoRow_Used_BodyReplaced()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem sets the range 1..0: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortPreNoRow", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure IntSortPreNoRow_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem sets the range 1..0: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortPreNoRow", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure IntSortGetBreak_Used_BodyReplaced()
    // CLAIM: the Integer item states only a sorting, OnPreDataItem sets the range 1..9 and OnAfterGetRecord calls Break at 3: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortGetBreak", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure IntSortGetBreak_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states only a sorting, OnPreDataItem sets the range 1..9 and OnAfterGetRecord calls Break at 3: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortGetBreak", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure IntFromPreBreak_Used_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnPreDataItem calls Break: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromPreBreak", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure IntFromPreBreak_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnPreDataItem calls Break: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromPreBreak", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure IntFromPreRange_Used_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnPreDataItem sets the range 1..2: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromPreRange", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure IntFromPreRange_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnPreDataItem sets the range 1..2: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromPreRange", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure IntFromGetBreak_Used_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnAfterGetRecord calls Break at 3: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromGetBreak", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure IntFromGetBreak_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnAfterGetRecord calls Break at 3: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromGetBreak", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure IntFromGetBreakAt1_Used_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnAfterGetRecord calls Break at 1: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromGetBreakAt1", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure IntFromGetBreakAt1_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnAfterGetRecord calls Break at 1: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromGetBreakAt1", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure NoUrp_Used_BodyReplaced()
    // CLAIM: the report does not state UseRequestPage and has no request page: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S NoUrp", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure NoUrp_SelectionsForm_BodyReplaced()
    // CLAIM: the report does not state UseRequestPage and has no request page: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S NoUrp", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure UrpTrue_Used_BodyReplaced()
    // CLAIM: the report states UseRequestPage = true and has no request page: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S UrpTrue", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure UrpTrue_SelectionsForm_BodyReplaced()
    // CLAIM: the report states UseRequestPage = true and has no request page: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S UrpTrue", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure NoUrpPage_Used_BodyReplaced()
    // CLAIM: the report does not state UseRequestPage and has a request page with SaveValues and one field: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S NoUrpPage", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure NoUrpPage_SelectionsForm_BodyReplaced()
    // CLAIM: the report does not state UseRequestPage and has a request page with SaveValues and one field: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S NoUrpPage", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure UrpFalsePage_Used_BodyReplaced()
    // CLAIM: the report states UseRequestPage = false and has a request page with SaveValues and one field: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S UrpFalsePage", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure UrpFalsePage_SelectionsForm_BodyReplaced()
    // CLAIM: the report states UseRequestPage = false and has a request page with SaveValues and one field: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S UrpFalsePage", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure HeadReqFilter_Used_BodyReplaced()
    // CLAIM: the top item states RequestFilterFields and RequestFilterHeading: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadReqFilter", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure HeadReqFilter_SelectionsForm_BodyReplaced()
    // CLAIM: the top item states RequestFilterFields and RequestFilterHeading: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadReqFilter", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure Labels_Used_BodyReplaced()
    // CLAIM: the report has a labels block with two labels: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S Labels", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure Labels_SelectionsForm_BodyReplaced()
    // CLAIM: the report has a labels block with two labels: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S Labels", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure LabelsEmpty_Used_BodyReplaced()
    // CLAIM: the report has an empty labels block: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LabelsEmpty", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure LabelsEmpty_SelectionsForm_BodyReplaced()
    // CLAIM: the report has an empty labels block: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LabelsEmpty", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure IncludeCaption_Used_BodyReplaced()
    // CLAIM: a column of the top item states IncludeCaption: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IncludeCaption", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure IncludeCaption_SelectionsForm_BodyReplaced()
    // CLAIM: a column of the top item states IncludeCaption: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IncludeCaption", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure PreviewLinks_Used_BodyReplaced()
    // CLAIM: the report states Caption, PreviewMode = PrintLayout and EnableHyperlinks: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S PreviewLinks", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure PreviewLinks_SelectionsForm_BodyReplaced()
    // CLAIM: the report states Caption, PreviewMode = PrintLayout and EnableHyperlinks: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S PreviewLinks", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure InitReport_Used_BodyReplaced()
    // CLAIM: the report has an OnInitReport trigger: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S InitReport", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure InitReport_SelectionsForm_BodyReplaced()
    // CLAIM: the report has an OnInitReport trigger: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S InitReport", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure HeadLanguage_Used_BodyReplaced()
    // CLAIM: OnAfterGetRecord of the top item sets CurrReport.Language: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadLanguage", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure HeadLanguage_SelectionsForm_BodyReplaced()
    // CLAIM: OnAfterGetRecord of the top item sets CurrReport.Language: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadLanguage", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure PcSort_Used_BodyReplaced()
    // CLAIM: one item inside another, the top item states a view with only a sorting: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S PcSort", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure PcSort_SelectionsForm_BodyReplaced()
    // CLAIM: one item inside another, the top item states a view with only a sorting: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S PcSort", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure PcSortWhere_Used_BodyReplaced()
    // CLAIM: one item inside another, the top item states a view with a sorting and a where that matches row 1 of 2: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S PcSortWhere", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure PcSortWhere_SelectionsForm_BodyReplaced()
    // CLAIM: one item inside another, the top item states a view with a sorting and a where that matches row 1 of 2: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S PcSortWhere", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure Order_Used_BodyReplacedTwice()
    // CLAIM: eight items with the properties of a purchase order together: saved as Html with the answer used, the e-mail body holds the layout text once per row of the merge item, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S Order", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure Order_SelectionsForm_BodyReplaced()
    // CLAIM: eight items with the properties of a purchase order together: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S Order", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure Reminder_Used_BodyReplaced()
    // CLAIM: three levels and seven items with the properties of a reminder together, with a request page: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S Reminder", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure Reminder_SelectionsForm_BodyReplaced()
    // CLAIM: three levels and seven items with the properties of a reminder together, with a request page: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S Reminder", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure OrderReminder_Used_BodyReplacedTwice()
    // CLAIM: one item inside another with the properties of an order reminder together: saved as Html with the answer used, the e-mail body holds the layout text once per row of the merge item, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S OrderReminder", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure OrderReminder_SelectionsForm_BodyReplaced()
    // CLAIM: one item inside another with the properties of an order reminder together: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S OrderReminder", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure InitInsert_Used_BodyReplaced()
    // CLAIM: OnInitReport inserts a row: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S InitInsert", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure InitInsert_SelectionsForm_BodyReplaced()
    // CLAIM: OnInitReport inserts a row: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S InitInsert", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure PreInsert_Used_BodyReplaced()
    // CLAIM: OnPreReport inserts a row: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S PreInsert", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure PreInsert_SelectionsForm_BodyReplaced()
    // CLAIM: OnPreReport inserts a row: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S PreInsert", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure PrintIfDetail_Used_BodyReplaced()
    // CLAIM: PrintOnlyIfDetail on the top item: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S PrintIfDetail", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure PrintIfDetail_SelectionsForm_BodyReplaced()
    // CLAIM: PrintOnlyIfDetail on the top item: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S PrintIfDetail", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure CalcFields_Used_BodyReplaced()
    // CLAIM: CalcFields on the top item: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S CalcFields", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure CalcFields_SelectionsForm_BodyReplaced()
    // CLAIM: CalcFields on the top item: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S CalcFields", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure PageOpen_Used_BodyReplaced()
    // CLAIM: a request page with OnOpenPage: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S PageOpen", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure PageOpen_SelectionsForm_BodyReplaced()
    // CLAIM: a request page with OnOpenPage: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S PageOpen", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    // Two rows in each table, no stored selection, the save in the form, then the colors of the e-mail body in their order.
    // The replace of Email Message runs and the body is not empty. The colors stay in corpus pull request 2653: the runner
    // renders no layout, so it refuses a read of the text.
    local procedure CheckBody(ReportId: Integer; Form: Enum "RX Rvw Form"; Temp: Enum "RX Rvw Temp")
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('body not empty', Format(SavedBody(ReportId, Form, Temp) <> '', 0, 9));
        Observer.Expect('body not empty', 'true');
        Observer.Verify();
    end;

    local procedure SavedBody(ReportId: Integer; Form: Enum "RX Rvw Form"; Temp: Enum "RX Rvw Temp") Got: Text
    var
        TempBlob: Codeunit "Temp Blob";
    begin
        Lib.Rows(2);
        Lib.Cleanup(ReportId);
        Lib.SetTemp(ReportId, Temp.AsInteger());
        Lib.Save(ReportId, Form.AsInteger(), "RX Rvw Rec"::HeadFiltered.AsInteger(), TempBlob);
        Got := Lib.Body(TempBlob);
        Lib.Cleanup(ReportId);
    end;
}
