//! A page with two parts of one part page closes them from the end of the layout, assumption `part-close-order-last-first`.
//! The pass is flagged only when the part's close code can tell the two instances apart (al-vm
//! `pages/part_close_order/order_unseen.rs`): corpus:"Probe Part Close Link"/Parts_CloseTriggers_AllPartsQueryClose_ThenHost_ThenPartsClose_ThenHost
//! has four such parts whose code only writes fixed texts to a SingleInstance codeunit, and stays a clean pass.

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;
use al_testkit::outcomes_and_marks_in;

/// The part page of a program, its close code and what that code uses.
struct Part {
    /// The variables and procedures of the part page.
    members: &'static str,
    query: &'static str,
    close: &'static str,
    /// More objects.
    objects: &'static str,
    /// The page of the second part control.
    second: &'static str,
}

const PLAIN: Part = Part {
    members: "",
    query: "SLog.Add('q(' + Format(CloseAction) + ')'); exit(true);",
    close: "SLog.Add('c');",
    objects: "",
    second: "SP Part",
};

/// The test that opens and closes the page passes; the answer is whether the assumption marks it.
fn flagged(part: &Part) -> bool {
    let Part {
        members,
        query,
        close,
        objects,
        second,
    } = part;
    let src = format!(
        r#"
table 50100 "SP Row" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Host; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
codeunit 50101 "SP Log"
{{
    SingleInstance = true;
    var Log: Text; Row: Record "SP Row";
    procedure Add(Entry: Text) begin Log += Entry + ';'; end;
    procedure Take(var Number: Integer) begin Log += Format(Number); end;
    procedure AddTwice(Entry: Text) begin Add(Entry); Add(Entry); end;
    procedure CountRows() begin Log += Format(Row.Count()); end;
    procedure Again(Entry: Text) begin Add(Entry); if Entry = '' then Again('x'); end;
    procedure Endless(Run: Boolean): Boolean begin exit(Run); end;
}}
table 50120 "SP Line" {{ fields {{ field(1; Seq; Integer) {{ AutoIncrement = true; }} field(2; Line; Text[250]) {{ }} }} keys {{ key(PK; Seq) {{ }} }} }}
codeunit 50121 "SP Trace"
{{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean; Held: Record "SP Line"; Nested: List of [List of [Text]];
    procedure Add(Line: Text)
    var Entry: Record "SP Line";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;
    procedure AddRunTrigger(Line: Text) var Entry: Record "SP Line"; begin Entry.Line := Line; Entry.Insert(true); end;
    procedure AddHeld(Line: Text) begin Clear(Held); Held.Line := Line; Held.Insert(); end;
    procedure AddFound() var Entry: Record "SP Line"; begin if Entry.FindLast() then; Lines.Add(Entry.Line); end;
    procedure AddNested() begin Nested.Add(Lines); end;
}}
codeunit 50102 "SP Own"
{{
    var Log: Text; Lines: List of [Text];
    procedure Add(Entry: Text) begin Log += Entry; end;
    procedure AddLine(Entry: Text) begin Lines.Add(Entry); end;
    procedure AddRow(Entry: Text) var Row: Record "SP Line"; begin Row.Line := Entry; Row.Insert(); end;
}}
page 50103 "SP Part"
{{
    PageType = ListPart; SourceTable = "SP Row";
    layout {{ area(Content) {{ repeater(R) {{ field(Id; Rec.Id) {{ }} }} }} }}
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin {query} end;
    trigger OnClosePage() begin {close} end;
    var SLog: Codeunit "SP Log"; Own: Codeunit "SP Own"; Counter: Integer; Trace: Codeunit "SP Trace"; Mine: List of [Text];
    {members}
}}
page 50104 "SP Other"
{{
    PageType = ListPart; SourceTable = "SP Row";
    layout {{ area(Content) {{ repeater(R) {{ field(Id; Rec.Id) {{ }} }} }} }}
    trigger OnClosePage() var SLog: Codeunit "SP Log"; begin SLog.Add('c'); end;
}}
page 50105 "SP Host"
{{
    PageType = Card; SourceTable = "SP Row";
    layout {{ area(Content)
    {{
        field(Id; Rec.Id) {{ }}
        part(A; "SP Part") {{ SubPageLink = Host = field(Id); }}
        part(B; "{second}") {{ SubPageLink = Id = field(Id); }}
    }} }}
}}
{objects}
codeunit 50110 T
{{
    Subtype = Test;
    [Test] procedure Closes()
    var Row: Record "SP Row"; P: TestPage "SP Host";
    begin
        Row.Id := 1; Row.Host := 1; Row.Insert();
        P.OpenEdit();
        P.Close();
    end;
}}
"#
    );
    let o = outcomes_and_marks_in(&src, "T");
    assert!(matches!(o.as_slice(), [(_, Outcome::Pass, _)]), "{o:?}\n{src}");
    o[0].2.contains(&Assumption::PartCloseOrderLastFirst)
}

