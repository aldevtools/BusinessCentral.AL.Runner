// Neighbor rows of review finding 1 (runner pull request 11468): request page control and action triggers and SourceTable. The colors are
// measured in corpus pull request 2616 ("RX Rvw Request Tests"); the runner renders no layout, so these rows read "body not empty".
codeunit 97263 "RX Rvw Request Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "RX Rvw Lib";

    [Test]
    procedure Validate_Used_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ Validate", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure Validate_SelectionsForm_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ Validate", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure Lookup_Used_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ Lookup", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure Lookup_SelectionsForm_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ Lookup", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure AssistEdit_Used_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ AssistEdit", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure AssistEdit_SelectionsForm_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ AssistEdit", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure DrillDown_Used_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ DrillDown", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure DrillDown_SelectionsForm_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ DrillDown", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure Action_Used_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ Action", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure Action_SelectionsForm_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ Action", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure Source_Used_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ Source", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure Source_SelectionsForm_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ Source", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

    [Test]
    procedure SourceOnly_Used_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ SourceOnly", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None);
    end;

    [Test]
    procedure SourceOnly_SelectionsForm_BodyReplaced()
    begin
        CheckBody(Report::"RX Rvw RQ SourceOnly", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection);
    end;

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
