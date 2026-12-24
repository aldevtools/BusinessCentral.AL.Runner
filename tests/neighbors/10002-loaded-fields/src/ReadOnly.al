codeunit 50131 "OVN R3 Helpers"
{
    procedure NoWriteText(var T: Text[50]) begin end;
    procedure ReadText(var T: Text[50]) var S: Text; begin if T.Contains('x') then; S := T.ToUpper(); end;
    procedure ReadEnum(var K: Enum "OVN R3 Kind") var N: Integer; begin N := K.AsInteger(); end;
    procedure EvalFail(var D: Decimal) begin if Evaluate(D, 'abc') then; end;
    procedure ReadDec(var D: Decimal) var S: Text; begin S := D.ToText(); end;
    procedure ReadRecId(var R: RecordId) var N: Integer; begin N := R.TableNo(); end;
}

table 50130 "OVN R3 Item"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Description"; Text[50]) { }
        field(3; "Tag"; Code[20]) { }
        field(4; "Amount"; Decimal) { }
        field(5; "Cnt"; Integer) { }
        field(6; "Data"; Blob) { }
        field(7; "Kind"; Enum "OVN R3 Kind") { }
        field(8; "Pic"; Media) { }
        field(9; "Pics"; MediaSet) { }
        field(10; "Rid"; RecordId) { }
        field(11; "D"; Date) { }
        field(12; "Tm"; Time) { }
        field(13; "Dt"; DateTime) { }
        field(14; "Flag"; Boolean) { }
        field(15; "Gd"; Guid) { }
    }
    keys { key(PK; "No.") { } }
}

enum 50130 "OVN R3 Kind"
{
    value(0; A) { }
    value(1; B) { }
}

