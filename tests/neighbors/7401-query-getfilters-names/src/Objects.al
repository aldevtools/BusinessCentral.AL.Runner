table 50110 "QFNB Source"
{
    fields
    {
        field(1; "S Parent"; Code[10]) { }
        field(2; "S Line"; Integer) { Caption = 'Line Caption'; }
        field(3; "S Text"; Text[30]) { Caption = 'Text Caption'; }
        field(4; "S Amount"; Decimal) { }
        field(5; "S Area 3"; Text[30]) { Caption = 'Area 3 Caption'; CaptionClass = '3,Class Text'; }
        field(6; "S Area Other"; Text[30]) { CaptionClass = 'QFNB,Any'; }
        field(7; "S Expression"; Text[30]) { Caption = 'Expression Caption'; CaptionClass = ClassText(); }
        field(8; "S No Comma"; Text[30]) { Caption = 'No Comma Caption'; CaptionClass = 'NoComma'; }
        field(9; "S Flow"; Integer)
        {
            Caption = 'Nested Flow Caption';
            FieldClass = FlowField;
            CalcFormula = count("QFNB Source" where("S Parent" = field("S Parent")));
        }
        field(10; "S Two Languages"; Text[30]) { CaptionML = ENU = 'English Caption', DEU = 'German Caption', FRA = 'French Caption'; }
        field(11; "S English Only"; Text[30]) { CaptionML = ENU = 'English Only'; }
        field(12; "S Two Classes"; Text[30]) { Caption = 'Two Classes Caption'; CaptionClass = '3,Base'; }
        field(13; "S Then German"; Text[30]) { Caption = 'Base Caption'; }
        field(14; "S Replaced ML"; Text[30]) { CaptionML = ENU = 'Base English', DEU = 'Base German'; }
    }
    keys { key(PK; "S Line", "S Parent") { } }

    procedure ClassText(): Text
    begin
        exit('3,Expression Text');
    end;
}

