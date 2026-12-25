// Generated from the cells of corpus PR 2594 (BC 28.5): one test per cell and language, `da`: 1030, `en`: 1033, `de`: 1031.
codeunit 91605 "OVR Cells Readers"
{
    Subtype = Test;

    [Test]
    procedure da_assign_text()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_assign_text(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_assign_code()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_assign_code(1030, 1033, R), R, 'BOGFØRT');
    end;

    [Test]
    procedure da_assign_text30()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_assign_text30(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_assign_text3()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_assign_text3(1030, 1033, R), R, 'ERR StringLengthExceeded: The length of the string is 7, but it must be less than or equal to 3 characters. Value: Bogført');
    end;

    [Test]
    procedure da_code_param()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_code_param(1030, 1033, R), R, 'BOGFØRT');
    end;

    [Test]
    procedure da_text30_param()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_text30_param(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_text3_param()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_text3_param(1030, 1033, R), R, 'ERR StringLengthExceeded: The length of the string is 7, but it must be less than or equal to 3 characters. Value: Bogført');
    end;

    [Test]
    procedure da_textfield_assign_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_textfield_assign_frvalue(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_textfield_assign_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_textfield_assign_v(1030, 1033, R), R, 'ERR TypeConversion: Udtrykket Microsoft.Dynamics.Nav.Runtime.NavIndirectValue kan ikke typekonverteres til en Microsoft.Dynamics.Nav.Runtime.NavText-værdi.');
    end;

    [Test]
    procedure da_rec_validate_text_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_validate_text_frvalue(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_rec_validate_text_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_validate_text_v(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_fr_validate_text_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_validate_text_frvalue(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_fr_validate_text_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_validate_text_v(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_exit_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_exit_frvalue(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure en_assign_text()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_assign_text(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_assign_code()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_assign_code(1033, 1030, R), R, 'POSTED CAP');
    end;

    [Test]
    procedure en_assign_text30()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_assign_text30(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_assign_text3()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_assign_text3(1033, 1030, R), R, 'ERR StringLengthExceeded: The length of the string is 10, but it must be less than or equal to 3 characters. Value: Posted Cap');
    end;

    [Test]
    procedure en_code_param()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_code_param(1033, 1030, R), R, 'POSTED CAP');
    end;

    [Test]
    procedure en_text30_param()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_text30_param(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_text3_param()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_text3_param(1033, 1030, R), R, 'ERR StringLengthExceeded: The length of the string is 10, but it must be less than or equal to 3 characters. Value: Posted Cap');
    end;

    [Test]
    procedure en_textfield_assign_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_textfield_assign_frvalue(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_textfield_assign_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_textfield_assign_v(1033, 1030, R), R, 'ERR TypeConversion: The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.NavText value.');
    end;

    [Test]
    procedure en_rec_validate_text_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_validate_text_frvalue(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_rec_validate_text_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_validate_text_v(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_fr_validate_text_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_validate_text_frvalue(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_fr_validate_text_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_validate_text_v(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_exit_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_exit_frvalue(1033, 1030, R), R, 'Posted Cap');
    end;

    [TryFunction]
    local procedure C_assign_text(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        T := FR.Value;
        R := T;
    end;

    [TryFunction]
    local procedure C_assign_code(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        C := FR.Value;
        R := C;
    end;

    [TryFunction]
    local procedure C_assign_text30(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        T30 := FR.Value;
        R := T30;
    end;

    [TryFunction]
    local procedure C_assign_text3(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        T3 := FR.Value;
        R := T3;
    end;

    [TryFunction]
    local procedure C_code_param(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        R := TakeCode(FR.Value);
    end;

    [TryFunction]
    local procedure C_text30_param(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        R := TakeText30(FR.Value);
    end;

    [TryFunction]
    local procedure C_text3_param(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        R := TakeText3(FR.Value);
    end;

    [TryFunction]
    local procedure C_textfield_assign_frvalue(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        Row.MLField := FR.Value;
        R := Row.MLField;
    end;

    [TryFunction]
    local procedure C_textfield_assign_v(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        Row.MLField := V;
        R := Row.MLField;
    end;

    [TryFunction]
    local procedure C_rec_validate_text_frvalue(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        Row.Validate(MLField, FR.Value);
        R := Row.MLField;
    end;

    [TryFunction]
    local procedure C_rec_validate_text_v(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        Row.Validate(MLField, V);
        R := Row.MLField;
    end;

    [TryFunction]
    local procedure C_fr_validate_text_frvalue(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        FR2 := RR.Field(4);
        FR2.Validate(FR.Value);
        R := Format(FR2.Value);
    end;

    [TryFunction]
    local procedure C_fr_validate_text_v(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        FR2 := RR.Field(4);
        FR2.Validate(V);
        R := Format(FR2.Value);
    end;

    [TryFunction]
    local procedure C_exit_frvalue(Lang: Integer; Other: Integer; var R: Text)
    var
        Row: Record "LT DK Row";
        RR: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        V: Variant;
        W: Variant;
        N: Variant;
        T: Text;
        T30: Text[30];
        T3: Text[3];
        C: Code[20];
        I: Integer;
    begin
        Take(Row, RR, FR, V);
        R := ExitValue(FR);
    end;

    local procedure Check(Done: Boolean; Got: Text; Want: Text)
    begin
        if not Done then
            Got := 'ERR ' + GetLastErrorCode() + ': ' + GetLastErrorText();
        GlobalLanguage(1033);
        if Got <> Want then
            Error('want [%1] got [%2]', Want, Got);
    end;

    local procedure Take(var Row: Record "LT DK Row"; var RR: RecordRef; var FR: FieldRef; var V: Variant)
    begin
        Row.Init();
        Row.Opt := Row.Opt::Posted;
        RR.GetTable(Row);
        FR := RR.Field(3);
        V := FR.Value;
        Row.Reset();
    end;

    local procedure TakeText(T: Text): Text
    begin
        exit(T);
    end;

    local procedure TakeText30(T: Text[30]): Text
    begin
        exit(T);
    end;

    local procedure TakeText3(T: Text[3]): Text
    begin
        exit(T);
    end;

    local procedure TakeCode(C: Code[20]): Text
    begin
        exit(C);
    end;

    local procedure ExitValue(FR: FieldRef): Text
    begin
        exit(FR.Value);
    end;
}
