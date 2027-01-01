codeunit 50100 "Held Kinds"
{
    procedure Kind(V: Variant): Text
    begin
        if V.IsTextConstant() then
            exit('TextConst|' + Format(V));
        if V.IsText() then
            exit('Text|' + Format(V));
        exit('Other|' + Format(V));
    end;

    procedure Check(Expected: Text; V: Variant)
    begin
        if Kind(V) <> Expected then
            Error('%1, not %2', Kind(V), Expected);
    end;

    [IntegrationEvent(false, false)]
    procedure OnValue(V: Variant; var Seen: Text)
    begin
    end;

    procedure Other_Give(): Variant
    begin
        exit(OtherLbl);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Held Kinds", 'OnValue', '', false, false)]
    local procedure HandleValue(V: Variant; var Seen: Text)
    begin
        Seen := Kind(V);
    end;

    var
        OtherLbl: Label 'OtherLbl';
}

codeunit 50101 "Held Neighbors"
{
    Subtype = Test;

    var
        Held: Codeunit "Held Kinds";
        Global: Variant;
        GlobalArray: array[2] of Variant;
        Lbl: Label 'HelloLbl';
        Tc: TextConst ENU = 'HelloEn';
        Both: TextConst ENU = 'HelloEn', DAN = 'HejDa';

    [Test]
    procedure LocalLabel_ArrayElement()
    var
        Loc: Label 'LocLbl';
        A: array[2] of Variant;
    begin
        A[1] := Loc;
        Held.Check('Text|LocLbl', A[1]);
    end;

    [Test]
    procedure LocalLabel_ParenLocalVariant()
    var
        Loc: Label 'LocLbl';
        V: Variant;
    begin
        V := (Loc);
        Held.Check('TextConst|LocLbl', V);
    end;

    [Test]
    procedure GlobalLabel_GlobalVariant()
    begin
        Global := Lbl;
        Held.Check('Text|HelloLbl', Global);
    end;

    [Test]
    procedure GlobalLabel_GlobalArrayElement()
    begin
        GlobalArray[1] := Lbl;
        Held.Check('Text|HelloLbl', GlobalArray[1]);
    end;

    [Test]
    procedure GlobalLabel_Helper_LocalVariant()
    begin
        Helper_Assign();
    end;

    local procedure Helper_Assign()
    var
        V: Variant;
    begin
        V := Lbl;
        Held.Check('TextConst|HelloLbl', V);
    end;

    [Test]
    procedure GlobalLabel_Helper_Exit()
    begin
        Held.Check('TextConst|HelloLbl', Give());
    end;

    local procedure Give(): Variant
    begin
        exit(Lbl);
    end;

    [Test]
    procedure LocalLabel_Exit()
    begin
        Held.Check('Text|LocLbl', GiveLocal());
    end;

    local procedure GiveLocal(): Variant
    var
        Loc: Label 'LocLbl';
    begin
        exit(Loc);
    end;

    [Test]
    procedure GlobalLabel_Exit_OtherObject()
    begin
        Held.Check('Text|OtherLbl', Held.Other_Give());
    end;

    [Test]
    procedure GlobalLabel_NamedReturn()
    begin
        Held.Check('TextConst|HelloLbl', Named());
    end;

    local procedure Named() R: Variant
    begin
        R := Lbl;
    end;

    [Test]
    procedure LocalLabel_NamedReturn()
    begin
        Held.Check('Text|LocLbl', NamedLocal());
    end;

    local procedure NamedLocal() R: Variant
    var
        Loc: Label 'LocLbl';
    begin
        R := Loc;
    end;

    [Test]
    procedure GlobalLabel_Argument_OtherObject()
    begin
        Held.Check('Text|HelloLbl', Lbl);
    end;

    [Test]
    procedure GlobalLabel_Argument_SameObject()
    begin
        Take(Lbl);
    end;

    local procedure Take(V: Variant)
    begin
        Held.Check('TextConst|HelloLbl', V);
    end;

    [Test]
    procedure GlobalLabel_Argument_Public_SameObject()
    begin
        TakePublic(Lbl);
    end;

    procedure TakePublic(V: Variant)
    begin
        Held.Check('Text|HelloLbl', V);
    end;

    [Test]
    procedure LocalLabel_Event()
    var
        Loc: Label 'LocLbl';
        Seen: Text;
    begin
        Held.OnValue(Loc, Seen);
        if Seen <> 'Text|LocLbl' then
            Error(Seen);
    end;

    [Test]
    procedure EnuTextConst_Event()
    var
        Seen: Text;
    begin
        Held.OnValue((Tc), Seen);
        if Seen <> 'Text|HelloEn' then
            Error(Seen);
    end;

    [Test]
    procedure EnuTextConst_Exit_Paren()
    begin
        Held.Check('Text|HelloEn', GiveEnu());
    end;

    local procedure GiveEnu(): Variant
    begin
        exit((Tc));
    end;

    [Test]
    procedure BothTextConst_ReadIn1030()
    var
        Read: Text;
    begin
        GlobalLanguage(1030);
        Read := Both;
        if Read <> 'HejDa' then
            Error(Read);
    end;

    [Test]
    procedure BothTextConst_HeldThenLanguageChanges()
    var
        V: Variant;
        Read: Text;
    begin
        GlobalLanguage(1033);
        V := Both;
        GlobalLanguage(1030);
        Held.Check('TextConst|HejDa', V);
        Read := V;
        if Read <> 'HejDa' then
            Error(Read);
    end;

    [Test]
    procedure BothTextConst_Held_IntoRecordField()
    var
        Row: Record "Held Row" temporary;
        V: Variant;
    begin
        V := Both;
        Row.Value := V;
        Error(Row.Value);
    end;

    // A name in parentheses was a Text before: a reader that is no kind test stays a clean pass.
    [Test]
    procedure EnuTextConst_Paren_IntoRecordField()
    var
        Row: Record "Held Row" temporary;
        V: Variant;
    begin
        V := (Tc);
        Row.Value := V;
        if Row.Value <> 'HelloEn' then
            Error(Row.Value);
    end;

    [Test]
    procedure GlobalLabel_Helper_ReadAsText()
    var
        Read: Text;
    begin
        Read := Give();
        if Read <> 'HelloLbl' then
            Error(Read);
    end;
}

table 50100 "Held Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Value; Text[50]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50102 "Held Not A Test"
{
    var
        Lbl: Label 'HelloLbl';

    procedure Run(Held: Codeunit "Held Kinds")
    var
        V: Variant;
    begin
        V := (Lbl);
        Held.Check('Text|HelloLbl', V);
    end;
}

codeunit 50103 "Held Neighbors Other Caller"
{
    Subtype = Test;

    [Test]
    procedure GlobalLabel_NotATestCodeunit()
    var
        Subject: Codeunit "Held Not A Test";
        Held: Codeunit "Held Kinds";
    begin
        Subject.Run(Held);
    end;
}
