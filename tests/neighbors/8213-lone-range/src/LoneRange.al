table 50100 "NB Dots Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Num; Integer) { }
        field(3; Big; BigInteger) { }
        field(4; Amt; Decimal) { }
        field(5; D; Date) { }
        field(6; T; Time) { }
        field(7; DT; DateTime) { }
        field(8; Opt; Option) { OptionMembers = A,B; }
        field(9; Flag; Boolean) { }
        field(10; G; Guid) { }
        field(11; Body; Blob) { }
        field(12; Tx; Text[30]) { }
        field(13; Dur; Duration) { }
        field(14; DF; DateFormula) { }
        field(15; En; Enum "NB Dots Enum") { }
        field(16; Rid; RecordId) { }
        field(17; OptCap; Option) { OptionMembers = A,B; OptionCaption = 'First,Second'; }
        field(18; Capt; Code[20]) { Caption = 'Shown Name'; }
        field(19; Rel; Code[20]) { TableRelation = "NB Dots Row"."Code"; }
        field(20; Flow; Integer) { FieldClass = FlowField; CalcFormula = count("NB Dots Row"); }
        field(21; FlowF; Code[20]) { FieldClass = FlowFilter; }
        field(22; Pic; Media) { }
        field(23; Pics; MediaSet) { }
        field(24; Classed; Code[20]) { CaptionClass = '3,Shown Class'; }
        field(25; Changed; Code[20]) { Caption = 'Shown Before'; }
        field(26; Twice; Code[20]) { Caption = 'Shown Before Twice'; }
        field(27; CaptThenMl; Code[20]) { Caption = 'Before 27'; }
        field(28; MlThenCapt; Code[20]) { CaptionML = ENU = 'Before 28'; }
        field(29; MlThenMl; Code[20]) { CaptionML = ENU = 'Before 29', DEU = 'Vorher 29'; }
        field(30; OnlyDeu; Code[20]) { CaptionML = DEU = 'Vorher 30'; }
        field(31; CaptThenDeu; Code[20]) { Caption = 'Before 31'; }
        field(32; OnlyMl; Code[20]) { CaptionML = ENU = 'Shown 32'; }
        field(33; Added33; Code[20]) { }
        field(34; OnlyDeu34; Code[20]) { CaptionML = DEU = 'Vorher 34'; }
        field(35; KeyRef; Code[20]) { TableRelation = "NB Dots Key"; }
        field(36; MlNumber; Integer) { CaptionML = ENU = 'Shown 36'; }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    procedure FilterOwn()
    begin
        Rec.SetFilter("Code", '..');
    end;
}

tableextension 50100 "NB Dots Row Ext" extends "NB Dots Row"
{
    fields
    {
        field(50100; Ext; Code[20]) { }
        field(50101; ExtDeu; Code[20]) { CaptionML = DEU = 'Nur Deutsch'; }
        field(50102; ExtMl; Code[20]) { CaptionML = ENU = 'Shown Ext'; }
        modify(Added33) { CaptionML = DEU = 'Neu 33'; }
        modify(OnlyDeu34) { CaptionML = DEU = 'Neu 34'; }
        modify(Changed) { Caption = 'Shown After'; }
        modify(Twice) { Caption = 'Shown First'; }
        modify(CaptThenMl) { CaptionML = ENU = 'After 27'; }
        modify(MlThenCapt) { Caption = 'After 28'; }
        modify(MlThenMl) { CaptionML = ENU = 'After 29'; }
        modify(CaptThenDeu) { CaptionML = DEU = 'Nachher 31'; }
    }
}

tableextension 50101 "NB Dots Row Ext Two" extends "NB Dots Row"
{
    fields
    {
        modify(Twice) { Caption = 'Shown Second'; }
    }
}

// The key of a related table whose caption two extensions set, without a CaptionML: a page entry is still completed.
table 50101 "NB Dots Key"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

tableextension 50102 "NB Dots Key Ext" extends "NB Dots Key"
{
    fields
    {
        modify("Code") { Caption = 'Key'; }
    }
}

tableextension 50103 "NB Dots Key Ext Two" extends "NB Dots Key"
{
    fields
    {
        modify("Code") { Caption = 'Key Two'; }
    }
}

