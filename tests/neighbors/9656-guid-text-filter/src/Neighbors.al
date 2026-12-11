// Repro of al-runner issue 9656 (reporter pri-kise): a Guid field filtered with a Text value from a Label, a Text variable or a literal.
table 50870 "Repro Guid Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Ref Id"; Guid) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

codeunit 50875 "Repro Guid Test"
{
    Subtype = Test;

    var
        NullGuidLbl: Label '{00000000-0000-0000-0000-000000000000}', Locked = true;

    local procedure Seed()
    var
        Row: Record "Repro Guid Row";
    begin
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Insert();
        Row."Entry No." := 2;
        Evaluate(Row."Ref Id", '{11111111-2222-4333-8444-555555555555}');
        Row.Insert();
    end;

    local procedure CheckOne(var Row: Record "Repro Guid Row")
    begin
        if Row.Count() <> 1 then
            Error('count %1, filter %2', Row.Count(), Row.GetFilter("Ref Id"));
    end;

    [Test]
    procedure SetFilterNotEqualLabelBraces()
    var
        Row: Record "Repro Guid Row";
        T: Text;
        C: Code[50];
        Gd: Guid;
    begin
        Seed();
        Row.SetFilter("Ref Id", '<>%1', NullGuidLbl);
        CheckOne(Row);
    end;

    [Test]
    procedure SetFilterNotEqualLiteralBraces()
    var
        Row: Record "Repro Guid Row";
        T: Text;
        C: Code[50];
        Gd: Guid;
    begin
        Seed();
        Row.SetFilter("Ref Id", '<>%1', '{00000000-0000-0000-0000-000000000000}');
        CheckOne(Row);
    end;

    [Test]
    procedure SetFilterNotEqualTextVarBraces()
    var
        Row: Record "Repro Guid Row";
        T: Text;
        C: Code[50];
        Gd: Guid;
    begin
        Seed();
        T := '{00000000-0000-0000-0000-000000000000}';
        Row.SetFilter("Ref Id", '<>%1', T);
        CheckOne(Row);
    end;

    [Test]
    procedure SetFilterNotEqualTextVarNoBraces()
    var
        Row: Record "Repro Guid Row";
        T: Text;
        C: Code[50];
        Gd: Guid;
    begin
        Seed();
        T := '00000000-0000-0000-0000-000000000000';
        Row.SetFilter("Ref Id", '<>%1', T);
        CheckOne(Row);
    end;

    [Test]
    procedure SetFilterEqualTextVarBraces()
    var
        Row: Record "Repro Guid Row";
        T: Text;
        C: Code[50];
        Gd: Guid;
    begin
        Seed();
        T := '{11111111-2222-4333-8444-555555555555}';
        Row.SetFilter("Ref Id", '%1', T);
        CheckOne(Row);
    end;

    [Test]
    procedure SetFilterGreaterTextVarBraces()
    var
        Row: Record "Repro Guid Row";
        T: Text;
        C: Code[50];
        Gd: Guid;
    begin
        Seed();
        T := '{00000000-0000-0000-0000-000000000000}';
        Row.SetFilter("Ref Id", '>%1', T);
        CheckOne(Row);
    end;

    [Test]
    procedure SetFilterNotEqualCodeVar()
    var
        Row: Record "Repro Guid Row";
        T: Text;
        C: Code[50];
        Gd: Guid;
    begin
        Seed();
        C := '{00000000-0000-0000-0000-000000000000}';
        Row.SetFilter("Ref Id", '<>%1', C);
        CheckOne(Row);
    end;

    [Test]
    procedure SetFilterNotEqualEmptyText()
    var
        Row: Record "Repro Guid Row";
        T: Text;
    begin
        Seed();
        asserterror Row.SetFilter("Ref Id", '<>%1', T);
        if GetLastErrorCode() <> 'InvalidGuidFormat' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure SetFilterNotEqualLettersText()
    var
        Row: Record "Repro Guid Row";
        T: Text;
    begin
        Seed();
        T := 'XY';
        asserterror Row.SetFilter("Ref Id", '<>%1', T);
        if GetLastErrorCode() <> 'InvalidGuidFormat' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure SetRangeEmptyText()
    var
        Row: Record "Repro Guid Row";
        T: Text;
    begin
        Seed();
        asserterror Row.SetRange("Ref Id", T);
        if GetLastErrorCode() <> 'InvalidGuidFormat' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure SetFilterNotEqualHex32()
    var
        Row: Record "Repro Guid Row";
        T: Text;
    begin
        Seed();
        T := '00000000000000000000000000000000';
        Row.SetFilter("Ref Id", '<>%1', T);
        CheckOne(Row);
    end;

    [Test]
    procedure FieldRefSetFilterNotEqualText()
    var
        Row: Record "Repro Guid Row";
        RR: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Seed();
        T := '{00000000-0000-0000-0000-000000000000}';
        RR.Open(Database::"Repro Guid Row");
        F := RR.Field(2);
        F.SetFilter('<>%1', T);
        if RR.Count() <> 1 then
            Error('count %1', RR.Count());
    end;

    [Test]
    procedure TemporarySetFilterNotEqualText()
    var
        Row: Record "Repro Guid Row" temporary;
        T: Text;
    begin
        Row."Entry No." := 1;
        Row.Insert();
        Row."Entry No." := 2;
        Evaluate(Row."Ref Id", '{11111111-2222-4333-8444-555555555555}');
        Row.Insert();
        T := '{00000000-0000-0000-0000-000000000000}';
        Row.SetFilter("Ref Id", '<>%1', T);
        CheckOne(Row);
    end;

    [Test]
    procedure FieldRefSetFilterGreaterCodeVar()
    var
        RR: RecordRef;
        F: FieldRef;
        C: Code[50];
    begin
        Seed();
        C := '{11111111-2222-4333-8444-555555555555}';
        RR.Open(Database::"Repro Guid Row");
        F := RR.Field(2);
        F.SetFilter('>%1', C);
        if RR.Count() <> 0 then
            Error('count %1', RR.Count());
    end;

    [Test]
    procedure FieldRefSetFilterNotEqualLabel()
    var
        RR: RecordRef;
        F: FieldRef;
    begin
        Seed();
        RR.Open(Database::"Repro Guid Row");
        F := RR.Field(2);
        F.SetFilter('<>%1', NullGuidLbl);
        if RR.Count() <> 1 then
            Error('count %1', RR.Count());
    end;

    [Test]
    procedure SetRangeHex32TextVar()
    var
        Row: Record "Repro Guid Row";
        T: Text;
    begin
        Seed();
        T := '11111111222243338444555555555555';
        Row.SetRange("Ref Id", T);
        CheckOne(Row);
    end;
}

