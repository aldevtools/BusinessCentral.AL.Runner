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
