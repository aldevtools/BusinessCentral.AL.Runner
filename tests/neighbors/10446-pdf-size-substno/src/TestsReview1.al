// Review round 1 of the pull request (shapes of the size text beyond the reporter's):
// each equals main (not run).
codeunit 97630 "N46 R01"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure FieldStoreThenLog()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Txt := P.T(); R.Insert(); R.Get(1); Lib.Log(R.Txt);
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97631 "N46 R02"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure FieldStoreThenCompare()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Txt := P.T(); R.Insert(); R.Get(1); if R.Txt = 'size 5' then Error('eq');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97632 "N46 R03"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure FieldStoreModifyFind()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Insert(); R.Txt := P.T(); R.Modify(); R.FindFirst(); if R.Count() <> 1 then Error('c');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97633 "N46 R04"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure MessageValue()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        Message('%1', P.T());
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97634 "N46 R05"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure ErrorValue()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        asserterror Error('%1', P.T());
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97635 "N46 R06"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure ConcatThenMessage()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := P.T() + ' tail'; Message(T);
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97636 "N46 R07"
{
    Subtype = Test;
    [Test]
    procedure ConcatThenLog()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := P.T() + ' tail'; Lib.Log(T);
    end;
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97637 "N46 R08"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure ShortTextVar()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        S5 := StrSubstNo('a long text of more than five %1', Lib.PdfSize());
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97638 "N46 R09"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure ShortTextVarAssertError()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        asserterror S5 := StrSubstNo('a long text of more than five %1', Lib.PdfSize()); if GetLastErrorCode() = '' then Error('no error');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97639 "N46 R10"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure ShortField()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Short := StrSubstNo('a long text of more than ten %1', Lib.PdfSize());
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97640 "N46 R11"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure CodeVar()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        Cd := P.T();
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97641 "N46 R12"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure CodeField()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.C := P.T();
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97642 "N46 R13"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure JsonAddWrite()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        J.Add('k', P.T()); J.WriteTo(T); if StrLen(T) = 0 then Error('e');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97643 "N46 R14"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure JsonAddOnly()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        J.Add('k', P.T());
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97644 "N46 R15"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure TextBuilder()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        TB.Append(P.T()); T := TB.ToText(); if TB.Length() = 0 then Error('e');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97645 "N46 R16"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure OutStreamWrite()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        Tmp.Data.CreateOutStream(Out); Out.WriteText(P.T()); if Tmp.Data.Length() = 6 then Error('six');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97646 "N46 R17"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure FormatOfText()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := Format(P.T()); Message(T);
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97647 "N46 R18"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure ContainsMethod()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        if P.T().Contains('5') then Error('c');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97648 "N46 R19"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure EvaluateIt()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        if Evaluate(N, P.T()) then Error('c');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97649 "N46 R20"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure CaseOf()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        case P.T() of 'size 5': Error('c'); end;
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97650 "N46 R21"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure ListAddContains()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        L.Add(P.T()); if L.Contains('size 5') then Error('c');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97651 "N46 R22"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure ListAddGetLog()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        L.Add(P.T()); Lib.Log(L.Get(1));
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97652 "N46 R23"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure VariantCompare()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        V := P.T(); if V = 'size 5' then Error('c');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97653 "N46 R24"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure NestedSubstNoMessage()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        Message(StrSubstNo('%1', P.T()));
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97654 "N46 R25"
{
    Subtype = Test;
    [Test]
    procedure NotEmpty()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        if P.T() = '' then Error('empty');
    end;
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97655 "N46 R26"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure SetRange()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.SetRange(Txt, P.T()); if R.IsEmpty() then;
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97656 "N46 R27"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure ErrorVar()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := P.T(); asserterror Error(T); if GetLastErrorText() = '' then Error('e');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97657 "N46 R28"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure ErrorInfoMsg()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        EI.Message := P.T(); asserterror Error(EI);
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97658 "N46 R29"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure TwoMarkedEqual()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        if P.T() <> P.T() then Error('differ');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97659 "N46 R30"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure TwoMarkedDifferentTemplates()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        if StrSubstNo('%1', Lib.PdfSize()) = StrSubstNo('%1%1', Lib.PdfSize()) then Error('equal');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97660 "N46 R31"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure DictKey()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        D.Add(P.T(), 'x');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97661 "N46 R32"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure DictValueGet()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        D.Add('k', P.T()); if D.Get('k') = 'size 5' then Error('c');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97662 "N46 R33"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure ValidateField()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Validate(Txt, P.T());
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97663 "N46 R34"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure UpperMethod()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := P.T().ToUpper();
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97664 "N46 R35"
{
    Subtype = Test;
    [Test]
    procedure UnusedValue()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := StrSubstNo('plain', Lib.PdfSize()); if T <> 'plain' then Error(T);
    end;
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97665 "N46 R36"
{
    Subtype = Test;
    [Test]
    procedure PercentTwoOnly()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := StrSubstNo('%2', Lib.PdfSize(), 'b'); if T <> 'b' then Error(T);
    end;
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97666 "N46 R37"
{
    Subtype = Test;
    [Test]
    procedure HashInPlainText()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := StrSubstNo('No. #%1', Lib.PdfSize()); Lib.Log(T);
    end;
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97667 "N46 R38"
{
    Subtype = Test;
    [Test]
    procedure VariantHoldsSize()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        V := Lib.PdfSize(); Lib.Log(StrSubstNo('%1', V));
    end;
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97668 "N46 R39"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure StrLenVar()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := P.T(); N := StrLen(T);
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97669 "N46 R40"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure MaxStrLenIndex()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := P.T(); if T[1] = 's' then Error('s');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97670 "N46 R41"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure IsolatedStorage()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        IsolatedStorage.Set('k', P.T()); if IsolatedStorage.Get('k', T) then Message(T);
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97671 "N46 R42"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure TextConstCompareLonger()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := P.T(); if T > 'a' then Error('gt');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97672 "N46 R43"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure PadStr()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := P.T(); Message(DelChr(T, '=', 's'));
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97673 "N46 R44"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure CopyStr()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := P.T(); Message(LowerCase(T));
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97674 "N46 R45"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure AssertErrorExpected()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        asserterror Error(P.T()); 
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97675 "N46 R46"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure SecretText()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        T := P.T(); Sec := T; 
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97676 "N46 R47"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure XmlText()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        X := XmlText.Create(P.T()); X.WriteTo(T); Message(T);
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97677 "N46 R48"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure TestFieldMsg()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Txt := P.T(); R.TestField(Txt, 'size 5');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97678 "N46 R49"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure FieldRefValue()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Txt := P.T(); R.Insert(); RR.GetTable(R); FR := RR.Field(2); T := Format(FR.Value); Message(T);
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97679 "N46 R50"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure RecordFormat()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Txt := P.T(); T := Format(R); Message(T);
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97680 "N46 R51"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure InsertCommitRead()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Txt := P.T(); R.Insert(); Commit(); R2.Get(1); if R2.Txt <> '' then Lib.Log(R2.Txt);
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97681 "N46 R52"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure TransferFields()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Txt := P.T(); R.Insert(); R2 := R; R2.Id := 2; R2.Insert(); if R2.Count() <> 2 then Error('n');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}

codeunit 97682 "N46 R53"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('MH')]
    procedure FieldKeySort()
    var
        Lib: Codeunit "N46 Lib"; P: Codeunit "N46 P"; R: Record "N46 TextRow"; R2: Record "N46 TextRow"; Tmp: Record "N46 Row" temporary;
        T: Text; S5: Text[5]; Cd: Code[20]; N: Integer; J: JsonObject; TB: TextBuilder; Out: OutStream; L: List of [Text];
        D: Dictionary of [Text, Text]; V: Variant; EI: ErrorInfo; Sec: SecretText; X: XmlText; RR: RecordRef; FR: FieldRef;
    begin
        R.DeleteAll();
        R.Id := 1; R.Txt := P.T(); R.Insert(); R.Id := 2; R.Txt := 'b'; R.Insert(); R.SetCurrentKey(Txt); R.FindFirst(); if R.Id = 1 then Error('first is 1');
        if false then Message('x');
    end;
    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
    end;
}