codeunit 50876 "Repro Guid Refused Test"
{
    Subtype = Test;

    var
        NullGuidLbl: Label '{00000000-0000-0000-0000-000000000000}', Locked = true;

    local procedure Seed()
    var
        Row: Record "Repro Guid Row";
    begin
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Insert();
        Row."Entry No." := 2;
        Evaluate(Row."Ref Id", '{11111111-2222-4333-8444-555555555555}');
        Row.Insert();
    end;

    local procedure CheckOne(var Row: Record "Repro Guid Row")
    begin
        if Row.Count() <> 1 then
            Error('count %1, filter %2', Row.Count(), Row.GetFilter("Ref Id"));
    end;

    [Test]
    procedure SetFilterTwoTexts()
    var
        Row: Record "Repro Guid Row";
        A: Text;
        B: Text;
    begin
        Seed();
        A := '{00000000-0000-0000-0000-000000000000}';
        B := '{11111111-2222-4333-8444-555555555555}';
        Row.SetFilter("Ref Id", '%1|%2', A, B);
        if Row.Count() <> 2 then
            Error('count %1', Row.Count());
    end;

    [Test]
    procedure SetFilterVariantText()
    var
        Row: Record "Repro Guid Row";
        V: Variant;
    begin
        Seed();
        V := '{00000000-0000-0000-0000-000000000000}';
        Row.SetFilter("Ref Id", '<>%1', V);
        CheckOne(Row);
    end;

    [Test]
    procedure FilterGroup1SetFilterNotEqualText()
    var
        Row: Record "Repro Guid Row";
        T: Text;
    begin
        Seed();
        T := '{00000000-0000-0000-0000-000000000000}';
        Row.FilterGroup(1);
        Row.SetFilter("Ref Id", '<>%1', T);
        Row.FilterGroup(0);
        CheckOne(Row);
    end;

    [Test]
    procedure SetFilterOtherFilterText()
    var
        Row: Record "Repro Guid Row";
        T: Text;
    begin
        Seed();
        T := '{00000000-0000-0000-0000-000000000000}';
        Row.SetFilter("Ref Id", '<>%1&<>%1', T);
        CheckOne(Row);
    end;

    [Test]
    procedure SetFilterNotEqualPaddedText()
    var
        Row: Record "Repro Guid Row";
        T: Text;
    begin
        Seed();
        T := ' {00000000-0000-0000-0000-000000000000}';
        Row.SetFilter("Ref Id", '<>%1', T);
        CheckOne(Row);
    end;

    [Test]
    procedure SetFilterNotEqualOtherInvalidText()
    var
        Row: Record "Repro Guid Row";
        T: Text;
    begin
        Seed();
        T := '1A2B-3C';
        asserterror Row.SetFilter("Ref Id", '<>%1', T);
    end;

    [Test]
    procedure FieldRefSetFilterEqualLabel()
    var
        RR: RecordRef;
        F: FieldRef;
    begin
        Seed();
        RR.Open(Database::"Repro Guid Row");
        F := RR.Field(2);
        F.SetFilter('%1', NullGuidLbl);
        if RR.Count() <> 1 then
            Error('count %1', RR.Count());
    end;
}