#[test]
fn close_code_that_cannot_tell_the_instances_apart_is_not_flagged() {
    assert!(!flagged(&PLAIN), "fixed texts to a SingleInstance codeunit");
    let own_procedure = Part {
        members: "local procedure Note(E: Text) begin SLog.AddTwice(E); end;",
        close: "Note('c');",
        ..PLAIN
    };
    assert!(!flagged(&own_procedure), "a procedure of the page that passes too");
    let subscriber = Part {
        objects: r#"codeunit 50106 "SP Sub" {
            [EventSubscriber(ObjectType::Page, Page::"SP Part", 'OnQueryClosePageEvent', '', false, false)]
            local procedure OnQuery(var Rec: Record "SP Row"; var AllowClose: Boolean) var SLog: Codeunit "SP Log"; begin SLog.Add('s'); AllowClose := true; end; }"#,
        ..PLAIN
    };
    assert!(!flagged(&subscriber), "a subscriber that leaves its record alone");
    let extension = Part {
        objects: r#"pageextension 50107 "SP Ext" extends "SP Part" {
            trigger OnClosePage() var SLog: Codeunit "SP Log"; begin SLog.Add('e'); end; }"#,
        ..PLAIN
    };
    assert!(!flagged(&extension), "an extension trigger that writes a fixed text");
    // corpus:"W1 Parts Tests"/Part_Visible_And_Enabled closes five parts of such a page.
    let answer = Part {
        query: "SLog.Add('q'); exit(not SLog.Endless(false));",
        ..PLAIN
    };
    assert!(!flagged(&answer), "an answer of a SingleInstance codeunit");
    let condition = Part {
        close: "if SLog.Endless(true) and (Format(true) <> '') then SLog.Add('c') else SLog.Add('d');",
        ..PLAIN
    };
    assert!(!flagged(&condition), "a condition over a SingleInstance codeunit");
}

/// The shared log of the corpus ("SH Trace", codeunit 53001): a list of a SingleInstance codeunit, and a row of a log table.
#[test]
fn close_code_that_appends_to_a_shared_log_is_not_flagged() {
    let appends = Part {
        query: "Trace.Add('q(' + Format(CloseAction) + ')'); exit(true);",
        close: "Trace.Add('c');",
        ..PLAIN
    };
    assert!(!flagged(&appends), "fixed texts to a list and a log table");
}

#[test]
fn a_log_that_can_tell_the_instances_apart_is_flagged() {
    let closes = |close| Part { close, ..PLAIN };
    let cases = [
        ("a log line with Rec", closes("Trace.Add(Format(Rec.Id));")),
        ("a list of the page", closes("Mine.Add('c');")),
        ("a list of a codeunit of the page", closes("Own.AddLine('c');")),
        ("a row of a codeunit of the page", closes("Own.AddRow('c');")),
        ("an insert that runs the trigger", closes("Trace.AddRunTrigger('c');")),
        ("a record the log keeps", closes("Trace.AddHeld('c');")),
        ("a row that is read", closes("Trace.AddFound();")),
        ("a list of lists", closes("Trace.AddNested();")),
        (
            "a subscriber of the insert",
            Part {
                close: "Trace.Add('c');",
                objects: r#"codeunit 50106 "SP Sub" {
                [EventSubscriber(ObjectType::Table, Database::"SP Line", 'OnAfterInsertEvent', '', false, false)]
                local procedure OnInserted(var Rec: Record "SP Line") begin end; }"#,
                ..PLAIN
            },
        ),
    ];
    let unflagged: Vec<&str> = cases
        .iter()
        .filter_map(|(what, part)| (!flagged(part)).then_some(*what))
        .collect();
    assert_eq!(unflagged, Vec::<&str>::new());
}

