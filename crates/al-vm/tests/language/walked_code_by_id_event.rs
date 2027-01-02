//! Code that a static walk let through (`al-vm/src/effects.rs`) and that holds a raise of a Base Application event with a
//! bare-id subscriber. The walk does not know that subscriber: a run that does not raise the event gives the result of the same
//! app without the subscriber, and no entry. A run that raises it refuses, because the walk did not check what the subscriber
//! does (`events/during_test.rs` `Session::run_walked_code`).

use super::codeunit_subscribers_by_id::run;
use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;

const BASE: &str = r#"
codeunit 50270 "BI Base Pub"
{
    procedure Ask(Raise: Boolean) begin if Raise then OnPing(); end;
    [IntegrationEvent(false, false)]
    local procedure OnPing() begin end;
}
"#;

const APP: &str = r#"
table 50271 "BI Log" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50272 "BI Caption Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Shown; Text[30]) { CaptionClass = ShownCap(); }
    }
    keys { key(PK; "Code") { Clustered = true; } }
    procedure ShownCap(): Text
    var P: Codeunit "BI Base Pub";
    begin P.Ask(Rec."Code" = '<on>'); exit('3,Shown'); end;
}
page 50273 "BI Caption Card"
{
    PageType = Card;
    SourceTable = "BI Caption Row";
    layout { area(Content) { field("Code"; Rec."Code") { } field(Shown; Rec.Shown) { } } }
}
table 50274 "BI Plain Row" { fields { field(1; "Code"; Code[20]) { } } keys { key(PK; "Code") { Clustered = true; } } }
page 50275 "BI Data Caption Card"
{
    PageType = Card;
    SourceTable = "BI Plain Row";
    DataCaptionExpression = DataCap();
    layout { area(Content) { field("Code"; Rec."Code") { } } }
    local procedure DataCap(): Text
    var P: Codeunit "BI Base Pub";
    begin P.Ask(Rec."Code" = '<on>'); exit('Data'); end;
}
table 50276 "BI Media Row"
{
    fields { field(1; Id; Integer) { } field(2; Picture; Media) { } field(3; Pictures; MediaSet) { } }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnDelete()
    var P: Codeunit "BI Base Pub";
    begin P.Ask(Rec.Id = <id>); end;
}
enum 50279 "BI Kind" { Extensible = false; value(0; A) { } value(1; B) { } value(2; C) { } }
table 50280 "BI Kind Row"
{
    fields { field(1; "Item No."; Code[20]) { } field(2; Kind; Enum "BI Kind") { } field(3; "Entry No."; Integer) { } }
    keys { key(PK; "Item No.", Kind, "Entry No.") { Clustered = true; } }
}
// As page 91318 "NLF Enum Curr" of the corpus (NewLineFilterRefreshWithoutGetRecord.al:220), whose refresh is measured.
page 50281 "BI Kind List"
{
    PageType = List;
    SourceTable = "BI Kind Row";
    DelayedInsert = true;
    layout
    {
        area(Content)
        {
            field(KindFilter; KindFilter)
            {
                trigger OnValidate() begin CurrPage.SaveRecord(); SetRecFilters(); end;
            }
            repeater(Lines) { field("Item No."; Rec."Item No.") { } field(Kind; Rec.Kind) { } }
        }
    }
    trigger OnOpenPage() begin SetRecFilters(); end;
    trigger OnAfterGetCurrRecord()
    var P: Codeunit "BI Base Pub";
    begin P.Ask(Format(Rec.Kind) = '<on>'); end;
    local procedure SetRecFilters() begin Rec.SetRange(Kind, KindFilter); CurrPage.Update(false); end;
    var KindFilter: Enum "BI Kind";
}
codeunit 50277 T
{
    Subtype = Test;
    procedure NewLineRefresh(): Text
    var P: TestPage "BI Kind List";
    begin P.OpenEdit(); P.KindFilter.SetValue('C'); exit(P.Kind.Value); end;
    procedure CaptionClass(): Text
    var P: TestPage "BI Caption Card";
    begin P.OpenEdit(); P.Close(); exit('opened'); end;
    procedure DataCaption(): Text
    var P: TestPage "BI Data Caption Card"; R: Record "BI Plain Row";
    begin if R.Insert() then; P.OpenView(); exit(P.Caption()); end;
    procedure DeleteAll(): Text
    var R: Record "BI Media Row";
    begin R.Id := 1; R.Insert(); R.Id := 2; R.Insert(); R.DeleteAll(true); exit(Format(R.Count())); end;
    procedure ControlCaptionClass(): Text
    var P: TestPage "BI Control Card";
    begin P.OpenEdit(); P.Close(); exit('opened'); end;
    procedure LaterControlCaptionClass(): Text
    var P: TestPage "BI Control Card";
    begin P.OpenNew(); P."Code".SetValue('L'); exit(P.Shown.Caption()); end;
}
// The CaptionClass of a page control, not of a table field.
page 50282 "BI Control Card"
{
    PageType = Card;
    SourceTable = "BI Plain Row";
    layout { area(Content) { field("Code"; Rec."Code") { } field(Shown; Rec."Code") { CaptionClass = Cap(); } } }
    local procedure Cap(): Text
    var P: Codeunit "BI Base Pub";
    begin P.Ask(Rec."Code" = '<on>'); exit('3,Ctl'); end;
}
"#;

