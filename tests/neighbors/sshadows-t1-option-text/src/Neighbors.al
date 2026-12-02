// One test per neighbor shape of the four rules; each reports its result through Error('R=...').
codeunit 130404 "NOT Neighbors"
{
    Subtype = Test;

    var
        Helper: Codeunit "NOT Helper";

    [Test]
    procedure Variant_NoOptionCaption()
    var
        Row: Record "NOT Row";
        V: Variant;
    begin
        Row.Plain := Row.Plain::Closed;
        V := Row.Plain;
        Error('R=%1', Format(V));
    end;

    [Test]
    procedure Variant_CaptionsSameAsNames()
    var
        Row: Record "NOT Row";
        V: Variant;
    begin
        Row.Same := Row.Same::Closed;
        V := Row.Same;
        Error('R=%1', Format(V));
    end;

    [Test]
    procedure Variant_MemberThroughField()
    var
        Row: Record "NOT Row";
        V: Variant;
    begin
        V := Row.Opt::Closed;
        Error('R=%1', Format(V));
    end;

    [Test]
    procedure Variant_Parameter()
    var
        Row: Record "NOT Row";
    begin
        Row.Opt := Row.Opt::Closed;
        Error('R=%1', Helper.FormatOf(Row.Opt));
    end;

    [Test]
    procedure Variant_StrSubstNoReader()
    var
        Row: Record "NOT Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('R=%1', StrSubstNo('%1', V));
    end;

    [Test]
    procedure Variant_BackIntoField()
    var
        Row: Record "NOT Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Row.Plain := V;
        Error('R=%1|%2', Format(Row.Plain), Format(Row.Plain, 0, 2));
    end;

    [Test]
    procedure Number_WidthZero()
    var
        Row: Record "NOT Row";
    begin
        Row.Opt := Row.Opt::Closed;
        Error('R=[%1]', Format(Row.Opt, 0, '<Number,0>'));
    end;

    [Test]
    procedure Number_OnInteger()
    var
        I: Integer;
    begin
        I := 5;
        Error('R=[%1]', Format(I, 0, '<Number>'));
    end;

    [Test]
    procedure Number_WithText()
    var
        K: Enum "NOT Kind";
    begin
        K := K::Seventh;
        Error('R=[%1]', Format(K, 0, '<Number> <Text>'));
    end;

    [Test]
    procedure Validate_TextWithDigitAndLetter()
    var
        Row: Record "NOT Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.K := 1;
        Row.Insert();
        RR.GetTable(Row);
        FR := RR.Field(2);
        FR.Validate('C1');
        Error('R=%1', Format(FR.Value));
    end;

    [Test]
    procedure Validate_MinusTwo()
    var
        Row: Record "NOT Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.K := 1;
        Row.Insert();
        RR.GetTable(Row);
        FR := RR.Field(2);
        FR.Validate('-2');
        Error('R=%1', Format(FR.Value, 0, 2));
    end;

    [Test]
    procedure AssignOption_MinusOne()
    var
        Row: Record "NOT Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.K := 1;
        Row.Insert();
        RR.GetTable(Row);
        FR := RR.Field(2);
        FR.Value := '-1';
        Error('R=%1', Format(FR.Value, 0, 2));
    end;

    [Test]
    procedure AssignOption_Name()
    var
        Row: Record "NOT Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.K := 1;
        Row.Insert();
        RR.GetTable(Row);
        FR := RR.Field(2);
        FR.Value := 'Closed';
        Error('R=%1', Format(FR.Value));
    end;

    [Test]
    procedure RecordValidate_EnumName()
    var
        Row: Record "NOT Row";
    begin
        Row.Validate(Kind, Row.Kind::Seventh);
        Error('R=%1', Format(Row.Kind));
    end;

    [Test]
    procedure Filter_Caption_Language1031()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        GlobalLanguage(1031);
        Row.SetFilter(Opt, 'Closed Cap');
        GlobalLanguage(1033);
        Error('R=%1', Row.Count());
    end;

    [Test]
    procedure Filter_Caption_Language1030_Blank()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        GlobalLanguage(1030);
        Row.SetFilter(Opt, 'Closed Cap');
        GlobalLanguage(1033);
        Error('R=%1', Row.Count());
    end;

    [Test]
    procedure Filter_Caption_Language1030_NotBlank()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        GlobalLanguage(1030);
        Row.SetFilter(Size, 'Medium');
        GlobalLanguage(1033);
        Error('R=%1|%2', Row.Count(), Row.GetFilter(Size));
    end;

    [Test]
    procedure Filter_Caption_Wildcard()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Opt, 'Closed*');
        Error('R=%1', Row.Count());
    end;

    [Test]
    procedure Filter_Caption_Greater()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Opt, '>Open Cap');
        Error('R=%1', Row.Count());
    end;

    [Test]
    procedure Filter_Caption_Temporary()
    var
        Row: Record "NOT Row" temporary;
    begin
        Row.K := 1;
        Row.Opt := Row.Opt::Closed;
        Row.Insert();
        Row.SetFilter(Opt, 'Closed Cap');
        Error('R=%1', Row.Count());
    end;

    [Test]
    procedure Filter_Caption_Placeholder()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Opt, '%1', 'Closed Cap');
        Error('R=%1', Row.Count());
    end;

    [Test]
    procedure Filter_Caption_FilterGroup()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.FilterGroup(2);
        Row.SetFilter(Opt, 'Closed Cap');
        Error('R=%1', Row.Count());
    end;

    [Test]
    procedure Filter_Caption_NamesOtherMember()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Swap, 'Closed');
        Error('R=%1|%2', Row.Count(), Row.GetFilter(Swap));
    end;

    [Test]
    procedure Filter_NotBlankCaptions_Pinned()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Size, 'Medium|L');
        Error('R=%1|%2', Row.Count(), Row.GetFilter(Size));
    end;

    [Test]
    procedure Filter_NotBlankCaptions_OtherCase()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Size, 'medium');
        Error('R=%1|%2', Row.Count(), Row.GetFilter(Size));
    end;

    [Test]
    procedure Filter_NonMember_InList_NoCaption()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Plain, 'Open|Delta');
        Error('R=%1', Row.Count());
    end;

    [Test]
    procedure Filter_NonMember_Range_Caption()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Size, 'Huge..Large');
        Error('R=%1', Row.Count());
    end;

    [Test]
    procedure Filter_NonMember_ThreeTerms()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Plain, 'Open|Closed|Delta');
        Error('R=%1', Row.Count());
    end;

    [Test]
    procedure Filter_NonMember_FieldRef()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        Helper.Seed();
        RR.Open(Database::"NOT Row");
        FR := RR.Field(2);
        FR.SetFilter('Nonsense');
        Error('R=%1', RR.Count());
    end;

    [Test]
    procedure Filter_FieldRef_Caption()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        Helper.Seed();
        RR.Open(Database::"NOT Row");
        FR := RR.Field(2);
        FR.SetFilter('Closed Cap');
        Error('R=%1|%2', RR.Count(), FR.GetFilter());
    end;

    [Test]
    procedure Filter_FieldRef_Placeholder()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        Helper.Seed();
        RR.Open(Database::"NOT Row");
        FR := RR.Field(2);
        FR.SetFilter('%1', 'Closed Cap');
        Error('R=%1', RR.Count());
    end;
}
