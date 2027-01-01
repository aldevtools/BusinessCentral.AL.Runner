//! A record handed to `Page.Run`/`RunModal` with a filter on an Integer field: what the TestPage reads of another field
//! after two `TestFilter.SetFilter` steps (corpus-pr2568:"LT SQY Trap Tests", "LT SQY Page Handler Tests",
//! "LT SQY Modal Tests", BC 28.5, corpus pull request 2568). The PageHandler and RunModal routes need a test method: their
//! cells are
//! `tests/neighbors/sales-prices-left-row-2/src/SqyCells.al`.

use al_builtins::value::Value;
use al_testkit::{run_with, text};

const SRC: &str = r#"
table 50194 "Int Row" { fields { field(1; "No."; Integer) { } field(2; Flag; Boolean) { } } keys { key(PK; "No.") { } } }
page 50195 "Int List"
{
    PageType = List; SourceTable = "Int Row";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Flag; Rec.Flag) { } } } }
}
codeunit 50196 T
{
    var Seen: Text;
    procedure Go(Writer: Text; Value: Text): Text
    var Row: Record "Int Row"; Src: Record "Int Row"; P: TestPage "Int List";
    begin
        Row."No." := 1; Row.Flag := true; Row.Insert();
        Row.Reset();
        case Writer of
            'SETFILTER': Row.SetFilter("No.", Value);
            'CFILTER': begin Src.SetFilter("No.", Value); Src.CopyFilter("No.", Row."No."); end;
            'GROUP2': begin
                Row.FilterGroup(2);
                Row.SetFilter("No.", Value);
                Row.FilterGroup(0);
            end;
            'GROUP4FLAG': begin
                Row.FilterGroup(4);
                Src.SetFilter("No.", Value);
                Src.CopyFilter("No.", Row."No.");
                Row.SetRange(Flag, true);
                Row.FilterGroup(0);
            end;
        end;
        P.Trap();
        Page.Run(Page::"Int List", Row);
        P.Filter.SetFilter(Flag, 'Yes');
        P.Filter.SetFilter(Flag, 'No');
        Seen := P.Filter.GetFilter(Flag);
        exit(Seen);
    end;
}
"#;

fn go(writer: &str, value: &str) -> String {
    let args = [writer, value].map(|a| Value::Text(a.to_string().into()));
    text(run_with(SRC, "T", "Go", args.to_vec()).map(|(v, _)| v))
}

#[test]
fn a_handed_integer_value_or_alternatives_serve_the_set_filter_step() {
    for writer in ["SETFILTER", "CFILTER"] {
        for value in ["1", "1|3", "1|2|4"] {
            assert_eq!(go(writer, value), "0", "{writer} {value}");
        }
    }
}

#[test]
fn a_handed_group_filter_reads_its_number_after_the_set_filter_step() {
    assert_eq!(go("GROUP2", "1..3"), "0");
    assert_eq!(go("GROUP4FLAG", "1..3"), "1");
}