fn subscriber(body: &str) -> String {
    format!(
        r#"
codeunit 50278 "BI Ping Sub"
{{
    [EventSubscriber(ObjectType::Codeunit, 50270, 'OnPing', '', false, false)]
    local procedure OnPing()
    var R: Record "BI Log"; N: Integer;
    begin {body} end;
}}
"#
    )
}

/// The result of procedure `proc` of T with the event raised for the key `on` and the app's `subscriber`, and its entries.
fn result(proc: &str, on: &str, subscriber: &str) -> (Result<Value, String>, Vec<Assumption>) {
    let id = on.parse().unwrap_or(-1).to_string();
    let ws = format!("{}{subscriber}", APP.replace("<on>", on).replace("<id>", &id));
    let apps = [
        (al_ir::BASE_APPLICATION_APP_ID, "Microsoft", true, BASE),
        ("ws", "", false, ws.as_str()),
    ];
    let _ = take_hits();
    let got = run(&apps, ("T", proc)).map_err(|e| match e {
        Signal::Unsupported(m) => m.to_string(),
        other => panic!("{proc}: {other:?}"),
    });
    (got, take_hits())
}

/// Each walk's code, and the key for which its run raises the event.
const SHAPES: [(&str, &str); 6] = [
    ("CaptionClass", ""),
    ("ControlCaptionClass", ""),
    ("LaterControlCaptionClass", "L"),
    ("DataCaption", ""),
    ("DeleteAll", "1"),
    ("NewLineRefresh", "C"),
];

#[test]
fn an_event_the_walked_code_does_not_raise_changes_nothing() {
    for (proc, _) in SHAPES {
        let (without, entries) = result(proc, "never", "");
        assert!(without.is_ok(), "{proc}: {without:?}");
        for body in ["N := 1;", "R.Id := 9; R.Insert();"] {
            let (got, hits) = result(proc, "never", &subscriber(body));
            assert_eq!(format!("{got:?}"), format!("{without:?}"), "{proc} {body}");
            assert_eq!(hits, entries, "{proc} {body}");
        }
    }
}

#[test]
fn an_event_the_walked_code_raises_refuses() {
    for (proc, on) in SHAPES {
        for body in ["N := 1;", "R.Id := 9; R.Insert();"] {
            let (got, hits) = result(proc, on, &subscriber(body));
            assert!(
                got.as_ref().is_err_and(|m| m.contains("by the id 50270")),
                "{proc} {body}: {got:?}"
            );
            assert!(
                !hits.contains(&Assumption::ByIdBaseApplicationCodeunit),
                "{proc} {body}"
            );
        }
    }
}