codeunit 50132 "OVN R3 Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Item: Record "OVN R3 Item";
    begin
        Item.DeleteAll();
        Item."No." := 'A';
        Item.Insert();
    end;

    local procedure Expect(var Item: Record "OVN R3 Item"; Loaded: Boolean)
    begin
        if Item.AreFieldsLoaded(Item."No.") <> Loaded then
            Error('AreFieldsLoaded: expected %1', Loaded);
    end;

    local procedure ActNone(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        
    end;

    // These answer on main as on head. They run first: after a test main refuses, main flags them.
    [Test]
    procedure BlobHasValue_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        if Item.Data.HasValue() then;
        Expect(Item, true);
    end;

    [Test]
    procedure BlobLength_NF()
    var
        Item: Record "OVN R3 Item";
        N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        N := Item.Data.Length();
        Expect(Item, true);
    end;

    [Test]
    procedure BlobInStr_NF()
    var
        Item: Record "OVN R3 Item";
        IStr: InStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Data.CreateInStream(IStr);
        Expect(Item, true);
    end;

    [Test]
    procedure BlobOutNoWrite_NF()
    var
        Item: Record "OVN R3 Item";
        OStr: OutStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Data.CreateOutStream(OStr);
        Expect(Item, true);
    end;

    [Test]
    procedure BlobOutWrite_NF()
    var
        Item: Record "OVN R3 Item";
        OStr: OutStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Data.CreateOutStream(OStr); OStr.WriteText('abc');
        Expect(Item, true);
    end;

    [Test]
    procedure EnumNames_FC()
    var
        Item: Record "OVN R3 Item";
        L: List of [Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        L := Item.Kind.Names();
        Expect(Item, false);
    end;

    [Test]
    procedure EnumNames_NF()
    var
        Item: Record "OVN R3 Item";
        L: List of [Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        L := Item.Kind.Names();
        Expect(Item, false);
    end;

    [Test]
    procedure EnumNames_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActEnumNames(Item);
        Expect(Item, false);
    end;

    [Test]
    procedure EnumOrdinals_FC()
    var
        Item: Record "OVN R3 Item";
        L: List of [Integer]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        L := Item.Kind.Ordinals();
        Expect(Item, false);
    end;

    [Test]
    procedure EnumOrdinals_NF()
    var
        Item: Record "OVN R3 Item";
        L: List of [Integer]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        L := Item.Kind.Ordinals();
        Expect(Item, false);
    end;

    [Test]
    procedure EnumOrdinals_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActEnumOrdinals(Item);
        Expect(Item, false);
    end;

    [Test]
    procedure MediaImport_NF()
    var
        Item: Record "OVN R3 Item";
        Src: Record "OVN R3 Item" temporary; OStr: OutStream; IStr: InStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pic.ImportStream(IStr, 'x', 'text/plain');
        Expect(Item, true);
    end;

    [Test]
    procedure MediaSetImport_NF()
    var
        Item: Record "OVN R3 Item";
        Src: Record "OVN R3 Item" temporary; OStr: OutStream; IStr: InStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pics.ImportStream(IStr, 'x', 'text/plain');
        Expect(Item, true);
    end;

    [Test]
    procedure PlainArgs_FC()
    var
        Item: Record "OVN R3 Item";
        T: Text; N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        N := StrLen(Item.Description); T := CopyStr(Item.Description, 1, 3); T := Format(Item.Amount); T := UpperCase(Item.Tag); T := StrSubstNo(Item.Description, Item.Amount);
        Expect(Item, false);
    end;

    [Test]
    procedure PlainArgs_NF()
    var
        Item: Record "OVN R3 Item";
        T: Text; N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        N := StrLen(Item.Description); T := CopyStr(Item.Description, 1, 3); T := Format(Item.Amount); T := UpperCase(Item.Tag); T := StrSubstNo(Item.Description, Item.Amount);
        Expect(Item, false);
    end;

    [Test]
    procedure PlainArgs_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActPlainArgs(Item);
        Expect(Item, false);
    end;

    [Test]
    procedure EvalSame_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        if Evaluate(Item.Amount, '0') then;
        Expect(Item, true);
    end;

    [Test]
    procedure EvalOther_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        if Evaluate(Item.Amount, '5') then;
        Expect(Item, true);
    end;

    [Test]
    procedure EvalTextSame_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        if Evaluate(Item.Description, '') then;
        Expect(Item, true);
    end;

    [Test]
    procedure ClearSame_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Clear(Item.Amount);
        Expect(Item, true);
    end;

    [Test]
    procedure ClearBlob_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Clear(Item.Data);
        Expect(Item, true);
    end;

    [Test]
    procedure ListGetOk_NF()
    var
        Item: Record "OVN R3 Item";
        L: List of [Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        L.Add(''); if L.Get(1, Item.Description) then;
        Expect(Item, true);
    end;

    [Test]
    procedure DictGetOk_NF()
    var
        Item: Record "OVN R3 Item";
        Di: Dictionary of [Integer, Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Di.Add(1, ''); if Di.Get(1, Item.Description) then;
        Expect(Item, true);
    end;

    [Test]
    procedure None_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Expect(Item, false);
    end;

    [Test]
    procedure None_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Expect(Item, false);
    end;

    [Test]
    procedure None_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActNone(Item);
        Expect(Item, false);
    end;

    local procedure ActTxtContains(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        if Item.Description.Contains('x') then;
    end;

    [Test]
    procedure TxtContains_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        if Item.Description.Contains('x') then;
        Expect(Item, false);
    end;

    [Test]
    procedure TxtContains_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        if Item.Description.Contains('x') then;
        Expect(Item, false);
    end;

    [Test]
    procedure TxtContains_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActTxtContains(Item);
        Expect(Item, false);
    end;

    local procedure ActTxtToUpper(var Item: Record "OVN R3 Item")
    var T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        T := Item.Description.ToUpper();
    end;

    [Test]
    procedure TxtToUpper_FC()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        T := Item.Description.ToUpper();
        Expect(Item, false);
    end;

    [Test]
    procedure TxtToUpper_NF()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        T := Item.Description.ToUpper();
        Expect(Item, false);
    end;

    [Test]
    procedure TxtToUpper_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActTxtToUpper(Item);
        Expect(Item, false);
    end;

    local procedure ActTxtPadRight(var Item: Record "OVN R3 Item")
    var T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        T := Item.Description.PadRight(5);
    end;

    [Test]
    procedure TxtPadRight_FC()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        T := Item.Description.PadRight(5);
        Expect(Item, false);
    end;

    [Test]
    procedure TxtPadRight_NF()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        T := Item.Description.PadRight(5);
        Expect(Item, false);
    end;

    [Test]
    procedure TxtPadRight_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActTxtPadRight(Item);
        Expect(Item, false);
    end;

    local procedure ActTxtSplit(var Item: Record "OVN R3 Item")
    var L: List of [Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        L := Item.Description.Split(',');
    end;

    [Test]
    procedure TxtSplit_FC()
    var
        Item: Record "OVN R3 Item";
        L: List of [Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        L := Item.Description.Split(',');
        Expect(Item, false);
    end;

    [Test]
    procedure TxtSplit_NF()
    var
        Item: Record "OVN R3 Item";
        L: List of [Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        L := Item.Description.Split(',');
        Expect(Item, false);
    end;

    [Test]
    procedure TxtSplit_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActTxtSplit(Item);
        Expect(Item, false);
    end;

    local procedure ActBlobHasValue(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        if Item.Data.HasValue() then;
    end;

    [Test]
    procedure BlobHasValue_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        if Item.Data.HasValue() then;
        Expect(Item, true);
    end;

    [Test]
    procedure BlobHasValue_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActBlobHasValue(Item);
        Expect(Item, true);
    end;

    local procedure ActBlobLength(var Item: Record "OVN R3 Item")
    var N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        N := Item.Data.Length();
    end;

    [Test]
    procedure BlobLength_FC()
    var
        Item: Record "OVN R3 Item";
        N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        N := Item.Data.Length();
        Expect(Item, true);
    end;

    [Test]
    procedure BlobLength_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActBlobLength(Item);
        Expect(Item, true);
    end;

    local procedure ActBlobInStr(var Item: Record "OVN R3 Item")
    var IStr: InStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Item.Data.CreateInStream(IStr);
    end;

    [Test]
    procedure BlobInStr_FC()
    var
        Item: Record "OVN R3 Item";
        IStr: InStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.Data.CreateInStream(IStr);
        Expect(Item, true);
    end;

    [Test]
    procedure BlobInStr_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActBlobInStr(Item);
        Expect(Item, true);
    end;

    local procedure ActBlobOutNoWrite(var Item: Record "OVN R3 Item")
    var OStr: OutStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Item.Data.CreateOutStream(OStr);
    end;

    [Test]
    procedure BlobOutNoWrite_FC()
    var
        Item: Record "OVN R3 Item";
        OStr: OutStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.Data.CreateOutStream(OStr);
        Expect(Item, true);
    end;

    [Test]
    procedure BlobOutNoWrite_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActBlobOutNoWrite(Item);
        Expect(Item, true);
    end;

    local procedure ActBlobOutWrite(var Item: Record "OVN R3 Item")
    var OStr: OutStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Item.Data.CreateOutStream(OStr); OStr.WriteText('abc');
    end;

    [Test]
    procedure BlobOutWrite_FC()
    var
        Item: Record "OVN R3 Item";
        OStr: OutStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.Data.CreateOutStream(OStr); OStr.WriteText('abc');
        Expect(Item, true);
    end;

    [Test]
    procedure BlobOutWrite_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActBlobOutWrite(Item);
        Expect(Item, true);
    end;

    local procedure ActEnumAsInteger(var Item: Record "OVN R3 Item")
    var N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        N := Item.Kind.AsInteger();
    end;

    [Test]
    procedure EnumAsInteger_FC()
    var
        Item: Record "OVN R3 Item";
        N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        N := Item.Kind.AsInteger();
        Expect(Item, false);
    end;

    [Test]
    procedure EnumAsInteger_NF()
    var
        Item: Record "OVN R3 Item";
        N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        N := Item.Kind.AsInteger();
        Expect(Item, false);
    end;

    [Test]
    procedure EnumAsInteger_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActEnumAsInteger(Item);
        Expect(Item, false);
    end;

    local procedure ActEnumNames(var Item: Record "OVN R3 Item")
    var L: List of [Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        L := Item.Kind.Names();
    end;

    local procedure ActEnumOrdinals(var Item: Record "OVN R3 Item")
    var L: List of [Integer]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        L := Item.Kind.Ordinals();
    end;

    local procedure ActMediaHasValue(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        if Item.Pic.HasValue() then;
    end;

    [Test]
    procedure MediaHasValue_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        if Item.Pic.HasValue() then;
        Expect(Item, false);
    end;

    [Test]
    procedure MediaHasValue_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        if Item.Pic.HasValue() then;
        Expect(Item, false);
    end;

    [Test]
    procedure MediaHasValue_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActMediaHasValue(Item);
        Expect(Item, false);
    end;

    local procedure ActMediaId(var Item: Record "OVN R3 Item")
    var G: Guid; Helpers: Codeunit "OVN R3 Helpers";
    begin
        G := Item.Pic.MediaId();
    end;

    [Test]
    procedure MediaId_FC()
    var
        Item: Record "OVN R3 Item";
        G: Guid; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        G := Item.Pic.MediaId();
        Expect(Item, false);
    end;

    [Test]
    procedure MediaId_NF()
    var
        Item: Record "OVN R3 Item";
        G: Guid; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        G := Item.Pic.MediaId();
        Expect(Item, false);
    end;

    [Test]
    procedure MediaId_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActMediaId(Item);
        Expect(Item, false);
    end;

    local procedure ActMediaSetCount(var Item: Record "OVN R3 Item")
    var N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        N := Item.Pics.Count();
    end;

    [Test]
    procedure MediaSetCount_FC()
    var
        Item: Record "OVN R3 Item";
        N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        N := Item.Pics.Count();
        Expect(Item, false);
    end;

    [Test]
    procedure MediaSetCount_NF()
    var
        Item: Record "OVN R3 Item";
        N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        N := Item.Pics.Count();
        Expect(Item, false);
    end;

    [Test]
    procedure MediaSetCount_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActMediaSetCount(Item);
        Expect(Item, false);
    end;

    local procedure ActMediaSetId(var Item: Record "OVN R3 Item")
    var G: Guid; Helpers: Codeunit "OVN R3 Helpers";
    begin
        G := Item.Pics.MediaId();
    end;

    [Test]
    procedure MediaSetId_FC()
    var
        Item: Record "OVN R3 Item";
        G: Guid; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        G := Item.Pics.MediaId();
        Expect(Item, false);
    end;

    [Test]
    procedure MediaSetId_NF()
    var
        Item: Record "OVN R3 Item";
        G: Guid; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        G := Item.Pics.MediaId();
        Expect(Item, false);
    end;

    [Test]
    procedure MediaSetId_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActMediaSetId(Item);
        Expect(Item, false);
    end;

    local procedure ActMediaImport(var Item: Record "OVN R3 Item")
    var Src: Record "OVN R3 Item" temporary; OStr: OutStream; IStr: InStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pic.ImportStream(IStr, 'x', 'text/plain');
    end;

    [Test]
    procedure MediaImport_FC()
    var
        Item: Record "OVN R3 Item";
        Src: Record "OVN R3 Item" temporary; OStr: OutStream; IStr: InStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pic.ImportStream(IStr, 'x', 'text/plain');
        Expect(Item, true);
    end;

    [Test]
    procedure MediaImport_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActMediaImport(Item);
        Expect(Item, true);
    end;

    local procedure ActMediaSetImport(var Item: Record "OVN R3 Item")
    var Src: Record "OVN R3 Item" temporary; OStr: OutStream; IStr: InStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pics.ImportStream(IStr, 'x', 'text/plain');
    end;

    [Test]
    procedure MediaSetImport_FC()
    var
        Item: Record "OVN R3 Item";
        Src: Record "OVN R3 Item" temporary; OStr: OutStream; IStr: InStream; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pics.ImportStream(IStr, 'x', 'text/plain');
        Expect(Item, true);
    end;

    [Test]
    procedure MediaSetImport_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActMediaSetImport(Item);
        Expect(Item, true);
    end;

    local procedure ActMediaSetInsert(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        if Item.Pics.Insert(CreateGuid()) then;
    end;

    [Test]
    procedure MediaSetInsert_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        if Item.Pics.Insert(CreateGuid()) then;
        Expect(Item, false);
    end;

    [Test]
    procedure MediaSetInsert_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        if Item.Pics.Insert(CreateGuid()) then;
        Expect(Item, false);
    end;

    [Test]
    procedure MediaSetInsert_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActMediaSetInsert(Item);
        Expect(Item, false);
    end;

    local procedure ActMediaSetRemove(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        if Item.Pics.Remove(CreateGuid()) then;
    end;

    [Test]
    procedure MediaSetRemove_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        if Item.Pics.Remove(CreateGuid()) then;
        Expect(Item, false);
    end;

    [Test]
    procedure MediaSetRemove_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        if Item.Pics.Remove(CreateGuid()) then;
        Expect(Item, false);
    end;

    [Test]
    procedure MediaSetRemove_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActMediaSetRemove(Item);
        Expect(Item, false);
    end;

    local procedure ActRecIdTableNo(var Item: Record "OVN R3 Item")
    var N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        N := Item.Rid.TableNo();
    end;

    [Test]
    procedure RecIdTableNo_FC()
    var
        Item: Record "OVN R3 Item";
        N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        N := Item.Rid.TableNo();
        Expect(Item, false);
    end;

    [Test]
    procedure RecIdTableNo_NF()
    var
        Item: Record "OVN R3 Item";
        N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        N := Item.Rid.TableNo();
        Expect(Item, false);
    end;

    [Test]
    procedure RecIdTableNo_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActRecIdTableNo(Item);
        Expect(Item, false);
    end;

    local procedure ActDateToText(var Item: Record "OVN R3 Item")
    var T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        T := Item.D.ToText();
    end;

    [Test]
    procedure DateToText_FC()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        T := Item.D.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure DateToText_NF()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        T := Item.D.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure DateToText_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActDateToText(Item);
        Expect(Item, false);
    end;

    local procedure ActTimeToText(var Item: Record "OVN R3 Item")
    var T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        T := Item.Tm.ToText();
    end;

    [Test]
    procedure TimeToText_FC()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        T := Item.Tm.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure TimeToText_NF()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        T := Item.Tm.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure TimeToText_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActTimeToText(Item);
        Expect(Item, false);
    end;

    local procedure ActDateTimeToText(var Item: Record "OVN R3 Item")
    var T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        T := Item.Dt.ToText();
    end;

    [Test]
    procedure DateTimeToText_FC()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        T := Item.Dt.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure DateTimeToText_NF()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        T := Item.Dt.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure DateTimeToText_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActDateTimeToText(Item);
        Expect(Item, false);
    end;

    local procedure ActDecimalToText(var Item: Record "OVN R3 Item")
    var T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        T := Item.Amount.ToText();
    end;

    [Test]
    procedure DecimalToText_FC()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        T := Item.Amount.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure DecimalToText_NF()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        T := Item.Amount.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure DecimalToText_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActDecimalToText(Item);
        Expect(Item, false);
    end;

    local procedure ActIntegerToText(var Item: Record "OVN R3 Item")
    var T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        T := Item.Cnt.ToText();
    end;

    [Test]
    procedure IntegerToText_FC()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        T := Item.Cnt.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure IntegerToText_NF()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        T := Item.Cnt.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure IntegerToText_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActIntegerToText(Item);
        Expect(Item, false);
    end;

    local procedure ActBooleanToText(var Item: Record "OVN R3 Item")
    var T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        T := Item.Flag.ToText();
    end;

    [Test]
    procedure BooleanToText_FC()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        T := Item.Flag.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure BooleanToText_NF()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        T := Item.Flag.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure BooleanToText_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActBooleanToText(Item);
        Expect(Item, false);
    end;

    local procedure ActGuidToText(var Item: Record "OVN R3 Item")
    var T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        T := Item.Gd.ToText();
    end;

    [Test]
    procedure GuidToText_FC()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        T := Item.Gd.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure GuidToText_NF()
    var
        Item: Record "OVN R3 Item";
        T: Text; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        T := Item.Gd.ToText();
        Expect(Item, false);
    end;

    [Test]
    procedure GuidToText_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActGuidToText(Item);
        Expect(Item, false);
    end;

    local procedure ActPlainArgs(var Item: Record "OVN R3 Item")
    var T: Text; N: Integer; Helpers: Codeunit "OVN R3 Helpers";
    begin
        N := StrLen(Item.Description); T := CopyStr(Item.Description, 1, 3); T := Format(Item.Amount); T := UpperCase(Item.Tag); T := StrSubstNo(Item.Description, Item.Amount);
    end;

    local procedure ActEvalSame(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        if Evaluate(Item.Amount, '0') then;
    end;

    [Test]
    procedure EvalSame_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        if Evaluate(Item.Amount, '0') then;
        Expect(Item, true);
    end;

    [Test]
    procedure EvalSame_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActEvalSame(Item);
        Expect(Item, true);
    end;

    local procedure ActEvalOther(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        if Evaluate(Item.Amount, '5') then;
    end;

    [Test]
    procedure EvalOther_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        if Evaluate(Item.Amount, '5') then;
        Expect(Item, true);
    end;

    [Test]
    procedure EvalOther_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActEvalOther(Item);
        Expect(Item, true);
    end;

    local procedure ActEvalFail(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        if Evaluate(Item.Amount, 'abc') then;
    end;

    [Test]
    procedure EvalFail_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        if Evaluate(Item.Amount, 'abc') then;
        Expect(Item, false);
    end;

    [Test]
    procedure EvalFail_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        if Evaluate(Item.Amount, 'abc') then;
        Expect(Item, false);
    end;

    [Test]
    procedure EvalFail_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActEvalFail(Item);
        Expect(Item, false);
    end;

    local procedure ActEvalTextSame(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        if Evaluate(Item.Description, '') then;
    end;

    [Test]
    procedure EvalTextSame_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        if Evaluate(Item.Description, '') then;
        Expect(Item, true);
    end;

    [Test]
    procedure EvalTextSame_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActEvalTextSame(Item);
        Expect(Item, true);
    end;

    local procedure ActClearSame(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        Clear(Item.Amount);
    end;

    [Test]
    procedure ClearSame_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Clear(Item.Amount);
        Expect(Item, true);
    end;

    [Test]
    procedure ClearSame_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActClearSame(Item);
        Expect(Item, true);
    end;

    local procedure ActClearBlob(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        Clear(Item.Data);
    end;

    [Test]
    procedure ClearBlob_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Clear(Item.Data);
        Expect(Item, true);
    end;

    [Test]
    procedure ClearBlob_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActClearBlob(Item);
        Expect(Item, true);
    end;

    local procedure ActListGetOk(var Item: Record "OVN R3 Item")
    var L: List of [Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        L.Add(''); if L.Get(1, Item.Description) then;
    end;

    [Test]
    procedure ListGetOk_FC()
    var
        Item: Record "OVN R3 Item";
        L: List of [Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        L.Add(''); if L.Get(1, Item.Description) then;
        Expect(Item, true);
    end;

    [Test]
    procedure ListGetOk_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActListGetOk(Item);
        Expect(Item, true);
    end;

    local procedure ActListGetFail(var Item: Record "OVN R3 Item")
    var L: List of [Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        if L.Get(1, Item.Description) then;
    end;

    [Test]
    procedure ListGetFail_FC()
    var
        Item: Record "OVN R3 Item";
        L: List of [Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        if L.Get(1, Item.Description) then;
        Expect(Item, false);
    end;

    [Test]
    procedure ListGetFail_NF()
    var
        Item: Record "OVN R3 Item";
        L: List of [Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        if L.Get(1, Item.Description) then;
        Expect(Item, false);
    end;

    [Test]
    procedure ListGetFail_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActListGetFail(Item);
        Expect(Item, false);
    end;

    local procedure ActDictGetOk(var Item: Record "OVN R3 Item")
    var Di: Dictionary of [Integer, Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Di.Add(1, ''); if Di.Get(1, Item.Description) then;
    end;

    [Test]
    procedure DictGetOk_FC()
    var
        Item: Record "OVN R3 Item";
        Di: Dictionary of [Integer, Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Di.Add(1, ''); if Di.Get(1, Item.Description) then;
        Expect(Item, true);
    end;

    [Test]
    procedure DictGetOk_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActDictGetOk(Item);
        Expect(Item, true);
    end;

    local procedure ActDictGetFail(var Item: Record "OVN R3 Item")
    var Di: Dictionary of [Integer, Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        if Di.Get(1, Item.Description) then;
    end;

    [Test]
    procedure DictGetFail_FC()
    var
        Item: Record "OVN R3 Item";
        Di: Dictionary of [Integer, Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        if Di.Get(1, Item.Description) then;
        Expect(Item, false);
    end;

    [Test]
    procedure DictGetFail_NF()
    var
        Item: Record "OVN R3 Item";
        Di: Dictionary of [Integer, Text]; Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        if Di.Get(1, Item.Description) then;
        Expect(Item, false);
    end;

    [Test]
    procedure DictGetFail_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActDictGetFail(Item);
        Expect(Item, false);
    end;

    local procedure ActVarNoWrite(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        Helpers.NoWriteText(Item.Description);
    end;

    [Test]
    procedure VarNoWrite_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NoWriteText(Item.Description);
        Expect(Item, false);
    end;

    [Test]
    procedure VarNoWrite_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Helpers.NoWriteText(Item.Description);
        Expect(Item, false);
    end;

    [Test]
    procedure VarNoWrite_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActVarNoWrite(Item);
        Expect(Item, false);
    end;

    local procedure ActVarContains(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        Helpers.ReadText(Item.Description);
    end;

    [Test]
    procedure VarContains_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.ReadText(Item.Description);
        Expect(Item, false);
    end;

    [Test]
    procedure VarContains_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Helpers.ReadText(Item.Description);
        Expect(Item, false);
    end;

    [Test]
    procedure VarContains_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActVarContains(Item);
        Expect(Item, false);
    end;

    local procedure ActVarEnumInt(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        Helpers.ReadEnum(Item.Kind);
    end;

    [Test]
    procedure VarEnumInt_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.ReadEnum(Item.Kind);
        Expect(Item, false);
    end;

    [Test]
    procedure VarEnumInt_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Helpers.ReadEnum(Item.Kind);
        Expect(Item, false);
    end;

    [Test]
    procedure VarEnumInt_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActVarEnumInt(Item);
        Expect(Item, false);
    end;

    local procedure ActVarDecEvalFail(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        Helpers.EvalFail(Item.Amount);
    end;

    [Test]
    procedure VarDecEvalFail_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.EvalFail(Item.Amount);
        Expect(Item, false);
    end;

    [Test]
    procedure VarDecEvalFail_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Helpers.EvalFail(Item.Amount);
        Expect(Item, false);
    end;

    [Test]
    procedure VarDecEvalFail_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActVarDecEvalFail(Item);
        Expect(Item, false);
    end;

    local procedure ActVarDecToText(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        Helpers.ReadDec(Item.Amount);
    end;

    [Test]
    procedure VarDecToText_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.ReadDec(Item.Amount);
        Expect(Item, false);
    end;

    [Test]
    procedure VarDecToText_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Helpers.ReadDec(Item.Amount);
        Expect(Item, false);
    end;

    [Test]
    procedure VarDecToText_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActVarDecToText(Item);
        Expect(Item, false);
    end;

    local procedure ActVarRecIdRead(var Item: Record "OVN R3 Item")
    var Helpers: Codeunit "OVN R3 Helpers";
    begin
        Helpers.ReadRecId(Item.Rid);
    end;

    [Test]
    procedure VarRecIdRead_FC()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.ReadRecId(Item.Rid);
        Expect(Item, false);
    end;

    [Test]
    procedure VarRecIdRead_NF()
    var
        Item: Record "OVN R3 Item";
        Helpers: Codeunit "OVN R3 Helpers";
    begin
        Seed();
        Helpers.ReadRecId(Item.Rid);
        Expect(Item, false);
    end;

    [Test]
    procedure VarRecIdRead_VarFC()
    var
        Item: Record "OVN R3 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        ActVarRecIdRead(Item);
        Expect(Item, false);
    end;
}