page 50101 "NB Dots Card"
{
    PageType = Card;
    SourceTable = "NB Dots Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(KeyRef; Rec.KeyRef) { ApplicationArea = All; }
            field(NumberCell; Rec.MlNumber) { ApplicationArea = All; }
            field(OwnMlCell; Rec.OnlyMl) { ApplicationArea = All; CaptionML = ENU = 'Control text'; }
            field(ExtDeuCell; Rec.ExtDeu) { ApplicationArea = All; }
            field(ExtMlCell; Rec.ExtMl) { ApplicationArea = All; }
            field(AddedCell; Rec.Added33) { ApplicationArea = All; }
            field(DeuDeuCell; Rec.OnlyDeu34) { ApplicationArea = All; }
        }
    }
}

page 50100 "NB Dots List"
{
    PageType = List;
    SourceTable = "NB Dots Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(CaptThenMl; Rec.CaptThenMl) { ApplicationArea = All; }
                field(CaptThenDeu; Rec.CaptThenDeu) { ApplicationArea = All; }
                field(OnlyMl; Rec.OnlyMl) { ApplicationArea = All; }
                field(DeuCell; Rec.OnlyDeu) { ApplicationArea = All; }
            }
        }
    }
}

query 50100 "NB Dots Query"
{
    elements
    {
        dataitem(Row; "NB Dots Row")
        {
            column(Code_; "Code") { }
        }
    }
}

enum 50100 "NB Dots Enum"
{
    value(0; A) { }
    value(1; B) { }
}

codeunit 50101 "NB Dots Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Filter Helper Triggers", 'MakeCodeFilter', '', false, false)]
    local procedure OnMakeCodeFilter(var TextFilterText: Text)
    begin
        TextFilterText := 'A';
    end;
}

