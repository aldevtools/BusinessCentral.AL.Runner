codeunit 97730 "N46 S01"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure MessageValueHandlerUnread()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        Message('%1', P.T());
    end;
    [MessageHandler] procedure MH(M: Text[1024]) begin end;
}

codeunit 97731 "N46 S02"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure MessageSizeTextTwice()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        Message('%1 and %2', P.T(), 'b');
    end;
    [MessageHandler] procedure MH(M: Text[1024]) begin end;
}

codeunit 97732 "N46 S03"
{
    Subtype = Test;
    [Test]
    
    procedure ErrorValueThenLastErrorText()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        asserterror Error('%1', P.T()); T := GetLastErrorText(); Lib.Log(T);
    end;
    
}

codeunit 97733 "N46 S04"
{
    Subtype = Test;
    [Test]
    
    procedure ErrorValueThenLastErrorCompare()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        asserterror Error('%1', P.T()); if GetLastErrorText() = 'size 5' then Error('eq');
    end;
    
}

codeunit 97734 "N46 S05"
{
    Subtype = Test;
    [Test]
    
    procedure ErrorValueNoAssert()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        Error('%1', P.T());
    end;
    
}

codeunit 97735 "N46 S06"
{
    Subtype = Test;
    [Test]
    
    procedure ErrorValueOnly()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        asserterror Error('%1', P.T());
    end;
    
}

codeunit 97736 "N46 S07"
{
    Subtype = Test;
    [Test]
    
    procedure SetRangeWithRows()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Txt := 'size 5'; R.Insert(); R.SetRange(Txt, P.T()); if R.IsEmpty() then Error('empty');
    end;
    
}

codeunit 97737 "N46 S08"
{
    Subtype = Test;
    [Test]
    
    procedure FieldThenFilterOther()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Txt := P.T(); R.Insert(); R.SetRange(Txt, 'size 5'); if not R.IsEmpty() then Error('found');
    end;
    
}

codeunit 97738 "N46 S09"
{
    Subtype = Test;
    [Test]
    
    procedure FieldThenFilterStar()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Txt := P.T(); R.Insert(); R.SetFilter(Txt, 'size*'); if R.IsEmpty() then Error('none');
    end;
    
}

codeunit 97739 "N46 S10"
{
    Subtype = Test;
    [Test]
    
    procedure AssertErrorTestField()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Txt := P.T(); asserterror R.TestField(Txt, 'size 5');
    end;
    
}

codeunit 97740 "N46 S11"
{
    Subtype = Test;
    [Test]
    
    procedure TestFieldNonEmpty()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Txt := P.T(); R.TestField(Txt);
    end;
    
}

codeunit 97741 "N46 S12"
{
    Subtype = Test;
    [Test]
    
    procedure ShortFieldAssertError()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        asserterror R.Short := StrSubstNo('a long text of more than ten %1', Lib.PdfSize()); if GetLastErrorCode() = '' then Error('none');
    end;
    
}

codeunit 97742 "N46 S13"
{
    Subtype = Test;
    [Test]
    
    procedure FieldModifyOtherVarCompare()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Insert(); R.Txt := P.T(); R.Modify(); R2.Get(1); if R2.Txt = R.Txt then;
    end;
    
}

codeunit 97743 "N46 S14"
{
    Subtype = Test;
    [Test]
    
    procedure FieldRefValueToVariant()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Txt := P.T(); R.Insert(); RR.GetTable(R); FR := RR.Field(2); V := FR.Value; Lib.Log(Format(V));
    end;
    
}

codeunit 97744 "N46 S15"
{
    Subtype = Test;
    [Test]
    
    procedure JsonWriteToStream()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        J.Add('k', P.T()); Tmp.Data.CreateOutStream(Out); J.WriteTo(Out); if Tmp.Data.Length() = 14 then Error('len');
    end;
    
}

codeunit 97745 "N46 S16"
{
    Subtype = Test;
    [Test]
    
    procedure JsonGetText()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        J.Add('k', P.T()); J.Get('k', JT); T := JT.AsValue().AsText(); Lib.Log(T);
    end;
    
}

codeunit 97746 "N46 S17"
{
    Subtype = Test;
    [Test]
    
    procedure ConfirmValue()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        if Confirm('%1', false, P.T()) then;
    end;
    
}

codeunit 97747 "N46 S18"
{
    Subtype = Test;
    [Test]
    
    procedure FieldRenameDelete()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Txt := P.T(); R.Insert(); R.Rename(2); R.Delete(); if not R.IsEmpty() then Error('left');
    end;
    
}

codeunit 97748 "N46 S19"
{
    Subtype = Test;
    [Test]
    
    procedure ShortVarOnlySize()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; N: Integer; J: JsonObject; JT: JsonToken; Out: OutStream; V: Variant; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        S5 := StrSubstNo('%1', Lib.PdfSize()); Lib.Log(S5);
    end;
    
}
