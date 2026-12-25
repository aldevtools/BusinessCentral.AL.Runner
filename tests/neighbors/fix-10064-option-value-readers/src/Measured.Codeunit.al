// Issues 10064 and 10095: what a reader gets from the FieldRef.Value of an Option field whose OptionCaption a da-DK file
// translates. Codeunit "OVR Measured": the readers corpus PR 2594 measures, with its values
// (localization/app-xliff/TranslatedOptionValueReadersDa.al). Codeunit "OVR Next": the shapes next to them; a test there
// fails with the value it got, so that a difference to main shows.
codeunit 91601 "OVR Measured"
{
    Subtype = Test;

    var
        Asked: Text;

    [Test]
    procedure StrSubstNo_FieldRef()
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
        R := StrSubstNo('%1', FR.Value);
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure StrSubstNo_Variant()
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
        R := StrSubstNo('%1', V);
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure StrSubstNo_ConstantInVariant()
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
        V := Row.Opt::Posted;
        R := StrSubstNo('%1', V);
        GlobalLanguage(1033);
        if R <> '1' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure StrSubstNo_Hash()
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
        R := StrSubstNo('#1##########', V);
        GlobalLanguage(1033);
        if R <> 'Bogført     ' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Format_FieldRef()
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
        R := Format(FR.Value);
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Format_Variant()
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
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Format_Number9()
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
        R := Format(V, 0, 9);
        GlobalLanguage(1033);
        if R <> '1' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Format_TextToken()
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
        R := Format(V, 0, '<Text>');
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Format_NumberToken()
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
        R := Format(V, 0, '<Number>');
        GlobalLanguage(1033);
        if R <> '1' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Format_Standard0()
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
        R := Format(V, 0, '<Standard Format,0>');
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Format_Length10()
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
        R := Format(V, 10);
        GlobalLanguage(1033);
        if R <> 'Bogført   ' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Assign_Text()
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
        asserterror R := V;
        R := GetLastErrorCode();
        GlobalLanguage(1033);
        if R <> 'TypeConversion' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Assign_Code()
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
        asserterror C := V;
        R := GetLastErrorCode();
        GlobalLanguage(1033);
        if R <> 'TypeConversion' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Assign_Integer()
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
        I := V;
        R := Format(I);
        GlobalLanguage(1033);
        if R <> '1' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Assign_Option()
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
        O := V;
        R := Format(O);
        GlobalLanguage(1033);
        if R <> 'Posted' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure TextParameter_FieldRef()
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
        R := TakeText(FR.Value);
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure WriteIntoTextField()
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
        FR2.Value := V;
        R := Format(FR2.Value);
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure WriteIntoCodeField()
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
        FR2 := RR.Field(2);
        FR2.Value := V;
        R := Format(FR2.Value);
        GlobalLanguage(1033);
        if R <> 'BOGFØRT' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure WriteIntoIntegerField()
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
        FR2 := RR.Field(1);
        FR2.Value := V;
        R := Format(FR2.Value);
        GlobalLanguage(1033);
        if R <> '1' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure WriteIntoOptionField()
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
        FR2.Value := V;
        R := Format(FR2.Value) + '|' + Format(FR2.Value, 0, 2);
        GlobalLanguage(1033);
        if R <> 'Bogført|1' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure FieldRef_SetRange()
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
        FR.SetRange(V);
        R := FR.GetFilter();
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure FieldRef_SetFilter()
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
        FR.SetFilter('%1', V);
        R := FR.GetFilter();
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Record_SetRange()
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
        Row.SetRange(Opt, V);
        R := Row.GetFilter(Opt);
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Record_GetFilters()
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
        Row.SetRange(Opt, V);
        R := Row.GetFilters();
        GlobalLanguage(1033);
        if R <> 'Valgfelt: Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Record_SetFilter()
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
        Row.SetFilter(Opt, '%1', V);
        R := Row.GetFilter(Opt);
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Record_SetFilter_CodeField()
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
        Row.SetFilter(NoCap, '%1', V);
        R := Row.GetFilter(NoCap);
        GlobalLanguage(1033);
        if R <> 'BOGFØRT' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure FieldRef_TestField()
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
        FR2 := RR2.Field(3);
        asserterror FR2.TestField(V);
        R := GetLastErrorText();
        GlobalLanguage(1033);
        if R <> 'Valgfelt skal være lig med ''Bogført''  i TC Række: Nøgle=0. Den aktuelle værdi er ''Kladde''.' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Error_FieldRef()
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
        asserterror Error('%1', FR.Value);
        R := GetLastErrorText();
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Error_Variant()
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
        asserterror Error('%1', V);
        R := GetLastErrorText();
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Switch_1033_1030()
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
        GlobalLanguage(1030);
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure Switch_1030_1033()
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
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'Posted Cap' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure StoredRow_Format()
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
        Row.DeleteAll();
        Row.K := 1;
        Row.Insert();
        RR2.Open(Database::"LT DK Row");
        RR2.FindFirst();
        V := RR2.Field(3).Value;
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'Bogført' then
            Error('got [%1]', R);
    end;

    [Test]
    procedure StoredRow_StrSubstNo()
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
        Row.DeleteAll();
        Row.K := 1;
        Row.Insert();
        RR2.Open(Database::"LT DK Row");
        RR2.FindFirst();
        R := StrSubstNo('%1', RR2.Field(3).Value);
        GlobalLanguage(1033);
        if R <> 'Bogført' then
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
