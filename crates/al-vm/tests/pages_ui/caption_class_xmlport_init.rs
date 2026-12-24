//! A CaptionClass expression that uses an xmlport variable, on a page whose empty-record runs have no pinned number (al-runner
//! issue 5870): the first use runs OnInitXmlPort (al-runner issue 11596), so what the trigger leaves behind counts as an effect
//! of the expression, for a call of a procedure of the port and for the assignment of the variable.

use al_builtins::native::Signal;
use al_builtins::value::Value;

const SRC: &str = r#"
table 50110 "XC Log"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

xmlport 50110 "XC Plain Port"
{
    schema { textelement(Root) { } }

    procedure Give(): Text
    begin
        exit('3,Given');
    end;
}

xmlport 50111 "XC Init Port"
{
    schema { textelement(Root) { } }

    trigger OnInitXmlPort()
    var
        L: Record "XC Log";
    begin
        L.Id := L.Count() + 1;
        L.Insert();
    end;

    procedure Give(): Text
    begin
        exit('3,Given');
    end;
}

table 50111 "XC Plain"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Text[30]) { CaptionClass = ACap(); }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure ACap(): Text
    var
        P: XmlPort "XC Plain Port";
    begin
        exit(P.Give());
    end;
}

table 50112 "XC Called"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Text[30]) { CaptionClass = ACap(); }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure ACap(): Text
    var
        P: XmlPort "XC Init Port";
    begin
        exit(P.Give());
    end;
}

table 50113 "XC Assigned"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Text[30]) { CaptionClass = ACap(); }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure ACap(): Text
    var
        P: XmlPort "XC Init Port";
        Q: XmlPort "XC Init Port";
    begin
        Q := P;
        exit('3,Given');
    end;
}

page 50111 "XC Plain Card"
{
    PageType = Card;
    SourceTable = "XC Plain";
    layout { area(Content) { field(A; Rec.A) { } } }
}

page 50112 "XC Called Card"
{
    PageType = Card;
    SourceTable = "XC Called";
    layout { area(Content) { field(A; Rec.A) { } } }
}

page 50113 "XC Assigned Card"
{
    PageType = Card;
    SourceTable = "XC Assigned";
    layout { area(Content) { field(A; Rec.A) { } } }
}

codeunit 50110 C
{
    procedure Plain(): Text
    var
        Card: TestPage "XC Plain Card";
    begin
        Card.OpenNew();
        exit(Card.A.Caption);
    end;

    procedure Called(): Text
    var
        Card: TestPage "XC Called Card";
    begin
        Card.OpenNew();
        exit(Card.A.Caption);
    end;

    procedure Assigned(): Text
    var
        Card: TestPage "XC Assigned Card";
    begin
        Card.OpenNew();
        exit(Card.A.Caption);
    end;
}
"#;

fn out(routine: &str) -> String {
    match al_testkit::Built::from_source(SRC).run_in("C", routine) {
        Ok(Value::Text(t)) => t.to_string(),
        Err(Signal::Unsupported(why)) => format!("refused:{why}"),
        other => format!("{other:?}"),
    }
}

fn refused_for_the_insert(got: &str, table: &str) -> bool {
    got.starts_with(&format!(
        "refused:the CaptionClass expression of field A of table {table} calls Record.Insert"
    )) && got.contains("5870")
}

/// A port without the trigger leaves nothing behind: the open runs, as on main.
#[test]
fn a_port_without_the_trigger_lets_the_open_run() {
    assert_eq!(out("Plain"), "Given");
}

#[test]
fn a_call_on_a_port_whose_trigger_writes_refuses_the_open() {
    let got = out("Called");
    assert!(refused_for_the_insert(&got, "XC Called"), "{got}");
}

#[test]
fn an_assignment_of_a_port_whose_trigger_writes_refuses_the_open() {
    let got = out("Assigned");
    assert!(refused_for_the_insert(&got, "XC Assigned"), "{got}");
}
