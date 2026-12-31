//! A page save of a key that its code spelled another way before OnModifyRecord is a Rename in BC
//! (corpus-pr3114:"Write Collation Routes"/CardFieldEditKeyOfOtherSpelling), which is not built: the save is refused
//! (`pages::key_spelling`), and a key that differs only in trailing blanks is written as before.

use al_testkit::{run_in, text};

const SRC: &str = r#"
table 69860 "KS Row"
{
    fields
    {
        field(1; K; Text[20]) { }
        field(2; G; Integer) { }
        field(3; Other; Text[20]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}
page 69861 "KS Card"
{
    PageType = Card;
    SourceTable = "KS Row";
    layout
    {
        area(Content)
        {
            field(G; Rec.G)
            {
                trigger OnValidate()
                begin
                    Rec.K := Rec.Other;
                end;
            }
        }
    }
}
codeunit 69862 "KS Run"
{
    procedure Edit(K: Text; Respelled: Text): Text
    var
        R: Record "KS Row";
        Card: TestPage "KS Card";
    begin
        R.K := CopyStr(K, 1, 20);
        R.Other := CopyStr(Respelled, 1, 20);
        R.Insert();
        Card.OpenEdit();
        Card.GoToRecord(R);
        Card.G.SetValue(5);
        Card.Close();
        R.FindFirst();
        exit('[' + R.K + ']' + Format(R.G));
    end;

    procedure OtherSpelling(): Text
    begin
        exit(Edit('Straße', 'Strasse'));
    end;

    procedure TrailingBlank(): Text
    begin
        exit(Edit('AB', 'AB '));
    end;
}
"#;

#[test]
fn a_page_save_of_a_key_spelled_another_way_is_refused() {
    let refused = format!("{:?}", run_in(SRC, "KS Run", "OtherSpelling"));
    assert!(refused.contains("BC renames the row, which is not built"), "{refused}");
}

#[test]
fn a_page_save_of_a_key_with_other_trailing_blanks_writes_it() {
    assert_eq!(text(run_in(SRC, "KS Run", "TrailingBlank")), "[AB ]5");
}
