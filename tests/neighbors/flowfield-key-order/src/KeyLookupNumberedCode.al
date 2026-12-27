table 75993 "LKN Num Setup"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Stamp; DateTime) { }
        field(3; AsVariant; Code[20]) { SqlDataType = Variant; }
        field(4; AsInteger; Code[20]) { SqlDataType = Integer; }
        field(5; Amount; Integer) { }
        field(6; Name; Code[20]) { }
    }
    keys { key(PK; "Code") { } }
}

table 75994 "LKN Num Line"
{
    fields
    {
        field(1; "No."; Code[20]) { SqlDataType = Variant; }
        field(2; "Setup Code"; Code[10]) { }
        field(3; Num; Code[20]) { SqlDataType = Integer; }
        field(10; Due; DateTime) { FieldClass = FlowField; CalcFormula = lookup("LKN Num Setup".Stamp where("Code" = field("Setup Code"))); }
        field(11; FromVariant; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("LKN Num Setup".AsVariant where("Code" = field("Setup Code"))); }
        field(12; FromInteger; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("LKN Num Setup".AsInteger where("Code" = field("Setup Code"))); }
        field(13; Total; Integer) { FieldClass = FlowField; CalcFormula = sum("LKN Num Setup".Amount where("Code" = field("Setup Code"))); }
    }
    keys { key(PK; "No.") { } }
}

codeunit 75995 "LKN Num Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Initialize(No1: Code[20]; No2: Code[20]; Num1: Code[20]; Num2: Code[20])
    var
        L: Record "LKN Num Line";
    begin
        L.DeleteAll();
        L."No." := No1;
        L.Num := Num1;
        L.Insert();
        L."No." := No2;
        L.Num := Num2;
        L.Insert();
        Commit();
    end;

    local procedure Nos(var L: Record "LKN Num Line") Result: Text
    begin
        if L.FindSet() then
            repeat
                Result += L."No." + ' ';
            until L.Next() = 0;
    end;

    // A sum key is not in the assumption: its ties keep the plain order. First, so that main runs it clean.
    [Test]
    procedure SumKeyTies_KeepThePlainOrder()
    var
        L: Record "LKN Num Line";
    begin
        Initialize('A_1', 'AB', '1', '2');
        L.SetCurrentKey(Total);
        if Nos(L) <> 'AB A_1 ' then
            Error('order %1', Nos(L));
    end;

    // A Variant stored primary key behind a DateTime lookup orders by number.
    [Test]
    procedure VariantPrimaryKeyBehindALookup_OrdersByNumber()
    var
        L: Record "LKN Num Line";
    begin
        Initialize('10', '9', '1', '2');
        L.SetCurrentKey(Due);
        if Nos(L) <> '9 10 ' then
            Error('order %1', Nos(L));
    end;

    [Test]
    procedure IntegerFieldBeforeALookup_OrdersByNumber()
    var
        L: Record "LKN Num Line";
    begin
        Initialize('A', 'B', '10', '9');
        L.SetCurrentKey(Num, Due);
        if Nos(L) <> 'B A ' then
            Error('order %1', Nos(L));
    end;

    [Test]
    procedure LookupKey_ThroughSetTable_Walks()
    var
        L: Record "LKN Num Line";
        L2: Record "LKN Num Line";
        Ref: RecordRef;
    begin
        Initialize('10', '9', '1', '2');
        L.SetCurrentKey(Due);
        Ref.GetTable(L);
        Ref.SetTable(L2);
        if Nos(L2) <> '9 10 ' then
            Error('order %1', Nos(L2));
    end;

    // From here on every test is one the head refuses.
    [Test]
    procedure LookupKey_ThroughSetTable_DeleteNotRun()
    var
        L: Record "LKN Num Line";
        L2: Record "LKN Num Line";
        Ref: RecordRef;
    begin
        Initialize('10', '9', '1', '2');
        L.SetCurrentKey(Due);
        Ref.GetTable(L);
        Ref.SetTable(L2);
        L2.FindFirst();
        L2.Delete(true);
    end;

    [Test]
    procedure LookupOfAVariantCode_StaysNotRun()
    var
        L: Record "LKN Num Line";
    begin
        Initialize('A', 'B', '1', '2');
        L.SetCurrentKey(FromVariant);
        L.FindFirst();
    end;

    [Test]
    procedure LookupOfAnIntegerCodeLater_StaysNotRun()
    var
        L: Record "LKN Num Line";
    begin
        Initialize('A', 'B', '1', '2');
        L.SetCurrentKey(Due, FromInteger);
        L.FindFirst();
    end;
}