// Record_, FieldRef_, Code_, Argument_, Subscriber_, Caller_ and RecordRef_: the error of the probe. Kept_: shapes that keep the result of main.
codeunit 50100 "NB Dots Tests"
{
    Subtype = Test;

    local procedure ExpectBothSides(FieldName: Text; Shown: Text)
    var
        Wanted: Text;
    begin
        Wanted := 'The filter "' + Shown + '" is not valid for the ' + FieldName + ' field on the NB Dots Row table. Both sides of the range (''..'') cannot be empty.';
        if GetLastErrorText() <> Wanted then
            Error('got [%1]', GetLastErrorText());
        if GetLastErrorCode() <> 'Filter:CSide' then
            Error('code [%1]', GetLastErrorCode());
    end;

    local procedure ByVar(var Row: Record "NB Dots Row")
    begin
        Row.SetFilter("Code", '..');
    end;

    [TryFunction]
    local procedure TryFilter(var Row: Record "NB Dots Row")
    begin
        Row.SetFilter("Code", '..');
    end;

    [Test]
    procedure FieldCaption_CaptionOfTwoExtensions()
    var
        Row: Record "NB Dots Row";
    begin
        if Row.FieldCaption(Twice) <> 'Shown Second' then Error('got [%1]', Row.FieldCaption(Twice));
    end;

    [Test]
    procedure FieldCaption_CaptionThenCaptionML()
    var
        Row: Record "NB Dots Row";
    begin
        if Row.FieldCaption(CaptThenMl) <> 'After 27' then Error('got [%1]', Row.FieldCaption(CaptThenMl));
    end;

    [Test]
    procedure FieldCaption_CaptionMLThenCaption()
    var
        Row: Record "NB Dots Row";
    begin
        if Row.FieldCaption(MlThenCapt) <> 'After 28' then Error('got [%1]', Row.FieldCaption(MlThenCapt));
    end;

    [Test]
    procedure FieldCaption_CaptionMLThenCaptionML()
    var
        Row: Record "NB Dots Row";
    begin
        if Row.FieldCaption(MlThenMl) <> 'After 29' then Error('got [%1]', Row.FieldCaption(MlThenMl));
    end;

    [Test]
    procedure FieldCaption_CaptionMLOnlyDeu()
    var
        Row: Record "NB Dots Row";
    begin
        if Row.FieldCaption(OnlyDeu) <> 'OnlyDeu' then Error('got [%1]', Row.FieldCaption(OnlyDeu));
    end;

    [Test]
    procedure FieldCaption_CaptionThenCaptionMLDeu()
    var
        Row: Record "NB Dots Row";
    begin
        if Row.FieldCaption(CaptThenDeu) <> 'Before 31' then Error('got [%1]', Row.FieldCaption(CaptThenDeu));
    end;

    [Test]
    procedure PageCaption_CaptThenMl()
    var
        Card: TestPage "NB Dots List";
    begin
        Card.OpenView();
        if Card.CaptThenMl.Caption() <> 'After 27' then Error('got [%1]', Card.CaptThenMl.Caption());
    end;

    [Test]
    procedure PageCaption_CaptThenDeu()
    var
        Card: TestPage "NB Dots List";
    begin
        Card.OpenView();
        if Card.CaptThenDeu.Caption() <> 'Before 31' then Error('got [%1]', Card.CaptThenDeu.Caption());
    end;

    [Test]
    procedure PageCaption_OnlyMl()
    var
        Card: TestPage "NB Dots List";
    begin
        Card.OpenView();
        if Card.OnlyMl.Caption() <> 'Shown 32' then Error('got [%1]', Card.OnlyMl.Caption());
    end;

    [Test]
    procedure PageCaption_OnlyDeu()
    var
        Card: TestPage "NB Dots List";
    begin
        Card.OpenView();
        if Card.DeuCell.Caption() <> 'DeuCell' then Error('got [%1]', Card.DeuCell.Caption());
    end;

    [Test]
    procedure PageCaption_ExtensionFieldDeu()
    var
        Card: TestPage "NB Dots Card";
    begin
        Card.OpenView();
        if Card.ExtDeuCell.Caption() <> 'ExtDeuCell' then Error('got [%1]', Card.ExtDeuCell.Caption());
    end;

    [Test]
    procedure PageCaption_ExtensionFieldMl()
    var
        Card: TestPage "NB Dots Card";
    begin
        Card.OpenView();
        if Card.ExtMlCell.Caption() <> 'Shown Ext' then Error('got [%1]', Card.ExtMlCell.Caption());
    end;

    [Test]
    procedure PageCaption_NoneThenDeu()
    var
        Card: TestPage "NB Dots Card";
    begin
        Card.OpenView();
        if Card.AddedCell.Caption() <> 'Added33' then Error('got [%1]', Card.AddedCell.Caption());
    end;

    [Test]
    procedure PageCaption_DeuThenDeu()
    var
        Card: TestPage "NB Dots Card";
    begin
        Card.OpenView();
        if Card.DeuDeuCell.Caption() <> 'DeuDeuCell' then Error('got [%1]', Card.DeuDeuCell.Caption());
    end;

    [Test]
    procedure PageEntry_KeyCaptionOfTwoExtensions_IsCompleted()
    var
        KeyRow: Record "NB Dots Key";
        Row: Record "NB Dots Row";
        Card: TestPage "NB Dots Card";
    begin
        KeyRow."Code" := 'ABC';
        KeyRow.Insert();
        Row."Code" := 'R1';
        Row.Insert();
        Card.OpenEdit();
        Card.GoToRecord(Row);
        Card.KeyRef.SetValue('AB');
        if Card.KeyRef.Value() <> 'ABC' then Error('got [%1]', Card.KeyRef.Value());
    end;

    // Not measured: the runner does not read a CaptionML of the control and keeps the name of the field.
    [Test]
    procedure PageCaption_ControlWithCaptionML()
    var
        Card: TestPage "NB Dots Card";
    begin
        Card.OpenView();
        if Card.OwnMlCell.Caption() <> 'OnlyMl' then Error('got [%1]', Card.OwnMlCell.Caption());
    end;

    [Test]
    procedure PageEntry_CaptionML_ValueTaken()
    var
        Row: Record "NB Dots Row";
        Card: TestPage "NB Dots Card";
    begin
        Row."Code" := 'R2';
        Row.Insert();
        Card.OpenEdit();
        Card.GoToRecord(Row);
        Card.NumberCell.SetValue(7);
        if Card.NumberCell.Value() <> '7' then Error('got [%1]', Card.NumberCell.Value());
    end;

    [Test]
    procedure Record_Date()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(D, '..');
        ExpectBothSides('D', '..');
    end;

    [Test]
    procedure Record_Text()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Tx, '..');
        ExpectBothSides('Tx', '..');
    end;

    [Test]
    procedure Record_Code()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter("Code", '..');
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Record_Integer()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Num, '..');
        ExpectBothSides('Num', '..');
    end;

    [Test]
    procedure Record_BigInteger()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Big, '..');
        ExpectBothSides('Big', '..');
    end;

    [Test]
    procedure Record_Decimal()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Amt, '..');
        ExpectBothSides('Amt', '..');
    end;

    [Test]
    procedure Record_Time()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(T, '..');
        ExpectBothSides('T', '..');
    end;

    [Test]
    procedure Record_DateTime()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(DT, '..');
        ExpectBothSides('DT', '..');
    end;

    [Test]
    procedure Record_Option()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Opt, '..');
        ExpectBothSides('Opt', '..');
    end;

    [Test]
    procedure Record_Boolean()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Flag, '..');
        ExpectBothSides('Flag', '..');
    end;

    [Test]
    procedure Record_Guid()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(G, '..');
        ExpectBothSides('G', '..');
    end;

    [Test]
    procedure Record_Duration()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Dur, '..');
        ExpectBothSides('Dur', '..');
    end;

    [Test]
    procedure Record_DateFormula()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(DF, '..');
        ExpectBothSides('DF', '..');
    end;

    [Test]
    procedure Record_Enum()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(En, '..');
        ExpectBothSides('En', '..');
    end;

    [Test]
    procedure Record_OptionWithCaption()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(OptCap, '..');
        ExpectBothSides('OptCap', '..');
    end;

    [Test]
    procedure Record_FieldWithRelation()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Rel, '..');
        ExpectBothSides('Rel', '..');
    end;

    [Test]
    procedure Record_FlowField()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Flow, '..');
        ExpectBothSides('Flow', '..');
    end;

    [Test]
    procedure Record_FlowFilter()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(FlowF, '..');
        ExpectBothSides('FlowF', '..');
    end;

    [Test]
    procedure Record_ExtensionField()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Ext, '..');
        ExpectBothSides('Ext', '..');
    end;

    [Test]
    procedure Record_FieldWithCaption()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Capt, '..');
        ExpectBothSides('Shown Name', '..');
    end;

    [Test]
    procedure Record_DateBlanksAround()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(D, ' .. ');
        ExpectBothSides('D', ' .. ');
    end;

    [Test]
    procedure Record_TextBlanksAround()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Tx, ' .. ');
        ExpectBothSides('Tx', ' .. ');
    end;

    [Test]
    procedure FieldRef_Code()
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"NB Dots Row");
        asserterror RecRef.Field(1).SetFilter('..');
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure FieldRef_Guid()
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"NB Dots Row");
        asserterror RecRef.Field(10).SetFilter('..');
        ExpectBothSides('G', '..');
    end;

    [Test]
    procedure FieldRef_DateDotsOrValue()
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"NB Dots Row");
        asserterror RecRef.Field(5).SetFilter('..|010126');
        ExpectBothSides('D', '..|010126');
    end;

    [Test]
    procedure FieldRef_OpenTemporary()
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"NB Dots Row", true);
        asserterror RecRef.Field(1).SetFilter('..');
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Code_DotsOrValue()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter("Code", '..|B');
        ExpectBothSides('Code', '..|B');
    end;

    [Test]
    procedure Code_DotsAndValue()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter("Code", '..&B');
        ExpectBothSides('Code', '..&B');
    end;

    [Test]
    procedure Code_LowerCaseValue()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter("Code", '..|b');
        ExpectBothSides('Code', '..|b');
    end;

    [Test]
    procedure Code_EmptyRight()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter("Code", '..|');
        ExpectBothSides('Code', '..|');
    end;

    [Test]
    procedure Code_DotsTwice()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter("Code", '..|..');
        ExpectBothSides('Code', '..|..');
    end;

    [Test]
    procedure Code_FourDots()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter("Code", '....');
        ExpectBothSides('Code', '....');
    end;

    [Test]
    procedure Code_Parentheses()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter("Code", '(..)');
        ExpectBothSides('Code', '(..)');
    end;

    [Test]
    procedure Code_ClosingParenthesis()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter("Code", '..)');
        ExpectBothSides('Code', '..)');
    end;

    [Test]
    procedure Code_QuotedValue()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter("Code", '..|''B''');
        ExpectBothSides('Code', '..|''B''');
    end;

    [Test]
    procedure Code_ValueTooLong()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter("Code", '..|ABCDEFGHIJKLMNOPQRSTU');
        ExpectBothSides('Code', '..|ABCDEFGHIJKLMNOPQRSTU');
    end;

    [Test]
    procedure Argument_CodeVariable()
    var
        Row: Record "NB Dots Row";
        C: Code[10];
    begin
        C := '..';
        asserterror Row.SetFilter("Code", C);
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Argument_VariantOfText()
    var
        Row: Record "NB Dots Row";
        V: Variant;
    begin
        V := '..';
        asserterror Row.SetFilter("Code", V);
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Record_Temporary()
    var
        Row: Record "NB Dots Row" temporary;
    begin
        asserterror Row.SetFilter("Code", '..');
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Record_FilterGroupTwo()
    var
        Row: Record "NB Dots Row";
    begin
        Row.FilterGroup(2);
        asserterror Row.SetFilter("Code", '..');
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Record_FiltersStay()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetRange("Code", 'A');
        Row.SetRange(Num, 1);
        asserterror Row.SetFilter("Code", '..');
        if Row.GetFilters() <> 'Code: A, Num: 1' then Error('filters [%1]', Row.GetFilters());
    end;

    [Test]
    procedure Subscriber_Unbound()
    var
        Row: Record "NB Dots Row";
        Sub: Codeunit "NB Dots Subscriber";
    begin
        asserterror Row.SetFilter("Code", '..');
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Subscriber_Bound()
    var
        Row: Record "NB Dots Row";
        Sub: Codeunit "NB Dots Subscriber";
    begin
        BindSubscription(Sub);
        asserterror Row.SetFilter("Code", '..');
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Caller_ByVarHelper()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror ByVar(Row);
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Caller_TableMethod()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.FilterOwn();
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Caller_UsedTry()
    var
        Row: Record "NB Dots Row";
    begin
        if TryFilter(Row) then Error('accepted');
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Caller_TryAsStatement()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror TryFilter(Row);
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure RecordRef_GetTable()
    var
        Row: Record "NB Dots Row";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Row);
        asserterror RecRef.Field(1).SetFilter('..');
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Record_SystemRowVersion()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(SystemRowVersion, '..');
        ExpectBothSides('timestamp', '..');
    end;

    [Test]
    procedure Record_SystemId()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(SystemId, '..');
        ExpectBothSides('System ID', '..');
    end;

    [Test]
    procedure Record_ModifiedCaption()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Changed, '..');
        ExpectBothSides('Shown After', '..');
    end;

    [Test]
    procedure Record_CaptionOfTwoExtensions()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Twice, '..');
        ExpectBothSides('Shown Second', '..');
    end;

    [Test]
    procedure Record_CaptionThenCaptionML()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(CaptThenMl, '..');
        ExpectBothSides('After 27', '..');
    end;

    [Test]
    procedure Record_CaptionMLThenCaption()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(MlThenCapt, '..');
        ExpectBothSides('After 28', '..');
    end;

    [Test]
    procedure Record_CaptionMLThenCaptionML()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(MlThenMl, '..');
        ExpectBothSides('After 29', '..');
    end;

    [Test]
    procedure Record_CaptionMLOnlyDeu()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(OnlyDeu, '..');
        ExpectBothSides('OnlyDeu', '..');
    end;

    [Test]
    procedure Record_CaptionThenCaptionMLDeu()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(CaptThenDeu, '..');
        ExpectBothSides('Before 31', '..');
    end;
}

