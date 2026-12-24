table 50100 "LT11286N Row"
{
    fields
    {
        field(1; "No."; Code[10]) { Caption = 'Row No'; }
        field(10; Plain; Decimal) { Caption = 'Plain cap'; }
        field(11; Cc3; Decimal) { Caption = 'Cc3 cap'; CaptionClass = '3,Cc3 literal'; }
        field(12; CcEmpty3; Decimal) { Caption = 'CcEmpty3 cap'; CaptionClass = '3,'; }
        field(13; CcEmpty; Decimal) { Caption = 'CcEmpty cap'; CaptionClass = ''; }
        field(14; CcMl; Decimal) { CaptionML = ENU = 'CcMl cap'; CaptionClass = '3,CcMl literal'; }
        field(15; SameMod; Decimal) { Caption = 'SameMod cap'; }
        field(16; SameModCc; Decimal) { Caption = 'SameModCc cap'; CaptionClass = '3,'; }
        field(17; TwoMod; Decimal) { Caption = 'TwoMod cap'; CaptionClass = '3,'; }
        field(18; OneMod; Decimal) { Caption = 'OneMod cap'; CaptionClass = '3,'; }
        field(19; Kind; Option) { Caption = 'Kind cap'; OptionMembers = A,B; OptionCaption = 'Aa,Bb'; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

tableextension 50101 "LT11286N Same Ext" extends "LT11286N Row"
{
    fields
    {
        field(50100; SPlain; Decimal) { Caption = 'SPlain cap'; }
        modify(SameMod) { Caption = 'SameMod modcap'; }
        modify(SameModCc) { Caption = 'SameModCc modcap'; }
        modify(TwoMod) { Caption = 'TwoMod modcap one'; }
    }

    var
        SameGlobalLbl: Label 'Same global';

    procedure SameLabel(): Text
    var
        SameLbl: Label 'Same local';
    begin
        exit(SameLbl + '|' + SameGlobalLbl);
    end;
}

page 50100 "LT11286N Card"
{
    SourceTable = "LT11286N Row";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field(Cc3; Rec.Cc3) { ApplicationArea = All; }
            field(CcEmpty3; Rec.CcEmpty3) { ApplicationArea = All; }
            field(CcEmpty; Rec.CcEmpty) { ApplicationArea = All; }
            field(CcMl; Rec.CcMl) { ApplicationArea = All; }
            field(Own; Rec.Cc3) { ApplicationArea = All; CaptionClass = '3,'; }
            field(OwnCaption; Rec.CcEmpty3) { ApplicationArea = All; Caption = 'Control own'; }
            field(Plain; Rec.Plain) { ApplicationArea = All; }
        }
    }
}

page 50101 "LT11286N Card Two"
{
    SourceTable = "LT11286N Row";
    ApplicationArea = All;
    layout { area(Content) { field(Plain; Rec.Plain) { ApplicationArea = All; } } }
}

report 50100 "LT11286N Rep"
{
    ProcessingOnly = true;
    dataset { dataitem(Row; "LT11286N Row") { } }
}

query 50100 "LT11286N Query"
{
    elements
    {
        dataitem(Row; "LT11286N Row")
        {
            column(Cc3; Cc3) { }
        }
    }
}

codeunit 50100 "LT11286N Base Lbl"
{
    procedure Label(): Text
    var
        BaseLbl: Label 'Base label';
    begin
        exit(BaseLbl);
    end;

    procedure ShortLabel(): Text
    var
        ShortLbl: Label 'Short', MaxLength = 7;
    begin
        exit(ShortLbl);
    end;
}
