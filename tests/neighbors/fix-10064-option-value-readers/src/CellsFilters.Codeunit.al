// Generated from the cells of corpus PR 2594 (BC 28.5): one test per cell and language, `da`: 1030, `en`: 1033, `de`: 1031.
codeunit 91603 "OVR Cells Filters"
{
    Subtype = Test;

    [Test]
    procedure da_rec_setrange_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setrange_const(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_rec_setrange_int()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setrange_int(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_rec_setrange_rowfield()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setrange_rowfield(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_rec_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setrange_v(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_rec_setrange_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setrange_frvalue(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_rec_setfilter_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setfilter_const(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_rec_setfilter_int()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setfilter_int(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_rec_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setfilter_v(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_rec_setfilter_str_name()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setfilter_str_name(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_rec_setfilter_str_cap()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setfilter_str_cap(1030, 1033, R), R, 'ERR Filter:CSide: Filteret "Posted Cap" er ikke gyldigt for feltet Valgfelt i tabellen TC Række. ''Posted Cap'' er ikke en indstilling. De tilgængelige indstillinger er: Kladde,Bogført');
    end;

    [Test]
    procedure da_rec_setfilter_str_da()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setfilter_str_da(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_rec_setfilter_str_ord()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setfilter_str_ord(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_rec_setfilter_ne_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setfilter_ne_const(1030, 1033, R), R, '<>Bogført # Valgfelt: <>Bogført');
    end;

    [Test]
    procedure da_rec_setfilter_or_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setfilter_or_const(1030, 1033, R), R, 'Kladde|Bogført # Valgfelt: Kladde|Bogført');
    end;

    [Test]
    procedure da_rec_setfilter_or_v_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setfilter_or_v_const(1030, 1033, R), R, 'Kladde|Bogført # Valgfelt: Kladde|Bogført');
    end;

    [Test]
    procedure da_rec_setrange_pair_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setrange_pair_const(1030, 1033, R), R, 'Kladde..Bogført # Valgfelt: Kladde..Bogført');
    end;

    [Test]
    procedure da_rec_setrange_pair_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setrange_pair_v(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_rec_setfilter_range_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setfilter_range_const(1030, 1033, R), R, 'Kladde..Bogført # Valgfelt: Kladde..Bogført');
    end;

    [Test]
    procedure da_rec_setfilter_range_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_rec_setfilter_range_v(1030, 1033, R), R, 'Bogført..Bogført # Valgfelt: Bogført..Bogført');
    end;

    [Test]
    procedure da_fr_setrange_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setrange_const(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_fr_setrange_int()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setrange_int(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_fr_setrange_rowfield()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setrange_rowfield(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_fr_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setrange_v(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_fr_setrange_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setrange_frvalue(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_fr_setfilter_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setfilter_const(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_fr_setfilter_int()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setfilter_int(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_fr_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setfilter_v(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_fr_setfilter_str_name()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setfilter_str_name(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_fr_setfilter_str_da()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setfilter_str_da(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_fr_setrange_pair_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setrange_pair_const(1030, 1033, R), R, 'Kladde..Bogført # Valgfelt: Kladde..Bogført');
    end;

    [Test]
    procedure da_fr_setrange_pair_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setrange_pair_v(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_fr_setfilter_range_const()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setfilter_range_const(1030, 1033, R), R, 'Kladde..Bogført # Valgfelt: Kladde..Bogført');
    end;

    [Test]
    procedure da_fr_setfilter_range_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_fr_setfilter_range_v(1030, 1033, R), R, 'Bogført..Bogført # Valgfelt: Bogført..Bogført');
    end;

    [Test]
    procedure da_cross_recconst_frread()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_cross_recconst_frread(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_cross_recv_frread()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_cross_recv_frread(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_cross_frconst_recread()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_cross_frconst_recread(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_cross_frv_recread()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_cross_frv_recread(1030, 1033, R), R, 'Bogført # Valgfelt: Bogført');
    end;

    [Test]
    procedure da_code_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_code_setrange_v(1030, 1033, R), R, 'BOGFØRT');
    end;

    [Test]
    procedure da_text_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_text_setrange_v(1030, 1033, R), R, 'Bogført # ML Felt: Bogført');
    end;

    [Test]
    procedure da_text_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_text_setfilter_v(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_text_setrange_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_text_setrange_frvalue(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_text_fr_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_text_fr_setrange_v(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure da_text_fr_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1030);
        Check(C_text_fr_setfilter_v(1030, 1033, R), R, 'Bogført');
    end;

    [Test]
    procedure en_rec_setrange_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setrange_const(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_rec_setrange_int()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setrange_int(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_rec_setrange_rowfield()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setrange_rowfield(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_rec_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setrange_v(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_rec_setrange_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setrange_frvalue(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_rec_setfilter_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setfilter_const(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_rec_setfilter_int()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setfilter_int(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_rec_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setfilter_v(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_rec_setfilter_str_name()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setfilter_str_name(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_rec_setfilter_str_cap()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setfilter_str_cap(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_rec_setfilter_str_da()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setfilter_str_da(1033, 1030, R), R, 'ERR Filter:CSide: The filter "Bogført" is not valid for the Opt field on the TC Row Cap table. ''Bogført'' is not an option. The existing options are: Draft Cap,Posted Cap');
    end;

    [Test]
    procedure en_rec_setfilter_str_ord()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setfilter_str_ord(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_rec_setfilter_ne_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setfilter_ne_const(1033, 1030, R), R, '<>Posted Cap # Opt: <>Posted Cap');
    end;

    [Test]
    procedure en_rec_setfilter_or_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setfilter_or_const(1033, 1030, R), R, 'Draft Cap|Posted Cap # Opt: Draft Cap|Posted Cap');
    end;

    [Test]
    procedure en_rec_setfilter_or_v_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setfilter_or_v_const(1033, 1030, R), R, 'Draft Cap|Posted Cap # Opt: Draft Cap|Posted Cap');
    end;

    [Test]
    procedure en_rec_setrange_pair_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setrange_pair_const(1033, 1030, R), R, 'Draft Cap..Posted Cap # Opt: Draft Cap..Posted Cap');
    end;

    [Test]
    procedure en_rec_setrange_pair_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setrange_pair_v(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_rec_setfilter_range_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setfilter_range_const(1033, 1030, R), R, 'Draft Cap..Posted Cap # Opt: Draft Cap..Posted Cap');
    end;

    [Test]
    procedure en_rec_setfilter_range_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_rec_setfilter_range_v(1033, 1030, R), R, 'Posted Cap..Posted Cap # Opt: Posted Cap..Posted Cap');
    end;

    [Test]
    procedure en_fr_setrange_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setrange_const(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_fr_setrange_int()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setrange_int(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_fr_setrange_rowfield()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setrange_rowfield(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_fr_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setrange_v(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_fr_setrange_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setrange_frvalue(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_fr_setfilter_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setfilter_const(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_fr_setfilter_int()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setfilter_int(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_fr_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setfilter_v(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_fr_setfilter_str_name()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setfilter_str_name(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_fr_setfilter_str_da()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setfilter_str_da(1033, 1030, R), R, 'ERR Filter:CSide: The filter "Bogført" is not valid for the Opt field on the TC Row Cap table. ''Bogført'' is not an option. The existing options are: Draft Cap,Posted Cap');
    end;

    [Test]
    procedure en_fr_setrange_pair_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setrange_pair_const(1033, 1030, R), R, 'Draft Cap..Posted Cap # Opt: Draft Cap..Posted Cap');
    end;

    [Test]
    procedure en_fr_setrange_pair_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setrange_pair_v(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_fr_setfilter_range_const()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setfilter_range_const(1033, 1030, R), R, 'Draft Cap..Posted Cap # Opt: Draft Cap..Posted Cap');
    end;

    [Test]
    procedure en_fr_setfilter_range_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_fr_setfilter_range_v(1033, 1030, R), R, 'Posted Cap..Posted Cap # Opt: Posted Cap..Posted Cap');
    end;

    [Test]
    procedure en_cross_recconst_frread()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_cross_recconst_frread(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_cross_recv_frread()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_cross_recv_frread(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_cross_frconst_recread()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_cross_frconst_recread(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_cross_frv_recread()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_cross_frv_recread(1033, 1030, R), R, 'Posted Cap # Opt: Posted Cap');
    end;

    [Test]
    procedure en_code_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_code_setrange_v(1033, 1030, R), R, 'POSTED CAP');
    end;

    [Test]
    procedure en_text_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_text_setrange_v(1033, 1030, R), R, 'Posted Cap # ML Field: Posted Cap');
    end;

    [Test]
    procedure en_text_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_text_setfilter_v(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_text_setrange_frvalue()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_text_setrange_frvalue(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_text_fr_setrange_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_text_fr_setrange_v(1033, 1030, R), R, 'Posted Cap');
    end;

    [Test]
    procedure en_text_fr_setfilter_v()
    var
        R: Text;
    begin
        GlobalLanguage(1033);
        Check(C_text_fr_setfilter_v(1033, 1030, R), R, 'Posted Cap');
    end;

    [TryFunction]
    local procedure C_rec_setrange_const(Lang: Integer; Other: Integer; var R: Text)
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
    local procedure C_rec_setrange_int(Lang: Integer; Other: Integer; var R: Text)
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
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setrange_rowfield(Lang: Integer; Other: Integer; var R: Text)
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
    local procedure C_rec_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
    local procedure C_rec_setrange_frvalue(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetRange(Opt, FR.Value);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setfilter_const(Lang: Integer; Other: Integer; var R: Text)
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
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setfilter_int(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(Opt, '%1', 1);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setfilter_v(Lang: Integer; Other: Integer; var R: Text)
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
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setfilter_str_name(Lang: Integer; Other: Integer; var R: Text)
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
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setfilter_str_cap(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(Opt, 'Posted Cap');
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setfilter_str_da(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(Opt, 'Bogført');
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setfilter_str_ord(Lang: Integer; Other: Integer; var R: Text)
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
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setfilter_ne_const(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(Opt, '<>%1', Row.Opt::Posted);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setfilter_or_const(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(Opt, '%1|%2', Row.Opt::Draft, Row.Opt::Posted);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setfilter_or_v_const(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(Opt, '%1|%2', Row.Opt::Draft, V);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setrange_pair_const(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetRange(Opt, Row.Opt::Draft, Row.Opt::Posted);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setrange_pair_v(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetRange(Opt, V, V);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setfilter_range_const(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(Opt, '%1..%2', Row.Opt::Draft, Row.Opt::Posted);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_rec_setfilter_range_v(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(Opt, '%1..%2', V, V);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_fr_setrange_const(Lang: Integer; Other: Integer; var R: Text)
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
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_fr_setrange_int(Lang: Integer; Other: Integer; var R: Text)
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
    local procedure C_fr_setrange_rowfield(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetRange(Row.Opt);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_fr_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
    local procedure C_fr_setrange_frvalue(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetRange(FR.Value);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_fr_setfilter_const(Lang: Integer; Other: Integer; var R: Text)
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
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_fr_setfilter_int(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetFilter('%1', 1);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_fr_setfilter_v(Lang: Integer; Other: Integer; var R: Text)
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
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_fr_setfilter_str_name(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetFilter('Posted');
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_fr_setfilter_str_da(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetFilter('Bogført');
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_fr_setrange_pair_const(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetRange(Row.Opt::Draft, Row.Opt::Posted);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_fr_setrange_pair_v(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetRange(V, V);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_fr_setfilter_range_const(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetFilter('%1..%2', Row.Opt::Draft, Row.Opt::Posted);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_fr_setfilter_range_v(Lang: Integer; Other: Integer; var R: Text)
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
        FR.SetFilter('%1..%2', V, V);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_cross_recconst_frread(Lang: Integer; Other: Integer; var R: Text)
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
        RR.GetTable(Row);
        FR := RR.Field(3);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_cross_recv_frread(Lang: Integer; Other: Integer; var R: Text)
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
        RR.GetTable(Row);
        FR := RR.Field(3);
        R := FR.GetFilter() + ' # ' + RR.GetFilters();
    end;

    [TryFunction]
    local procedure C_cross_frconst_recread(Lang: Integer; Other: Integer; var R: Text)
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
        RR.SetTable(Row);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_cross_frv_recread(Lang: Integer; Other: Integer; var R: Text)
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
        RR.SetTable(Row);
        R := Row.GetFilter(Opt) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_code_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetRange(NoCap, V);
        R := Row.GetFilter(NoCap);
    end;

    [TryFunction]
    local procedure C_text_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetRange(MLField, V);
        R := Row.GetFilter(MLField) + ' # ' + Row.GetFilters();
    end;

    [TryFunction]
    local procedure C_text_setfilter_v(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetFilter(MLField, '%1', V);
        R := Row.GetFilter(MLField);
    end;

    [TryFunction]
    local procedure C_text_setrange_frvalue(Lang: Integer; Other: Integer; var R: Text)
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
        Row.SetRange(MLField, FR.Value);
        R := Row.GetFilter(MLField);
    end;

    [TryFunction]
    local procedure C_text_fr_setrange_v(Lang: Integer; Other: Integer; var R: Text)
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
        FR2.SetRange(V);
        R := FR2.GetFilter();
    end;

    [TryFunction]
    local procedure C_text_fr_setfilter_v(Lang: Integer; Other: Integer; var R: Text)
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
        FR2.SetFilter('%1', V);
        R := FR2.GetFilter();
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
