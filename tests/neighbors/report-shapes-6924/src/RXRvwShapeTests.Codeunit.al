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
        CheckBody(Report::"RX Rvw S HeadSort", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure HeadSort_SelectionsForm_BodyReplaced()
    // CLAIM: the top item states a view with only a sorting: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadSort", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure HeadSort_Rows_Head2Line2Note2()
    // CLAIM: the top item states a view with only a sorting: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S HeadSort", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure HeadSortWhere_Used_BodyReplaced()
    // CLAIM: the top item states a view with a sorting and a where that matches row 1 of 2: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadSortWhere", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure HeadSortWhere_SelectionsForm_BodyReplaced()
    // CLAIM: the top item states a view with a sorting and a where that matches row 1 of 2: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadSortWhere", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure HeadSortWhere_Rows_Head1Line1Note1()
    // CLAIM: the top item states a view with a sorting and a where that matches row 1 of 2: saved as Xml, the dataset holds these rows per data item: Head 1, Line 1, Note 1.
    begin
        CheckRows(Report::"RX Rvw S HeadSortWhere", 'Head,Line,Note', 'Head 1|Line 1|Note 1');
    end;

    [Test]
    procedure LineSort_Used_BodyReplaced()
    // CLAIM: the linked item also states a view with only a sorting: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LineSort", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure LineSort_SelectionsForm_BodyReplaced()
    // CLAIM: the linked item also states a view with only a sorting: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LineSort", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure LineSort_Rows_Head2Line2Note2()
    // CLAIM: the linked item also states a view with only a sorting: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S LineSort", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure LineSortWhere_Used_BodyReplaced()
    // CLAIM: the linked item also states a view with a sorting and a where that matches child 1 of 2: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LineSortWhere", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure LineSortWhere_SelectionsForm_BodyReplaced()
    // CLAIM: the linked item also states a view with a sorting and a where that matches child 1 of 2: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LineSortWhere", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure LineSortWhere_Rows_Head2Line1Note2()
    // CLAIM: the linked item also states a view with a sorting and a where that matches child 1 of 2: saved as Xml, the dataset holds these rows per data item: Head 2, Line 1, Note 2.
    begin
        CheckRows(Report::"RX Rvw S LineSortWhere", 'Head,Line,Note', 'Head 2|Line 1|Note 2');
    end;

    [Test]
    procedure LineRefSort_Used_BodyReplaced()
    // CLAIM: an item two levels down states a link, a DataItemLinkReference and a view: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LineRefSort", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure LineRefSort_SelectionsForm_BodyReplaced()
    // CLAIM: an item two levels down states a link, a DataItemLinkReference and a view: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LineRefSort", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure LineRefSort_Rows_Head2Mid2Line2Note2()
    // CLAIM: an item two levels down states a link, a DataItemLinkReference and a view: saved as Xml, the dataset holds these rows per data item: Head 2, Mid 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S LineRefSort", 'Head,Mid,Line,Note', 'Head 2|Mid 2|Line 2|Note 2');
    end;

    [Test]
    procedure IntSortPreBreak_Used_BodyReplaced()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem calls Break: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortPreBreak", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntSortPreBreak_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem calls Break: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortPreBreak", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntSortPreBreak_Rows_Head2Line2Note0()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem calls Break: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 0.
    begin
        CheckRows(Report::"RX Rvw S IntSortPreBreak", 'Head,Line,Note', 'Head 2|Line 2|Note 0');
    end;

    [Test]
    procedure IntSortPreRange_Used_BodyReplaced()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem sets the range 1..2: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortPreRange", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntSortPreRange_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem sets the range 1..2: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortPreRange", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntSortPreRange_Rows_Head2Line2Note4()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem sets the range 1..2: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 4.
    begin
        CheckRows(Report::"RX Rvw S IntSortPreRange", 'Head,Line,Note', 'Head 2|Line 2|Note 4');
    end;

    [Test]
    procedure IntSortPreNoRow_Used_BodyReplaced()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem sets the range 1..0: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortPreNoRow", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntSortPreNoRow_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem sets the range 1..0: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortPreNoRow", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntSortPreNoRow_Rows_Head2Line2Note0()
    // CLAIM: the Integer item states only a sorting and OnPreDataItem sets the range 1..0: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 0.
    begin
        CheckRows(Report::"RX Rvw S IntSortPreNoRow", 'Head,Line,Note', 'Head 2|Line 2|Note 0');
    end;

    [Test]
    procedure IntSortGetBreak_Used_BodyReplaced()
    // CLAIM: the Integer item states only a sorting, OnPreDataItem sets the range 1..9 and OnAfterGetRecord calls Break at 3: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortGetBreak", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntSortGetBreak_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states only a sorting, OnPreDataItem sets the range 1..9 and OnAfterGetRecord calls Break at 3: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntSortGetBreak", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntSortGetBreak_Rows_Head2Line2Note4()
    // CLAIM: the Integer item states only a sorting, OnPreDataItem sets the range 1..9 and OnAfterGetRecord calls Break at 3: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 4.
    begin
        CheckRows(Report::"RX Rvw S IntSortGetBreak", 'Head,Line,Note', 'Head 2|Line 2|Note 4');
    end;

    [Test]
    procedure IntFromPreBreak_Used_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnPreDataItem calls Break: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromPreBreak", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntFromPreBreak_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnPreDataItem calls Break: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromPreBreak", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntFromPreBreak_Rows_Head2Line2Note0()
    // CLAIM: the Integer item states filter(1 ..) and OnPreDataItem calls Break: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 0.
    begin
        CheckRows(Report::"RX Rvw S IntFromPreBreak", 'Head,Line,Note', 'Head 2|Line 2|Note 0');
    end;

    [Test]
    procedure IntFromPreRange_Used_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnPreDataItem sets the range 1..2: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromPreRange", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntFromPreRange_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnPreDataItem sets the range 1..2: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromPreRange", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntFromPreRange_Rows_Head2Line2Note4()
    // CLAIM: the Integer item states filter(1 ..) and OnPreDataItem sets the range 1..2: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 4.
    begin
        CheckRows(Report::"RX Rvw S IntFromPreRange", 'Head,Line,Note', 'Head 2|Line 2|Note 4');
    end;

    [Test]
    procedure IntFromGetBreak_Used_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnAfterGetRecord calls Break at 3: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromGetBreak", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntFromGetBreak_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnAfterGetRecord calls Break at 3: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromGetBreak", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntFromGetBreak_Rows_Head2Line2Note4()
    // CLAIM: the Integer item states filter(1 ..) and OnAfterGetRecord calls Break at 3: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 4.
    begin
        CheckRows(Report::"RX Rvw S IntFromGetBreak", 'Head,Line,Note', 'Head 2|Line 2|Note 4');
    end;

    [Test]
    procedure IntFromGetBreakAt1_Used_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnAfterGetRecord calls Break at 1: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromGetBreakAt1", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntFromGetBreakAt1_SelectionsForm_BodyReplaced()
    // CLAIM: the Integer item states filter(1 ..) and OnAfterGetRecord calls Break at 1: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IntFromGetBreakAt1", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IntFromGetBreakAt1_Rows_Head2Line2Note0()
    // CLAIM: the Integer item states filter(1 ..) and OnAfterGetRecord calls Break at 1: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 0.
    begin
        CheckRows(Report::"RX Rvw S IntFromGetBreakAt1", 'Head,Line,Note', 'Head 2|Line 2|Note 0');
    end;

    [Test]
    procedure NoUrp_Used_BodyReplaced()
    // CLAIM: the report does not state UseRequestPage and has no request page: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S NoUrp", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure NoUrp_SelectionsForm_BodyReplaced()
    // CLAIM: the report does not state UseRequestPage and has no request page: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S NoUrp", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure NoUrp_Rows_Head2Line2Note2()
    // CLAIM: the report does not state UseRequestPage and has no request page: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S NoUrp", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure UrpTrue_Used_BodyReplaced()
    // CLAIM: the report states UseRequestPage = true and has no request page: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S UrpTrue", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure UrpTrue_SelectionsForm_BodyReplaced()
    // CLAIM: the report states UseRequestPage = true and has no request page: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S UrpTrue", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure UrpTrue_Rows_Head2Line2Note2()
    // CLAIM: the report states UseRequestPage = true and has no request page: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S UrpTrue", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure NoUrpPage_Used_BodyReplaced()
    // CLAIM: the report does not state UseRequestPage and has a request page with SaveValues and one field: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S NoUrpPage", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure NoUrpPage_SelectionsForm_BodyReplaced()
    // CLAIM: the report does not state UseRequestPage and has a request page with SaveValues and one field: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S NoUrpPage", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure NoUrpPage_Rows_Head2Line2Note2()
    // CLAIM: the report does not state UseRequestPage and has a request page with SaveValues and one field: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S NoUrpPage", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure UrpFalsePage_Used_BodyReplaced()
    // CLAIM: the report states UseRequestPage = false and has a request page with SaveValues and one field: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S UrpFalsePage", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure UrpFalsePage_SelectionsForm_BodyReplaced()
    // CLAIM: the report states UseRequestPage = false and has a request page with SaveValues and one field: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S UrpFalsePage", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure UrpFalsePage_Rows_Head2Line2Note2()
    // CLAIM: the report states UseRequestPage = false and has a request page with SaveValues and one field: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S UrpFalsePage", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure HeadReqFilter_Used_BodyReplaced()
    // CLAIM: the top item states RequestFilterFields and RequestFilterHeading: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadReqFilter", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure HeadReqFilter_SelectionsForm_BodyReplaced()
    // CLAIM: the top item states RequestFilterFields and RequestFilterHeading: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadReqFilter", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure HeadReqFilter_Rows_Head2Line2Note2()
    // CLAIM: the top item states RequestFilterFields and RequestFilterHeading: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S HeadReqFilter", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure Labels_Used_BodyReplaced()
    // CLAIM: the report has a labels block with two labels: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S Labels", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Labels_SelectionsForm_BodyReplaced()
    // CLAIM: the report has a labels block with two labels: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S Labels", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Labels_Rows_Head2Line2Note2()
    // CLAIM: the report has a labels block with two labels: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S Labels", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure LabelsEmpty_Used_BodyReplaced()
    // CLAIM: the report has an empty labels block: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LabelsEmpty", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure LabelsEmpty_SelectionsForm_BodyReplaced()
    // CLAIM: the report has an empty labels block: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S LabelsEmpty", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure LabelsEmpty_Rows_Head2Line2Note2()
    // CLAIM: the report has an empty labels block: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S LabelsEmpty", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure IncludeCaption_Used_BodyReplaced()
    // CLAIM: a column of the top item states IncludeCaption: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IncludeCaption", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IncludeCaption_SelectionsForm_BodyReplaced()
    // CLAIM: a column of the top item states IncludeCaption: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S IncludeCaption", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure IncludeCaption_Rows_Head2Line2Note2()
    // CLAIM: a column of the top item states IncludeCaption: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S IncludeCaption", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure MergeItem_Used_BodyReplacedTwice()
    // CLAIM: the report states WordMergeDataItem = Head: saved as Html with the answer used, the e-mail body holds the layout text once per row of the merge item, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S MergeItem", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)|rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure MergeItem_SelectionsForm_BodyReplaced()
    // CLAIM: the report states WordMergeDataItem = Head: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S MergeItem", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure MergeItem_Rows_Head2Line2Note2()
    // CLAIM: the report states WordMergeDataItem = Head: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S MergeItem", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure PreviewLinks_Used_BodyReplaced()
    // CLAIM: the report states Caption, PreviewMode = PrintLayout and EnableHyperlinks: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S PreviewLinks", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure PreviewLinks_SelectionsForm_BodyReplaced()
    // CLAIM: the report states Caption, PreviewMode = PrintLayout and EnableHyperlinks: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S PreviewLinks", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure PreviewLinks_Rows_Head2Line2Note2()
    // CLAIM: the report states Caption, PreviewMode = PrintLayout and EnableHyperlinks: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S PreviewLinks", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure InitReport_Used_BodyReplaced()
    // CLAIM: the report has an OnInitReport trigger: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S InitReport", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure InitReport_SelectionsForm_BodyReplaced()
    // CLAIM: the report has an OnInitReport trigger: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S InitReport", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure InitReport_Rows_Head2Line2Note2()
    // CLAIM: the report has an OnInitReport trigger: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S InitReport", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure HeadLanguage_Used_BodyReplaced()
    // CLAIM: OnAfterGetRecord of the top item sets CurrReport.Language: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadLanguage", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure HeadLanguage_SelectionsForm_BodyReplaced()
    // CLAIM: OnAfterGetRecord of the top item sets CurrReport.Language: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S HeadLanguage", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure HeadLanguage_Rows_Head2Line2Note2()
    // CLAIM: OnAfterGetRecord of the top item sets CurrReport.Language: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S HeadLanguage", 'Head,Line,Note', 'Head 2|Line 2|Note 2');
    end;

    [Test]
    procedure PcSort_Used_BodyReplaced()
    // CLAIM: one item inside another, the top item states a view with only a sorting: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S PcSort", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure PcSort_SelectionsForm_BodyReplaced()
    // CLAIM: one item inside another, the top item states a view with only a sorting: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S PcSort", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure PcSort_Rows_Head2Note2()
    // CLAIM: one item inside another, the top item states a view with only a sorting: saved as Xml, the dataset holds these rows per data item: Head 2, Note 2.
    begin
        CheckRows(Report::"RX Rvw S PcSort", 'Head,Note', 'Head 2|Note 2');
    end;

    [Test]
    procedure PcSortWhere_Used_BodyReplaced()
    // CLAIM: one item inside another, the top item states a view with a sorting and a where that matches row 1 of 2: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S PcSortWhere", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure PcSortWhere_SelectionsForm_BodyReplaced()
    // CLAIM: one item inside another, the top item states a view with a sorting and a where that matches row 1 of 2: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S PcSortWhere", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure PcSortWhere_Rows_Head1Note1()
    // CLAIM: one item inside another, the top item states a view with a sorting and a where that matches row 1 of 2: saved as Xml, the dataset holds these rows per data item: Head 1, Note 1.
    begin
        CheckRows(Report::"RX Rvw S PcSortWhere", 'Head,Note', 'Head 1|Note 1');
    end;

    [Test]
    procedure Order_Used_BodyReplacedTwice()
    // CLAIM: eight items with the properties of a purchase order together: saved as Html with the answer used, the e-mail body holds the layout text once per row of the merge item, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S Order", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)|rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Order_SelectionsForm_BodyReplaced()
    // CLAIM: eight items with the properties of a purchase order together: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S Order", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Order_Rows_Head2Line2Totals2Vat0VatLcy0Prep0PrepVat0Letter2()
    // CLAIM: eight items with the properties of a purchase order together: saved as Xml, the dataset holds these rows per data item: Head 2, Line 2, Totals 2, Vat 0, VatLcy 0, Prep 0, PrepVat 0, Letter 2.
    begin
        CheckRows(Report::"RX Rvw S Order", 'Head,Line,Totals,Vat,VatLcy,Prep,PrepVat,Letter', 'Head 2|Line 2|Totals 2|Vat 0|VatLcy 0|Prep 0|PrepVat 0|Letter 2');
    end;

    [Test]
    procedure Reminder_Used_BodyReplaced()
    // CLAIM: three levels and seven items with the properties of a reminder together, with a request page: saved as Html with the answer used, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S Reminder", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Reminder_SelectionsForm_BodyReplaced()
    // CLAIM: three levels and seven items with the properties of a reminder together, with a request page: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S Reminder", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Reminder_Rows_Head2Mid2Dim0Line2Line22Vat0Letter2()
    // CLAIM: three levels and seven items with the properties of a reminder together, with a request page: saved as Xml, the dataset holds these rows per data item: Head 2, Mid 2, Dim 0, Line 2, Line2 2, Vat 0, Letter 2.
    begin
        CheckRows(Report::"RX Rvw S Reminder", 'Head,Mid,Dim,Line,Line2,Vat,Letter', 'Head 2|Mid 2|Dim 0|Line 2|Line2 2|Vat 0|Letter 2');
    end;

    [Test]
    procedure OrderReminder_Used_BodyReplacedTwice()
    // CLAIM: one item inside another with the properties of an order reminder together: saved as Html with the answer used, the e-mail body holds the layout text once per row of the merge item, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S OrderReminder", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)|rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure OrderReminder_SelectionsForm_BodyReplaced()
    // CLAIM: one item inside another with the properties of an order reminder together: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckBody(Report::"RX Rvw S OrderReminder", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure OrderReminder_Rows_Head2Letter2()
    // CLAIM: one item inside another with the properties of an order reminder together: saved as Xml, the dataset holds these rows per data item: Head 2, Letter 2.
    begin
        CheckRows(Report::"RX Rvw S OrderReminder", 'Head,Letter', 'Head 2|Letter 2');
    end;

    // Two rows in each table, no stored selection, the save in the form, then the colors of the e-mail body in their order.
    local procedure CheckBody(ReportId: Integer; Form: Enum "RX Rvw Form"; Temp: Enum "RX Rvw Temp"; Colors: Text)
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        Got: Text;
    begin
        Lib.Rows(2);
        Lib.Cleanup(ReportId);
        Lib.SetTemp(ReportId, Temp.AsInteger());
        Lib.Save(ReportId, Form.AsInteger(), "RX Rvw Rec"::HeadFiltered.AsInteger(), TempBlob);
        Got := Lib.Body(TempBlob);
        Lib.Cleanup(ReportId);
        Observer.Observe('colors', Lib.Colors(Got));
        Observer.Observe('ends with </html>', Format(Got.TrimEnd().EndsWith('</html>'), 0, 9));
        Observer.Expect('colors', Colors);
        Observer.Expect('ends with </html>', 'true');
        Observer.Verify();
    end;

    // Two rows in each table, no stored selection, the dataset as Xml, then the number of DataItem elements per data item name.
    local procedure CheckRows(ReportId: Integer; ItemNames: Text; Rows: Text)
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
        Dataset: Text;
        Counts: Text;
        ItemName: Text;
        Ok: Boolean;
    begin
        Lib.Rows(2);
        Lib.Cleanup(ReportId);
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS);
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        InS.Read(Dataset);
        foreach ItemName in ItemNames.Split(',') do begin
            if Counts <> '' then
                Counts += '|';
            Counts += ItemName + ' ' + Format(Dataset.Split(' name="' + ItemName + '"').Count() - 1);
        end;
        Observer.Observe('answer', Format(Ok, 0, 9));
        Observer.Observe('rows', Counts);
        Observer.Expect('answer', 'true');
        Observer.Expect('rows', Rows);
        Observer.Verify();
    end;
}
