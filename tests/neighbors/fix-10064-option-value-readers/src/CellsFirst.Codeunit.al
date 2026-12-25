// Generated from the cells of corpus PR 2594 (BC 28.5): one test per cell and language, `da`: 1030, `en`: 1033, `de`: 1031.
codeunit 91607 "OVR Cells First"
{
    Subtype = Test;

    [Test]
    procedure da_first_format()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_first_format(1030, 1033, R), R, 'Kladde');
    end;

    [Test]
    procedure da_first_strsubstno()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_first_strsubstno(1030, 1033, R), R, 'Kladde');
    end;

    [Test]
    procedure da_first_text_param()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_first_text_param(1030, 1033, R), R, 'Kladde');
    end;

    [Test]
    procedure da_first_assign_text()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_first_assign_text(1030, 1033, R), R, 'Kladde');
    end;

    [Test]
    procedure da_first_rec_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_first_rec_setrange_v(1030, 1033, R), R, 'Kladde # Valgfelt: Kladde');
    end;

    [Test]
    procedure da_first_rec_setrange_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_first_rec_setrange_const(1030, 1033, R), R, 'Kladde # Valgfelt: Kladde');
    end;

    [Test]
    procedure da_nounit_format()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_nounit_format(1030, 1033, R), R, 'Two Cap');
    end;

    [Test]
    procedure da_nounit_strsubstno()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_nounit_strsubstno(1030, 1033, R), R, 'Two Cap');
    end;

    [Test]
    procedure da_nounit_text_param()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_nounit_text_param(1030, 1033, R), R, 'Two Cap');
    end;

    [Test]
    procedure da_nounit_assign_text()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_nounit_assign_text(1030, 1033, R), R, 'Two Cap');
    end;

    [Test]
    procedure da_nounit_rec_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_nounit_rec_setrange_v(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_nounit_rec_setrange_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_nounit_rec_setrange_const(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_nounit_rec_setrange_two()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_nounit_rec_setrange_two(1030, 1033, R), R, 'Two Cap # NoUnit: Two Cap');
    end;

    [Test]
    procedure da_nounit_rec_field_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_nounit_rec_field_setrange_v(1030, 1033, R), R, 'Two Cap');
    end;

    [Test]
    procedure da_nounit_rec_setfilter_two()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_nounit_rec_setfilter_two(1030, 1033, R), R, 'Two Cap');
    end;

    [Test]
    procedure en_first_format()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_first_format(1033, 1030, R), R, 'Draft Cap');
    end;

    [Test]
    procedure en_first_strsubstno()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_first_strsubstno(1033, 1030, R), R, 'Draft Cap');
    end;

    [Test]
    procedure en_first_text_param()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_first_text_param(1033, 1030, R), R, 'Draft Cap');
    end;

    [Test]
    procedure en_first_assign_text()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_first_assign_text(1033, 1030, R), R, 'Draft Cap');
    end;

    [Test]
    procedure en_first_rec_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_first_rec_setrange_v(1033, 1030, R), R, 'Draft Cap # Opt: Draft Cap');
    end;

    [Test]
    procedure en_first_rec_setrange_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_first_rec_setrange_const(1033, 1030, R), R, 'Draft Cap # Opt: Draft Cap');
    end;

    [Test]
    procedure en_nounit_format()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_nounit_format(1033, 1030, R), R, 'Two Cap');
    end;

    [Test]
    procedure en_nounit_strsubstno()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_nounit_strsubstno(1033, 1030, R), R, 'Two Cap');
    end;

    [Test]
    procedure en_nounit_text_param()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_nounit_text_param(1033, 1030, R), R, 'Two Cap');
    end;

    [Test]
    procedure en_nounit_assign_text()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_nounit_assign_text(1033, 1030, R), R, 'Two Cap');
    end;

    [Test]
    procedure en_nounit_rec_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_nounit_rec_setrange_v(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_nounit_rec_setrange_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_nounit_rec_setrange_const(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_nounit_rec_setrange_two()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_nounit_rec_setrange_two(1033, 1030, R), R, 'Two Cap # NoUnit: Two Cap');
    end;

    [Test]
    procedure en_nounit_rec_field_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_nounit_rec_field_setrange_v(1033, 1030, R), R, 'Two Cap');
    end;

    [Test]
    procedure en_nounit_rec_setfilter_two()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_nounit_rec_setfilter_two(1033, 1030, R), R, 'Two Cap');
    end;

    [TryFunction]
    local procedure C_first_format(Lang: Integer; Other: Integer; var R: Text)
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
        V := FR.Value;
        R := Format(V);
    end;

    [TryFunction]
    local procedure C_first_strsubstno(Lang: Integer; Other: Integer; var R: Text)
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
        V := FR.Value;
        R := StrSubstNo('%1', FR.Value);
    end;

    [TryFunction]
    local procedure C_first_text_param(Lang: Integer; Other: Integer; var R: Text)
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
        V := FR.Value;
        R := TakeText(FR.Value);
    end;

    [TryFunction]
    local procedure C_first_assign_text(Lang: Integer; Other: Integer; var R: Text)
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
        V := FR.Value;
        T := FR.Value;
        R := T;
    end;

    [TryFunction]
    local procedure C_first_rec_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
        V := FR.Value;
        Row.SetRange(Opt, V);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_first_rec_setrange_const(Lang: Integer; Other: Integer; var R: Text)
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
        V := FR.Value;
        Row.SetRange(Opt, Row.Opt);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_nounit_format(Lang: Integer; Other: Integer; var R: Text)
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
        Row.NoUnit := Row.NoUnit::Two;
        RR.GetTable(Row);
        FR := RR.Field(8);
        V := FR.Value;
        R := Format(V);
    end;

    [TryFunction]
    local procedure C_nounit_strsubstno(Lang: Integer; Other: Integer; var R: Text)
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
        Row.NoUnit := Row.NoUnit::Two;
        RR.GetTable(Row);
        FR := RR.Field(8);
        V := FR.Value;
        R := StrSubstNo('%1', FR.Value);
    end;

    [TryFunction]
    local procedure C_nounit_text_param(Lang: Integer; Other: Integer; var R: Text)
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
        Row.NoUnit := Row.NoUnit::Two;
        RR.GetTable(Row);
        FR := RR.Field(8);
        V := FR.Value;
        R := TakeText(FR.Value);
    end;

    [TryFunction]
    local procedure C_nounit_assign_text(Lang: Integer; Other: Integer; var R: Text)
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
        Row.NoUnit := Row.NoUnit::Two;
        RR.GetTable(Row);
        FR := RR.Field(8);
        V := FR.Value;
        T := FR.Value;
        R := T;
    end;

    [TryFunction]
    local procedure C_nounit_rec_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
        Row.NoUnit := Row.NoUnit::Two;
        RR.GetTable(Row);
        FR := RR.Field(8);
        V := FR.Value;
        Row.SetRange(Opt, V);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_nounit_rec_setrange_const(Lang: Integer; Other: Integer; var R: Text)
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
        Row.NoUnit := Row.NoUnit::Two;
        RR.GetTable(Row);
        FR := RR.Field(8);
        V := FR.Value;
        Row.SetRange(Opt, Row.Opt);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_nounit_rec_setrange_two(Lang: Integer; Other: Integer; var R: Text)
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
        Row.NoUnit := Row.NoUnit::Two;
        RR.GetTable(Row);
        FR := RR.Field(8);
        V := FR.Value;
        Row.SetRange(NoUnit, Row.NoUnit::Two);
        R := Row.GetFilter(NoUnit) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_nounit_rec_field_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
        Row.NoUnit := Row.NoUnit::Two;
        RR.GetTable(Row);
        FR := RR.Field(8);
        V := FR.Value;
        Row.SetRange(NoUnit, V);
        R := Row.GetFilter(NoUnit);
    end;

    [TryFunction]
    local procedure C_nounit_rec_setfilter_two(Lang: Integer; Other: Integer; var R: Text)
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
        Row.NoUnit := Row.NoUnit::Two;
        RR.GetTable(Row);
        FR := RR.Field(8);
        V := FR.Value;
        Row.SetFilter(NoUnit, '%1', Row.NoUnit::Two);
        R := Row.GetFilter(NoUnit);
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
