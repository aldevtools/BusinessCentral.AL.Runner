// One fact flipped per test from a served cell of corpus PR 1863: the target's place (field, global, value parameter,
// FieldRef), the text shape, the table number, the Json content and format number. Head keeps main's answer for each.
codeunit 50492 "SXN Neighbors"
{
    Subtype = Test;

    var
        GlobalG: Guid;
        GlobalR: RecordId;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure HexText(): Text
    begin
        exit('{0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}');
    end;

    local procedure EvalValueParam(G: Guid): Boolean
    begin
        exit(Evaluate(G, HexText()));
    end;

    [Test]
    procedure Guid_RecordField_KeepsMain()
    var
        Rec: Record "SXN Row" temporary;
    begin
        Check(Format(Evaluate(Rec.G, HexText())), 'No');
    end;

    [Test]
    procedure Guid_Global_KeepsMain()
    begin
        Check(Format(Evaluate(GlobalG, HexText())), 'No');
    end;

    [Test]
    procedure Guid_ValueParameter_KeepsMain()
    var
        G: Guid;
    begin
        Check(Format(EvalValueParam(G)), 'No');
    end;

    [Test]
    procedure Guid_FieldRef_KeepsMain()
    var
        Rec: Record "SXN Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.GetTable(Rec);
        FR := RR.Field(2);
        Check(Format(Evaluate(FR, HexText())), 'No');
    end;

    [Test]
    procedure Guid_TwoBlanksAfterComma_KeepsMain()
    var
        G: Guid;
    begin
        Check(Format(Evaluate(G, '{0x6B1F3C2E,  0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}')), 'No');
    end;

    [Test]
    procedure Guid_FiveDigitThirdGroup_KeepsMain()
    var
        G: Guid;
    begin
        Check(Format(Evaluate(G, '{0x6B1F3C2E,0x8D4A,0x14F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}')), 'No');
    end;

    [Test]
    procedure RecordId_Global_KeepsMain()
    begin
        Check(Format(Evaluate(GlobalR, '50490: E1')), 'No');
    end;

    [Test]
    procedure RecordId_RecordField_KeepsMain()
    var
        Rec: Record "SXN Row" temporary;
    begin
        Check(Format(Evaluate(Rec.R, '50490: E1')), 'No');
    end;

    [Test]
    procedure RecordId_UnknownNumber_KeepsMain()
    var
        R: RecordId;
    begin
        Check(Format(Evaluate(R, '99999: E1')), 'No');
    end;

    [Test]
    procedure RecordId_MinusNumber_KeepsMain()
    var
        R: RecordId;
    begin
        Check(Format(Evaluate(R, '-50490: E1')), 'No');
    end;

    [Test]
    procedure Json_ObjectFormat3_KeepsMain()
    var
        JO: JsonObject;
    begin
        JO.Add('k', 1);
        Check(Format(JO, 0, 3), '{"k":1}');
    end;

    [Test]
    procedure Json_TokenOfTextFormat9_KeepsMain()
    var
        JV: JsonValue;
        T: JsonToken;
    begin
        JV.SetValue('x');
        T := JV.AsToken();
        Check(Format(T, 0, 9), '"x"');
    end;

    [Test]
    procedure Json_UntouchedArrayFormat9_StaysPinned()
    var
        JA: JsonArray;
    begin
        asserterror Check(Format(JA, 0, 9), '');
        Check(GetLastErrorText(), 'Standard format number 9 does not exist for the type ''JsonArray''.');
    end;

    [Test]
    procedure Json_UntouchedTokenFormat9_KeepsMain()
    var
        T: JsonToken;
    begin
        Check(Format(T, 0, 9), 'null');
    end;
}