codeunit 50877 "Repro Guid Unaffected Test"
{
    Subtype = Test;

    var
        NullGuidLbl: Label '{00000000-0000-0000-0000-000000000000}', Locked = true;

    local procedure Seed()
    var
        Row: Record "Repro Guid Row";
    begin
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Insert();
        Row."Entry No." := 2;
        Evaluate(Row."Ref Id", '{11111111-2222-4333-8444-555555555555}');
        Row.Insert();
    end;

    local procedure CheckOne(var Row: Record "Repro Guid Row")
    begin
        if Row.Count() <> 1 then
            Error('count %1, filter %2', Row.Count(), Row.GetFilter("Ref Id"));
    end;

    [Test]
    procedure SetRangeTextVarBraces()
    var
        Row: Record "Repro Guid Row";
        T: Text;
        C: Code[50];
        Gd: Guid;
    begin
        Seed();
        T := '{11111111-2222-4333-8444-555555555555}';
        Row.SetRange("Ref Id", T);
        CheckOne(Row);
    end;

    [Test]
    procedure SetRangeTextVarNoBraces()
    var
        Row: Record "Repro Guid Row";
        T: Text;
        C: Code[50];
        Gd: Guid;
    begin
        Seed();
        T := '11111111-2222-4333-8444-555555555555';
        Row.SetRange("Ref Id", T);
        CheckOne(Row);
    end;

    [Test]
    procedure ControlSetFilterNotEqualGuidVar()
    var
        Row: Record "Repro Guid Row";
        T: Text;
        C: Code[50];
        Gd: Guid;
    begin
        Seed();
        Evaluate(Gd, '{00000000-0000-0000-0000-000000000000}');
        Row.SetFilter("Ref Id", '<>%1', Gd);
        CheckOne(Row);
    end;

    [Test]
    procedure SetRangeVariantText()
    var
        Row: Record "Repro Guid Row";
        V: Variant;
    begin
        Seed();
        V := '{11111111-2222-4333-8444-555555555555}';
        asserterror Row.SetRange("Ref Id", V);
    end;

    [Test]
    procedure FieldRefSetFilterNotEqualFieldRefValue()
    var
        RR: RecordRef;
        RR2: RecordRef;
        F: FieldRef;
        F2: FieldRef;
    begin
        Seed();
        RR.Open(Database::"Repro Guid Row");
        F := RR.Field(2);
        RR2.Open(Database::"Repro Guid Row");
        F2 := RR2.Field(2);
        F.SetFilter('<>%1', F2.Value());
        if RR.Count() <> 1 then
            Error('count %1', RR.Count());
    end;

}

