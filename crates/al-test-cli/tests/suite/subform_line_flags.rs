//! When a linked subform that lands from the line it held passes clean, and when it carries `subform-keeps-shown-line`
//! (`pages/part_reload_landing.rs`, `land_part_from_held_line`). The pins hold a link by field() alone and a part that shows the row
//! it read last: corpus:"LT PartReads Open"/LastPrevious_SixParts_ReadsPerPartAfterHostMove and corpus:"LT WF3 Host Update"/WF3_Doc_Line2_Action.

use al_builtins::assumptions::Assumption::SubformKeepsShownLine as A;

/// The marks of a test that opens the host on D2 (lines 30 and 40, D1 has 10 and 20) and runs `body`.
fn marked(link: &str, body: &str) -> bool {
    let src = format!(
        r#"
table 50160 "Sl Flag Doc"
{{
    fields {{ field(1; "No."; Code[10]) {{ }} }}
    keys {{ key(PK; "No.") {{ }} }}
}}
table 50161 "Sl Flag Line"
{{
    fields {{ field(1; "Line No."; Integer) {{ }} field(2; "Doc No."; Code[10]) {{ }} field(3; Kind; Code[10]) {{ }} }}
    keys {{ key(PK; "Line No.") {{ }} }}
}}
page 50160 "Sl Flag Part"
{{
    PageType = ListPart;
    SourceTable = "Sl Flag Line";
    layout {{ area(Content) {{ repeater(R) {{ field("Line No."; Rec."Line No.") {{ }} }} }} }}
    trigger OnAfterGetRecord()
    begin
    end;
}}
page 50161 "Sl Flag Host"
{{
    PageType = Document;
    SourceTable = "Sl Flag Doc";
    layout
    {{
        area(Content)
        {{
            field("No."; Rec."No.") {{ }}
            part(Lines; "Sl Flag Part") {{ SubPageLink = {link}; }}
        }}
    }}
    actions
    {{
        area(Processing)
        {{
            action(Act)
            {{
                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }}
        }}
    }}
    trigger OnAfterGetRecord()
    begin
    end;
}}
codeunit 50169 "Sl Flag Tests"
{{
    Subtype = Test;

    [Test]
    procedure T()
    var
        Doc: Record "Sl Flag Doc";
        Line: Record "Sl Flag Line";
        Host: TestPage "Sl Flag Host";
        I: Integer;
    begin
        for I := 1 to 2 do begin
            Doc."No." := 'D' + Format(I);
            Doc.Insert();
        end;
        for I := 1 to 4 do begin
            Line."Line No." := I * 10;
            Line."Doc No." := 'D' + Format((I + 1) div 2);
            Line.Kind := 'K';
            Line.Insert();
        end;
        Host.OpenView();
        Host.Last();
        {body}
    end;
}}"#
    );
    let o = al_testkit::outcomes_and_marks_alone_in(&src, "Sl Flag Tests");
    let (_, outcome, marks) = o.first().expect("the test ran");
    assert!(matches!(outcome, al_testrun::Outcome::Pass), "{outcome:?}");
    marks.contains(&A)
}

const FIELD_LINK: &str = r#""Doc No." = field("No.")"#;
const FIELD_AND_CONST_LINK: &str = r#""Doc No." = field("No."), Kind = const('K')"#;
const BACK: &str = "Host.Previous(); Host.Lines.\"Line No.\".AssertEquals(20);";
const ACT_ON_LINE_40: &str = "Host.Lines.Last(); Host.Act.Invoke(); Host.Lines.\"Line No.\".AssertEquals(40);";

#[test]
fn a_move_back_with_a_field_link_is_clean() {
    assert!(!marked(FIELD_LINK, BACK));
}

#[test]
fn a_move_back_with_a_const_entry_in_the_link_is_flagged() {
    assert!(marked(FIELD_AND_CONST_LINK, BACK));
}

/// The action alone is pinned; after it the part shows line 40 and read line 30 last.
#[test]
fn a_move_back_from_another_row_than_the_shown_one_is_flagged() {
    assert!(!marked(FIELD_LINK, ACT_ON_LINE_40));
    assert!(marked(FIELD_LINK, &format!("{ACT_ON_LINE_40} {BACK}")));
}

