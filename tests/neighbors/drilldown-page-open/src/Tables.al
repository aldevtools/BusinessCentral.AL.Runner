codeunit 78620 "DP Log"
{
    SingleInstance = true;

    var
        Txt: TextBuilder;

    procedure Add(Line: Text)
    begin
        Txt.Append(Line + ';');
    end;

    procedure Take() Result: Text
    begin
        Result := Txt.ToText();
        Txt.Clear();
    end;

    procedure Expect(Wanted: Text)
    var
        Got: Text;
    begin
        Got := Take();
        if Got <> Wanted then
            Error('got: ' + Got);
    end;

    procedure Filters(var Tgt: Record "DP Tgt") Result: Text
    var
        Group: Integer;
    begin
        for Group := 0 to 4 do begin
            Tgt.FilterGroup(Group);
            if Tgt.GetFilters() <> '' then
                Result += 'g' + Format(Group) + '[' + Tgt.GetFilters() + ']';
        end;
        Tgt.FilterGroup(0);
    end;
}

table 78620 "DP Tgt"
{
    DrillDownPageId = "DP Dflt List";

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Grp; Code[20]) { }
        field(3; Kind; Option) { OptionMembers = A,B; }
        field(4; Amt; Decimal) { }
        field(5; Day; Date) { }
        field(6; Txt; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { }
        key(Sort; Txt) { }
    }
}

table 78621 "DP Hdr"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Grp; Code[20]) { }
        field(3; Plain; Integer) { }
        field(4; "Date Filter"; Date) { FieldClass = FlowFilter; }
        field(5; "Grp Expr"; Text[30]) { }
        field(6; "Grp Filter"; Code[20]) { FieldClass = FlowFilter; }
        field(10; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("DP Tgt" where(Grp = field(Grp), Kind = const(B))); Editable = false; }
        field(11; SumA; Decimal) { FieldClass = FlowField; CalcFormula = sum("DP Tgt".Amt where(Grp = field(Grp), Kind = filter(A | B))); Editable = false; }
        field(12; Ex; Boolean) { FieldClass = FlowField; CalcFormula = exist("DP Tgt" where(Grp = field(Grp))); Editable = false; }
        field(13; Lk; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("DP Tgt".Txt where(Grp = field(Grp))); Editable = false; }
        field(14; Mn; Decimal) { FieldClass = FlowField; CalcFormula = min("DP Tgt".Amt where(Grp = field(Grp), Day = field("Date Filter"))); Editable = false; }
        field(15; Mx; Decimal) { FieldClass = FlowField; CalcFormula = max("DP Tgt".Amt where(Grp = field(Grp), Day = field(upperlimit("Date Filter")))); Editable = false; }
        field(16; Avg; Decimal) { FieldClass = FlowField; CalcFormula = average("DP Tgt".Amt where(Grp = field(filter("Grp Expr")))); Editable = false; }
        field(17; CntFF; Integer) { FieldClass = FlowField; CalcFormula = count("DP Tgt" where(Grp = field("Grp Filter"))); Editable = false; }
        field(18; All; Integer) { FieldClass = FlowField; CalcFormula = count("DP Tgt"); Editable = false; }
        field(19; Rel; Integer) { }
    }
    keys
    {
        key(PK; Code) { }
    }
}

tableextension 78621 "DP Hdr Ext" extends "DP Hdr"
{
    fields
    {
        field(50; ExtCnt; Integer) { FieldClass = FlowField; CalcFormula = count("DP Tgt" where(Grp = field(Grp), Amt = filter(> 7))); Editable = false; }
    }
}