table 50111 "QFNB Parent"
{
    fields
    {
        field(1; "P No."; Code[10]) { }
        field(2; "P Line Count"; Integer) { FieldClass = FlowField; CalcFormula = count("QFNB Source" where("S Parent" = field("P No."))); Caption = 'Count Flow Caption'; }
        field(3; "P Has Line"; Boolean) { FieldClass = FlowField; CalcFormula = exist("QFNB Source" where("S Parent" = field("P No."))); }
        field(4; "P No Line"; Boolean) { FieldClass = FlowField; CalcFormula = - exist("QFNB Source" where("S Parent" = field("P No."))); }
        field(5; "P Sum"; Decimal) { FieldClass = FlowField; CalcFormula = sum("QFNB Source"."S Amount" where("S Parent" = field("P No."))); }
        field(6; "P Text"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Source"."S Text" where("S Parent" = field("P No."))); }
        field(7; "P Area 3"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Source"."S Area 3" where("S Parent" = field("P No."))); }
        field(8; "P Area Other"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Source"."S Area Other" where("S Parent" = field("P No."))); }
        field(9; "P No Comma"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Source"."S No Comma" where("S Parent" = field("P No."))); }
        field(10; "P Nested"; Integer) { FieldClass = FlowField; CalcFormula = lookup("QFNB Source"."S Flow" where("S Parent" = field("P No."))); }
        field(11; "P Two Languages"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Source"."S Two Languages" where("S Parent" = field("P No."))); }
        field(12; "P Created"; DateTime) { FieldClass = FlowField; CalcFormula = max("QFNB Source".SystemCreatedAt where("S Parent" = field("P No."))); }
        field(13; "P Other App"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Base Row"."Base Text" where("Base Key" = field("P No."))); }
        field(15; "P English Only"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Source"."S English Only" where("S Parent" = field("P No."))); }
        field(16; "P Two Classes"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Source"."S Two Classes" where("S Parent" = field("P No."))); }
        field(17; "P Then German"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Source"."S Then German" where("S Parent" = field("P No."))); }
        field(18; "P Replaced ML"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Source"."S Replaced ML" where("S Parent" = field("P No."))); }
        field(19; "P Neg Count"; Integer) { FieldClass = FlowField; CalcFormula = - count("QFNB Source" where("S Parent" = field("P No."))); }
        field(20; "P Neg Max"; Decimal) { FieldClass = FlowField; CalcFormula = - max("QFNB Source"."S Amount" where("S Parent" = field("P No."))); }
        field(21; "P Twice"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Twice"."T Text" where("T No." = field("P No."))); }
        field(22; "P Filter"; Code[10]) { FieldClass = FlowFilter; Caption = 'Filter Caption'; }
        field(23; "P Filter Class"; Code[10]) { FieldClass = FlowFilter; Caption = 'Filter Class Caption'; CaptionClass = '3,Class Text'; }
        field(14; "P Plain"; Text[30]) { Caption = 'Plain Caption'; }
    }
    keys { key(PK; "P No.") { } }
}

table 50119 "QFNB Twice"
{
    fields
    {
        field(1; "T No."; Code[10]) { }
        field(2; "T Text"; Text[30]) { CaptionML = ENU = 'Twice English', FRA = 'Twice French'; }
    }
    keys { key(PK; "T No.") { } }
}

tableextension 50119 "QFNB Twice Ext 1" extends "QFNB Twice"
{
    fields
    {
        modify("T Text") { Caption = 'Twice First'; }
    }
}

tableextension 50123 "QFNB Twice Ext 2" extends "QFNB Twice"
{
    fields
    {
        modify("T Text") { Caption = 'Twice Second'; }
    }
}

tableextension 50124 "QFNB Source Ext" extends "QFNB Source"
{
    fields
    {
        modify("S Two Classes") { CaptionClass = '3,Extension'; }
        modify("S Then German") { CaptionML = DEU = 'Extension German'; }
        modify("S Replaced ML") { CaptionML = ENU = 'Extension English'; }
    }
}

table 50112 "QFNB Child"
{
    fields
    {
        field(1; "C No."; Code[10]) { }
        field(2; "C Parent"; Code[10]) { }
    }
    keys { key(PK; "C No.") { } }
}

tableextension 50113 "QFNB Base Ext" extends "QFNB Base Row"
{
    fields
    {
        modify("Base Text") { Caption = 'Changed Caption'; }
    }
}

tableextension 50114 "QFNB Child Ext" extends "QFNB Child"
{
    fields
    {
        field(50110; "X Text"; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("QFNB Source"."S Text" where("S Parent" = field("C Parent"))); }
    }
}

query 50115 "QFNB Flow"
{
    elements
    {
        dataitem(P; "QFNB Parent")
        {
            column(LineCount; "P Line Count") { }
            column(LineCountCaption; "P Line Count") { Caption = 'Column Caption'; }
            column(HasLine; "P Has Line") { }
            column(NoLine; "P No Line") { }
            column(SumAmount; "P Sum") { }
            column(SumReversed; "P Sum") { ReverseSign = true; }
            column(LookupText; "P Text") { }
            column(Area3; "P Area 3") { }
            column(AreaOther; "P Area Other") { }
            column(NoComma; "P No Comma") { }
            column(Nested; "P Nested") { }
            column(TwoLanguages; "P Two Languages") { }
            column(Created; "P Created") { }
            column(EnglishOnly; "P English Only") { }
            column(OtherApp; "P Other App") { }
            filter(CountElement; "P Line Count") { }
            column(TwoClasses; "P Two Classes") { }
            column(ThenGerman; "P Then German") { }
            column(ReplacedML; "P Replaced ML") { }
            column(NegatedCount; "P Neg Count") { }
            column(NegatedMax; "P Neg Max") { }
            column(Twice; "P Twice") { }
            filter(FlowFilterElement; "P Filter") { }
            filter(FlowFilterClass; "P Filter Class") { }
            filter(FlowFilterCaption; "P Filter") { Caption = 'Element Caption'; }
        }
    }
}

query 50116 "QFNB Normal"
{
    elements
    {
        dataitem(S; "QFNB Source")
        {
            column(PlainName; "S Parent") { }
            column(FieldCaption; "S Text") { }
            column(OwnCaption; "S Text") { Caption = 'Own Caption'; }
            column(Area3; "S Area 3") { }
            column(Area3Own; "S Area 3") { Caption = 'Own Area 3'; }
            column(AreaOther; "S Area Other") { }
            column(ByExpression; "S Expression") { }
            column(NoComma; "S No Comma") { }
            column(TwoLanguages; "S Two Languages") { }
            column(CreatedBy; SystemCreatedBy) { }
            column(EnglishOnly; "S English Only") { }
            column(TwoClasses; "S Two Classes") { }
            column(ThenGerman; "S Then German") { }
            column(ReplacedML; "S Replaced ML") { }
            column(RowVersion; SystemRowVersion) { }
        }
    }
}

query 50117 "QFNB Method"
{
    elements
    {
        dataitem(P; "QFNB Parent")
        {
            column(No; "P No.") { }
            column(SumFlow; "P Sum") { Method = Sum; }
            column(SumFlowCaption; "P Sum") { Method = Sum; Caption = 'Sum Caption'; }
            column(Rows) { Method = Count; Caption = 'Rows Caption'; }
        }
    }
}

query 50118 "QFNB Joined"
{
    elements
    {
        dataitem(C; "QFNB Child")
        {
            column(ChildNo; "C No.") { }
            column(ExtensionText; "X Text") { }
            dataitem(P; "QFNB Parent")
            {
                DataItemLink = "P No." = C."C Parent";
                SqlJoinType = InnerJoin;
                column(InnerText; "P Text") { }
                column(InnerPlain; "P Plain") { }
            }
        }
    }
}

query 50125 "QFNB Twice Normal"
{
    elements
    {
        dataitem(T; "QFNB Twice")
        {
            column(Twice; "T Text") { }
        }
    }
}

report 50126 "QFNB Language"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        F: Query "QFNB Flow";
        Q: Query "QFNB Normal";
    begin
        CurrReport.Language := ReportLanguage;
        if Flow then
            Names.Add(F.ColumnCaption(Created) + '/' + F.ColumnCaption(TwoLanguages))
        else
            if CaptionML then
                Names.Add(Q.ColumnCaption(TwoLanguages))
            else
                Names.Add(Q.ColumnCaption(CreatedBy));
    end;

    procedure SetUp(NewLanguage: Integer; NewFlow: Boolean; NewCaptionML: Boolean; NewNames: List of [Text])
    begin
        ReportLanguage := NewLanguage;
        Flow := NewFlow;
        CaptionML := NewCaptionML;
        Names := NewNames;
    end;

    var
        Names: List of [Text];
        ReportLanguage: Integer;
        Flow: Boolean;
        CaptionML: Boolean;
}
