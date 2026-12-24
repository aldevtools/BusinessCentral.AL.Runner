codeunit 50133 "OVN R4 Helpers"
{
    procedure NInt(var V: Integer) begin end;
    procedure SInt(var V: Integer) var D: Integer; begin V := D; end;
    procedure OInt(var V: Integer)  begin V := 5; end;
    procedure NBig(var V: BigInteger) begin end;
    procedure SBig(var V: BigInteger) var D: BigInteger; begin V := D; end;
    procedure OBig(var V: BigInteger)  begin V := 5L; end;
    procedure NDec(var V: Decimal) begin end;
    procedure SDec(var V: Decimal) var D: Decimal; begin V := D; end;
    procedure ODec(var V: Decimal)  begin V := 1.5; end;
    procedure NBool(var V: Boolean) begin end;
    procedure SBool(var V: Boolean) var D: Boolean; begin V := D; end;
    procedure OBool(var V: Boolean)  begin V := true; end;
    procedure NOpt(var V: Option A,B) begin end;
    procedure SOpt(var V: Option A,B) var D: Option A,B; begin V := D; end;
    procedure OOpt(var V: Option A,B)  begin V := 1; end;
    procedure NEnum(var V: Enum "OVN R4 Kind") begin end;
    procedure SEnum(var V: Enum "OVN R4 Kind") var D: Enum "OVN R4 Kind"; begin V := D; end;
    procedure OEnum(var V: Enum "OVN R4 Kind")  begin V := V::B; end;
    procedure NCode(var V: Code[20]) begin end;
    procedure SCode(var V: Code[20]) var D: Code[20]; begin V := D; end;
    procedure OCode(var V: Code[20])  begin V := 'X'; end;
    procedure NText(var V: Text[50]) begin end;
    procedure SText(var V: Text[50]) var D: Text[50]; begin V := D; end;
    procedure OText(var V: Text[50])  begin V := 'x'; end;
    procedure NDate(var V: Date) begin end;
    procedure SDate(var V: Date) var D: Date; begin V := D; end;
    procedure ODate(var V: Date)  begin V := 20260101D; end;
    procedure NTime(var V: Time) begin end;
    procedure STime(var V: Time) var D: Time; begin V := D; end;
    procedure OTime(var V: Time)  begin V := 120000T; end;
    procedure NDTime(var V: DateTime) begin end;
    procedure SDTime(var V: DateTime) var D: DateTime; begin V := D; end;
    procedure ODTime(var V: DateTime)  begin V := CreateDateTime(20260101D, 120000T); end;
    procedure NDur(var V: Duration) begin end;
    procedure SDur(var V: Duration) var D: Duration; begin V := D; end;
    procedure ODur(var V: Duration)  begin V := 5000; end;
    procedure NDForm(var V: DateFormula) begin end;
    procedure SDForm(var V: DateFormula) var D: DateFormula; begin V := D; end;
    procedure ODForm(var V: DateFormula) var D: DateFormula; begin Evaluate(D, '1D'); V := D; end;
    procedure NGuid(var V: Guid) begin end;
    procedure SGuid(var V: Guid) var D: Guid; begin V := D; end;
    procedure OGuid(var V: Guid)  begin V := CreateGuid(); end;
    procedure NRecId(var V: RecordId) begin end;
    procedure SRecId(var V: RecordId) var D: RecordId; begin V := D; end;
    procedure ORecId(var V: RecordId) var Src: Record "OVN R4 Item" temporary; begin Src."No." := 'B'; V := Src.RecordId(); end;
    procedure TxtWholeSame(var V: Text[50]) begin V := ''; end;
    procedure TxtWholeOther(var V: Text[50]) begin V := 'a'; end;
    procedure TxtCharSame(var V: Text[50]) begin V[1] := V[1]; end;
    procedure TxtCharOther(var V: Text[50]) begin V[1] := 'a'; end;
}

table 50134 "OVN R4 Item"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Description"; Text[50]) { }
        field(3; "Tag"; Code[20]) { }
        field(4; "Amount"; Decimal) { }
        field(5; "Cnt"; Integer) { }
        field(6; "Data"; Blob) { }
        field(7; "Kind"; Enum "OVN R4 Kind") { }
        field(8; "Pic"; Media) { }
        field(9; "Pics"; MediaSet) { }
        field(10; "Rid"; RecordId) { }
        field(11; "D"; Date) { }
        field(12; "Tm"; Time) { }
        field(13; "Dt"; DateTime) { }
        field(14; "Flag"; Boolean) { }
        field(15; "Gd"; Guid) { }
        field(20; Big; BigInteger) { }
        field(21; Opt; Option) { OptionMembers = A,B; }
        field(22; Dur; Duration) { }
        field(23; Df; DateFormula) { }
    }
    keys { key(PK; "No.") { } }
}

