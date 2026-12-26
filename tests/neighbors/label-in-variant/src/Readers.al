// What reads or writes a Variant that holds a Label, next to the kind tests (Labels.al).
codeunit 50104 "LVF Writer"
{
    [IntegrationEvent(false, false)]
    procedure OnWrite(var V: Variant)
    begin
    end;

    [IntegrationEvent(false, false, true)]
    procedure OnWriteIsolated(var V: Variant)
    begin
    end;

    [TryFunction]
    procedure TryWrite(var V: Variant)
    begin
        OnWrite(V);
    end;
}

codeunit 50105 "LVF Write Subscriber"
{
    var
        SubscriberLbl: Label 'abc';

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LVF Writer", 'OnWrite', '', false, false)]
    local procedure WriteThenFail(var V: Variant)
    begin
        V := SubscriberLbl;
        Error('stop');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LVF Writer", 'OnWriteIsolated', '', false, false)]
    local procedure WriteThenFailIsolated(var V: Variant)
    begin
        V := SubscriberLbl;
        Error('stop');
    end;
}

codeunit 50106 "LVF Single"
{
    SingleInstance = true;

    var
        Held: Variant;
        HeldLbl: Label 'abc';

    procedure Fill()
    begin
        Held := HeldLbl;
    end;

    procedure Get(): Variant
    begin
        exit(Held);
    end;
}

page 50107 "LVF Variant Page"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Shown; Shown) { }
            field(Hidden; Shown) { ExtendedDatatype = Masked; }
        }
    }

    trigger OnOpenPage()
    begin
        Shown := PageLbl;
    end;

    var
        Shown: Variant;
        PageLbl: Label 'abc';
}

