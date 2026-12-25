// Which object sets the caption of the field: the table, one of its extensions, several of them, another app's extension, a translation unit.
table 50128 "QFNB Setter"
{
    fields
    {
        field(1; "N Key"; Integer) { }
        field(2; "N Colour"; Text[30]) { CaptionML = ENU = 'Color', ENG = 'Colour'; }
        field(3; "N One"; Text[30]) { CaptionML = ENU = 'One Base', DEU = 'One Base German'; }
        field(4; "N Two"; Text[30]) { CaptionML = ENU = 'Two Base', DEU = 'Two Base German', FRA = 'Two Base French'; }
        field(5; "N Unit"; Text[30]) { Caption = 'Unit Base'; }
        field(6; "N Stale"; Text[30]) { Caption = 'New Caption'; }
    }
    keys { key(PK; "N Key") { } }
}

tableextension 50131 "QFNB Setter Only Field" extends "QFNB Setter"
{
    fields
    {
        field(50131; "N Plain"; Text[30]) { Caption = 'Plain Of Extension'; }
    }
}

tableextension 50130 "QFNB Setter Last" extends "QFNB Setter"
{
    fields
    {
        modify("N Two") { CaptionML = ENU = 'Two Last', FRA = 'Two Last French'; }
        modify("N Unit") { CaptionML = DEU = 'Unit Last German'; }
    }
}

tableextension 50129 "QFNB Setter First" extends "QFNB Setter"
{
    fields
    {
        field(50129; "N Own"; Text[30]) { Caption = 'Own Of Extension'; }
        modify("N Colour") { CaptionML = ENU = 'Color name'; }
        modify("N One") { Caption = 'One First'; }
        modify("N Two") { CaptionML = ENU = 'Two First', DEU = 'Two First German'; }
        modify("N Unit") { Caption = 'Unit First'; }
    }
}

tableextension 50132 "QFNB Base Setter" extends "QFNB Base Row"
{
    fields
    {
        field(50132; "B Added"; Text[30]) { Caption = 'Added Caption'; }
        field(50133; "B Plain"; Text[30]) { Caption = 'Plain Caption'; }
    }
}

table 50133 "QFNB Setter Host"
{
    fields
    {
        field(1; "O Key"; Integer) { }
        field(2; "O N Colour"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Setter"."N Colour"); }
        field(3; "O N One"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Setter"."N One"); }
        field(4; "O N Two"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Setter"."N Two"); }
        field(5; "O N Unit"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Setter"."N Unit"); }
        field(6; "O N Own"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Setter"."N Own"); }
        field(7; "O N Plain"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Setter"."N Plain"); }
        field(8; "O B Added"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Base Row"."B Added"); }
        field(9; "O B Plain"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Base Row"."B Plain"); }
        field(10; "O Base Text"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Base Row"."Base Text"); }
        field(11; "O N Stale"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Setter"."N Stale"); }
        field(12; "O Base Two Languages"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Base Row"."Base Two Languages"); }
    }
    keys { key(PK; "O Key") { } }
}

query 50134 "QFNB Setter Flow"
{
    elements
    {
        dataitem(D0; "QFNB Setter Host")
        {
            column(NColour; "O N Colour") { }
            column(NOne; "O N One") { }
            column(NTwo; "O N Two") { }
            column(NUnit; "O N Unit") { }
            column(NStale; "O N Stale") { }
            column(NOwn; "O N Own") { }
            column(NPlain; "O N Plain") { }
            column(BAdded; "O B Added") { }
            column(BPlain; "O B Plain") { }
            column(BaseText; "O Base Text") { }
            column(BaseTwoLanguages; "O Base Two Languages") { }
        }
    }
}

query 50135 "QFNB Setter Normal"
{
    elements
    {
        dataitem(D0; "QFNB Setter")
        {
            column(NColour; "N Colour") { }
            column(NOne; "N One") { }
            column(NTwo; "N Two") { }
            column(NUnit; "N Unit") { }
            column(NStale; "N Stale") { }
            column(NOwn; "N Own") { }
            column(NPlain; "N Plain") { }
        }
    }
}

query 50136 "QFNB Base Normal"
{
    elements
    {
        dataitem(D0; "QFNB Base Row")
        {
            column(BAdded; "B Added") { }
            column(BPlain; "B Plain") { }
            column(BaseText; "Base Text") { }
            column(BaseTwoLanguages; "Base Two Languages") { }
        }
    }
}
