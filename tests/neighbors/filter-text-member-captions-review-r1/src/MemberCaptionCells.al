enum 78710 "NFR Lead"
{
    Extensible = false;

    value(0; Plain) { }
    value(1; Lead) { }
    value(2; Blank) { Caption = ' Lead'; }
    value(3; Paren) { Caption = 'Paren (x)'; }
}

table 78710 "NFR Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; LeadE; Enum "NFR Lead") { }
        field(3; LeadO; Option)
        {
            OptionMembers = M0,M1,M2;
            OptionCaption = 'Plain,Lead, Lead';
        }
        field(4; OnlyO; Option)
        {
            OptionMembers = K0,K1;
            OptionCaption = 'Plain, Lead';
        }
        field(5; OptC; Option)
        {
            OptionMembers = N0,N1,N2,N3,N4;
            OptionCaption = 'Plain,Paren (x),A&B,A*B,2';
        }
        field(6; NoCap; Option) { OptionMembers = Zero,One,"1"; }
        field(7; Txt; Text[250]) { }
        field(8; LeadP; Option)
        {
            OptionMembers = M0,M1,M2;
            OptionCaption = 'Plain,Lead, Paren (x)';
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 78710 "NFR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Lead_EnumView()
    var
        Row: Record "NFR Row";
        Other: Record "NFR Row";
    begin
        Fill();
        Row.SetRange(LeadE, Row.LeadE::Blank);
        Other.SetView(Row.GetView());
        Show(Other);
    end;

    [Test]
    procedure Lead_EnumViewFieldNumbers()
    var
        Row: Record "NFR Row";
        Other: Record "NFR Row";
    begin
        Fill();
        Row.SetRange(LeadE, Row.LeadE::Blank);
        Other.SetView(Row.GetView(false));
        Show(Other);
    end;

    [Test]
    procedure Lead_OptionView()
    var
        Row: Record "NFR Row";
        Other: Record "NFR Row";
    begin
        Fill();
        Row.SetRange(LeadO, Row.LeadO::M2);
        Other.SetView(Row.GetView());
        Show(Other);
    end;

    [Test]
    procedure Lead_OptionSetFilter()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(LeadO, ' Lead');
        Show(Row);
    end;

    [Test]
    procedure Lead_OptionQuoted()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(LeadO, ''' Lead''');
        Show(Row);
    end;

    [Test]
    procedure Lead_OptionUnusedArgument()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(LeadO, ' Lead', Row.LeadO::M0);
        Show(Row);
    end;

    [Test]
    procedure Lead_OptionPlaceholder()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(LeadO, '%1| Lead', Row.LeadO::M0);
        Show(Row);
    end;

    // Review round 2: beside an operator a leading-blank caption keeps main's quotes (no cell), so GetFilter reads back.
    [Test]
    procedure Lead_EnumOperatorRoundTrip()
    var
        Row: Record "NFR Row";
        Ref: RecordRef;
        Field: FieldRef;
    begin
        Fill();
        Ref.Open(Database::"NFR Row");
        Field := Ref.Field(Row.FieldNo(LeadE));
        Row.SetFilter(LeadE, '<>%1', Row.LeadE::Blank);
        Field.SetFilter(Row.GetFilter(LeadE));
        if Field.GetFilter() <> '<>'' Lead''' then
            Error('FieldRef read %1', Field.GetFilter());
        Row.SetFilter(LeadE, '>=%1', Row.LeadE::Blank);
        Field.SetFilter(Row.GetFilter(LeadE));
        if Field.GetFilter() <> '>='' Lead''' then
            Error('FieldRef read %1', Field.GetFilter());
    end;

    [Test]
    procedure Lead_OptionFieldRef()
    var
        Row: Record "NFR Row";
        Ref: RecordRef;
        Field: FieldRef;
    begin
        Fill();
        Ref.Open(Database::"NFR Row");
        Field := Ref.Field(Row.FieldNo(LeadO));
        Field.SetFilter(' Lead');
        Ref.SetTable(Row);
        Show(Row);
    end;

    [Test]
    procedure Lead_OnlyOptionQuoted()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(OnlyO, ''' Lead''');
        Show(Row);
    end;

    [Test]
    procedure Lead_OnlyOptionUnusedArgument()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(OnlyO, ' Lead', Row.OnlyO::K0);
        Show(Row);
    end;

    [Test]
    procedure Lead_OnlyOptionTypedWithoutBlank()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(OnlyO, 'Lead');
        Show(Row);
    end;

    [Test]
    procedure Number_Caption()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(OptC, '2');
        Show(Row);
    end;

    [Test]
    procedure Number_CaptionQuoted()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(OptC, '''2''');
        Show(Row);
    end;

    [Test]
    procedure Number_NoSuchCaption()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(OptC, '1');
        Show(Row);
    end;

    [Test]
    procedure Number_CaptionInList()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(OptC, '2|0');
        Show(Row);
    end;

    [Test]
    procedure Number_CaptionFieldRef()
    var
        Row: Record "NFR Row";
        Ref: RecordRef;
        Field: FieldRef;
    begin
        Fill();
        Ref.Open(Database::"NFR Row");
        Field := Ref.Field(Row.FieldNo(OptC));
        Field.SetFilter('2');
        Ref.SetTable(Row);
        Show(Row);
    end;

    [Test]
    procedure Number_MemberNameWithoutCaption()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(NoCap, '1');
        Show(Row);
    end;

    [Test]
    procedure Wildcard_CaptionQuoted()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(OptC, '''A*B''');
        Show(Row);
    end;

    [Test]
    procedure Error_AtFirstInList()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(LeadE, '@''paren (x)''|Plain');
        Show(Row);
    end;

    [Test]
    procedure Error_AtLastInList()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(LeadE, 'Plain|@''paren (x)''');
        Show(Row);
    end;

    [Test]
    procedure Error_AtInListOfOption()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(OptC, 'Plain|@''paren (x)''');
        Show(Row);
    end;

    [Test]
    procedure Error_AtInListWithNoMember()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(LeadE, 'Zzz|@''paren (x)''');
        Show(Row);
    end;

    [Test]
    procedure Error_AtWithStar()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(LeadE, '@''paren (x)*''');
        Show(Row);
    end;

    [Test]
    procedure Error_LaterTermWithParens()
    var
        Row: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(LeadE, 'Plain|Paren (x)');
        Show(Row);
    end;

    [Test]
    procedure View_Greater()
    begin
        ViewOf('>%1');
    end;

    [Test]
    procedure View_GreaterOrEqual()
    begin
        ViewOf('>=%1');
    end;

    [Test]
    procedure View_Less()
    begin
        ViewOf('<%1');
    end;

    [Test]
    procedure View_LessOrEqual()
    begin
        ViewOf('<=%1');
    end;

    [Test]
    procedure View_OpenEnd()
    begin
        ViewOf('%1..');
    end;

    [Test]
    procedure View_OpenStart()
    begin
        ViewOf('..%1');
    end;

    [Test]
    procedure View_NotOneAndNotOther()
    begin
        ViewOf('<>%1&<>%2');
    end;

    [Test]
    procedure View_ListWithOperator()
    begin
        ViewOf('>%1|%2');
    end;

    [Test]
    procedure View_EnumOperators()
    var
        Row: Record "NFR Row";
        Other: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(LeadE, '<>%1&<=%2', Row.LeadE::Plain, Row.LeadE::Paren);
        Other.SetView(Row.GetView());
        Show(Other);
    end;

    [Test]
    procedure View_NumberCaptionWithOperator()
    var
        Row: Record "NFR Row";
        Other: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(OptC, '<%1', Row.OptC::N4);
        Other.SetView(Row.GetView());
        Show(Other);
    end;

    [Test]
    procedure View_WithoutCaptionWithOperator()
    var
        Row: Record "NFR Row";
        Other: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(NoCap, '>%1', Row.NoCap::Zero);
        Other.SetView(Row.GetView());
        Show(Other);
    end;

    [Test]
    procedure CopyFilter_EnumNoFilter()
    var
        Row: Record "NFR Row";
        Other: Record "NFR Row";
    begin
        Row.CopyFilter(LeadE, Other.Txt);
        Show(Other);
    end;

    [Test]
    procedure CopyFilter_OptionNoFilter()
    var
        Row: Record "NFR Row";
        Other: Record "NFR Row";
    begin
        Row.CopyFilter(OptC, Other.Txt);
        Show(Other);
    end;

    [Test]
    procedure CopyFilter_OtherGroup()
    var
        Row: Record "NFR Row";
        Other: Record "NFR Row";
    begin
        Row.FilterGroup(2);
        Row.SetRange(LeadE, Row.LeadE::Lead);
        Row.FilterGroup(0);
        Row.CopyFilter(LeadE, Other.Txt);
        Show(Other);
    end;

    [Test]
    procedure CopyFilter_IntegerToText()
    var
        Row: Record "NFR Row";
        Other: Record "NFR Row";
    begin
        Row.CopyFilter("No.", Other.Txt);
        Show(Other);
    end;

    local procedure ViewOf(FilterText: Text)
    var
        Row: Record "NFR Row";
        Other: Record "NFR Row";
    begin
        Fill();
        Row.SetFilter(OptC, FilterText, Row.OptC::N1, Row.OptC::N2);
        Other.SetView(Row.GetView());
        Show(Other);
    end;

    // Review round 3: a leading-blank caption beside an operator does not come back from its text, so GetView of the Option
    // field keeps main's member names, also for the other terms of the same filter.
    [Test]
    procedure Lead_OptionViewOperators()
    var
        Views: Text;
    begin
        Fill();
        Views := LeadViewOf('<>%1') + LeadViewOf('>%1') + LeadViewOf('>=%1') + LeadViewOf('<%1') + LeadViewOf('<=%1') +
            LeadViewOf('%1..') + LeadViewOf('..%1') + LeadViewOf('%2..%1') + LeadViewOf('<>%1&<>%2') + LeadViewOf('>%2&<>%1');
        Error('%1', Views);
    end;

    local procedure LeadViewOf(FilterText: Text): Text
    var
        Row: Record "NFR Row";
    begin
        Row.SetFilter(LeadO, FilterText, Row.LeadO::M2, Row.LeadO::M0);
        exit('[' + Row.GetView() + ']');
    end;

    // Review round 4: the same for a leading-blank caption that needs quotes, so the quoted text would read back.
    [Test]
    procedure Lead_ParenOptionViewOperators()
    var
        Views: Text;
    begin
        Fill();
        Views := ParenViewOf('<>%1') + ParenViewOf('>%1') + ParenViewOf('>=%1') + ParenViewOf('<%1') + ParenViewOf('<=%1') +
            ParenViewOf('%1..') + ParenViewOf('..%1') + ParenViewOf('%2..%1') + ParenViewOf('<>%1&<>%2') +
            ParenViewOf('>%2&<>%1');
        Error('%1', Views);
    end;

    local procedure ParenViewOf(FilterText: Text): Text
    var
        Row: Record "NFR Row";
    begin
        Row.SetFilter(LeadP, FilterText, Row.LeadP::M2, Row.LeadP::M0);
        exit('[' + Row.GetView() + ']');
    end;

    local procedure Show(var Row: Record "NFR Row")
    var
        View: Text;
        Filters: Text;
        Rows: Text;
    begin
        View := Row.GetView();
        Filters := Row.GetFilters();
        if Row.FindSet() then
            repeat
                Rows += Format(Row."No.") + ';';
            until Row.Next() = 0;
        Error('V[%1] F[%2] R[%3]', View, Filters, Rows);
    end;

    local procedure Fill()
    var
        Row: Record "NFR Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 0 to 4 do begin
            Row.Init();
            Row."No." := i;
            if i <= 3 then
                Row.LeadE := Enum::"NFR Lead".FromInteger(i);
            if i <= 2 then begin
                Row.LeadO := i;
                Row.NoCap := i;
            end;
            if i > 0 then
                Row.OnlyO := Row.OnlyO::K1;
            Row.OptC := i;
            Row.Insert();
        end;
    end;
}
