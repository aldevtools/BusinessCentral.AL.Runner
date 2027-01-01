enum 78700 "NFC Kind"
{
    value(0; Plain) { Caption = 'Plain'; }
    value(1; Paren) { Caption = 'Paren (x)'; }
    value(2; Quot) { Caption = 'It''s'; }
    value(3; Star) { Caption = 'A*B'; }
    value(4; Num) { Caption = '12'; }
    value(14; Comma) { Caption = 'A,B'; }
}

enum 78701 "NFC Dup Kind"
{
    value(0; N0) { Caption = 'Plain'; }
    value(1; N1) { Caption = 'Same'; }
    value(2; N2) { Caption = 'Same'; }
    value(3; N3) { Caption = 'N0'; }
    value(4; N4) { Caption = ''; }
}

table 78700 "NFC Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Kind; Enum "NFC Kind") { }
        field(3; OptC; Option)
        {
            OptionMembers = M0,M1,M2;
            OptionCaption = 'Plain,Paren (x), Lead';
        }
        field(4; NoCap; Option) { OptionMembers = K0,K1; }
        field(5; Txt; Text[250]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 78701 "NFC Dup Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Kind; Enum "NFC Dup Kind") { }
        field(3; OptC; Option)
        {
            OptionMembers = M0,M1,M2,M3,M4;
            OptionCaption = 'Plain,Same,Same,M0,';
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 78700 "NFC Rows"
{
    PageType = List;
    SourceTable = "NFC Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Kind; Rec.Kind) { ApplicationArea = All; }
                field(OptC; Rec.OptC) { ApplicationArea = All; }
                field(NoCap; Rec.NoCap) { ApplicationArea = All; }
            }
        }
    }
}

