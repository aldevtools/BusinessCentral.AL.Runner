//! The gate of a computed `HideValue` (`pages/computed_hide_value.rs`, assumption `computed-hide-value`): the shapes
//! corpus-pr3208:"HVC Computed HideValue Tests" does not measure keep the refusal.

#[test]
fn a_computed_hide_value_is_served_on_measured_shapes_only() {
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
page 69955 "HC Sibling List"
{
    PageType = List; SourceTable = "HC Row"; ApplicationArea = All;
    layout { area(Content) { repeater(Lines) {
        field(Served; Rec.Qty) { HideValue = Rec.Flag; }
        field(Calc; Mark()) { }
    } } }
    local procedure Mark(): Integer begin exit(1); end;
}
page 69956 "HC Action List"
{
    PageType = List; SourceTable = "HC Row"; ApplicationArea = All;
    layout { area(Content) { repeater(Lines) { field(Served; Rec.Qty) { HideValue = Rec.Flag; } } } }
    actions { area(Processing) { action(Act) { trigger OnAction() begin end; } } }
}
page 69957 "HC Variable List"
{
    PageType = List; SourceTable = "HC Row"; ApplicationArea = All;
    layout { area(Content) { repeater(Lines) { field(Served; Rec.Qty) { HideValue = Rec.Flag; } } } }
    var Shade: Boolean;
    trigger OnOpenPage() begin Shade := true; end;
    trigger OnAfterGetCurrRecord() begin Shade := Rec.Flag; end;
}
page 69958 "HC Index Trigger List"
{
    PageType = List; SourceTable = "HC Row"; ApplicationArea = All;
    layout { area(Content) { repeater(Lines) {
        field(Served; Rec.Qty) { HideValue = Rec.Flag; }
    } } }
    var Shade: Boolean; Flags: array[2] of Boolean;
    trigger OnAfterGetRecord() begin Shade := Flags[One()]; end;
    local procedure One(): Integer begin exit(1); end;
}
page 69959 "HC Index Sibling List"
{
    PageType = List; SourceTable = "HC Row"; ApplicationArea = All;
    layout { area(Content) { repeater(Lines) {
        field(Served; Rec.Qty) { HideValue = Rec.Flag; }
        field(Other; Rec.Id) { HideValue = Flags[1]; }
    } } }
    var Flags: array[2] of Boolean;
}
page 69960 "HC Arithmetic Sibling List"
{
    PageType = List; SourceTable = "HC Row"; ApplicationArea = All;
    layout { area(Content) { repeater(Lines) {
        field(Served; Rec.Qty) { HideValue = Rec.Flag; }
        field(Other; Rec.Id) { HideValue = (10 div Rec.Id) > 1; }
    } } }
}
page 69961 "HC Literal Sibling List"
{
    PageType = List; SourceTable = "HC Row"; ApplicationArea = All;
    layout { area(Content) { repeater(Lines) {
        field(Served; Rec.Qty) { HideValue = Rec.Flag; }
        field(Other; Rec.Id) { HideValue = true; }
    } } }
}
page 69962 "HC Trigger Var List"
{
    PageType = List; SourceTable = "HC Row"; ApplicationArea = All;
    layout { area(Content) { repeater(Lines) {
        field(RecordVar; Rec.Qty) { HideValue = FromRecord; }
        field(CurrVar; Rec.Qty) { HideValue = FromCurr; }
        field(OpenVar; Rec.Qty) { HideValue = FromOpen; }
        field(Twice; Rec.Qty) { HideValue = Both; }
        field(Unset; Rec.Qty) { HideValue = Never; }
    } } }
    var FromRecord, FromCurr, FromOpen, Both, Never: Boolean;
    trigger OnOpenPage() begin FromOpen := true; Both := true; end;
    trigger OnAfterGetRecord() begin FromRecord := Rec.Flag; Both := Rec.Flag; end;
    trigger OnAfterGetCurrRecord() begin FromCurr := Rec.Flag; end;
}
page 69963 "HC One Trigger List"
{
    PageType = List; SourceTable = "HC Row"; ApplicationArea = All;
    layout { area(Content) { repeater(Lines) { field(Served; Rec.Qty) { HideValue = Shade; } } } }
    var Shade: Boolean;
    trigger OnAfterGetRecord() begin Shade := Rec.Flag; end;
}
page 69964 "HC Group Card"
{
    PageType = Card; SourceTable = "HC Row"; ApplicationArea = All;
    layout { area(Content) { group(General) { field(Served; Rec.Qty) { HideValue = Rec.Flag; } } } }
}
table 69965 "HC Init Row" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { InitValue = true; } field(3; Qty; Integer) { } } keys { key(PK; Id) { } } }
page 69966 "HC Init List"
{
    PageType = List; SourceTable = "HC Init Row"; ApplicationArea = All;
    layout { area(Content) { repeater(Lines) { field(Served; Rec.Qty) { HideValue = Rec.Flag; } } } }
}
codeunit 69953 C
{
    procedure EmptyOpenVar(): Boolean var P: TestPage "HC Trigger Var List"; begin P.OpenView(); exit(P.OpenVar.HideValue()); end;
    procedure OpenNewRecordVar(): Boolean var P: TestPage "HC Trigger Var List"; begin Row(); P.OpenNew(); exit(not P.RecordVar.HideValue()); end;
    procedure NewAfterLast() var P: TestPage "HC List"; begin Row(); P.OpenEdit(); P.Last(); P.New(); if P.Served.HideValue() then; end;
    procedure InitBlank() var P: TestPage "HC Init List"; begin P.OpenView(); if P.Served.HideValue() then; end;
    procedure EmptyServed(): Boolean var P: TestPage "HC List"; begin P.OpenView(); exit(not P.Served.HideValue()); end;
    procedure EmptyCard(): Boolean var P: TestPage "HC Card"; begin P.OpenView(); exit(not P.Served.HideValue()); end;
    procedure OpenNewServed(): Boolean var P: TestPage "HC List"; begin Row(); P.OpenNew(); exit(not P.Served.HideValue()); end;
    procedure OpenNewCard(): Boolean var P: TestPage "HC Card"; begin Row(); P.OpenNew(); exit(not P.Served.HideValue()); end;
    procedure CardNew() var P: TestPage "HC Card"; begin Row(); P.OpenEdit(); P.Last(); P.New(); if P.Served.HideValue() then; end;
    procedure EmptyMoved() var P: TestPage "HC List"; begin P.OpenView(); if P.First() then; if P.Served.HideValue() then; end;
    procedure EmptyEdit() var P: TestPage "HC Card"; begin P.OpenEdit(); if P.Served.HideValue() then; end;
    procedure RecordVar(): Boolean var P: TestPage "HC Trigger Var List"; begin Row(); P.OpenView(); exit(P.RecordVar.HideValue()); end;
    procedure CurrVar(): Boolean var P: TestPage "HC Trigger Var List"; begin Row(); P.OpenView(); exit(P.CurrVar.HideValue()); end;
    procedure OpenVar(): Boolean var P: TestPage "HC Trigger Var List"; begin Row(); P.OpenView(); exit(P.OpenVar.HideValue()); end;
    procedure NotFlagServed(): Boolean var P: TestPage "HC List"; begin Row(); P.OpenView(); exit(not P.NotFlag.HideValue()); end;
    procedure ZeroServed(): Boolean var P: TestPage "HC List"; begin Row(); P.OpenView(); exit(P.Zero.HideValue()); end;
    procedure CardServed(): Boolean var P: TestPage "HC Card"; begin Row(); P.OpenView(); exit(P.Served.HideValue()); end;
    procedure Twice() var P: TestPage "HC Trigger Var List"; begin Row(); P.OpenView(); if P.Twice.HideValue() then; end;
    procedure Unset() var P: TestPage "HC Trigger Var List"; begin Row(); P.OpenView(); if P.Unset.HideValue() then; end;
    procedure OneTrigger() var P: TestPage "HC One Trigger List"; begin Row(); P.OpenView(); if P.Served.HideValue() then; end;
    procedure GroupCard() var P: TestPage "HC Group Card"; begin Row(); P.OpenView(); if P.Served.HideValue() then; end;
    procedure EditCard() var P: TestPage "HC Card"; begin Row(); P.OpenEdit(); if P.Served.HideValue() then; end;
    procedure PreviousNo() var P: TestPage "HC List"; begin Row(); P.OpenView(); P.Previous(); if P.Served.HideValue() then; end;
    procedure BackFromNewLine() var P: TestPage "HC List"; begin Row(); P.OpenEdit(); P.Last(); P.Next(); P.First(); if P.Served.HideValue() then; end;
    procedure ViewKey() var P: TestPage "HC List"; begin Row(); P.OpenView(); P.GoToKey(1); if P.Served.HideValue() then; end;
    procedure IndexTrigger() var P: TestPage "HC Index Trigger List"; begin Row(); P.OpenView(); if P.Served.HideValue() then; end;
    procedure IndexSibling() var P: TestPage "HC Index Sibling List"; begin Row(); P.OpenView(); if P.Served.HideValue() then; end;
    procedure Arithmetic() var P: TestPage "HC Arithmetic Sibling List"; begin Row(); P.OpenView(); if P.Served.HideValue() then; end;
    procedure Literal() var P: TestPage "HC Literal Sibling List"; begin Row(); P.OpenView(); if P.Served.HideValue() then; end;
    procedure OpenNewFirst() var P: TestPage "HC List"; begin Row(); P.OpenNew(); P.First(); if P.Served.HideValue() then; end;
    procedure Sibling() var P: TestPage "HC Sibling List"; begin Row(); P.OpenView(); if P.Served.HideValue() then; end;
    procedure WithAction() var P: TestPage "HC Action List"; begin Row(); P.OpenView(); if P.Served.HideValue() then; end;
    procedure Keyed(): Boolean var P: TestPage "HC Variable List"; begin Row(); P.OpenEdit(); P.GoToKey(1); exit(P.Served.HideValue()); end;
    procedure PageVar() var P: TestPage "HC List"; begin Row(); P.OpenView(); if P.VarCtl.HideValue() then; end;
    procedure NewLine() var P: TestPage "HC List"; begin Row(); P.OpenEdit(); P.New(); if P.Served.HideValue() then; end;
    procedure Written() var P: TestPage "HC List"; begin Row(); P.OpenEdit(); P.FlagCtl.SetValue(false); if P.Served.HideValue() then; end;
    procedure WritingTrigger() var P: TestPage "HC Trigger List"; begin Row(); P.OpenView(); if P.Served.HideValue() then; end;
    procedure Served(): Boolean var P: TestPage "HC List"; begin Row(); P.OpenView(); exit(P.Served.HideValue()); end;
    local procedure Row() var R: Record "HC Row"; begin R.Id := 1; R.Flag := true; R.Insert(); end;
}
"#;
    for procedure in [
        "PageVar",
        "NewLine",
        "Written",
        "CardNew",
        "EmptyMoved",
        "EmptyEdit",
        "NewAfterLast",
        "InitBlank",
        "WritingTrigger",
        "Sibling",
        "WithAction",
        "IndexTrigger",
        "IndexSibling",
        "Arithmetic",
        "Literal",
        "OpenNewFirst",
        "BackFromNewLine",
        "ViewKey",
        "Twice",
        "Unset",
        "OneTrigger",
        "GroupCard",
        "EditCard",
        "PreviousNo",
    ] {
        let message = al_testkit::refusal(al_testkit::run_in(src, "C", procedure));
        assert!(message.contains("HideValue"), "{procedure}: {message}");
    }
    for procedure in [
        "Served",
        "Keyed",
        "RecordVar",
        "CurrVar",
        "OpenVar",
        "NotFlagServed",
        "ZeroServed",
        "CardServed",
        "EmptyServed",
        "EmptyCard",
        "OpenNewServed",
        "OpenNewCard",
        "EmptyOpenVar",
        "OpenNewRecordVar",
    ] {
        let value = al_testkit::run_in(src, "C", procedure);
        assert!(
            matches!(value, Ok(al_builtins::value::Value::Boolean(true))),
            "{procedure}: {value:?}"
        );
    }
}