// Round 1 (corpus PR 2022, GuidFieldTextFilterMore.al): a temporary record, a Text or Code field and a function result as the
// source, FieldRef.Value() of a Text or Code field, 32 hexadecimal digits in lower case, and the shapes next to them that stay refused.
table 50871 "Repro Guid Src"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; T; Text[100]) { }
        field(3; C; Code[50]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50878 "Repro Guid More Test"
{
    Subtype = Test;

    local procedure Seed(var Row: Record "Repro Guid Row")
    begin
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Insert();
        Row."Entry No." := 2;
        Evaluate(Row."Ref Id", '{11111111-2222-4333-8444-555555555555}');
        Row.Insert();
    end;

    local procedure Expect(Actual: Integer; Wanted: Integer)
    begin
        if Actual <> Wanted then
            Error('count %1, wanted %2', Actual, Wanted);
    end;

    local procedure TheGuid(): Text
    begin
        exit('{11111111-2222-4333-8444-555555555555}');
    end;

    local procedure SrcWith(Guid: Text; var Src: Record "Repro Guid Src")
    begin
        Src.DeleteAll();
        Src.Id := 1;
        Src.T := CopyStr(Guid, 1, 100);
        Src.C := CopyStr(Guid, 1, 50);
        Src.Insert();
    end;

    [Test]
    procedure TemporarySetFilterEqualTextVar()
    var
        Row: Record "Repro Guid Row" temporary;
        T: Text;
    begin
        Seed(Row);
        T := TheGuid();
        Row.SetFilter("Ref Id", '%1', T);
        Expect(Row.Count(), 1);
    end;

    [Test]
    procedure TemporarySetFilterGreaterLabel()
    var
        Row: Record "Repro Guid Row" temporary;
        NullGuidLbl: Label '{00000000-0000-0000-0000-000000000000}', Locked = true;
    begin
        Seed(Row);
        Row.SetFilter("Ref Id", '>%1', NullGuidLbl);
        Expect(Row.Count(), 1);
    end;

    [Test]
    procedure TemporarySetRangeEmptyText()
    var
        Row: Record "Repro Guid Row" temporary;
        T: Text;
    begin
        Seed(Row);
        asserterror Row.SetRange("Ref Id", T);
        if GetLastErrorCode() <> 'InvalidGuidFormat' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure TemporaryFieldRefGetTableSetFilterNotEqual()
    var
        Row: Record "Repro Guid Row" temporary;
        RR: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Seed(Row);
        T := '{00000000-0000-0000-0000-000000000000}';
        RR.GetTable(Row);
        F := RR.Field(2);
        F.SetFilter('<>%1', T);
        Expect(RR.Count(), 1);
    end;

    [Test]
    procedure TemporaryFieldRefOpenSetFilterGreater()
    var
        Row: Record "Repro Guid Row" temporary;
        RR: RecordRef;
        F: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"Repro Guid Row", true);
        RR.Field(1).Value := 1;
        RR.Insert();
        C := '{00000000-0000-0000-0000-000000000000}';
        F := RR.Field(2);
        F.SetFilter('>%1', C);
        Expect(RR.Count(), 0);
    end;

    [Test]
    procedure SetFilterNotEqualTextField()
    var
        Row: Record "Repro Guid Row";
        Src: Record "Repro Guid Src";
    begin
        Seed(Row);
        SrcWith('{00000000-0000-0000-0000-000000000000}', Src);
        Row.SetFilter("Ref Id", '<>%1', Src.T);
        Expect(Row.Count(), 1);
    end;

    [Test]
    procedure SetFilterGreaterFunctionResult()
    var
        Row: Record "Repro Guid Row";
    begin
        Seed(Row);
        Row.SetFilter("Ref Id", '>%1', TheGuid());
        Expect(Row.Count(), 0);
    end;

    [Test]
    procedure SetFilterNotEqualHex32Lower()
    var
        Row: Record "Repro Guid Row";
        T: Text;
    begin
        Seed(Row);
        T := '11111111222243338444555555555555';
        Row.SetFilter("Ref Id", '<>%1', T);
        Expect(Row.Count(), 1);
    end;

    [Test]
    procedure SetFilterNotEqualFieldRefValueOfText()
    var
        Row: Record "Repro Guid Row";
        Src: Record "Repro Guid Src";
        RR: RecordRef;
    begin
        Seed(Row);
        SrcWith('{00000000-0000-0000-0000-000000000000}', Src);
        RR.GetTable(Src);
        Row.SetFilter("Ref Id", '<>%1', RR.Field(2).Value());
        Expect(Row.Count(), 1);
    end;

    [Test]
    procedure TemporarySetFilterEqualFieldRefValueOfText()
    var
        Row: Record "Repro Guid Row" temporary;
        Src: Record "Repro Guid Src";
        RR: RecordRef;
    begin
        Seed(Row);
        SrcWith(TheGuid(), Src);
        RR.GetTable(Src);
        Row.SetFilter("Ref Id", '%1', RR.Field(2).Value());
        Expect(Row.Count(), 1);
    end;

    [Test]
    procedure FieldRefSetFilterNotEqualFieldRefValueOfText()
    var
        Row: Record "Repro Guid Row";
        Src: Record "Repro Guid Src";
        RR: RecordRef;
        RRSrc: RecordRef;
        F: FieldRef;
    begin
        Seed(Row);
        SrcWith('{00000000-0000-0000-0000-000000000000}', Src);
        RRSrc.GetTable(Src);
        RR.Open(Database::"Repro Guid Row");
        F := RR.Field(2);
        F.SetFilter('<>%1', RRSrc.Field(2).Value());
        Expect(RR.Count(), 1);
    end;

    [Test]
    procedure FieldRefSetFilterGreaterFieldRefValueOfCode()
    var
        Row: Record "Repro Guid Row";
        Src: Record "Repro Guid Src";
        RR: RecordRef;
        RRSrc: RecordRef;
        F: FieldRef;
    begin
        Seed(Row);
        SrcWith(TheGuid(), Src);
        RRSrc.GetTable(Src);
        RR.Open(Database::"Repro Guid Row");
        F := RR.Field(2);
        F.SetFilter('>%1', RRSrc.Field(3).Value());
        Expect(RR.Count(), 0);
    end;

    [Test]
    procedure FieldRefSetFilterEqualFieldRefValueOfText()
    var
        Row: Record "Repro Guid Row";
        Src: Record "Repro Guid Src";
        RR: RecordRef;
        RRSrc: RecordRef;
        F: FieldRef;
    begin
        Seed(Row);
        SrcWith(TheGuid(), Src);
        RRSrc.GetTable(Src);
        RR.Open(Database::"Repro Guid Row");
        F := RR.Field(2);
        asserterror F.SetFilter('%1', RRSrc.Field(2).Value());
    end;

    [Test]
    procedure FilterGroup1SetFilterNotEqualFieldRefValueOfText()
    var
        Row: Record "Repro Guid Row";
        Src: Record "Repro Guid Src";
        RR: RecordRef;
    begin
        Seed(Row);
        SrcWith('{00000000-0000-0000-0000-000000000000}', Src);
        RR.GetTable(Src);
        Row.FilterGroup(1);
        asserterror Row.SetFilter("Ref Id", '<>%1', RR.Field(2).Value());
    end;
}

