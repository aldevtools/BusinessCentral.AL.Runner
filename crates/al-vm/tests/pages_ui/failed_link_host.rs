//! The refusals after a part's link value failed its validation on a Card host (`open/failed_link_host.rs`, al-runner issue
//! 7392): a trigger of the part that raises or writes, and a test call the cells of corpus:"PGA LV Link Validate Hosts" do not
//! make. The served shapes are those cells; the shapes next to them are in tests/neighbors.

const SRC: &str = r#"
table 51536 "FL Head" { fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { } } }
table 51537 "FL Line"
{
    fields
    {
        field(1; "Head Code"; Code[10]) { trigger OnValidate() begin Error('The link value %1 is refused.', "Head Code"); end; }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
    }
    keys { key(PK; "Head Code", "Line No.") { } }
}
table 51538 "FL Note" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
page 51539 "FL Part"
{
    PageType = ListPart; SourceTable = "FL Line"; AutoSplitKey = true;
    layout { area(Content) { repeater(Rows) { field(Descr; Rec.Descr) { } } } }
    trigger OnNewRecord(BelowxRec: Boolean) var Note: Record "FL Note"; begin /*NEW*/ end;
    trigger OnAfterGetCurrRecord() begin end;
}
page 51540 "FL Card"
{
    PageType = Card; SourceTable = "FL Head";
    layout
    {
        area(Content)
        {
            field("Key"; Rec."Code") { }
            part(Lines; "FL Part") { SubPageLink = "Head Code" = field("Code"); UpdatePropagation = Both; }
        }
    }
}
codeunit 51541 "FL Test"
{
    procedure Run(): Text
    var Head: Record "FL Head"; P: TestPage "FL Card";
    begin
        Head."Code" := 'H1'; Head.Insert();
        if not TryOpen(P) then exit('not opened');
        if TryStep(P) then exit('ok');
        exit(GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryOpen(var P: TestPage "FL Card") begin P.OpenEdit(); P.GoToKey('H1'); end;

    [TryFunction]
    local procedure TryStep(var P: TestPage "FL Card") begin /*STEP*/ end;
}
"#;

fn run(new_record: &str, step: &str) -> Result<String, String> {
    let src = SRC.replace("/*NEW*/", new_record).replace("/*STEP*/", step);
    match al_testkit::run_in(&src, "FL Test", "Run") {
        Ok(v) => Ok(format!("{v:?}")),
        Err(al_builtins::native::Signal::Unsupported(reason)) => Err(reason.to_string()),
        Err(other) => panic!("{other:?}"),
    }
}

fn refused(new_record: &str, step: &str, text: &str) {
    let r = run(new_record, step);
    assert!(r.as_ref().is_err_and(|reason| reason.starts_with(text)), "{r:?}");
}

#[test]
fn the_measured_calls_run() {
    assert!(run("", "if P.Lines.Last() then Error('row');").is_ok_and(|v| v.contains("ok")));
    assert!(run("", "P.Lines.Descr.SetValue('typed');").is_ok_and(|v| v.contains("TestRowNotFound")));
}

#[test]
fn a_part_trigger_that_raises_or_writes_is_refused() {
    refused("Error('raised');", "", "a trigger of a part that raised an error after");
    refused("Note.Insert();", "", "a trigger of a part that wrote after");
}

#[test]
fn a_call_the_cells_do_not_make_is_refused() {
    refused(
        "",
        "P.Next();",
        "Next after the link value of a part failed its validation",
    );
    refused(
        "",
        "P.GoToKey('H9');",
        "GoToKey after the link value of a part failed its validation",
    );
    refused(
        "",
        "P.\"Key\".SetValue('H2');",
        "SetValue after the link value of a part failed its validation",
    );
    refused(
        "",
        "P.Lines.Descr.SetValue('');",
        "SetValue after the link value of a part failed its validation",
    );
    refused(
        "",
        "if P.Lines.Last() then; if P.Lines.Last() then;",
        "Last after the link value of a part failed its validation",
    );
}
