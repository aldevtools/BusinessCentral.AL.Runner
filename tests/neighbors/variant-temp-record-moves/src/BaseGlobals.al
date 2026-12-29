// A Variant that is a protected variable of a base object, read or set in an extension; a ternary with one arm that is no
// Variant. The observation is the error text (rows each holder shows).
table 50140 "VBG Line"
{
    fields { field(1; "Entry No."; Integer) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

table 50141 "VBG Holder"
{
    fields { field(1; "Entry No."; Integer) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }

    protected var
        TG: Variant;

    procedure SetIt(P: Variant)
    begin
        TG := P;
    end;
}

tableextension 50140 "VBG Holder Ext" extends "VBG Holder"
{
    procedure ReadBase(): Integer
    var
        V: Variant;
        Tools: Codeunit "VBG Tools";
    begin
        V := TG;
        exit(Tools.Rows(V));
    end;

    procedure ReadOther(var Other: Record "VBG Holder"): Integer
    var
        V: Variant;
        Tools: Codeunit "VBG Tools";
    begin
        V := Other.TG;
        exit(Tools.Rows(V));
    end;
}

page 50140 "VBG Card"
{
    PageType = Card;

    protected var
        PG: Variant;
        PA: array[2] of Variant;

    procedure SetIt(P: Variant)
    begin
        PG := P;
        PA[2] := P;
    end;

    procedure SetAssigned()
    var
        TempLine: Record "VBG Line" temporary;
    begin
        TempLine.Insert();
        PG := TempLine;
    end;

    procedure BaseRows(): Integer
    var
        Tools: Codeunit "VBG Tools";
    begin
        exit(Tools.Rows(PG));
    end;
}

pageextension 50140 "VBG Card Ext" extends "VBG Card"
{
    protected var
        EG: Variant;

    procedure ReadBase(): Integer
    var
        V: Variant;
        Tools: Codeunit "VBG Tools";
    begin
        V := PG;
        exit(Tools.Rows(V));
    end;

    procedure ReadBaseElement(): Integer
    var
        V: Variant;
        Tools: Codeunit "VBG Tools";
    begin
        V := PA[2];
        exit(Tools.Rows(V));
    end;

    procedure ReadBaseThenInsert(): Text
    var
        V: Variant;
        Tools: Codeunit "VBG Tools";
    begin
        V := PG;
        Tools.InsertInto(V, 77);
        exit(StrSubstNo('V=%1 base=%2', Tools.Rows(V), BaseRows()));
    end;

    procedure WriteBase(P: Variant): Integer
    begin
        PG := P;
        exit(BaseRows());
    end;

    procedure ResultOfBase(): Variant
    begin
        exit(PG);
    end;

    procedure ByValueOfBase(): Integer
    var
        Tools: Codeunit "VBG Tools";
    begin
        exit(Tools.Rows(PG));
    end;

    procedure SetExt(P: Variant)
    begin
        EG := P;
    end;
}

pageextension 50141 "VBG Card Second Ext" extends "VBG Card"
{
    procedure ReadOtherExtension(): Integer
    var
        V: Variant;
        Tools: Codeunit "VBG Tools";
    begin
        V := EG;
        exit(Tools.Rows(V));
    end;
}

codeunit 50147 "VBG Tools"
{
    procedure Rows(P: Variant): Integer
    var
        Ref: RecordRef;
    begin
        Ref.GetTable(P);
        exit(Ref.Count());
    end;

    procedure InsertInto(P: Variant; EntryNo: Integer)
    var
        Ref: RecordRef;
        Fld: FieldRef;
    begin
        Ref.GetTable(P);
        Ref.Init();
        Fld := Ref.Field(1);
        Fld.Value := EntryNo;
        Ref.Insert();
    end;

    procedure Fill(var TempLine: Record "VBG Line" temporary; HowMany: Integer)
    var
        i: Integer;
    begin
        for i := 1 to HowMany do begin
            TempLine."Entry No." := i;
            TempLine.Insert();
        end;
    end;
}

codeunit 50148 "VBG Tests"
{
    Subtype = Test;

    var
        Tools: Codeunit "VBG Tools";

    [Test]
    procedure B01_PageGlobalReadInExtension()
    var
        TempLine: Record "VBG Line" temporary;
        Card: Page "VBG Card";
    begin
        Tools.Fill(TempLine, 3);
        Card.SetIt(TempLine);
        Error('rows=%1', Card.ReadBase());
    end;

    [Test]
    procedure B02_PageElementReadInExtension()
    var
        TempLine: Record "VBG Line" temporary;
        Card: Page "VBG Card";
    begin
        Tools.Fill(TempLine, 3);
        Card.SetIt(TempLine);
        Error('rows=%1', Card.ReadBaseElement());
    end;

    [Test]
    procedure B03_PageGlobalReadThenInsert()
    var
        TempLine: Record "VBG Line" temporary;
        Card: Page "VBG Card";
    begin
        Tools.Fill(TempLine, 3);
        Card.SetIt(TempLine);
        Error('%1 tmp=%2', Card.ReadBaseThenInsert(), TempLine.Count());
    end;

    [Test]
    procedure B04_PageGlobalSetInExtension()
    var
        TempLine: Record "VBG Line" temporary;
        Card: Page "VBG Card";
    begin
        Tools.Fill(TempLine, 3);
        Error('rows=%1', Card.WriteBase(TempLine));
    end;

    [Test]
    procedure B05_PageGlobalResultOfExtension()
    var
        TempLine: Record "VBG Line" temporary;
        Card: Page "VBG Card";
        V: Variant;
    begin
        Tools.Fill(TempLine, 3);
        Card.SetIt(TempLine);
        V := Card.ResultOfBase();
        Error('rows=%1', Tools.Rows(V));
    end;

    [Test]
    procedure B06_PageGlobalByValueInExtension()
    var
        TempLine: Record "VBG Line" temporary;
        Card: Page "VBG Card";
    begin
        Tools.Fill(TempLine, 3);
        Card.SetIt(TempLine);
        Error('rows=%1', Card.ByValueOfBase());
    end;

    [Test]
    procedure B07_AssignedPageGlobalReadInExtension()
    var
        Card: Page "VBG Card";
    begin
        Card.SetAssigned();
        Error('%1', Card.ReadBaseThenInsert());
    end;

    [Test]
    procedure B08_TableGlobalReadInExtension()
    var
        TempLine: Record "VBG Line" temporary;
        Holder: Record "VBG Holder";
    begin
        Tools.Fill(TempLine, 3);
        Holder.SetIt(TempLine);
        Error('rows=%1', Holder.ReadBase());
    end;

    [Test]
    procedure B09_OtherExtensionGlobalRead()
    var
        TempLine: Record "VBG Line" temporary;
        Card: Page "VBG Card";
    begin
        Tools.Fill(TempLine, 3);
        Card.SetExt(TempLine);
        Error('rows=%1', Card.ReadOtherExtension());
    end;

    [Test]
    procedure B10_TableGlobalOfOtherRecordRead()
    var
        TempLine: Record "VBG Line" temporary;
        Holder: Record "VBG Holder";
        Other: Record "VBG Holder";
    begin
        Tools.Fill(TempLine, 3);
        Other.SetIt(TempLine);
        Error('rows=%1', Holder.ReadOther(Other));
    end;

    [Test]
    procedure T05_TernaryOfTwoRecords()
    var
        TempA: Record "VBG Line" temporary;
        TempB: Record "VBG Line" temporary;
        V: Variant;
    begin
        Tools.Fill(TempA, 3);
        V := TempA.IsTemporary() ? TempA : TempB;
        Error('V=%1 A=%2', Tools.Rows(V), TempA.Count());
    end;

    [Test]
    procedure T06_TernaryRecordParameterOverAssigned()
    var
        TempLine: Record "VBG Line" temporary;
        V: Variant;
    begin
        V := TempLine;
        Error('%1 V=%2', RecordParameterInTernary(V), Tools.Rows(V));
    end;

    local procedure RecordParameterInTernary(var TempLine: Record "VBG Line" temporary): Text
    var
        W: Variant;
        X: Variant;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        W := 5;
        X := TempLine.IsTemporary() ? TempLine : W;
        exit(StrSubstNo('rec=%1 X=%2', TempLine.Count(), Tools.Rows(X)));
    end;

    [Test]
    procedure T01_TernaryConstantArmNotTaken()
    var
        TempLine: Record "VBG Line" temporary;
    begin
        Tools.Fill(TempLine, 3);
        Error('%1', TernaryConstant(TempLine, true));
    end;

    [Test]
    procedure T02_TernaryRecordArmNotTaken()
    var
        TempLine: Record "VBG Line" temporary;
    begin
        Tools.Fill(TempLine, 3);
        Error('%1', TernaryRecord(TempLine, true));
    end;

    [Test]
    procedure T03_TernaryRecordArmTaken()
    var
        TempLine: Record "VBG Line" temporary;
    begin
        Tools.Fill(TempLine, 3);
        Error('%1', TernaryRecord(TempLine, false));
    end;

    [Test]
    procedure T04_TernaryConstantArmFromAssigned()
    var
        TempLine: Record "VBG Line" temporary;
        W: Variant;
        V: Variant;
    begin
        W := TempLine;
        Tools.InsertInto(W, 1);
        V := W.IsRecord() ? W : 5;
        Error('W=%1 V=%2', Tools.Rows(W), Tools.Rows(V));
    end;

    local procedure TernaryConstant(P: Variant; Take: Boolean): Text
    var
        V: Variant;
    begin
        V := Take ? P : 5;
        Tools.InsertInto(V, 77);
        exit(StrSubstNo('V=%1 P=%2', Tools.Rows(V), Tools.Rows(P)));
    end;

    local procedure TernaryRecord(P: Variant; Take: Boolean): Text
    var
        TempOwn: Record "VBG Line" temporary;
        V: Variant;
    begin
        TempOwn."Entry No." := 1;
        TempOwn.Insert();
        V := Take ? P : TempOwn;
        Tools.InsertInto(V, 77);
        exit(StrSubstNo('V=%1 P=%2 own=%3', Tools.Rows(V), Tools.Rows(P), TempOwn.Count()));
    end;
}
