// Generated from the cells of corpus PR 2594 (BC 28.5): one test per cell and language, `da`: 1030, `en`: 1033, `de`: 1031.
codeunit 91606 "OVR Cells Errors"
{
    Subtype = Test;

    [Test]
    procedure da_fr_testfield_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_testfield_v(1030, 1033, R), R, 'ERR TestField: Valgfelt skal være lig med ''Bogført''  i TC Række: Nøgle=0. Den aktuelle værdi er ''Kladde''.');
    end;

    [Test]
    procedure da_testfield_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_testfield_frvalue(1030, 1033, R), R, 'ERR TestField: Valgfelt skal være lig med ''Bogført''  i TC Række: Nøgle=0. Den aktuelle værdi er ''Kladde''.');
    end;

    [Test]
    procedure da_testfield_frvalue_equal()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_testfield_frvalue_equal(1030, 1033, R), R, 'passed');
    end;

    [Test]
    procedure da_fr_fielderror()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_fielderror(1030, 1033, R), R, 'ERR NCLCSRTS:TableErrorStr: Valgfelt må ikke være Bogført i TC Række Nøgle=''0''.');
    end;

    [Test]
    procedure da_rec_fielderror()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_fielderror(1030, 1033, R), R, 'ERR NCLCSRTS:TableErrorStr: Valgfelt må ikke være Bogført i TC Række Nøgle=''0''.');
    end;

    [Test]
    procedure da_fr_fielderror_text()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_fielderror_text(1030, 1033, R), R, 'ERR NCLCSRTS:TableErrorStr: Valgfelt is bad i TC Række Nøgle=''0''.');
    end;

    [Test]
    procedure da_rec_fielderror_text()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_fielderror_text(1030, 1033, R), R, 'ERR NCLCSRTS:TableErrorStr: Valgfelt is bad i TC Række Nøgle=''0''.');
    end;

    [Test]
    procedure da_fr_fielderror_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_fielderror_v(1030, 1033, R), R, 'ERR TypeConversion: Udtrykket Microsoft.Dynamics.Nav.Runtime.NavIndirectValue kan ikke typekonverteres til en Microsoft.Dynamics.Nav.Runtime.NavText-værdi.');
    end;

    [Test]
    procedure da_rec_fielderror_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_fielderror_v(1030, 1033, R), R, 'ERR TypeConversion: Udtrykket Microsoft.Dynamics.Nav.Runtime.NavIndirectValue kan ikke typekonverteres til en Microsoft.Dynamics.Nav.Runtime.NavText-værdi.');
    end;

    [Test]
    procedure en_fr_testfield_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_testfield_v(1033, 1030, R), R, 'ERR TestField: Opt must be equal to ''Posted Cap''  in TC Row Cap: TC Key Cap=0. Current value is ''Draft Cap''.');
    end;

    [Test]
    procedure en_testfield_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_testfield_frvalue(1033, 1030, R), R, 'ERR TestField: Opt must be equal to ''Posted Cap''  in TC Row Cap: TC Key Cap=0. Current value is ''Draft Cap''.');
    end;

    [Test]
    procedure en_testfield_frvalue_equal()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_testfield_frvalue_equal(1033, 1030, R), R, 'passed');
    end;

    [Test]
    procedure en_fr_fielderror()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_fielderror(1033, 1030, R), R, 'ERR NCLCSRTS:TableErrorStr: Opt must not be Posted Cap in TC Row Cap TC Key Cap=''0''.');
    end;

    [Test]
    procedure en_rec_fielderror()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_fielderror(1033, 1030, R), R, 'ERR NCLCSRTS:TableErrorStr: Opt must not be Posted Cap in TC Row Cap TC Key Cap=''0''.');
    end;

    [Test]
    procedure en_fr_fielderror_text()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_fielderror_text(1033, 1030, R), R, 'ERR NCLCSRTS:TableErrorStr: Opt is bad in TC Row Cap TC Key Cap=''0''.');
    end;

    [Test]
    procedure en_rec_fielderror_text()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_fielderror_text(1033, 1030, R), R, 'ERR NCLCSRTS:TableErrorStr: Opt is bad in TC Row Cap TC Key Cap=''0''.');
    end;

    [Test]
    procedure en_fr_fielderror_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_fielderror_v(1033, 1030, R), R, 'ERR TypeConversion: The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.NavText value.');
    end;

    [Test]
    procedure en_rec_fielderror_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_fielderror_v(1033, 1030, R), R, 'ERR TypeConversion: The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.NavText value.');
    end;

    [TryFunction]
    local procedure C_fr_testfield_v(Lang: Integer; Other: Integer; var R: Text)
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
        Row.Opt := Row.Opt::Draft;
        RR.GetTable(Row);
        FR := RR.Field(3);
        FR.TestField(V);
        R := 'passed';
    end;

    [TryFunction]
    local procedure C_testfield_frvalue(Lang: Integer; Other: Integer; var R: Text)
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
        Row.Opt := Row.Opt::Draft;
        Row.TestField(Opt, FR.Value);
        R := 'passed';
    end;

    [TryFunction]
    local procedure C_testfield_frvalue_equal(Lang: Integer; Other: Integer; var R: Text)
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
        Row.Opt := Row.Opt::Posted;
        Row.TestField(Opt, FR.Value);
        R := 'passed';
    end;

    [TryFunction]
    local procedure C_fr_fielderror(Lang: Integer; Other: Integer; var R: Text)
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
        FR.FieldError();
        R := 'passed';
    end;

    [TryFunction]
    local procedure C_rec_fielderror(Lang: Integer; Other: Integer; var R: Text)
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
        Row.Opt := Row.Opt::Posted;
        Row.FieldError(Opt);
        R := 'passed';
    end;

    [TryFunction]
    local procedure C_fr_fielderror_text(Lang: Integer; Other: Integer; var R: Text)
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
        FR.FieldError('is bad');
        R := 'passed';
    end;

    [TryFunction]
    local procedure C_rec_fielderror_text(Lang: Integer; Other: Integer; var R: Text)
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
        Row.Opt := Row.Opt::Posted;
        Row.FieldError(Opt, 'is bad');
        R := 'passed';
    end;

    [TryFunction]
    local procedure C_fr_fielderror_v(Lang: Integer; Other: Integer; var R: Text)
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
        FR.FieldError(V);
        R := 'passed';
    end;

    [TryFunction]
    local procedure C_rec_fielderror_v(Lang: Integer; Other: Integer; var R: Text)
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
        Row.FieldError(Opt, V);
        R := 'passed';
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