/// The marks of a test that edits the host on D1 with the part on its second line, so that the save before the action,
/// which keeps the link, skips the load of the part, then runs the action `body`, which moves the link to D2 and loads it.
fn marked_after_a_skipped_load(body: &str) -> bool {
    let src = format!(
        r#"
table 50162 "Sl Skip Doc"
{{
    fields {{ field(1; "No."; Code[10]) {{ }} field(2; Descr; Text[10]) {{ }} field(3; "Link Code"; Code[10]) {{ }} }}
    keys {{ key(PK; "No.") {{ }} }}
}}
table 50163 "Sl Skip Line"
{{
    fields {{ field(1; "Line No."; Integer) {{ }} field(2; "Doc No."; Code[10]) {{ }} }}
    keys {{ key(PK; "Line No.") {{ }} }}
}}
page 50162 "Sl Skip Part"
{{
    PageType = ListPart;
    SourceTable = "Sl Skip Line";
    layout {{ area(Content) {{ repeater(R) {{ field("Line No."; Rec."Line No.") {{ }} }} }} }}

    procedure Number(): Integer
    begin
        exit(Rec."Line No.");
    end;

    procedure Redraw()
    begin
        CurrPage.Update(false);
    end;
}}
page 50163 "Sl Skip Host"
{{
    PageType = Document;
    SourceTable = "Sl Skip Doc";
    layout
    {{
        area(Content)
        {{
            field("No."; Rec."No.") {{ }}
            field(Descr; Rec.Descr) {{ }}
            part(Lines; "Sl Skip Part") {{ SubPageLink = "Doc No." = field("Link Code"); }}
        }}
    }}
    actions {{ area(Processing) {{ action(Act) {{ trigger OnAction() begin {body} Rec."Link Code" := 'D2'; CurrPage.Update(true); end; }} }} }}
}}
codeunit 50168 "Sl Skip Tests"
{{
    Subtype = Test;

    [Test]
    procedure T()
    var
        Doc: Record "Sl Skip Doc";
        Line: Record "Sl Skip Line";
        Host: TestPage "Sl Skip Host";
        I: Integer;
    begin
        for I := 1 to 2 do begin
            Doc."No." := 'D' + Format(I);
            Doc."Link Code" := Doc."No.";
            Doc.Insert();
        end;
        for I := 1 to 4 do begin
            Line."Line No." := I * 10;
            Line."Doc No." := 'D' + Format((I + 1) div 2);
            Line.Insert();
        end;
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Host.Descr.SetValue('x');
        Host.Act.Invoke();
        if Host.Lines.Next() then;
    end;
}}"#
    );
    let o = al_testkit::outcomes_and_marks_alone_in(&src, "Sl Skip Tests");
    let (_, outcome, marks) = o.first().expect("the test ran");
    assert!(matches!(outcome, al_testrun::Outcome::Pass), "{outcome:?}");
    marks.contains(&A)
}

/// The save before an action changes the link, loads the part by it and ends in an error of the part's trigger: the action does not
/// run, and what the save did to the link counts for the next move of the host alone. The move after that one lands from the
/// line the part shows.
#[test]
fn a_save_that_fails_before_the_action_counts_for_one_host_move() {
    let src = r#"
codeunit 50164 "Sl Fail Switch"
{
    SingleInstance = true;
    var On: Boolean;
    procedure Set(NewOn: Boolean) begin On := NewOn; end;
    procedure Get(): Boolean begin exit(On); end;
}
table 50164 "Sl Fail Doc"
{
    fields { field(1; "No."; Code[10]) { } field(2; "Link Code"; Code[10]) { } }
    keys { key(PK; "No.") { } }
}
table 50165 "Sl Fail Line"
{
    fields { field(1; "Line No."; Integer) { } field(2; "Doc No."; Code[10]) { } }
    keys { key(PK; "Line No.") { } }
}
page 50164 "Sl Fail Part"
{
    PageType = ListPart;
    SourceTable = "Sl Fail Line";
    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { } } } }
    trigger OnAfterGetRecord()
    var
        Switch: Codeunit "Sl Fail Switch";
    begin
        if Switch.Get() then
            Error('the part cannot read');
    end;
}
page 50165 "Sl Fail Host"
{
    PageType = Document;
    SourceTable = "Sl Fail Doc";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field("Link Code"; Rec."Link Code") { }
            part(Lines; "Sl Fail Part") { SubPageLink = "Doc No." = field("Link Code"); }
        }
    }
    actions { area(Processing) { action(Act) { trigger OnAction() begin end; } } }
}
codeunit 50167 "Sl Fail Tests"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        Doc: Record "Sl Fail Doc";
        Line: Record "Sl Fail Line";
        Switch: Codeunit "Sl Fail Switch";
        Host: TestPage "Sl Fail Host";
        I: Integer;
    begin
        for I := 1 to 3 do begin
            Doc."No." := 'D' + Format(I);
            Doc."Link Code" := Doc."No.";
            Doc.Insert();
        end;
        for I := 0 to 8 do begin
            Line."Line No." := 10 + I;
            Line."Doc No." := 'D' + Format(I mod 3 + 1);
            Line.Insert();
        end;
        Commit();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(13);
        Host."Link Code".SetValue('D2');
        Switch.Set(true);
        asserterror Host.Act.Invoke();
        Switch.Set(false);
        Host.GoToKey('D2');
        Host.Lines."Line No.".AssertEquals(11);
        Host.Lines.GoToKey(14);
        Host.GoToKey('D3');
        Host.Lines."Line No.".AssertEquals(15);
    end;
}"#;
    let o = al_testkit::outcomes_and_marks_alone_in(src, "Sl Fail Tests");
    let (_, outcome, _) = o.first().expect("the test ran");
    assert!(matches!(outcome, al_testrun::Outcome::Pass), "{outcome:?}");
}

/// `Update` of the part's page reads nothing of the part back; any other call into the part does, also one that updates
/// its own page.
#[test]
fn an_update_of_the_part_page_does_not_see_the_load_the_save_skipped() {
    assert!(!marked_after_a_skipped_load("CurrPage.Lines.Page.Update(false);"));
    assert!(!marked_after_a_skipped_load("CurrPage.Lines.Page.Update();"));
    assert!(marked_after_a_skipped_load("if CurrPage.Lines.Page.Number() = 0 then;"));
    assert!(marked_after_a_skipped_load("CurrPage.Lines.Page.Redraw();"));
}
