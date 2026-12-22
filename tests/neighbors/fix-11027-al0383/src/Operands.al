// Operand shapes alc 16.2 (BC 27.5), 17.0 (BC 28.5) and 18.0 (BC 29.0) accept, each in a TableRelation where-condition, a
// CalcFormula where-condition and a SubPageLink. One test per shape.
enum 50110 "NB Plain"
{
    Extensible = false;
    value(0; A) { }
    value(1; B) { }
}

enum 50111 "NB Other"
{
    Extensible = false;
    value(0; A) { }
    value(1; C) { }
}

table 50110 "NB Wide"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Opt; Option) { OptionMembers = A,B,C; }
        field(3; Wide; Option) { OptionMembers = "Größe",A,B; }
        field(4; Plain; Enum "NB Plain") { }
        field(5; Amt; Decimal) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50111 "NB Wide Host"
{
    fields
    {
        field(1; Id; Integer) { }
        // A single-quoted operand is one literal: no separator inside it splits it, none is judged.
        field(10; SumQuotedSeparator; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Opt = filter('A|Z|B'))); }
        field(11; SumQuotedAnd; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Opt = filter('A&Z'))); }
        field(12; SumQuotedRange; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Opt = filter('A..Z'))); }
        field(13; SumQuotedList; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Opt = filter('A'|'Z'))); }
        field(14; SumQuotedAfterBare; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Opt = filter(A|'Z'))); }
        // Ordinals with leading zeros and zero itself.
        field(20; SumZeros; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Opt = const(0000))); }
        field(21; SumLeadingZero; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Opt = const(01))); }
        field(22; SumMinusZero; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Opt = const(-0))); }
        // An enum's ordinal is never judged, at any width.
        field(30; SumEnumBigOrdinal; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Plain = const(1000000000))); }
        field(31; SumEnumLeadingZeros; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Plain = const(007))); }
        field(32; SumEnumRange; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Plain = filter(0..1000000000))); }
        // A non-ASCII member and a long non-ASCII text.
        field(40; SumWide; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Wide = const("Größe"))); }
        field(41; SumWideBare; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Wide = filter(Größe|A))); }
        // A qualified operand of an enum that has the member: alone, negated, in a range, in an OR and an AND, also another enum.
        field(50; SumQualifiedAlone; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Plain = const("NB Plain"::A))); }
        field(51; SumQualifiedNegated; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Plain = filter(<>"NB Plain"::B))); }
        field(52; SumQualifiedRange; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Plain = filter("NB Plain"::A.."NB Plain"::B))); }
        field(53; SumQualifiedOr; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Plain = filter(A|"NB Plain"::B))); }
        field(54; SumQualifiedAnd; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Plain = filter("NB Plain"::A&<>"NB Plain"::B))); }
        field(55; SumQualifiedOther; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Wide".Amt where(Plain = const("NB Other"::C))); }
        field(60; RelQuotedSeparator; Integer) { TableRelation = "NB Wide".Id where(Opt = filter('A|Z|B')); }
        field(61; RelQualifiedOr; Integer) { TableRelation = "NB Wide".Id where(Plain = filter(A|"NB Plain"::B)); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

page 50110 "NB Wide Part"
{
    PageType = ListPart;
    SourceTable = "NB Wide";
    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { } } } }
}

page 50111 "NB Wide Card"
{
    PageType = Card;
    SourceTable = "NB Wide";
    layout
    {
        area(Content)
        {
            part(QuotedSeparator; "NB Wide Part") { SubPageLink = Opt = filter('A|Z|B'); }
            part(QualifiedOr; "NB Wide Part") { SubPageLink = Plain = filter(A|"NB Plain"::B); }
        }
    }
}
