// Issues 10064 and 10095: what a reader gets from the FieldRef.Value of an Option field whose OptionCaption a da-DK file
// translates. Codeunit "OVR Measured": the readers corpus PR 2594 measures, with its values
// (localization/app-xliff/TranslatedOptionValueReadersDa.al). Codeunit "OVR Next": the shapes next to them; a test there
// fails with the value it got, so that a difference to main shows.
codeunit 91602 "OVR Next"
{
    Subtype = Test;

    var
        Asked: Text;

    [Test]
    procedure VariantCopy_Format()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        V2 := V;
        R := Format(V2);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure VariantParameter_Format()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        R := FormatVariant(V);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure VariantArray_Format()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        Vs[1] := V;
        R := Format(Vs[1]);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure VariantReturn_Format()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        V2 := PassOn(V);
        R := Format(V2);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure Switch_StrSubstNo()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        GlobalLanguage(1033);
        R := StrSubstNo('%1', V);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure Language_1031_NoFile()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        GlobalLanguage(1031);
        R := Format(V);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure FirstMember()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        RR2.Open(Database::"LT DK Row");
        R := Format(RR2.Field(3).Value);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure OrdinalPastMembers()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        Row.Opt := 7;
        RR.GetTable(Row);
        FR := RR.Field(3);
        V := FR.Value;
        R := Format(V);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure NoUnit_Format()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        Row.NoUnit := Row.NoUnit::Two;
        RR.GetTable(Row);
        R := Format(RR.Field(8).Value);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure NoOptionCaption_Format()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        Row.NoOptionCaption := Row.NoOptionCaption::Bb;
        RR.GetTable(Row);
        R := Format(RR.Field(9).Value);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure Text_Assign_FieldRef()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        R := FR.Value;
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure BoundedText_Assign_FieldRef()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        T30 := FR.Value;
        R := T30;
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure Code_Assign_FieldRef()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        C := FR.Value;
        R := C;
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure CodeParameter_FieldRef()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        R := TakeCode(FR.Value);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure BoundedTextParameter_FieldRef()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        R := TakeText30(FR.Value);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure TextField_Assign_FieldRef()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        Row.Txt := FR.Value;
        R := Row.Txt;
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure TextField_Assign_Variant()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        Row.Txt := V;
        R := Row.Txt;
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure TextField_Validate_Variant()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        Row.Validate(Txt, V);
        R := Row.Txt;
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure FieldRef_Validate_TextField()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        FR2 := RR.Field(4);
        FR2.Validate(V);
        R := Format(FR2.Value);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure FieldRef_Validate_OptionField()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        RR.Init();
        FR2 := RR.Field(3);
        FR2.Validate(V);
        R := Format(FR2.Value);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure Exit_FieldRefValue()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        R := ExitValue(FR);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure Compare_Text()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        R := Format(V = 'Bogført');
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure Compare_Option()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        R := Format(V = Row.Opt::Posted);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure IsOption()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        R := Format(V.IsOption()) + Format(V.IsInteger()) + Format(V.IsText());
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure Record_TestField()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        Row.Opt := Row.Opt::Draft;
        asserterror Row.TestField(Opt, V);
        R := GetLastErrorText();
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure FieldRef_SetRange_Pair()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        FR.SetRange(V, V);
        R := FR.GetFilter();
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure FieldRef_SetFilter_Range()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        FR.SetFilter('%1..%2', V, V);
        R := FR.GetFilter();
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure Record_SetRange_TextField()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        Row.SetRange(Txt, V);
        R := Row.GetFilter(Txt);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure Record_SetFilter_TextField()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        Row.SetFilter(Txt, '%1', V);
        R := Row.GetFilter(Txt);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure Record_SetRange_Constant()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        Row.SetRange(Opt, Row.Opt::Posted);
        R := Row.GetFilter(Opt);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure FieldRef_FieldError()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        asserterror FR.FieldError();
        R := GetLastErrorText();
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure Dialog_Confirm()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        if Confirm('%1', false, V) then;
        R := Asked;
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure Dialog_Message()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        Message('%1', FR.Value);
        R := Asked;
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure Row_Format()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        R := Format(Row.Opt);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure Variant_Of_RowField()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        V := Row.Opt;
        R := Format(V);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure StrSubstNo_Two()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        R := StrSubstNo('%1 %2', V, FR.Value);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure English_Format()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        GlobalLanguage(1033);
        V := FR.Value;
        R := Format(V);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    [Test]
    procedure English_NoUnit()
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        RR2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        V2: Variant;
        Vs: array[2] of Variant;
        O: Option Draft,Posted;
        C: Code[20];
        T30: Text[30];
        I: Integer;
        R: Text;
    begin
        Take(Row, RR, FR, V);
        GlobalLanguage(1033);
        Row.NoUnit := Row.NoUnit::Two;
        RR.GetTable(Row);
        V := RR.Field(8).Value;
        R := Format(V);
        GlobalLanguage(1033);
        Error('got [%1]', R);
    end;

    local procedure Take(var Row: Record "LT DK Row"; var RR: RecordRef; var FR: FieldRef; var V: Variant)
    begin
        GlobalLanguage(1030);
        Row.Init();
        Row.Opt := Row.Opt::Posted;
        RR.GetTable(Row);
        FR := RR.Field(3);
        V := FR.Value;
    end;

    local procedure TakeText(T: Text): Text
    begin
        exit(T);
    end;

    local procedure TakeText30(T: Text[30]): Text
    begin
        exit(T);
    end;

    local procedure TakeCode(C: Code[20]): Text
    begin
        exit(C);
    end;

    local procedure FormatVariant(V: Variant): Text
    begin
        exit(Format(V));
    end;

    local procedure PassOn(V: Variant): Variant
    begin
        exit(V);
    end;

    local procedure ExitValue(FR: FieldRef): Text
    begin
        exit(FR.Value);
    end;

    [ConfirmHandler]
    procedure ConfirmHandler(Question: Text[1024]; var Reply: Boolean)
    begin
        Asked := Question;
    end;

    [MessageHandler]
    procedure MessageHandler(Message: Text[1024])
    begin
        Asked := Message;
    end;
}
