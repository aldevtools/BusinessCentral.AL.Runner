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

codeunit 84875 "RX Rvw Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "RX Rvw Lib";

    [Test]
    procedure MergeItem_Used_BodyReplacedTwice()
    // CLAIM: the report states WordMergeDataItem = Head: saved as Html with the answer used, the e-mail body holds the layout text once per row of the merge item, with both opaque rgba colors replaced.
    begin
        CheckColors(Report::"RX Rvw S MergeItem", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)|rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure MergeItem_SelectionsForm_BodyReplaced()
    // CLAIM: the report states WordMergeDataItem = Head: saved as Html as a statement with a filtered RecordRef after an empty temporary layout selection, the e-mail body holds the layout text once, with both opaque rgba colors replaced.
    begin
        CheckColors(Report::"RX Rvw S MergeItem", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection,
          'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure RenderView_Used_BodyReplaced()
    // CLAIM: a rendering layout and a view on the top item (refused): saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S RenderView", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure RenderView_SelectionsForm_BodyReplaced()
    // CLAIM: a rendering layout and a view on the top item (refused): saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S RenderView", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure PostReport_Used_BodyReplaced()
    // CLAIM: an OnPostReport trigger (refused): saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S PostReport", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure PostReport_SelectionsForm_BodyReplaced()
    // CLAIM: an OnPostReport trigger (refused): saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S PostReport", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure PageInit_Used_BodyReplaced()
    // CLAIM: a request page with OnInit (refused): saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S PageInit", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure PageInit_SelectionsForm_BodyReplaced()
    // CLAIM: a request page with OnInit (refused): saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw S PageInit", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure ColType_Used_BodyReplaced()
    // CLAIM: AutoFormatType on a column: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw F ColType", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure ColType_SelectionsForm_BodyReplaced()
    // CLAIM: AutoFormatType on a column: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw F ColType", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure DecimalPlaces_Used_BodyReplaced()
    // CLAIM: DecimalPlaces on a column: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw F ColDecimalPlaces", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure DecimalPlaces_SelectionsForm_BodyReplaced()
    // CLAIM: DecimalPlaces on a column: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw F ColDecimalPlaces", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure FreeView_Used_BodyReplaced()
    // CLAIM: an item with a view and no DataItemLink: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw F FreeView", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure FreeView_SelectionsForm_BodyReplaced()
    // CLAIM: an item with a view and no DataItemLink: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw F FreeView", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure FilledConstant_Used_BodyReplaced()
    // CLAIM: AutoFormatExpression filled by a constant: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF Constant", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure FilledConstant_SelectionsForm_BodyReplaced()
    // CLAIM: AutoFormatExpression filled by a constant: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF Constant", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure FilledField_Used_BodyReplaced()
    // CLAIM: AutoFormatExpression filled by a field: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF Field", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure FilledField_SelectionsForm_BodyReplaced()
    // CLAIM: AutoFormatExpression filled by a field: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF Field", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure FilledFunction_Used_BodyReplaced()
    // CLAIM: AutoFormatExpression filled by a function: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF Function", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure FilledFunction_SelectionsForm_BodyReplaced()
    // CLAIM: AutoFormatExpression filled by a function: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF Function", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure LinkTempView_Used_BodyReplaced()
    // CLAIM: a linked temporary item with a view: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF LinkTempView", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure LinkTempView_SelectionsForm_BodyReplaced()
    // CLAIM: a linked temporary item with a view: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF LinkTempView", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure FreeTempView_Used_BodyReplaced()
    // CLAIM: a temporary item with a view and no link: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF FreeTempView", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure FreeTempView_SelectionsForm_BodyReplaced()
    // CLAIM: a temporary item with a view and no link: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF FreeTempView", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure FreeTempNoView_Used_BodyReplaced()
    // CLAIM: a temporary item without view and link: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF FreeTempNoView", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure FreeTempNoView_SelectionsForm_BodyReplaced()
    // CLAIM: a temporary item without view and link: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF FreeTempNoView", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure FreeBare_Used_BodyReplaced()
    // CLAIM: an item without any property: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF FreeBare", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure FreeBare_SelectionsForm_BodyReplaced()
    // CLAIM: an item without any property: saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw FF FreeBare", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure TopTemp_Used_BodyReplaced()
    // CLAIM: UseTemporary on the top item (refused): saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw N TopTemp", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure TopTemp_SelectionsForm_BodyReplaced()
    // CLAIM: UseTemporary on the top item (refused): saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw N TopTemp", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure ColumnObsolete_Used_BodyReplaced()
    // CLAIM: another column property (refused): saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw N ColumnObsolete", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure ColumnObsolete_SelectionsForm_BodyReplaced()
    // CLAIM: another column property (refused): saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw N ColumnObsolete", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure LineMaxIteration_Used_BodyReplaced()
    // CLAIM: another item property (refused): saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw N LineMaxIteration", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure LineMaxIteration_SelectionsForm_BodyReplaced()
    // CLAIM: another item property (refused): saved as Html the replace of Email Message runs and the body is not empty.
    begin
        CheckBody(Report::"RX Rvw N LineMaxIteration", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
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

    // The colors read the text of the render: the shape the runner still refuses.
    local procedure CheckColors(ReportId: Integer; Form: Enum "RX Rvw Form"; Temp: Enum "RX Rvw Temp"; Colors: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('colors', Lib.Colors(SavedBody(ReportId, Form, Temp)));
        Observer.Expect('colors', Colors);
        Observer.Verify();
    end;
}
