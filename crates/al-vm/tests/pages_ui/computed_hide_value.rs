//! The gate of a computed `HideValue` (`pages/computed_hide_value.rs`, assumption `computed-hide-value`): the shapes
//! corpus-pr3208:"HVC Computed HideValue Tests" does not measure keep the refusal.

#[test]
fn an_unmeasured_computed_hide_value_is_refused() {
    let src = r#"
table 69950 "HC Row" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } field(3; Qty; Integer) { } field(4; Name; Text[20]) { } } keys { key(PK; Id) { } } }
page 69951 "HC List"
{
    PageType = List; SourceTable = "HC Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Lines) {
        field(Served; Rec.Qty) { HideValue = Rec.Flag; }
        field(NotVar; Rec.Qty) { HideValue = not Shade; }
        field(Greater; Rec.Qty) { HideValue = Rec.Qty > 0; }
        field(VarCtl; Rec.Qty) { HideValue = Shade; }
        field(Name; Rec.Name) { }
    } } }
    var Shade: Boolean;
}
page 69952 "HC Card"
{
    PageType = Card; SourceTable = "HC Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(G) { field(Grouped; Rec.Qty) { HideValue = Rec.Flag; } } } }
}
codeunit 69953 C
{
    procedure NotVar() var P: TestPage "HC List"; begin Row(); P.OpenView(); if P.NotVar.HideValue() then; end;
    procedure Greater() var P: TestPage "HC List"; begin Row(); P.OpenView(); if P.Greater.HideValue() then; end;
    procedure NewVar() var P: TestPage "HC List"; begin Row(); P.OpenEdit(); P.New(); if P.VarCtl.HideValue() then; end;
    procedure TextWrite() var P: TestPage "HC List"; begin Row(); P.OpenEdit(); P.Name.SetValue('x'); if P.Served.HideValue() then; end;
    procedure Grouped() var P: TestPage "HC Card"; begin Row(); P.OpenView(); if P.Grouped.HideValue() then; end;
    procedure Served(): Boolean var P: TestPage "HC List"; begin Row(); P.OpenView(); exit(P.Served.HideValue()); end;
    local procedure Row() var R: Record "HC Row"; begin R.Id := 1; R.Flag := true; R.Insert(); end;
}
"#;
    for procedure in ["NotVar", "Greater", "NewVar", "TextWrite", "Grouped"] {
        let message = al_testkit::refusal(al_testkit::run_in(src, "C", procedure));
        assert!(message.contains("HideValue"), "{procedure}: {message}");
    }
    assert!(matches!(
        al_testkit::run_in(src, "C", "Served"),
        Ok(al_builtins::value::Value::Boolean(true))
    ));
}
