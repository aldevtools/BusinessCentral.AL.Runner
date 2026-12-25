// Generated from the cells of corpus PR 2594 (BC 28.5): one test per cell and language, `da`: 1030, `en`: 1033, `de`: 1031.
codeunit 91608 "OVR Cells NoFile"
{
    Subtype = Test;

    [Test]
    procedure de_nofile_format()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        Check(C_nofile_format(1031, 1033, R), R, 'Posted Cap');
    end;

    [Test]
    procedure de_nofile_strsubstno()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        Check(C_nofile_strsubstno(1031, 1033, R), R, 'Posted Cap');
    end;

    [Test]
    procedure de_nofile_text_param()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        Check(C_nofile_text_param(1031, 1033, R), R, 'Posted Cap');
    end;

    [Test]
    procedure de_nofile_assign_text()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        Check(C_nofile_assign_text(1031, 1033, R), R, 'Posted Cap');
    end;

    [Test]
    procedure de_nofile_rec_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        Check(C_nofile_rec_setrange_v(1031, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure de_nofile_rec_setrange_const()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        Check(C_nofile_rec_setrange_const(1031, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure de_nofile_rec_setrange_int()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        Check(C_nofile_rec_setrange_int(1031, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure de_nofile_fr_setrange_int()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        Check(C_nofile_fr_setrange_int(1031, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure de_nofile_fr_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        Check(C_nofile_fr_setrange_v(1031, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure de_nofile_testfield_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        Check(C_nofile_testfield_frvalue(1031, 1033, R), R, 'ERR TestField: ''Opt'' muss in ''TC Row Cap'' gleich ''Posted Cap'' sein: ''TC Key Cap=0''. Der aktuelle Wert ist ''Draft Cap''.');
    end;

    [Test]
    procedure de_nofile_rec_fielderror()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        Check(C_nofile_rec_fielderror(1031, 1033, R), R, 'ERR NCLCSRTS:TableErrorStr: ''Opt'' darf in ''TC Row Cap'' nicht ''Posted Cap'' sein: ''TC Key Cap=''0''''');
    end;

    [Test]
    procedure de_nofile_taken1030_format()
    var
        R: Text;
    begin
        GlobalLanguage(1031);
        Check(C_nofile_taken1030_format(1031, 1033, R), R, 'Posted Cap');
    end;

    [TryFunction]
    local procedure C_nofile_format(Lang: Integer; Other: Integer; var R: Text)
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
        R := Format(V);
    end;

    [TryFunction]
    local procedure C_nofile_strsubstno(Lang: Integer; Other: Integer; var R: Text)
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
        R := StrSubstNo('%1', FR.Value);
    end;

    [TryFunction]
    local procedure C_nofile_text_param(Lang: Integer; Other: Integer; var R: Text)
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
        R := TakeText(FR.Value);
    end;

    [TryFunction]
    local procedure C_nofile_assign_text(Lang: Integer; Other: Integer; var R: Text)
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
    local procedure C_nofile_rec_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetRange(Opt, V);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_nofile_rec_setrange_const(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetRange(Opt, Row.Opt);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_nofile_rec_setrange_int(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetRange(Opt, Row.Opt::Posted);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_nofile_fr_setrange_int(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetRange(1);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_nofile_fr_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetRange(V);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_nofile_testfield_frvalue(Lang: Integer; Other: Integer; var R: Text)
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
    local procedure C_nofile_rec_fielderror(Lang: Integer; Other: Integer; var R: Text)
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
    local procedure C_nofile_taken1030_format(Lang: Integer; Other: Integer; var R: Text)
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
        GlobalLanguage(1030);
        V := FR.Value;
        GlobalLanguage(1031);
        R := Format(V);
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