// A codeunit of its own that runs last: a test after a refused one is flagged.
codeunit 50102 "NB Dots Kept Tests"
{
    Subtype = Test;

    local procedure ExpectBothSides(FieldName: Text; Shown: Text)
    var
        Wanted: Text;
    begin
        Wanted := 'The filter "' + Shown + '" is not valid for the ' + FieldName + ' field on the NB Dots Row table. Both sides of the range (''..'') cannot be empty.';
        if GetLastErrorText() <> Wanted then
            Error('got [%1]', GetLastErrorText());
        if GetLastErrorCode() <> 'Filter:CSide' then
            Error('code [%1]', GetLastErrorCode());
    end;

    [Test]
    procedure Kept_FieldWithCaptionClass()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Classed, '..');
        ExpectBothSides('Shown Class', '..');
    end;

    [Test]
    procedure Kept_UserNameField()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(SystemCreatedByUserName, ' ..');
        if GetLastErrorCode() <> 'Filter:CSide' then Error('code [%1]', GetLastErrorCode());
    end;

    [Test]
    procedure Kept_DotsLast()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", 'A|..');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_DotsLastAnd()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", 'A&..');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_NotEqual()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", '<>..');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_Equal()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", '=..');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_At()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", '@..');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_ThreeDots()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", '...');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_ValueThenDots()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", 'A..');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_DotsThenValue()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", '..A');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_NestedParentheses()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", '((..))');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_ParenthesesOrValue()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", '(..)|B');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_UnclosedQuote()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", '..|''B');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_OpenParenthesis()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", '..|(B');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_PlaceholderText()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", '..|%1');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_Tab()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", '	..');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_DateFormulaRight()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter(D, '..<+CM-3D>');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_IntegerFormulaRight()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter(Num, '..<+CM-3D>');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_Type_Body()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Body, '..');
        ExpectBothSides('Body', '..');
    end;

    [Test]
    procedure Kept_Type_Rid()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Rid, '..');
        ExpectBothSides('Rid', '..');
    end;

    [Test]
    procedure Kept_Type_Pic()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Pic, '..');
        ExpectBothSides('Pic', '..');
    end;

    [Test]
    procedure Kept_Type_Pics()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter(Pics, '..');
        ExpectBothSides('Pics', '..');
    end;

    [Test]
    procedure Kept_UnusedArgument()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetFilter("Code", '..', 'A');
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Kept_PlaceholdersBothEmpty()
    var
        Row: Record "NB Dots Row";
    begin
        Row.SetFilter("Code", '%1..%2', '', '');
        if Row.GetFilters() = '' then Error('no filter');
    end;

    [Test]
    procedure Kept_FieldRefUnusedArgument()
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"NB Dots Row");
        asserterror RecRef.Field(1).SetFilter('..', 'A');
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Kept_FilterGroupSix()
    var
        Row: Record "NB Dots Row";
    begin
        Row.FilterGroup(6);
        asserterror Row.SetFilter("Code", '..');
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Kept_FilterGroupThirteen()
    var
        Row: Record "NB Dots Row";
    begin
        Row.FilterGroup(13);
        asserterror Row.SetFilter("Code", '..');
        ExpectBothSides('Code', '..');
    end;

    [Test]
    procedure Kept_OtherLanguage()
    var
        Row: Record "NB Dots Row";
        Before: Integer;
    begin
        Before := GlobalLanguage();
        GlobalLanguage(1031);
        asserterror Row.SetFilter("Code", '..');
        GlobalLanguage(Before);
    end;

    [Test]
    procedure Kept_SetView()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetView('WHERE(Code=FILTER(..))');
    end;

    [Test]
    procedure Kept_SetViewDate()
    var
        Row: Record "NB Dots Row";
    begin
        asserterror Row.SetView('WHERE(D=FILTER(..))');
    end;

    [Test]
    procedure Kept_TestPageFilter()
    var
        Rows: TestPage "NB Dots List";
    begin
        Rows.OpenView();
        asserterror Rows.Filter.SetFilter("Code", '..');
        if GetLastErrorText() = '' then Error('no text');
    end;

    [Test]
    procedure Kept_QueryFilter()
    var
        Numbers: Query "NB Dots Query";
    begin
        asserterror Numbers.SetFilter(Code_, '..');
        if GetLastErrorText() = '' then Error('no text');
    end;
}
