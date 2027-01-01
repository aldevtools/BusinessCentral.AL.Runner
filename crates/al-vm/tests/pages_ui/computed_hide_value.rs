//! The gate of a computed `HideValue` (`pages/computed_hide_value.rs`, assumption `computed-hide-value`): the shapes
//! corpus-pr3208:"HVC Computed HideValue Tests" does not measure keep the refusal.

#[test]
fn an_unmeasured_computed_hide_value_is_refused() {
    let src = r#"
table 69950 "HC Row" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } field(3; Qty; Integer) { } } keys { key(PK; Id) { } } }
page 69951 "HC List"
{
    PageType = List; SourceTable = "HC Row"; ApplicationArea = All;
    layout { area(Content) { repeater(Lines) {
        field(Served; Rec.Qty) { HideValue = Rec.Flag; }
        field(NotFlag; Rec.Qty) { HideValue = not Rec.Flag; }
        field(Zero; Rec.Qty) { HideValue = Rec.Qty = 0; }
        field(VarCtl; Rec.Qty) { HideValue = Shade; }
        field(FlagCtl; Rec.Flag) { }
    } } }
    var Shade: Boolean;
}
page 69952 "HC Card"
{
    PageType = Card; SourceTable = "HC Row"; ApplicationArea = All;
    layout { area(Content) { field(Served; Rec.Qty) { HideValue = Rec.Flag; } } }
}
page 69954 "HC Trigger List"
{
    PageType = List; SourceTable = "HC Row"; ApplicationArea = All;
    layout { area(Content) { repeater(Lines) { field(Served; Rec.Qty) { HideValue = Rec.Flag; } } } }
    trigger OnAfterGetRecord() begin Rec.Qty := 1; end;
}
codeunit 69953 C
{
    procedure NotFlag() var P: TestPage "HC List"; begin Row(); P.OpenView(); if P.NotFlag.HideValue() then; end;
    procedure Zero() var P: TestPage "HC List"; begin Row(); P.OpenView(); if P.Zero.HideValue() then; end;
    procedure PageVar() var P: TestPage "HC List"; begin Row(); P.OpenView(); if P.VarCtl.HideValue() then; end;
    procedure NewLine() var P: TestPage "HC List"; begin Row(); P.OpenEdit(); P.New(); if P.Served.HideValue() then; end;
    procedure Written() var P: TestPage "HC List"; begin Row(); P.OpenEdit(); P.FlagCtl.SetValue(false); if P.Served.HideValue() then; end;
    procedure Empty() var P: TestPage "HC List"; begin P.OpenView(); if P.Served.HideValue() then; end;
    procedure Card() var P: TestPage "HC Card"; begin Row(); P.OpenView(); if P.Served.HideValue() then; end;
    procedure WritingTrigger() var P: TestPage "HC Trigger List"; begin Row(); P.OpenView(); if P.Served.HideValue() then; end;
    procedure Served(): Boolean var P: TestPage "HC List"; begin Row(); P.OpenView(); exit(P.Served.HideValue()); end;
    local procedure Row() var R: Record "HC Row"; begin R.Id := 1; R.Flag := true; R.Insert(); end;
}
"#;
    for procedure in [
        "NotFlag",
        "Zero",
        "PageVar",
        "NewLine",
        "Written",
        "Empty",
        "Card",
        "WritingTrigger",
    ] {
        let message = al_testkit::refusal(al_testkit::run_in(src, "C", procedure));
        assert!(message.contains("HideValue"), "{procedure}: {message}");
    }
    assert!(matches!(
        al_testkit::run_in(src, "C", "Served"),
        Ok(al_builtins::value::Value::Boolean(true))
    ));
}
