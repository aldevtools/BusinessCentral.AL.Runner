// The values a local BC 28.5 showed for these cells (standalone app, 50 of 50 observed). `da`: 1030, `en`: 1033.
codeunit 91620 "OVR Fallback Cells"
{
    Subtype = Test;

    [Test]
    procedure da_opt_posted_field()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Posted;
        R := Format(Row.Opt);
        GlobalLanguage(1033);
        if R <> 'Posted EN' then
            Error('want [Posted EN] got [%1]', R);
    end;

    [Test]
    procedure da_opt_posted_fr()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Posted;
        RR.GetTable(Row);
        FR := RR.Field(Row.FieldNo(Opt));
        R := Format(FR.Value);
        GlobalLanguage(1033);
        if R <> 'Posted EN' then
            Error('want [Posted EN] got [%1]', R);
    end;

    [Test]
    procedure da_opt_posted_variant()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Posted;
        V := Row.Opt;
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'Posted EN' then
            Error('want [Posted EN] got [%1]', R);
    end;

    [Test]
    procedure da_opt_posted_getfilter()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.SetRange(Opt, Row.Opt::Posted);
        R := Row.GetFilter(Opt);
        GlobalLanguage(1033);
        if R <> 'Posted EN' then
            Error('want [Posted EN] got [%1]', R);
    end;

    [Test]
    procedure da_opt_posted_getfilters()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.SetRange(Opt, Row.Opt::Posted);
        R := Row.GetFilters();
        GlobalLanguage(1033);
        if R <> 'Opt EN: Posted EN' then
            Error('want [Opt EN: Posted EN] got [%1]', R);
    end;

    [Test]
    procedure da_short_cc_fr()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Short := Row.Short::Cc;
        RR.GetTable(Row);
        FR := RR.Field(Row.FieldNo(Short));
        R := Format(FR.Value);
        GlobalLanguage(1033);
        if R <> 'Cc' then
            Error('want [Cc] got [%1]', R);
    end;

    [Test]
    procedure da_short_cc_variant()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Short := Row.Short::Cc;
        V := Row.Short;
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'Cc' then
            Error('want [Cc] got [%1]', R);
    end;

    [Test]
    procedure da_short_cc_getfilter()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.SetRange(Short, Row.Short::Cc);
        R := Row.GetFilter(Short);
        GlobalLanguage(1033);
        if R <> 'Cc' then
            Error('want [Cc] got [%1]', R);
    end;

    [Test]
    procedure da_short_cc_getfilters()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.SetRange(Short, Row.Short::Cc);
        R := Row.GetFilters();
        GlobalLanguage(1033);
        if R <> 'Short Src: Cc' then
            Error('want [Short Src: Cc] got [%1]', R);
    end;

    [Test]
    procedure da_short_bb_fr()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Short := Row.Short::Bb;
        RR.GetTable(Row);
        FR := RR.Field(Row.FieldNo(Short));
        R := Format(FR.Value);
        GlobalLanguage(1033);
        if R <> 'B DA' then
            Error('want [B DA] got [%1]', R);
    end;

    [Test]
    procedure da_short_bb_variant()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Short := Row.Short::Bb;
        V := Row.Short;
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'B DA' then
            Error('want [B DA] got [%1]', R);
    end;

    [Test]
    procedure da_short_bb_getfilter()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.SetRange(Short, Row.Short::Bb);
        R := Row.GetFilter(Short);
        GlobalLanguage(1033);
        if R <> 'B DA' then
            Error('want [B DA] got [%1]', R);
    end;

    [Test]
    procedure da_short_bb_getfilters()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.SetRange(Short, Row.Short::Bb);
        R := Row.GetFilters();
        GlobalLanguage(1033);
        if R <> 'Short Src: B DA' then
            Error('want [Short Src: B DA] got [%1]', R);
    end;

    [Test]
    procedure da_blank_bb_field()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Blank := Row.Blank::Bb;
        R := Format(Row.Blank);
        GlobalLanguage(1033);
        if R <> 'Bb' then
            Error('want [Bb] got [%1]', R);
    end;

    [Test]
    procedure da_blank_bb_fr()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Blank := Row.Blank::Bb;
        RR.GetTable(Row);
        FR := RR.Field(Row.FieldNo(Blank));
        R := Format(FR.Value);
        GlobalLanguage(1033);
        if R <> 'Bb' then
            Error('want [Bb] got [%1]', R);
    end;

    [Test]
    procedure da_blank_bb_variant()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Blank := Row.Blank::Bb;
        V := Row.Blank;
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'Bb' then
            Error('want [Bb] got [%1]', R);
    end;

    [Test]
    procedure da_blank_bb_getfilter()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.SetRange(Blank, Row.Blank::Bb);
        R := Row.GetFilter(Blank);
        GlobalLanguage(1033);
        if R <> 'Bb' then
            Error('want [Bb] got [%1]', R);
    end;

    [Test]
    procedure da_blank_bb_getfilters()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.SetRange(Blank, Row.Blank::Bb);
        R := Row.GetFilters();
        GlobalLanguage(1033);
        if R <> 'Blank Src: Bb' then
            Error('want [Blank Src: Bb] got [%1]', R);
    end;

    [Test]
    procedure da_nounit_two_field()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.NoUnit := Row.NoUnit::Two;
        R := Format(Row.NoUnit);
        GlobalLanguage(1033);
        if R <> 'Two Src' then
            Error('want [Two Src] got [%1]', R);
    end;

    [Test]
    procedure da_nounit_two_fr()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.NoUnit := Row.NoUnit::Two;
        RR.GetTable(Row);
        FR := RR.Field(Row.FieldNo(NoUnit));
        R := Format(FR.Value);
        GlobalLanguage(1033);
        if R <> 'Two Src' then
            Error('want [Two Src] got [%1]', R);
    end;

    [Test]
    procedure da_nounit_two_variant()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.NoUnit := Row.NoUnit::Two;
        V := Row.NoUnit;
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'Two Src' then
            Error('want [Two Src] got [%1]', R);
    end;

    [Test]
    procedure da_nounit_two_getfilter()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.SetRange(NoUnit, Row.NoUnit::Two);
        R := Row.GetFilter(NoUnit);
        GlobalLanguage(1033);
        if R <> 'Two Src' then
            Error('want [Two Src] got [%1]', R);
    end;

    [Test]
    procedure da_nounit_two_getfilters()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.SetRange(NoUnit, Row.NoUnit::Two);
        R := Row.GetFilters();
        GlobalLanguage(1033);
        if R <> 'NoUnit Src: Two Src' then
            Error('want [NoUnit Src: Two Src] got [%1]', R);
    end;

    [Test]
    procedure en_opt_posted_field()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.Opt := Row.Opt::Posted;
        R := Format(Row.Opt);
        GlobalLanguage(1033);
        if R <> 'Posted EN' then
            Error('want [Posted EN] got [%1]', R);
    end;

    [Test]
    procedure en_opt_posted_fr()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.Opt := Row.Opt::Posted;
        RR.GetTable(Row);
        FR := RR.Field(Row.FieldNo(Opt));
        R := Format(FR.Value);
        GlobalLanguage(1033);
        if R <> 'Posted EN' then
            Error('want [Posted EN] got [%1]', R);
    end;

    [Test]
    procedure en_opt_posted_variant()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.Opt := Row.Opt::Posted;
        V := Row.Opt;
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'Posted EN' then
            Error('want [Posted EN] got [%1]', R);
    end;

    [Test]
    procedure en_opt_posted_getfilter()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.SetRange(Opt, Row.Opt::Posted);
        R := Row.GetFilter(Opt);
        GlobalLanguage(1033);
        if R <> 'Posted EN' then
            Error('want [Posted EN] got [%1]', R);
    end;

    [Test]
    procedure en_opt_posted_getfilters()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.SetRange(Opt, Row.Opt::Posted);
        R := Row.GetFilters();
        GlobalLanguage(1033);
        if R <> 'Opt EN: Posted EN' then
            Error('want [Opt EN: Posted EN] got [%1]', R);
    end;

    [Test]
    procedure en_short_cc_field()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.Short := Row.Short::Cc;
        R := Format(Row.Short);
        GlobalLanguage(1033);
        if R <> 'C Src' then
            Error('want [C Src] got [%1]', R);
    end;

    [Test]
    procedure en_short_cc_fr()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.Short := Row.Short::Cc;
        RR.GetTable(Row);
        FR := RR.Field(Row.FieldNo(Short));
        R := Format(FR.Value);
        GlobalLanguage(1033);
        if R <> 'C Src' then
            Error('want [C Src] got [%1]', R);
    end;

    [Test]
    procedure en_short_cc_variant()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.Short := Row.Short::Cc;
        V := Row.Short;
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'C Src' then
            Error('want [C Src] got [%1]', R);
    end;

    [Test]
    procedure en_short_cc_getfilter()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.SetRange(Short, Row.Short::Cc);
        R := Row.GetFilter(Short);
        GlobalLanguage(1033);
        if R <> 'C Src' then
            Error('want [C Src] got [%1]', R);
    end;

    [Test]
    procedure en_short_cc_getfilters()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.SetRange(Short, Row.Short::Cc);
        R := Row.GetFilters();
        GlobalLanguage(1033);
        if R <> 'Short Src: C Src' then
            Error('want [Short Src: C Src] got [%1]', R);
    end;

    [Test]
    procedure en_short_bb_field()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.Short := Row.Short::Bb;
        R := Format(Row.Short);
        GlobalLanguage(1033);
        if R <> 'B Src' then
            Error('want [B Src] got [%1]', R);
    end;

    [Test]
    procedure en_short_bb_fr()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.Short := Row.Short::Bb;
        RR.GetTable(Row);
        FR := RR.Field(Row.FieldNo(Short));
        R := Format(FR.Value);
        GlobalLanguage(1033);
        if R <> 'B Src' then
            Error('want [B Src] got [%1]', R);
    end;

    [Test]
    procedure en_short_bb_variant()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.Short := Row.Short::Bb;
        V := Row.Short;
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'B Src' then
            Error('want [B Src] got [%1]', R);
    end;

    [Test]
    procedure en_short_bb_getfilter()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.SetRange(Short, Row.Short::Bb);
        R := Row.GetFilter(Short);
        GlobalLanguage(1033);
        if R <> 'B Src' then
            Error('want [B Src] got [%1]', R);
    end;

    [Test]
    procedure en_short_bb_getfilters()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.SetRange(Short, Row.Short::Bb);
        R := Row.GetFilters();
        GlobalLanguage(1033);
        if R <> 'Short Src: B Src' then
            Error('want [Short Src: B Src] got [%1]', R);
    end;

    [Test]
    procedure en_blank_bb_field()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.Blank := Row.Blank::Bb;
        R := Format(Row.Blank);
        GlobalLanguage(1033);
        if R <> 'B Src' then
            Error('want [B Src] got [%1]', R);
    end;

    [Test]
    procedure en_blank_bb_fr()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.Blank := Row.Blank::Bb;
        RR.GetTable(Row);
        FR := RR.Field(Row.FieldNo(Blank));
        R := Format(FR.Value);
        GlobalLanguage(1033);
        if R <> 'B Src' then
            Error('want [B Src] got [%1]', R);
    end;

    [Test]
    procedure en_blank_bb_variant()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.Blank := Row.Blank::Bb;
        V := Row.Blank;
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'B Src' then
            Error('want [B Src] got [%1]', R);
    end;

    [Test]
    procedure en_blank_bb_getfilter()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.SetRange(Blank, Row.Blank::Bb);
        R := Row.GetFilter(Blank);
        GlobalLanguage(1033);
        if R <> 'B Src' then
            Error('want [B Src] got [%1]', R);
    end;

    [Test]
    procedure en_blank_bb_getfilters()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.SetRange(Blank, Row.Blank::Bb);
        R := Row.GetFilters();
        GlobalLanguage(1033);
        if R <> 'Blank Src: B Src' then
            Error('want [Blank Src: B Src] got [%1]', R);
    end;

    [Test]
    procedure en_nounit_two_field()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.NoUnit := Row.NoUnit::Two;
        R := Format(Row.NoUnit);
        GlobalLanguage(1033);
        if R <> 'Two Src' then
            Error('want [Two Src] got [%1]', R);
    end;

    [Test]
    procedure en_nounit_two_fr()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.NoUnit := Row.NoUnit::Two;
        RR.GetTable(Row);
        FR := RR.Field(Row.FieldNo(NoUnit));
        R := Format(FR.Value);
        GlobalLanguage(1033);
        if R <> 'Two Src' then
            Error('want [Two Src] got [%1]', R);
    end;

    [Test]
    procedure en_nounit_two_variant()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.NoUnit := Row.NoUnit::Two;
        V := Row.NoUnit;
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'Two Src' then
            Error('want [Two Src] got [%1]', R);
    end;

    [Test]
    procedure en_nounit_two_getfilter()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.SetRange(NoUnit, Row.NoUnit::Two);
        R := Row.GetFilter(NoUnit);
        GlobalLanguage(1033);
        if R <> 'Two Src' then
            Error('want [Two Src] got [%1]', R);
    end;

    [Test]
    procedure en_nounit_two_getfilters()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1033);
        Row.SetRange(NoUnit, Row.NoUnit::Two);
        R := Row.GetFilters();
        GlobalLanguage(1033);
        if R <> 'NoUnit Src: Two Src' then
            Error('want [NoUnit Src: Two Src] got [%1]', R);
    end;
}
