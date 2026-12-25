// Generated from the cells of corpus PR 2594 (BC 28.5): one test per cell and language, `da`: 1030, `en`: 1033, `de`: 1031.
codeunit 91610 "OVR Cells Message"
{
    Subtype = Test;

    var
        Asked: Text;

    [Test]
    [HandlerFunctions('Msg')]
    procedure da_msg_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_msg_frvalue(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure da_msg_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_msg_v(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure da_msg_rowopt()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_msg_rowopt(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure da_msg_int_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_msg_int_v(1030, 1033, R), R, '5');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure da_msg_unused_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_msg_unused_v(1030, 1033, R), R, 'abc');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure da_msg_const_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_msg_const_v(1030, 1033, R), R, '1');
    end;

    [Test]
    procedure da_msg_bare_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_msg_bare_v(1030, 1033, R), R, 'ERR TypeConversion: Udtrykket Microsoft.Dynamics.Nav.Runtime.NavIndirectValue kan ikke typekonverteres til en Microsoft.Dynamics.Nav.Runtime.NavText-værdi.');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure da_msg_text_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_msg_text_v(1030, 1033, R), R, 'hello');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure en_msg_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_msg_frvalue(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure en_msg_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_msg_v(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure en_msg_rowopt()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_msg_rowopt(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure en_msg_int_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_msg_int_v(1033, 1030, R), R, '5');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure en_msg_unused_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_msg_unused_v(1033, 1030, R), R, 'abc');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure en_msg_const_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_msg_const_v(1033, 1030, R), R, '1');
    end;

    [Test]
    procedure en_msg_bare_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_msg_bare_v(1033, 1030, R), R, 'ERR TypeConversion: The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.NavText value.');
    end;

    [Test]
    [HandlerFunctions('Msg')]
    procedure en_msg_text_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_msg_text_v(1033, 1030, R), R, 'hello');
    end;

    [TryFunction]
    local procedure C_msg_frvalue(Lang: Integer; Other: Integer; var R: Text)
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
        Asked := '<no handler>';
        Message('%1', FR.Value);
        R := Asked;
    end;

    [TryFunction]
    local procedure C_msg_v(Lang: Integer; Other: Integer; var R: Text)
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
        Asked := '<no handler>';
        Message('%1', V);
        R := Asked;
    end;

    [TryFunction]
    local procedure C_msg_rowopt(Lang: Integer; Other: Integer; var R: Text)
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
        Asked := '<no handler>';
        N := 5;
        W := Row.Opt::Posted;
        Row.Opt := Row.Opt::Posted;
        W := Row.Opt;
        Message('%1', W);
        R := Asked;
    end;

    [TryFunction]
    local procedure C_msg_int_v(Lang: Integer; Other: Integer; var R: Text)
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
        Asked := '<no handler>';
        N := 5;
        W := Row.Opt::Posted;
        Row.Opt := Row.Opt::Posted;
        W := Row.Opt;
        Message('%1', N);
        R := Asked;
    end;

    [TryFunction]
    local procedure C_msg_unused_v(Lang: Integer; Other: Integer; var R: Text)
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
        Asked := '<no handler>';
        Message('abc', V);
        R := Asked;
    end;

    [TryFunction]
    local procedure C_msg_const_v(Lang: Integer; Other: Integer; var R: Text)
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
        Asked := '<no handler>';
        W := Row.Opt::Posted;
        Message('%1', W);
        R := Asked;
    end;

    [TryFunction]
    local procedure C_msg_bare_v(Lang: Integer; Other: Integer; var R: Text)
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
        Asked := '<no handler>';
        Message(V);
        R := Asked;
    end;

    [TryFunction]
    local procedure C_msg_text_v(Lang: Integer; Other: Integer; var R: Text)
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
        Asked := '<no handler>';
        W := 'hello';
        Message('%1', W);
        R := Asked;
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

    [MessageHandler]
    procedure Msg(Message: Text[1024])
    begin
        Asked := Message;
    end;
}