enum 50135 "OVN R4 Kind"
{
    value(0; A) { }
    value(1; B) { }
}

codeunit 50136 "OVN R4 Tests"
{
    Subtype = Test;

    // The _NF cells (never fetched) run first: main answers them, and a test after a refused one is flagged there.

    local procedure Seed()
    var
        Item: Record "OVN R4 Item";
    begin
        Item.DeleteAll();
        Item."No." := 'A';
        Item.Insert();
    end;

    local procedure Expect(var Item: Record "OVN R4 Item"; Loaded: Boolean)
    begin
        if Item.AreFieldsLoaded(Item."No.") <> Loaded then
            Error('AreFieldsLoaded: expected %1', Loaded);
    end;

    [Test]
    procedure NInt_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NInt(Item.Cnt);
        Expect(Item, false);
    end;

    [Test]
    procedure SInt_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SInt(Item.Cnt);
        Expect(Item, true);
    end;

    [Test]
    procedure OInt_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.OInt(Item.Cnt);
        Expect(Item, true);
    end;

    [Test]
    procedure NBig_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NBig(Item.Big);
        Expect(Item, false);
    end;

    [Test]
    procedure SBig_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SBig(Item.Big);
        Expect(Item, true);
    end;

    [Test]
    procedure OBig_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.OBig(Item.Big);
        Expect(Item, true);
    end;

    [Test]
    procedure NDec_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NDec(Item.Amount);
        Expect(Item, false);
    end;

    [Test]
    procedure SDec_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SDec(Item.Amount);
        Expect(Item, true);
    end;

    [Test]
    procedure ODec_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.ODec(Item.Amount);
        Expect(Item, true);
    end;

    [Test]
    procedure NBool_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NBool(Item.Flag);
        Expect(Item, false);
    end;

    [Test]
    procedure SBool_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SBool(Item.Flag);
        Expect(Item, true);
    end;

    [Test]
    procedure OBool_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.OBool(Item.Flag);
        Expect(Item, true);
    end;

    [Test]
    procedure NOpt_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NOpt(Item.Opt);
        Expect(Item, false);
    end;

    [Test]
    procedure SOpt_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SOpt(Item.Opt);
        Expect(Item, true);
    end;

    [Test]
    procedure OOpt_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.OOpt(Item.Opt);
        Expect(Item, true);
    end;

    [Test]
    procedure NEnum_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NEnum(Item.Kind);
        Expect(Item, false);
    end;

    [Test]
    procedure SEnum_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SEnum(Item.Kind);
        Expect(Item, true);
    end;

    [Test]
    procedure OEnum_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.OEnum(Item.Kind);
        Expect(Item, true);
    end;

    [Test]
    procedure NCode_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NCode(Item.Tag);
        Expect(Item, false);
    end;

    [Test]
    procedure SCode_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SCode(Item.Tag);
        Expect(Item, true);
    end;

    [Test]
    procedure OCode_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.OCode(Item.Tag);
        Expect(Item, true);
    end;

    [Test]
    procedure NText_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NText(Item.Description);
        Expect(Item, false);
    end;

    [Test]
    procedure SText_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SText(Item.Description);
        Expect(Item, true);
    end;

    [Test]
    procedure OText_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.OText(Item.Description);
        Expect(Item, true);
    end;

    [Test]
    procedure NDate_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NDate(Item.D);
        Expect(Item, false);
    end;

    [Test]
    procedure SDate_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SDate(Item.D);
        Expect(Item, true);
    end;

    [Test]
    procedure ODate_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.ODate(Item.D);
        Expect(Item, true);
    end;

    [Test]
    procedure NTime_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NTime(Item.Tm);
        Expect(Item, false);
    end;

    [Test]
    procedure STime_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.STime(Item.Tm);
        Expect(Item, true);
    end;

    [Test]
    procedure OTime_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.OTime(Item.Tm);
        Expect(Item, true);
    end;

    [Test]
    procedure NDTime_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NDTime(Item.Dt);
        Expect(Item, false);
    end;

    [Test]
    procedure SDTime_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SDTime(Item.Dt);
        Expect(Item, true);
    end;

    [Test]
    procedure ODTime_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.ODTime(Item.Dt);
        Expect(Item, true);
    end;

    [Test]
    procedure NDur_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NDur(Item.Dur);
        Expect(Item, false);
    end;

    [Test]
    procedure SDur_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SDur(Item.Dur);
        Expect(Item, true);
    end;

    [Test]
    procedure ODur_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.ODur(Item.Dur);
        Expect(Item, true);
    end;

    [Test]
    procedure NDForm_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NDForm(Item.Df);
        Expect(Item, false);
    end;

    [Test]
    procedure SDForm_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SDForm(Item.Df);
        Expect(Item, true);
    end;

    [Test]
    procedure ODForm_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.ODForm(Item.Df);
        Expect(Item, true);
    end;

    [Test]
    procedure NGuid_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NGuid(Item.Gd);
        Expect(Item, false);
    end;

    [Test]
    procedure SGuid_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SGuid(Item.Gd);
        Expect(Item, true);
    end;

    [Test]
    procedure OGuid_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.OGuid(Item.Gd);
        Expect(Item, true);
    end;

    [Test]
    procedure NRecId_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.NRecId(Item.Rid);
        Expect(Item, false);
    end;

    [Test]
    procedure SRecId_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.SRecId(Item.Rid);
        Expect(Item, true);
    end;

    [Test]
    procedure ORecId_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.ORecId(Item.Rid);
        Expect(Item, true);
    end;

    [Test]
    procedure DTxtWholeSame_NF()
    var
        Item: Record "OVN R4 Item";
    begin
        Seed();
        Item.Description := '';
        Expect(Item, true);
    end;

    [Test]
    procedure VTxtWholeSame_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.TxtWholeSame(Item.Description);
        Expect(Item, true);
    end;

    [Test]
    procedure DTxtWholeOther_NF()
    var
        Item: Record "OVN R4 Item";
    begin
        Seed();
        Item.Description := 'a';
        Expect(Item, true);
    end;

    [Test]
    procedure VTxtWholeOther_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.TxtWholeOther(Item.Description);
        Expect(Item, true);
    end;

    [Test]
    procedure DTxtCharSame_NF()
    var
        Item: Record "OVN R4 Item";
    begin
        Seed();
        Item.Description[1] := Item.Description[1];
        Expect(Item, true);
    end;

    [Test]
    procedure VTxtCharSame_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.TxtCharSame(Item.Description);
        Expect(Item, true);
    end;

    [Test]
    procedure DTxtCharOther_NF()
    var
        Item: Record "OVN R4 Item";
    begin
        Seed();
        Item.Description[1] := 'a';
        Expect(Item, true);
    end;

    [Test]
    procedure VTxtCharOther_NF()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Helpers.TxtCharOther(Item.Description);
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMediaFilled_NF()
    var
        Item: Record "OVN R4 Item";
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
    begin
        Seed();
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pic.ImportStream(IStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMSetFilled_NF()
    var
        Item: Record "OVN R4 Item";
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
    begin
        Seed();
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pics.ImportStream(IStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMSetSecond_NF()
    var
        Item: Record "OVN R4 Item";
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
    begin
        Seed();
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pics.ImportStream(IStr, 'a'); Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pics.ImportStream(IStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMSetSecondEmpty_NF()
    var
        Item: Record "OVN R4 Item";
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
    begin
        Seed();
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pics.ImportStream(IStr, 'a'); Src.Data.CreateOutStream(OStr); Src.Data.CreateInStream(IStr); Item.Pics.ImportStream(IStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMediaRetEmpty_NF()
    var
        Item: Record "OVN R4 Item";
        G: Guid;
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        TB.CreateInStream(IStr); G := Item.Pic.ImportStream(IStr, 'a');
        Expect(Item, false);
    end;

    [Test]
    procedure ImpMediaRetFilled_NF()
    var
        Item: Record "OVN R4 Item";
        G: Guid;
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
    begin
        Seed();
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); G := Item.Pic.ImportStream(IStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMSetRetEmpty_NF()
    var
        Item: Record "OVN R4 Item";
        G: Guid;
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        TB.CreateInStream(IStr); G := Item.Pics.ImportStream(IStr, 'a');
        Expect(Item, false);
    end;

    [Test]
    procedure ImpMSetRetFilled_NF()
    var
        Item: Record "OVN R4 Item";
        G: Guid;
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
    begin
        Seed();
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); G := Item.Pics.ImportStream(IStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMSetSecondRetEmpty_NF()
    var
        Item: Record "OVN R4 Item";
        G: Guid;
        TB: Codeunit "Temp Blob";
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
        EmptyStr: InStream;
    begin
        Seed();
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); G := Item.Pics.ImportStream(IStr, 'a'); TB.CreateInStream(EmptyStr); G := Item.Pics.ImportStream(EmptyStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure MSetEmptyValue_NF()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        G: Guid;
    begin
        Seed();
        TB.CreateInStream(IStr);
        G := Item.Pics.ImportStream(IStr, 'a');
        if not IsNullGuid(G) or (Item.Pics.Count() <> 0) or not IsNullGuid(Item.Pics.MediaId()) then
            Error('an empty stream made a MediaSet: %1, %2', G, Item.Pics.Count());
    end;

    [Test]
    procedure NInt_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NInt(Item.Cnt);
        Expect(Item, false);
    end;

    [Test]
    procedure SInt_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SInt(Item.Cnt);
        Expect(Item, true);
    end;

    [Test]
    procedure OInt_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.OInt(Item.Cnt);
        Expect(Item, true);
    end;

    [Test]
    procedure NBig_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NBig(Item.Big);
        Expect(Item, false);
    end;

    [Test]
    procedure SBig_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SBig(Item.Big);
        Expect(Item, true);
    end;

    [Test]
    procedure OBig_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.OBig(Item.Big);
        Expect(Item, true);
    end;

    [Test]
    procedure NDec_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NDec(Item.Amount);
        Expect(Item, false);
    end;

    [Test]
    procedure SDec_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SDec(Item.Amount);
        Expect(Item, true);
    end;

    [Test]
    procedure ODec_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.ODec(Item.Amount);
        Expect(Item, true);
    end;

    [Test]
    procedure NBool_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NBool(Item.Flag);
        Expect(Item, false);
    end;

    [Test]
    procedure SBool_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SBool(Item.Flag);
        Expect(Item, true);
    end;

    [Test]
    procedure OBool_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.OBool(Item.Flag);
        Expect(Item, true);
    end;

    [Test]
    procedure NOpt_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NOpt(Item.Opt);
        Expect(Item, false);
    end;

    [Test]
    procedure SOpt_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SOpt(Item.Opt);
        Expect(Item, true);
    end;

    [Test]
    procedure OOpt_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.OOpt(Item.Opt);
        Expect(Item, true);
    end;

    [Test]
    procedure NEnum_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NEnum(Item.Kind);
        Expect(Item, false);
    end;

    [Test]
    procedure SEnum_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SEnum(Item.Kind);
        Expect(Item, true);
    end;

    [Test]
    procedure OEnum_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.OEnum(Item.Kind);
        Expect(Item, true);
    end;

    [Test]
    procedure NCode_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NCode(Item.Tag);
        Expect(Item, false);
    end;

    [Test]
    procedure SCode_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SCode(Item.Tag);
        Expect(Item, true);
    end;

    [Test]
    procedure OCode_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.OCode(Item.Tag);
        Expect(Item, true);
    end;

    [Test]
    procedure NText_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NText(Item.Description);
        Expect(Item, false);
    end;

    [Test]
    procedure SText_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SText(Item.Description);
        Expect(Item, true);
    end;

    [Test]
    procedure OText_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.OText(Item.Description);
        Expect(Item, true);
    end;

    [Test]
    procedure NDate_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NDate(Item.D);
        Expect(Item, false);
    end;

    [Test]
    procedure SDate_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SDate(Item.D);
        Expect(Item, true);
    end;

    [Test]
    procedure ODate_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.ODate(Item.D);
        Expect(Item, true);
    end;

    [Test]
    procedure NTime_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NTime(Item.Tm);
        Expect(Item, false);
    end;

    [Test]
    procedure STime_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.STime(Item.Tm);
        Expect(Item, true);
    end;

    [Test]
    procedure OTime_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.OTime(Item.Tm);
        Expect(Item, true);
    end;

    [Test]
    procedure NDTime_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NDTime(Item.Dt);
        Expect(Item, false);
    end;

    [Test]
    procedure SDTime_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SDTime(Item.Dt);
        Expect(Item, true);
    end;

    [Test]
    procedure ODTime_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.ODTime(Item.Dt);
        Expect(Item, true);
    end;

    [Test]
    procedure NDur_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NDur(Item.Dur);
        Expect(Item, false);
    end;

    [Test]
    procedure SDur_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SDur(Item.Dur);
        Expect(Item, true);
    end;

    [Test]
    procedure ODur_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.ODur(Item.Dur);
        Expect(Item, true);
    end;

    [Test]
    procedure NDForm_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NDForm(Item.Df);
        Expect(Item, false);
    end;

    [Test]
    procedure SDForm_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SDForm(Item.Df);
        Expect(Item, true);
    end;

    [Test]
    procedure ODForm_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.ODForm(Item.Df);
        Expect(Item, true);
    end;

    [Test]
    procedure NGuid_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NGuid(Item.Gd);
        Expect(Item, false);
    end;

    [Test]
    procedure SGuid_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SGuid(Item.Gd);
        Expect(Item, true);
    end;

    [Test]
    procedure OGuid_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.OGuid(Item.Gd);
        Expect(Item, true);
    end;

    [Test]
    procedure NRecId_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.NRecId(Item.Rid);
        Expect(Item, false);
    end;

    [Test]
    procedure SRecId_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.SRecId(Item.Rid);
        Expect(Item, true);
    end;

    [Test]
    procedure ORecId_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.ORecId(Item.Rid);
        Expect(Item, true);
    end;

    [Test]
    procedure DTxtWholeSame_FC()
    var
        Item: Record "OVN R4 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.Description := '';
        Expect(Item, true);
    end;

    [Test]
    procedure VTxtWholeSame_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.TxtWholeSame(Item.Description);
        Expect(Item, true);
    end;

    [Test]
    procedure DTxtWholeOther_FC()
    var
        Item: Record "OVN R4 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.Description := 'a';
        Expect(Item, true);
    end;

    [Test]
    procedure VTxtWholeOther_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.TxtWholeOther(Item.Description);
        Expect(Item, true);
    end;

    [Test]
    procedure DTxtCharSame_FC()
    var
        Item: Record "OVN R4 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.Description[1] := Item.Description[1];
        Expect(Item, true);
    end;

    [Test]
    procedure VTxtCharSame_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.TxtCharSame(Item.Description);
        Expect(Item, true);
    end;

    [Test]
    procedure DTxtCharOther_FC()
    var
        Item: Record "OVN R4 Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.Description[1] := 'a';
        Expect(Item, true);
    end;

    [Test]
    procedure VTxtCharOther_FC()
    var
        Item: Record "OVN R4 Item";
        Helpers: Codeunit "OVN R4 Helpers";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Helpers.TxtCharOther(Item.Description);
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMediaFilled_FC()
    var
        Item: Record "OVN R4 Item";
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pic.ImportStream(IStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMSetFilled_FC()
    var
        Item: Record "OVN R4 Item";
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pics.ImportStream(IStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMSetSecond_FC()
    var
        Item: Record "OVN R4 Item";
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pics.ImportStream(IStr, 'a'); Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pics.ImportStream(IStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMSetSecondEmpty_FC()
    var
        Item: Record "OVN R4 Item";
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); Item.Pics.ImportStream(IStr, 'a'); Src.Data.CreateOutStream(OStr); Src.Data.CreateInStream(IStr); Item.Pics.ImportStream(IStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMediaRetEmpty_FC()
    var
        Item: Record "OVN R4 Item";
        G: Guid;
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        TB.CreateInStream(IStr); G := Item.Pic.ImportStream(IStr, 'a');
        Expect(Item, false);
    end;

    [Test]
    procedure ImpMediaRetFilled_FC()
    var
        Item: Record "OVN R4 Item";
        G: Guid;
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); G := Item.Pic.ImportStream(IStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMSetRetEmpty_FC()
    var
        Item: Record "OVN R4 Item";
        G: Guid;
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        TB.CreateInStream(IStr); G := Item.Pics.ImportStream(IStr, 'a');
        Expect(Item, false);
    end;

    [Test]
    procedure ImpMSetRetFilled_FC()
    var
        Item: Record "OVN R4 Item";
        G: Guid;
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); G := Item.Pics.ImportStream(IStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure ImpMSetSecondRetEmpty_FC()
    var
        Item: Record "OVN R4 Item";
        G: Guid;
        TB: Codeunit "Temp Blob";
        Src: Record "OVN R4 Item" temporary;
        OStr: OutStream;
        IStr: InStream;
        EmptyStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Src.Data.CreateOutStream(OStr); OStr.WriteText('abc'); Src.Data.CreateInStream(IStr); G := Item.Pics.ImportStream(IStr, 'a'); TB.CreateInStream(EmptyStr); G := Item.Pics.ImportStream(EmptyStr, 'a');
        Expect(Item, true);
    end;

    [Test]
    procedure MSetEmptyValue_FC()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        G: Guid;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        TB.CreateInStream(IStr);
        G := Item.Pics.ImportStream(IStr, 'a');
        if not IsNullGuid(G) or (Item.Pics.Count() <> 0) or not IsNullGuid(Item.Pics.MediaId()) then
            Error('an empty stream made a MediaSet: %1, %2', G, Item.Pics.Count());
    end;
}
