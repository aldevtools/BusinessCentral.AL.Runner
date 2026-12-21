enum 50100 "NB Kind"
{
    Extensible = true;
    value(0; A) { }
    value(1; B) { }
}

enumextension 50101 "NB Kind Ext" extends "NB Kind"
{
    value(2; Ext) { }
}

table 50100 "NB Src"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Opt; Option) { OptionMembers = A,B,C; }
        field(3; Blank; Option) { OptionMembers = " ",A,B; }
        field(4; Kind; Enum "NB Kind") { }
        field(5; Amt; Decimal) { }
        field(6; Spaced; Option) { OptionMembers = "In Progress",Closed; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50101 "NB Target"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50102 "NB Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Opt; Option) { OptionMembers = A,B,C; }
        field(3; Kind; Enum "NB Kind") { }
        field(10; RelOptConst; Code[20]) { TableRelation = if (Opt = const(a)) "NB Target"; }
        field(11; RelOptOrdinal; Code[20]) { TableRelation = if (Opt = const(2)) "NB Target"; }
        field(12; RelEnumExt; Code[20]) { TableRelation = if (Kind = const(Ext)) "NB Target"; }
        field(13; RelWhere; Integer) { TableRelation = "NB Src".Id where (Blank = const(" "), Opt = filter(A..B), Spaced = const("In Progress")); }
        field(14; SumConst; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Src".Amt where (Opt = const("B"), Kind = const(1))); }
        field(15; SumFilter; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Src".Amt where (Opt = filter(A|C), Kind = filter(A|Ext), Blank = filter(" "|A))); }
        field(16; Has; Boolean) { FieldClass = FlowField; CalcFormula = exist("NB Src" where (Kind = const("NB Kind"::B), Opt = filter(0..2))); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

page 50100 "NB Src Part"
{
    PageType = ListPart;
    SourceTable = "NB Src";
    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { } } } }
}

page 50101 "NB Src Card"
{
    PageType = Card;
    SourceTable = "NB Src";
    layout
    {
        area(Content)
        {
            part(P1; "NB Src Part") { SubPageLink = Opt = const(b), Blank = const(" "), Kind = const("NB Kind"::A); }
            part(P2; "NB Src Part") { SubPageLink = Opt = filter(A|B), Kind = filter(Ext), Spaced = const(Closed); }
        }
    }
}
