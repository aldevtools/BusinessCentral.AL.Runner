// The neighbor shapes the head refuses, apart from the others so their refusals flag no other test.
codeunit 130405 "NOT Refused"
{
    Subtype = Test;

    var
        Helper: Codeunit "NOT Helper";

    [Test]
    procedure Number_WidthZero()
    var
        Row: Record "NOT Row";
    begin
        Row.Opt := Row.Opt::Closed;
        Error('R=[%1]', Format(Row.Opt, 0, '<Number,0>'));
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
    procedure Filter_NonMember_InList_NoCaption()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Plain, 'Open|Delta');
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

    [Test]
    procedure NumberLength_Negative()
    var
        Row: Record "NOT Row";
    begin
        Row.Opt := Row.Opt::Closed;
        Error('R=[%1]', Format(Row.Opt, -5, '<Number>'));
    end;

    [Test]
    procedure NumberLength_WithNumberWidth()
    var
        Row: Record "NOT Row";
    begin
        Row.Opt := Row.Opt::Closed;
        Error('R=[%1]', Format(Row.Opt, 5, '<Number,3>'));
    end;

    [Test]
    procedure Filter_PlainBlankFirst_TwoBlanks()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Plain, 'Closed  Cap');
        Error('R=%1', Row.Count());
    end;

    [Test]
    procedure Filter_NoBlank_TwoWords()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Same, 'Closed Cap');
        Error('R=%1', Row.Count());
    end;

    [Test]
    procedure Filter_CaptionBlankFirst_TwoWords()
    var
        Row: Record "NOT Row";
    begin
        Helper.Seed();
        Row.SetFilter(Opt, 'Closed Thing');
        Error('R=%1', Row.Count());
    end;
}