/// The `Rec` of a subscriber of a close event is the record of the instance, not a record of the log.
#[test]
fn a_subscriber_of_the_log_that_uses_its_record_parameter_is_flagged() {
    let events = [
        (
            "OnQueryClosePageEvent",
            r#"var Rec: Record "SP Row"; var AllowClose: Boolean"#,
        ),
        ("OnClosePageEvent", r#"var Rec: Record "SP Row""#),
    ];
    let bodies = [
        "Lines.Add(Format(Rec.Id));",
        "Entry.Line := Format(Rec.Id); Entry.Insert();",
        "Rec.Host := 1;",
        "if Never then Rec.Insert();",
    ];
    let mut unflagged = Vec::new();
    for (event, signature) in events {
        for body in bodies {
            let objects = format!(
                r#"codeunit 50106 "SP Sub" {{
                SingleInstance = true;
                var Lines: List of [Text]; Never: Boolean;
                [EventSubscriber(ObjectType::Page, Page::"SP Part", '{event}', '', false, false)]
                local procedure OnEvent({signature}) var Entry: Record "SP Line"; begin {body} end; }}"#
            );
            let part = Part {
                objects: objects.leak(),
                ..PLAIN
            };
            if !flagged(&part) {
                unflagged.push((event, body));
            }
        }
    }
    assert_eq!(unflagged, Vec::<(&str, &str)>::new());
}

#[test]
fn close_code_that_uses_anything_else_is_flagged() {
    let closes = |close| Part { close, ..PLAIN };
    let with = |close, objects| Part {
        close,
        objects,
        ..PLAIN
    };
    let cases = [
        (
            "another part page",
            Part {
                second: "SP Other",
                ..PLAIN
            },
        ),
        (
            "Rec in OnQueryClosePage",
            Part {
                query: "SLog.Add(Format(Rec.Id)); exit(true);",
                ..PLAIN
            },
        ),
        ("Rec", closes("SLog.Add(Format(Rec.Id));")),
        ("xRec", closes("SLog.Add(Format(xRec.Id));")),
        ("CurrPage", closes("SLog.Add(CurrPage.Caption());")),
        ("a page variable read", closes("SLog.Add(Format(Counter));")),
        ("a page variable written", closes("Counter := 1;")),
        ("a page variable as a var parameter", closes("SLog.Take(Counter);")),
        ("a field of Rec as a var parameter", closes("SLog.Take(Rec.Id);")),
        ("a filter of the page", closes("SLog.Add(Rec.GetFilters());")),
        ("a codeunit of the page", closes("Own.Add('c');")),
        ("a database read in a followed procedure", closes("SLog.CountRows();")),
        (
            "a condition that reads Rec",
            closes("if Rec.Id = 1 then SLog.Add('c');"),
        ),
        (
            "Rec behind a condition",
            closes("if SLog.Endless(false) then SLog.Add('c') else SLog.Add(Format(Rec.Id));"),
        ),
        (
            "a page variable behind not",
            closes("if not (Counter = 1) then SLog.Add('c');"),
        ),
        ("a procedure that calls itself", closes("SLog.Again('c');")),
        (
            "a procedure of the page that reads Rec",
            Part {
                members: "local procedure Note() begin SLog.Add(Format(Rec.Id)); end;",
                close: "Note();",
                ..PLAIN
            },
        ),
        (
            "an event the close code raises",
            Part {
                members: "[IntegrationEvent(false, false)] local procedure OnNote() begin end;",
                close: "OnNote();",
                ..PLAIN
            },
        ),
        (
            "a TryFunction",
            Part {
                members: "[TryFunction] local procedure TryNote() begin SLog.Add('c'); end;",
                close: "TryNote();",
                ..PLAIN
            },
        ),
        (
            "an interface",
            with(
                "SLog.Add('c'); Through();",
                r#"interface "SP Note" { procedure Note(); }
                codeunit 50108 "SP Noter" implements "SP Note" { SingleInstance = true; procedure Note() begin end; }"#,
            ),
        ),
        (
            "a subscriber that reads its record",
            with(
                "SLog.Add('c');",
                r#"codeunit 50106 "SP Sub" {
                [EventSubscriber(ObjectType::Page, Page::"SP Part", 'OnClosePageEvent', '', false, false)]
                local procedure OnClosed(var Rec: Record "SP Row") var SLog: Codeunit "SP Log"; begin SLog.Add(Format(Rec.Id)); end; }"#,
            ),
        ),
        (
            "an extension trigger that reads Rec",
            with(
                "SLog.Add('c');",
                r#"pageextension 50107 "SP Ext" extends "SP Part" {
                trigger OnClosePage() var SLog: Codeunit "SP Log"; begin SLog.Add(Format(Rec.Id)); end; }"#,
            ),
        ),
    ];
    let interface = "local procedure Through() var N: Interface \"SP Note\"; C: Codeunit \"SP Noter\"; begin N := C; N.Note(); end;";
    let unflagged: Vec<&str> = cases
        .into_iter()
        .filter_map(|(what, mut part)| {
            if what == "an interface" {
                part.members = interface;
            }
            (!flagged(&part)).then_some(what)
        })
        .collect();
    assert_eq!(unflagged, Vec::<&str>::new());
}