codeunit 78700 "NFC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The tests that main or the head refuses stand last: a refused test flags every test after it.
    [Test]
    procedure PageOpt_LeadUnquoted()
    begin
        PageOpt(' Lead');
    end;

    [Test]
    procedure PageEnum_CommaQuoted()
    begin
        PageEnum('''A,B''');
    end;

    [Test]
    procedure PageEnum_CommaUnquoted()
    begin
        PageEnum('A,B');
    end;

    [Test]
    procedure PageEnum_ParenQuoted()
    begin
        PageEnum('''Paren (x)''');
    end;

    [Test]
    procedure PageEnum_QuoteCaptionQuoted()
    begin
        PageEnum('''It''''s''');
    end;

    [Test]
    procedure PageEnum_LowerCaseQuoted()
    begin
        PageEnum('''plain''');
    end;

    [Test]
    procedure PageOpt_NoCaptionQuoted()
    var
        TP: TestPage "NFC Rows";
    begin
        Fill();
        TP.OpenView();
        TP.Filter.SetFilter(NoCap, '''K1''');
        Report(TP, TP.Filter.GetFilter(NoCap));
    end;

    [Test]
    procedure PageEnum_QuotedAfterAFilter()
    var
        TP: TestPage "NFC Rows";
    begin
        Fill();
        TP.OpenView();
        TP.Filter.SetFilter(Kind, 'Plain');
        TP.Filter.SetFilter(Kind, '''Paren (x)''');
        Report(TP, TP.Filter.GetFilter(Kind));
    end;

    [Test]
    procedure DupView_EnumSameFirst()
    var
        Row: Record "NFC Dup Row";
    begin
        Row.SetRange(Kind, Row.Kind::N1);
        Views(Row);
    end;

    [Test]
    procedure DupView_EnumSameSecond()
    var
        Row: Record "NFC Dup Row";
    begin
        Row.SetRange(Kind, Row.Kind::N2);
        Views(Row);
    end;

    [Test]
    procedure DupView_EnumOtherName()
    var
        Row: Record "NFC Dup Row";
    begin
        Row.SetRange(Kind, Row.Kind::N3);
        Views(Row);
    end;

    [Test]
    procedure DupView_EnumEmpty()
    var
        Row: Record "NFC Dup Row";
    begin
        Row.SetRange(Kind, Row.Kind::N4);
        Views(Row);
    end;

    [Test]
    procedure DupView_OptionSameFirst()
    var
        Row: Record "NFC Dup Row";
    begin
        Row.SetRange(OptC, Row.OptC::M1);
        Views(Row);
    end;

    [Test]
    procedure DupView_OptionSameSecond()
    var
        Row: Record "NFC Dup Row";
    begin
        Row.SetRange(OptC, Row.OptC::M2);
        Views(Row);
    end;

    [Test]
    procedure DupView_OptionOtherName()
    var
        Row: Record "NFC Dup Row";
    begin
        Row.SetRange(OptC, Row.OptC::M3);
        Views(Row);
    end;

    [Test]
    procedure DupView_OptionEmpty()
    var
        Row: Record "NFC Dup Row";
    begin
        Row.SetRange(OptC, Row.OptC::M4);
        Views(Row);
    end;

    [Test]
    procedure DupSetFilter_Same()
    var
        Row: Record "NFC Dup Row";
    begin
        Row.SetFilter(Kind, 'Same');
        Error('F[%1]', Row.GetFilters());
    end;

    [Test]
    procedure SetView_WildcardCaption()
    var
        Row: Record "NFC Row";
    begin
        Row.SetView('WHERE(Kind=FILTER(A*B))');
        Error('F[%1]', Row.GetFilters());
    end;

    [Test]
    procedure SetView_NumberCaption()
    var
        Row: Record "NFC Row";
    begin
        Row.SetView('WHERE(Kind=FILTER(12))');
        Error('F[%1]', Row.GetFilters());
    end;

    [Test]
    procedure GetView_NumberOptionCaption()
    var
        Row: Record "NFC Row";
    begin
        Row.SetRange(OptC, Row.OptC::M1);
        Error('V[%1]', Row.GetView(true));
    end;

    [Test]
    procedure RecordRef_Views()
    var
        Row: Record "NFC Row";
        RecRef: RecordRef;
    begin
        Row.SetRange(Kind, Row.Kind::Paren);
        Row.SetRange(OptC, Row.OptC::M1);
        RecRef.GetTable(Row);
        Error('F[%1] V[%2]', RecRef.GetFilters(), RecRef.GetView(true));
    end;

    [Test]
    procedure FieldRef_SetFilterSpecialCaption()
    var
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        RecRef.Open(Database::"NFC Row");
        FldRef := RecRef.Field(2);
        FldRef.SetFilter('''Paren (x)''');
        Error('F[%1]', FldRef.GetFilter());
    end;

    [Test]
    procedure SetFilter_WithArgument()
    var
        Row: Record "NFC Row";
    begin
        Row.SetFilter(Kind, '''Paren (x)''|%1', Row.Kind::Plain);
        Error('F[%1]', Row.GetFilters());
    end;

    [Test]
    procedure FindError_Captions()
    var
        Row: Record "NFC Row";
    begin
        Row.SetRange(Kind, Row.Kind::Paren);
        Row.SetRange(OptC, Row.OptC::M1);
        Row.FindFirst();
    end;

    [Test]
    procedure FindError_Caught_NotRead()
    var
        Row: Record "NFC Row";
    begin
        Row.SetRange(Kind, Row.Kind::Paren);
        asserterror Row.FindFirst();
    end;

    [Test]
    procedure RangeMaxError_Captions()
    var
        Row: Record "NFC Row";
        Kind: Enum "NFC Kind";
    begin
        Row.SetFilter(Kind, '>%1', Row.Kind::Paren);
        Kind := Row.GetRangeMax(Kind);
    end;

    [Test]
    procedure CopyFilter_ToText()
    var
        Row: Record "NFC Row";
        Other: Record "NFC Row";
    begin
        Row.SetRange(Kind, Row.Kind::Paren);
        Row.CopyFilter(Kind, Other.Txt);
    end;

    [Test]
    procedure PageOpt_LeadQuoted()
    begin
        PageOpt(''' Lead''');
    end;

    [Test]
    procedure PageOpt_PlainQuoted()
    begin
        PageOpt('''Plain''');
    end;

    [Test]
    procedure PageOpt_ParenQuoted()
    begin
        PageOpt('''Paren (x)''');
    end;

    [Test]
    procedure PageOpt_ParenUnquoted()
    begin
        PageOpt('Paren (x)');
    end;

    [Test]
    procedure PageEnum_ParenUnquoted()
    begin
        PageEnum('Paren (x)');
    end;

    [Test]
    procedure FieldRef_SetFilterUnquotedParen()
    var
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        RecRef.Open(Database::"NFC Row");
        FldRef := RecRef.Field(2);
        FldRef.SetFilter('Paren (x)');
        Error('F[%1]', FldRef.GetFilter());
    end;

    [Test]
    procedure CopyFilter_ToTextNoFilter()
    var
        Row: Record "NFC Row";
        Other: Record "NFC Row";
    begin
        Row.CopyFilter(Kind, Other.Txt);
    end;

    // Outside a 1033 session BC raises the error in the session language, which the runner does not have.
    [Test]
    procedure CopyFilter_ToTextGerman()
    var
        Row: Record "NFC Row";
        Other: Record "NFC Row";
    begin
        GlobalLanguage(1031);
        Row.CopyFilter(Kind, Other.Txt);
    end;

    local procedure PageOpt(FilterText: Text)
    var
        TP: TestPage "NFC Rows";
    begin
        Fill();
        TP.OpenView();
        TP.Filter.SetFilter(OptC, FilterText);
        Report(TP, TP.Filter.GetFilter(OptC));
    end;

    local procedure PageEnum(FilterText: Text)
    var
        TP: TestPage "NFC Rows";
    begin
        Fill();
        TP.OpenView();
        TP.Filter.SetFilter(Kind, FilterText);
        Report(TP, TP.Filter.GetFilter(Kind));
    end;

    local procedure Report(var TP: TestPage "NFC Rows"; Shown: Text)
    var
        Rows: Text;
    begin
        if TP.First() then
            repeat
                Rows += TP."No.".Value() + ';';
            until not TP.Next();
        Error('rows[%1] filter[%2]', Rows, Shown);
    end;

    local procedure Fill()
    var
        Row: Record "NFC Row";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Kind := Row.Kind::Plain;
        Row.OptC := Row.OptC::M0;
        Row.Insert();
        Row."No." := 2;
        Row.Kind := Row.Kind::Paren;
        Row.OptC := Row.OptC::M1;
        Row.NoCap := Row.NoCap::K1;
        Row.Insert();
        Row."No." := 3;
        Row.Kind := Row.Kind::Comma;
        Row.OptC := Row.OptC::M2;
        Row.NoCap := Row.NoCap::K0;
        Row.Insert();
    end;

    local procedure Views(var Row: Record "NFC Dup Row")
    var
        Other: Record "NFC Dup Row";
        View: Text;
    begin
        View := Row.GetView(true);
        if TrySetView(Other, View) then
            Error('T[%1] F[%2] back[%3]', View, Row.GetFilters(), Other.GetView(false));
        Error('T[%1] F[%2] refused[%3]', View, Row.GetFilters(), GetLastErrorText());
    end;

    [TryFunction]
    local procedure TrySetView(var Other: Record "NFC Dup Row"; View: Text)
    begin
        Other.SetView(View);
    end;
}
