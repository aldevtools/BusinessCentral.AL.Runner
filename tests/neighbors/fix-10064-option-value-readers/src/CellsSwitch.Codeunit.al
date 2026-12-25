// Generated from the cells of corpus PR 2594 (BC 28.5): one test per cell and language, `da`: 1030, `en`: 1033, `de`: 1031.
codeunit 91604 "OVR Cells Switch"
{
    Subtype = Test;

    [Test]
    procedure da_sw_rec_setrange_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_sw_rec_setrange_const(1030, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure da_sw_rec_setrange_int()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_sw_rec_setrange_int(1030, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure da_sw_rec_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_sw_rec_setrange_v(1030, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure da_sw_rec_setfilter_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_sw_rec_setfilter_const(1030, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure da_sw_rec_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_sw_rec_setfilter_v(1030, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure da_sw_rec_setfilter_str_name()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_sw_rec_setfilter_str_name(1030, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure da_sw_rec_setfilter_str_ord()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_sw_rec_setfilter_str_ord(1030, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure da_sw_fr_setrange_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_sw_fr_setrange_const(1030, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure da_sw_fr_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_sw_fr_setrange_v(1030, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure da_sw_fr_setfilter_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_sw_fr_setfilter_const(1030, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure da_sw_fr_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_sw_fr_setfilter_v(1030, 1033, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure da_takenOther_rec_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_takenOther_rec_setrange_v(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_takenOther_fr_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_takenOther_fr_setrange_v(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_takenOther_setfilter_text()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_takenOther_setfilter_text(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_sw_code_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_sw_code_setfilter_v(1030, 1033, R), R, 'BOGFØRT');
    end;

    [Test]
    procedure en_sw_rec_setrange_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_sw_rec_setrange_const(1033, 1030, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure en_sw_rec_setrange_int()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_sw_rec_setrange_int(1033, 1030, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure en_sw_rec_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_sw_rec_setrange_v(1033, 1030, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure en_sw_rec_setfilter_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_sw_rec_setfilter_const(1033, 1030, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure en_sw_rec_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_sw_rec_setfilter_v(1033, 1030, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure en_sw_rec_setfilter_str_name()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_sw_rec_setfilter_str_name(1033, 1030, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure en_sw_rec_setfilter_str_ord()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_sw_rec_setfilter_str_ord(1033, 1030, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure en_sw_fr_setrange_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_sw_fr_setrange_const(1033, 1030, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure en_sw_fr_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_sw_fr_setrange_v(1033, 1030, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure en_sw_fr_setfilter_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_sw_fr_setfilter_const(1033, 1030, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure en_sw_fr_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_sw_fr_setfilter_v(1033, 1030, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure en_takenOther_rec_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_takenOther_rec_setrange_v(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_takenOther_fr_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_takenOther_fr_setrange_v(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_takenOther_setfilter_text()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_takenOther_setfilter_text(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_sw_code_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_sw_code_setfilter_v(1033, 1030, R), R, 'POSTED CAP');
    end;

    [TryFunction]
    local procedure C_sw_rec_setrange_const(Lang: Integer; Other: Integer; var R: Text)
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
        GlobalLanguage(Other);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_sw_rec_setrange_int(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetRange(Opt, 1);
        GlobalLanguage(Other);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_sw_rec_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
        GlobalLanguage(Other);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_sw_rec_setfilter_const(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(Opt, '%1', Row.Opt::Posted);
        GlobalLanguage(Other);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_sw_rec_setfilter_v(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(Opt, '%1', V);
        GlobalLanguage(Other);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_sw_rec_setfilter_str_name(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(Opt, 'Posted');
        GlobalLanguage(Other);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_sw_rec_setfilter_str_ord(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(Opt, '1');
        GlobalLanguage(Other);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_sw_fr_setrange_const(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetRange(Row.Opt::Posted);
        GlobalLanguage(Other);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_sw_fr_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
        GlobalLanguage(Other);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_sw_fr_setfilter_const(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetFilter('%1', Row.Opt::Posted);
        GlobalLanguage(Other);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_sw_fr_setfilter_v(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetFilter('%1', V);
        GlobalLanguage(Other);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_takenOther_rec_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
        GlobalLanguage(Other);
        V := FR.Value;
        GlobalLanguage(Lang);
        Row.SetRange(Opt, V);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_takenOther_fr_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
        GlobalLanguage(Other);
        V := FR.Value;
        GlobalLanguage(Lang);
        FR.SetRange(V);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_takenOther_setfilter_text(Lang: Integer; Other: Integer; var R: Text)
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
        GlobalLanguage(Other);
        V := FR.Value;
        GlobalLanguage(Lang);
        Row.SetFilter(MLField, '%1', V);
        R := Row.GetFilter(MLField);
    end;

    [TryFunction]
    local procedure C_sw_code_setfilter_v(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(NoCap, '%1', V);
        GlobalLanguage(Other);
        R := Row.GetFilter(NoCap);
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
