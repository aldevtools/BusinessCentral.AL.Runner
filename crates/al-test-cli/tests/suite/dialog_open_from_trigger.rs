//! A dialog whose OnNewRecord ends in a TestField error, opened by a trigger of another page (pages/dialog_open.rs
//! `opener_is_measured`, `dialog_route`): the measured triggers let the abort through, every other one keeps main's open.

const SRC: &str = r#"
table 69971 "DT Row" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
page 69972 "DT Dlg"
{
    PageType = StandardDialog; SourceTable = "DT Row"; ApplicationArea = All;
    layout { area(Content) { field(NameCtl; Rec.Name) { } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Rec.TestField(Name); end;
}
page 69973 "DT Query Close"
{
    PageType = Card; ApplicationArea = All;
    layout { area(Content) { field(X; X) { } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin Page.Run(Page::"DT Dlg"); exit(true); end;
    var X: Integer;
}
page 69974 "DT Close"
{
    PageType = Card; ApplicationArea = All;
    layout { area(Content) { field(X; X) { } } }
    trigger OnClosePage() begin Page.Run(Page::"DT Dlg"); end;
    var X: Integer;
}
page 69975 "DT Validate"
{
    PageType = Card; ApplicationArea = All;
    layout { area(Content) { field(X; X) { trigger OnValidate() begin Page.Run(Page::"DT Dlg"); end; } } }
    var X: Integer;
}
page 69976 "DT Current"
{
    PageType = Card; ApplicationArea = All;
    layout { area(Content) { field(X; X) { } } }
    trigger OnAfterGetCurrRecord() begin Page.Run(Page::"DT Dlg"); end;
    var X: Integer;
}
codeunit 69977 T
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('Dlg')]
    procedure QueryCloseRaisesNothing()
    var P: TestPage "DT Query Close";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    [HandlerFunctions('Dlg')]
    procedure CloseRaisesNothing()
    var P: TestPage "DT Close";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    [HandlerFunctions('Dlg')]
    procedure CurrentRecordRaisesNothing()
    var P: TestPage "DT Current";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    [HandlerFunctions('Dlg')]
    procedure ValidateReadsTheAbort()
    var P: TestPage "DT Validate";
    begin
        P.OpenEdit();
        asserterror P.X.SetValue(1);
        if GetLastErrorCode() <> 'FormAbort:TestField' then Error('code %1', GetLastErrorCode());
        if GetLastErrorText() <> 'Page DT Dlg has to close.' then Error('text %1', GetLastErrorText());
        if GetLastErrorText(true) <> '' then Error('textx %1', GetLastErrorText(true));
    end;

    [PageHandler]
    procedure Dlg(var P: TestPage "DT Dlg") begin end;
}
"#;

#[test]
fn a_close_or_unmeasured_trigger_keeps_the_open_and_onvalidate_lets_the_abort_through() {
    for (name, outcome) in al_testkit::outcomes_in(SRC, "T") {
        assert_eq!(format!("{outcome:?}"), "Pass", "{name}");
    }
}