codeunit 50108 "LVF Readers"
{
    Subtype = Test;

    var
        EnuTxt: TextConst ENU = 'abc';
        PlainLbl: Label 'abc';
        TrueLbl: Label 'true';
        GlobalV: Variant;
        Other: Codeunit "LVF Other";
        Writer: Codeunit "LVF Writer";

    [Test]
    procedure Alias_ParameterWritten()
    var
        T: Text;
    begin
        T := 'new';
        GlobalV := PlainLbl;
        WriteParameter(GlobalV, T, 'Text|new');
    end;

    [Test]
    procedure Alias_GlobalWritten()
    var
        T: Text;
    begin
        T := 'new';
        GlobalV := PlainLbl;
        WriteGlobal(GlobalV, T, 'Text|new');
    end;

    [Test]
    procedure Alias_EmptyParameterWritten()
    var
        T: Text;
    begin
        T := 'new';
        Clear(GlobalV);
        WriteParameter(GlobalV, T, 'Text|new');
    end;

    [Test]
    procedure Alias_EmptyGlobalWritten()
    var
        T: Text;
    begin
        T := 'new';
        Clear(GlobalV);
        WriteGlobal(GlobalV, T, 'Text|new');
    end;

    [Test]
    procedure Read_InListTextConst()
    var
        V: Variant;
    begin
        V := EnuTxt;
        asserterror
            if V in ['abc', 'def'] then
                Error('yes');
        Check(GetLastErrorCode(), 'InvalidComparison');
    end;

    // An empty global Variant passed by var while nothing writes either of the two: no assumption.
    [Test]
    procedure Alias_EmptyNothingWritten()
    begin
        Clear(GlobalV);
        ReadEmpty(GlobalV);
    end;

    local procedure ReadEmpty(var V: Variant)
    var
        W: Variant;
    begin
        W := GlobalV;
        Check(Format(W), Format(V));
        ResetWhileEmpty();
    end;

    local procedure ResetWhileEmpty()
    begin
        ClearAll();
    end;

    [Test]
    procedure Alias_ParameterGetsLabel()
    begin
        GlobalV := 1;
        WriteParameter(GlobalV, PlainLbl, 'TextConstant|abc');
    end;

    [Test]
    procedure Alias_GlobalGetsLabel()
    begin
        GlobalV := 1;
        WriteGlobal(GlobalV, PlainLbl, 'TextConstant|abc');
    end;

    [Test]
    procedure Subscriber_AssertError()
    var
        V: Variant;
    begin
        asserterror Writer.OnWrite(V);
        Check(Shape(V), 'TextConstant|abc');
    end;

    [Test]
    procedure Subscriber_TryFunction()
    var
        V: Variant;
    begin
        V := 1;
        if Writer.TryWrite(V) then;
        Check(Shape(V), 'TextConstant|abc');
    end;

    [Test]
    procedure Subscriber_Isolated()
    var
        V: Variant;
    begin
        V := 1;
        Writer.OnWriteIsolated(V);
        Check(Shape(V), 'TextConstant|abc');
    end;

    [Test]
    procedure Read_Condition()
    var
        V: Variant;
    begin
        V := TrueLbl;
        asserterror
            if V then
                Error('is true');
        Check(GetLastErrorCode(), 'TypeConversion:Format');
    end;

    [Test]
    procedure Read_IntoInteger()
    var
        V: Variant;
        I: Integer;
    begin
        V := PlainLbl;
        asserterror I := V;
        Check(GetLastErrorText(true), GetLastErrorText());
    end;

    [Test]
    procedure Read_IntoRecord()
    var
        V: Variant;
        Row: Record "LVF Row";
    begin
        V := PlainLbl;
        asserterror Row := V;
        Check(GetLastErrorText(), 'Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavTextConstant to Microsoft.Dynamics.Nav.Runtime.INavRecordHandle.');
    end;

    [Test]
    procedure Read_IntoRecordRef()
    var
        V: Variant;
        Ref: RecordRef;
    begin
        V := PlainLbl;
        asserterror Ref := V;
        Check(GetLastErrorCode(), 'TypeConversion');
    end;

    [Test]
    procedure Read_IntoRecordId()
    var
        V: Variant;
        Id: RecordId;
    begin
        V := PlainLbl;
        asserterror Id := V;
        Check(GetLastErrorCode(), 'TypeConversion');
    end;

    // BC raises for every Variant left of `in`; the runner raises for a Label or a TextConst and answers as for a Text
    // for the other values (issue 11966).
    [Test]
    procedure Read_InList()
    var
        V: Variant;
        Seen: Text;
    begin
        V := PlainLbl;
        Seen := 'no';
        asserterror
            if V in ['abc', 'def'] then
                Seen := 'yes';
        Check(GetLastErrorCode(), 'InvalidComparison');
        Check(Seen, 'no');
    end;

    [Test]
    procedure Read_Case()
    var
        V: Variant;
        Seen: Text;
    begin
        V := PlainLbl;
        Seen := 'no';
        asserterror
            case V of
                'abc':
                    Seen := 'yes';
            end;
        Check(Seen + GetLastErrorText(), 'noUnable to compare operands of type NavVariant with NavVariant.');
    end;

    [Test]
    procedure Read_TextInVariants()
    var
        V: Variant;
        T: Text;
        Seen: Text;
    begin
        V := PlainLbl;
        T := 'abc';
        Seen := 'no';
        if T in [V] then
            Seen := 'yes';
        T := 'abd';
        if T in [V] then
            Seen += ' and abd';
        Check(Seen, 'yes');
    end;

    [Test]
    procedure Read_CaseOfVariant()
    var
        V: Variant;
        T: Text;
        Seen: Text;
    begin
        V := PlainLbl;
        T := 'abc';
        Seen := 'no';
        case T of
            V:
                Seen := 'yes';
        end;
        Check(Seen, 'yes');
    end;

    [Test]
    procedure SingleInstance_FilledFirst()
    var
        Single: Codeunit "LVF Single";
    begin
        Single.Fill();
        Check(Shape(Single.Get()), 'TextConstant|abc');
    end;

    [Test]
    procedure Page_VariantControl()
    var
        P: TestPage "LVF Variant Page";
    begin
        P.OpenView();
        Check(P.Shown.Value(), 'abc');
        P.Shown.AssertEquals('abc');
    end;

    [Test]
    procedure Page_VariantControlMasked()
    var
        P: TestPage "LVF Variant Page";
    begin
        P.OpenView();
        Check(Format(StrLen(P.Hidden.Value())), '10');
    end;

    local procedure WriteParameter(var V: Variant; New: Variant; Expected: Text)
    begin
        V := New;
        Check(Shape(GlobalV), Expected);
    end;

    local procedure WriteGlobal(var V: Variant; New: Variant; Expected: Text)
    begin
        GlobalV := New;
        Check(Shape(V), Expected);
    end;

    local procedure Shape(V: Variant): Text
    begin
        exit(Other.Kind(V) + '|' + Format(V));
    end;

    local procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('got %1, expected %2', Got, Expected);
    end;
}

// The second test codeunit that reads the SingleInstance global of the first (its fingerprint, al-vm `single_track.rs`).
codeunit 50109 "LVF Readers Second"
{
    Subtype = Test;

    [Test]
    procedure SingleInstance_ReadBySecond()
    var
        Single: Codeunit "LVF Single";
        V: Variant;
    begin
        V := Single.Get();
        if Format(V) = '' then
            Single.Fill();
        V := Single.Get();
        if not V.IsTextConstant() then
            Error('no TextConstant');
    end;
}
