table 50102 "LVF Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Info; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

interface "LVF Reader"
{
    procedure Read(V: Variant): Text;
}

codeunit 50100 "LVF Other" implements "LVF Reader"
{
    var
        OwnLbl: Label 'own';

    procedure Read(V: Variant): Text
    begin
        exit(Kind(V));
    end;

    procedure Give(): Variant
    begin
        exit(OwnLbl);
    end;

    procedure Kind(V: Variant): Text
    begin
        if V.IsTextConstant() then
            exit('TextConstant');
        if V.IsText() then
            exit('Text');
        exit('other');
    end;

    [IntegrationEvent(false, false)]
    procedure OnRead(V: Variant; var Seen: Text)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LVF Other", 'OnRead', '', false, false)]
    local procedure HandleRead(V: Variant; var Seen: Text)
    begin
        Seen := Kind(V);
    end;
}

codeunit 50101 "LVF Labels"
{
    Subtype = Test;

    var
        PlainLbl: Label 'abc';
        MaxLbl: Label 'abc', MaxLength = 10;
        LockedLbl: Label 'abc', Locked = true;
        CommentLbl: Label 'abc', Comment = 'note';
        EnuTxt: TextConst ENU = 'abc';
        Other: Codeunit "LVF Other";
        GlobalV: Variant;

    [Test]
    procedure Plain_Assigned()
    var
        V: Variant;
    begin
        V := PlainLbl;
        Check(Other.Kind(V), 'TextConstant');
    end;

    [Test]
    procedure MaxLength_Assigned()
    var
        V: Variant;
    begin
        V := MaxLbl;
        Check(Other.Kind(V), 'TextConstant');
    end;

    // Main's answer. BC: TextConstant (corpus PR 2825); #7987.
    [Test]
    procedure Locked_Assigned()
    var
        V: Variant;
    begin
        V := LockedLbl;
        Check(Other.Kind(V), 'Text');
    end;

    // Main's answer. BC: TextConstant (corpus PR 2825); #7987.
    [Test]
    procedure Comment_Assigned()
    var
        V: Variant;
    begin
        V := CommentLbl;
        Check(Other.Kind(V), 'Text');
    end;

    [Test]
    procedure TextConst_Assigned()
    var
        V: Variant;
    begin
        V := EnuTxt;
        Check(Other.Kind(V), 'TextConstant');
    end;

    [Test]
    procedure Plain_ArgumentOfOtherCodeunit()
    begin
        Check(Other.Kind(PlainLbl), 'TextConstant');
    end;

    // Main's answer. BC: TextConstant (corpus PR 2825); #7987.
    [Test]
    procedure Locked_ArgumentOfOtherCodeunit()
    begin
        Check(Other.Kind(LockedLbl), 'Text');
    end;

    [Test]
    procedure Plain_ArgumentOfInterface()
    var
        Reader: Interface "LVF Reader";
    begin
        Reader := Other;
        Check(Reader.Read(PlainLbl), 'TextConstant');
    end;

    [Test]
    procedure Plain_ArgumentOfEvent()
    var
        Seen: Text;
    begin
        Other.OnRead(PlainLbl, Seen);
        Check(Seen, 'TextConstant');
    end;

    [Test]
    procedure Plain_ReturnedByOtherCodeunit()
    var
        V: Variant;
    begin
        V := Other.Give();
        Check(Other.Kind(V), 'TextConstant');
    end;

    [Test]
    procedure Plain_GlobalVariant()
    begin
        GlobalV := PlainLbl;
        Check(Other.Kind(GlobalV), 'TextConstant');
    end;

    // Main's answer. BC 28.5: TextConstant (a probe app, not yet a corpus case).
    [Test]
    procedure Plain_InParentheses()
    var
        V: Variant;
    begin
        V := (PlainLbl);
        Check(Other.Kind(V), 'Text');
    end;

    [Test]
    procedure Plain_LocalLabel()
    var
        V: Variant;
        LocalLbl: Label 'abc';
    begin
        V := LocalLbl;
        Check(Other.Kind(V), 'TextConstant');
    end;

    [Test]
    procedure Plain_ArrayElement()
    var
        V: Variant;
        Values: array[3] of Variant;
    begin
        Values[2] := PlainLbl;
        V := Values[2];
        Check(Other.Kind(V), 'TextConstant');
    end;

    [Test]
    procedure Plain_ThroughText()
    var
        V: Variant;
        T: Text;
    begin
        T := PlainLbl;
        V := T;
        Check(Other.Kind(V), 'Text');
    end;

    [Test]
    procedure Plain_FromTextList()
    var
        V: Variant;
        L: List of [Text];
    begin
        L.Add(PlainLbl);
        V := L.Get(1);
        Check(Other.Kind(V), 'Text');
    end;

    [Test]
    procedure Plain_PlusText()
    var
        V: Variant;
    begin
        V := PlainLbl + 'd';
        Check(Other.Kind(V), 'Text');
    end;

    [Test]
    procedure Locked_ReadAsText()
    var
        V: Variant;
        T: Text;
    begin
        V := LockedLbl;
        T := V;
        Check(T + Format(V), 'abcabc');
    end;

    [Test]
    procedure Locked_IsCode()
    var
        V: Variant;
    begin
        V := LockedLbl;
        Check(Format(V.IsCode()), Format(false));
    end;

    [Test]
    procedure Plain_ArgumentOfStrSubstNo()
    var
        V: Variant;
    begin
        V := PlainLbl;
        Check(StrSubstNo('%1', V), 'abc');
    end;

    [Test]
    procedure Plain_IntoFieldRefValue()
    var
        Row: Record "LVF Row";
        Ref: RecordRef;
        Field: FieldRef;
    begin
        Ref.GetTable(Row);
        Field := Ref.Field(2);
        Field.Value := PlainLbl;
        Check(Format(Field.Value()), 'abc');
    end;

    [Test]
    procedure Plain_IntoFieldFromVariant()
    var
        V: Variant;
        Row: Record "LVF Row";
    begin
        V := PlainLbl;
        Row.Info := V;
        Check(Row.Info, 'abc');
    end;

    local procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('got %1, expected %2', Got, Expected);
    end;
}

codeunit 50103 "LVF TextConst"
{
    Subtype = Test;

    var
        EnuTxt: TextConst ENU = 'abc';
        TwoTxt: TextConst ENU = 'abc', DEU = 'xyz';
        Other: Codeunit "LVF Other";

    [Test]
    procedure TextConst_ArgumentOfOtherCodeunit()
    begin
        Check(Other.Kind(EnuTxt), 'TextConstant');
    end;

    [Test]
    procedure TextConst_ArgumentOfInterface()
    var
        Reader: Interface "LVF Reader";
    begin
        Reader := Other;
        Check(Reader.Read(EnuTxt), 'TextConstant');
    end;

    [Test]
    procedure TextConst_TwoLanguages()
    var
        V: Variant;
    begin
        V := TwoTxt;
        Check(Other.Kind(V), 'TextConstant');
    end;

    local procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('got %1, expected %2', Got, Expected);
    end;
}
