table 50150 "NB SR Int Code Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Cod; Code[20]) { }
        field(3; Cod3; Code[3]) { }
        field(4; Txt; Text[20]) { }
        field(5; Num; Integer) { }
        field(6; FF; Code[20]) { FieldClass = FlowFilter; }
        field(7; G; Guid) { }
        field(8; Cod50; Code[50]) { }
        field(9; Dec; Decimal) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50151 "NB SR Int Code Tests"
{
    Subtype = Test;

    local procedure Seed(): RecordRef
    var
        Row: Record "NB SR Int Code Row";
        Src: RecordRef;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Num := 5;
        Row.Insert();
        Src.Open(Database::"NB SR Int Code Row");
        Src.FindFirst();
        exit(Src);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('filter %1, expected %2', Got, Want);
    end;

    local procedure CheckLengthError()
    begin
        Check(GetLastErrorText(), 'The length of the string is 5, but it must be less than or equal to 3 characters. Value: 12345');
        Check(GetLastErrorCode(), 'StringLengthExceeded');
    end;

    [Test]
    procedure Pinned_RecSetRangeVariant()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; V := I; Rec.SetRange(Cod, V);
        Check(Rec.GetFilter(Cod), '5');
    end;

    [Test]
    procedure RecSetRangeTwoVariants()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; V2: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; V := I; I := 12; V2 := I; Rec.SetRange(Cod, V, V2);
        Check(Rec.GetFilter(Cod), '5..12');
    end;

    [Test]
    procedure RecSetFilterPct1()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; V := I; Rec.SetFilter(Cod, '%1', V);
        Check(Rec.GetFilter(Cod), '5');
    end;

    [Test]
    procedure RecSetFilterRange()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; V2: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; V := I; I := 12; V2 := I; Rec.SetFilter(Cod, '%1..%2', V, V2);
        Check(Rec.GetFilter(Cod), '5..12');
    end;

    [Test]
    procedure RecSetFilterNotEqual()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; V := I; Rec.SetFilter(Cod, '<>%1', V);
        Check(Rec.GetFilter(Cod), '<>5');
    end;

    [Test]
    procedure RefSetFilterNotEqual()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; RR.Field(2).SetFilter('<>%1', I);
        Check(RR.Field(2).GetFilter(), '<>5');
    end;

    [Test]
    procedure RefSetFilterOr()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        I: Integer; I2: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; I2 := 12; RR.Field(2).SetFilter('%1|%2', I, I2);
        Check(RR.Field(2).GetFilter(), '5|12');
    end;

    [Test]
    procedure RecBigInteger()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; B: BigInteger;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        B := 123456789L; V := B; Rec.SetRange(Cod, V);
        Check(Rec.GetFilter(Cod), '123456789');
    end;

    [Test]
    procedure RefBigInteger()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        
    begin
        RR.Open(Database::"NB SR Int Code Row");
        RR.Field(2).SetRange(123456789L);
        Check(RR.Field(2).GetFilter(), '123456789');
    end;

    [Test]
    procedure RecFieldRefValue()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        
    begin
        RR.Open(Database::"NB SR Int Code Row");
        Src := Seed(); Rec.SetRange(Cod, Src.Field(5).Value());
        Check(Rec.GetFilter(Cod), '5');
    end;

    [Test]
    procedure RefFieldRefValue()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        
    begin
        RR.Open(Database::"NB SR Int Code Row");
        Src := Seed(); RR.Field(2).SetRange(Src.Field(5).Value());
        Check(RR.Field(2).GetFilter(), '5');
    end;

    [Test]
    procedure RecCode3Longer()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 12345; V := I;
        asserterror Rec.SetRange(Cod3, V);
        CheckLengthError();
    end;

    [Test]
    procedure RefCode3Longer()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 12345;
        asserterror RR.Field(3).SetRange(I);
        CheckLengthError();
    end;

    [Test]
    procedure RecFilterGroup2()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; V := I; Rec.FilterGroup(2); Rec.SetRange(Cod, V);
        Check(Rec.GetFilter(Cod), '5');
    end;

    [Test]
    procedure RecTextFieldSetFilter()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; V := I; Rec.SetFilter(Txt, '%1', V);
        Check(Rec.GetFilter(Txt), '5');
    end;

    [Test]
    procedure RecFlowFilter()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; V := I; Rec.SetRange(FF, V);
        Check(Rec.GetFilter(FF), '5');
    end;

    [Test]
    procedure RecSetFilterOr()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; V2: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; V := I; I := 12; V2 := I; Rec.SetFilter(Cod, '%1|%2', V, V2);
        Check(Rec.GetFilter(Cod), '5|12');
    end;

    [Test]
    procedure RefVariantSetFilterNotEqual()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; V := I; RR.Field(2).SetFilter('<>%1', V);
        Check(RR.Field(2).GetFilter(), '<>5');
    end;

    [Test]
    procedure RecBigIntegerPastMeasured()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; B: BigInteger;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        B := 123456790L; V := B; Rec.SetRange(Cod, V);
        Check(Rec.GetFilter(Cod), '123456790');
    end;

    [Test]
    procedure RefBigIntegerIntoText()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        
    begin
        RR.Open(Database::"NB SR Int Code Row");
        RR.Field(4).SetRange(123456789L);
        Check(RR.Field(4).GetFilter(), '123456789');
    end;

    [Test]
    procedure RecCode3LongerSetFilter()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 12345; V := I;
        asserterror Rec.SetFilter(Cod3, '%1', V);
        CheckLengthError();
    end;

    [Test]
    procedure RecVariantAndFieldRefValue()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        Src := Seed(); I := 1; V := I; Rec.SetRange(Cod, V, Src.Field(5).Value());
        Check(Rec.GetFilter(Cod), '1..5');
    end;

    [Test]
    procedure RecCodeVariantSetFilter()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; C: Code[20];
    begin
        RR.Open(Database::"NB SR Int Code Row");
        C := 'ABC'; V := C; Rec.SetFilter(Cod, '%1', V);
        Check(Rec.GetFilter(Cod), 'ABC');
    end;

    [Test]
    procedure RecTemporary()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; V := I; TempRec.SetRange(Cod, V);
        Check(TempRec.GetFilter(Cod), '5');
    end;

    [Test]
    procedure RefTemporary()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        TempRR.GetTable(TempRec); I := 5; TempRR.Field(2).SetRange(I);
        Check(TempRR.Field(2).GetFilter(), '5');
    end;

    [Test]
    procedure RecTemporarySetFilter()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; V := I; TempRec.SetFilter(Cod, '%1', V);
        Check(TempRec.GetFilter(Cod), '5');
    end;

    [Test]
    procedure RecGuidCodeFromFieldRefValue()
    var
        Rec: Record "NB SR Int Code Row";
        Row: Record "NB SR Int Code Row";
        Src: RecordRef;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Cod50 := '1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9';
        Row.Insert();
        Src.Open(Database::"NB SR Int Code Row");
        Src.FindFirst();
        Rec.SetRange(G, Src.Field(8).Value());
        Check(Rec.GetFilter(G), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
    end;

    [Test]
    procedure RecBigIntegerSetFilterPct1()
    var
        Rec: Record "NB SR Int Code Row";
        Row: Record "NB SR Int Code Row";
        RR: RecordRef;
        Src: RecordRef;
        V: Variant; B: BigInteger;
    begin
        B := 5L; V := B;
        Rec.SetFilter(Cod, '%1', V);
        Check(Rec.GetFilter(Cod), '5');
    end;

    [Test]
    procedure RecDecimalFromFieldRefValue()
    var
        Rec: Record "NB SR Int Code Row";
        Row: Record "NB SR Int Code Row";
        RR: RecordRef;
        Src: RecordRef;
        
    begin
        Row.DeleteAll();
        Row.Id := 1; Row.Dec := 1.25; Row.Insert();
        Src.Open(Database::"NB SR Int Code Row");
        Src.FindFirst();
        Rec.SetRange(Cod, Src.Field(9).Value());
        Check(Rec.GetFilter(Cod), '1.25');
    end;

    [Test]
    procedure RefOpenTemporary()
    var
        Rec: Record "NB SR Int Code Row";
        Row: Record "NB SR Int Code Row";
        RR: RecordRef;
        Src: RecordRef;
        I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row", true);
        I := 5;
        RR.Field(2).SetRange(I);
        Check(RR.Field(2).GetFilter(), '5');
    end;

    [Test]
    procedure RefBigIntegerLargeSetFilterPct1()
    var
        Rec: Record "NB SR Int Code Row";
        Row: Record "NB SR Int Code Row";
        RR: RecordRef;
        Src: RecordRef;
        B: BigInteger;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        B := 123456789L;
        RR.Field(2).SetFilter('%1', B);
        Check(RR.Field(2).GetFilter(), '123456789');
    end;

    [Test]
    procedure RecFilterGroup3()
    var
        Rec: Record "NB SR Int Code Row";
        RR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        I := 5; V := I;
        Rec.FilterGroup(3);
        Rec.SetRange(Cod, V);
        Check(Rec.GetFilter(Cod), '5');
    end;

    [Test]
    procedure RecDecimalSetFilterPct1()
    var
        Rec: Record "NB SR Int Code Row";
        RR: RecordRef;
        Src: RecordRef;
        V: Variant; D: Decimal;
    begin
        D := 1.25; V := D;
        Rec.SetFilter(Cod, '%1', V);
        Check(Rec.GetFilter(Cod), '1.25');
    end;

    [Test]
    procedure RefRangeVariantFieldRefValue()
    var
        Rec: Record "NB SR Int Code Row";
        RR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        Src := Seed();
        RR.Open(Database::"NB SR Int Code Row");
        I := 1; V := I;
        RR.Field(2).SetRange(V, Src.Field(5).Value());
        Check(RR.Field(2).GetFilter(), '1..5');
    end;

    [Test]
    procedure RecTextSetFilterNotEqual()
    var
        Rec: Record "NB SR Int Code Row";
        RR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        I := 5; V := I;
        Rec.SetFilter(Txt, '<>%1', V);
        Check(Rec.GetFilter(Txt), '<>5');
    end;

    [Test]
    procedure RecBigIntegerPastSetFilterPct1()
    var
        Rec: Record "NB SR Int Code Row";
        RR: RecordRef;
        Src: RecordRef;
        V: Variant; B: BigInteger;
    begin
        B := 123456791L; V := B;
        Rec.SetFilter(Cod, '%1', V);
        Check(Rec.GetFilter(Cod), '123456791');
    end;

    [Test]
    procedure RecBigIntegerOneMillion()
    var
        Rec: Record "NB SR Int Code Row";
        V: Variant;
        B: BigInteger;
    begin
        B := 1000000L;
        V := B;
        Rec.SetRange(Cod, V);
        Check(Rec.GetFilter(Cod), '1000000');
    end;
}

// Filter group 1 is the global group: a filter set there reaches the later tests of the same codeunit, so this shape has
// a codeunit of its own.
codeunit 50152 "NB SR Int Code Group1 1"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('filter %1, expected %2', Got, Want);
    end;

    [Test]
    procedure RecFilterGroup1()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        V: Variant; I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; V := I; Rec.FilterGroup(1); Rec.SetRange(Cod, V);
        Check(Rec.GetFilter(Cod), '5');
    end;
}

// Filter group 1 is the global group: a filter set there reaches the later tests of the same codeunit, so this shape has
// a codeunit of its own.
codeunit 50153 "NB SR Int Code Group1 2"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('filter %1, expected %2', Got, Want);
    end;

    [Test]
    procedure RefFilterGroup1()
    var
        Rec: Record "NB SR Int Code Row";
        TempRec: Record "NB SR Int Code Row" temporary;
        RR: RecordRef;
        TempRR: RecordRef;
        Src: RecordRef;
        I: Integer;
    begin
        RR.Open(Database::"NB SR Int Code Row");
        I := 5; RR.FilterGroup(1); RR.Field(2).SetRange(I);
        Check(RR.Field(2).GetFilter(), '5');
    end;
}
