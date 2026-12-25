// Generated from the cells of corpus PR 2594 (BC 28.5): one test per cell and language, `da`: 1030, `en`: 1033, `de`: 1031.
codeunit 91609 "OVR Cells Subst"
{
    Subtype = Test;

    [Test]
    procedure da_unused_none()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_unused_none(1030, 1033, R), R, 'abc');
    end;

    [Test]
    procedure da_unused_second()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_unused_second(1030, 1033, R), R, 'x');
    end;

    [Test]
    procedure da_used_second()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_used_second(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_missing_placeholder()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_missing_placeholder(1030, 1033, R), R, '%2');
    end;

    [Test]
    procedure da_fmt_len5()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fmt_len5(1030, 1033, R), R, 'Bogfø');
    end;

    [Test]
    procedure da_fmt_len20()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fmt_len20(1030, 1033, R), R, 'Bogført             ');
    end;

    [Test]
    procedure da_fmt_lenm5()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fmt_lenm5(1030, 1033, R), R, 'Bogfø');
    end;

    [Test]
    procedure da_fmt_lenm20()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fmt_lenm20(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_fmt_v_len5()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fmt_v_len5(1030, 1033, R), R, 'Bogfø');
    end;

    [Test]
    procedure da_fmt_v_len20()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fmt_v_len20(1030, 1033, R), R, 'Bogført             ');
    end;

    [Test]
    procedure da_fmt_v_lenm5()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fmt_v_lenm5(1030, 1033, R), R, 'Bogfø');
    end;

    [Test]
    procedure da_fmt_v_lenm20()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fmt_v_lenm20(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure en_unused_none()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_unused_none(1033, 1030, R), R, 'abc');
    end;

    [Test]
    procedure en_unused_second()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_unused_second(1033, 1030, R), R, 'x');
    end;

    [Test]
    procedure en_used_second()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_used_second(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_missing_placeholder()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_missing_placeholder(1033, 1030, R), R, '%2');
    end;

    [Test]
    procedure en_fmt_len5()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fmt_len5(1033, 1030, R), R, 'Poste');
    end;

    [Test]
    procedure en_fmt_len20()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fmt_len20(1033, 1030, R), R, 'Posted Cap          ');
    end;

    [Test]
    procedure en_fmt_lenm5()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fmt_lenm5(1033, 1030, R), R, 'Poste');
    end;

    [Test]
    procedure en_fmt_lenm20()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fmt_lenm20(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_fmt_v_len5()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fmt_v_len5(1033, 1030, R), R, 'Poste');
    end;

    [Test]
    procedure en_fmt_v_len20()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fmt_v_len20(1033, 1030, R), R, 'Posted Cap          ');
    end;

    [Test]
    procedure en_fmt_v_lenm5()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fmt_v_lenm5(1033, 1030, R), R, 'Poste');
    end;

    [Test]
    procedure en_fmt_v_lenm20()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fmt_v_lenm20(1033, 1030, R), R, 'Posted Cap');
    end;

    [TryFunction]
    local procedure C_unused_none(Lang: Integer; Other: Integer; var R: Text)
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
        R := StrSubstNo('abc', FR.Value);
    end;

    [TryFunction]
    local procedure C_unused_second(Lang: Integer; Other: Integer; var R: Text)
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
        R := StrSubstNo('%1', 'x', FR.Value);
    end;

    [TryFunction]
    local procedure C_used_second(Lang: Integer; Other: Integer; var R: Text)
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
        R := StrSubstNo('%2', 'x', FR.Value);
    end;

    [TryFunction]
    local procedure C_missing_placeholder(Lang: Integer; Other: Integer; var R: Text)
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
        R := StrSubstNo('%2', FR.Value);
    end;

    [TryFunction]
    local procedure C_fmt_len5(Lang: Integer; Other: Integer; var R: Text)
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
        R := Format(FR.Value, 5);
    end;

    [TryFunction]
    local procedure C_fmt_len20(Lang: Integer; Other: Integer; var R: Text)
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
        R := Format(FR.Value, 20);
    end;

    [TryFunction]
    local procedure C_fmt_lenm5(Lang: Integer; Other: Integer; var R: Text)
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
        R := Format(FR.Value, -5);
    end;

    [TryFunction]
    local procedure C_fmt_lenm20(Lang: Integer; Other: Integer; var R: Text)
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
        R := Format(FR.Value, -20);
    end;

    [TryFunction]
    local procedure C_fmt_v_len5(Lang: Integer; Other: Integer; var R: Text)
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
        R := Format(V, 5);
    end;

    [TryFunction]
    local procedure C_fmt_v_len20(Lang: Integer; Other: Integer; var R: Text)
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
        R := Format(V, 20);
    end;

    [TryFunction]
    local procedure C_fmt_v_lenm5(Lang: Integer; Other: Integer; var R: Text)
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
        R := Format(V, -5);
    end;

    [TryFunction]
    local procedure C_fmt_v_lenm20(Lang: Integer; Other: Integer; var R: Text)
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
        R := Format(V, -20);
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