// Records no test of the refused shapes touches: a run that refuses a test marks the later tests that read the same table
// (ran-after-refused-step) on the main binary, so the shapes main answers and the head keeps live on tables of their own.
table 50872 "Repro Guid Clean Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Ref Id"; Guid) { }
        field(3; T; Text[100]) { }
        field(4; C; Code[50]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

codeunit 50879 "Repro Guid Clean Test"
{
    Subtype = Test;

    local procedure Seed(var Row: Record "Repro Guid Clean Row")
    begin
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Insert();
        Row."Entry No." := 2;
        Evaluate(Row."Ref Id", '{11111111-2222-4333-8444-555555555555}');
        Row.T := '{11111111-2222-4333-8444-555555555555}';
        Row.C := '{11111111-2222-4333-8444-555555555555}';
        Row.Insert();
    end;

    [Test]
    procedure SetRangeCodeField()
    var
        Row: Record "Repro Guid Clean Row";
        Src: Record "Repro Guid Clean Row";
    begin
        Seed(Row);
        Src.Get(2);
        Row.SetRange("Ref Id", Src.C);
        if Row.Count() <> 1 then
            Error('count %1', Row.Count());
    end;

    [Test]
    procedure SetRangeFieldRefValueOfCode()
    var
        Row: Record "Repro Guid Clean Row";
        RR: RecordRef;
    begin
        Seed(Row);
        RR.GetTable(Row);
        RR.Get(Row.RecordId);
        Row.SetRange("Ref Id", RR.Field(4).Value());
        if Row.Count() <> 1 then
            Error('count %1', Row.Count());
    end;

    [Test]
    procedure TemporarySetRangeCodeVar()
    var
        Row: Record "Repro Guid Clean Row" temporary;
        C: Code[50];
    begin
        Seed(Row);
        C := '{11111111-2222-4333-8444-555555555555}';
        Row.SetRange("Ref Id", C);
        if Row.Count() <> 1 then
            Error('count %1', Row.Count());
    end;
}
