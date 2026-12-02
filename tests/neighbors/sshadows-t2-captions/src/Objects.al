// The objects of corpus PR 1862 (localization/app-xliff/TranslatedCaptionsDa.al) under other names, with the da-DK file in
// Translations/, plus the neighbor shapes: a field without a Caption and without a unit, a CaptionML field with a unit, a field a
// table extension declares, a Label without MaxLength; a Label whose unit has no maxwidth or another one than MaxLength, a
// local Label, a Label of a table and of a page, a target outside the BMP.
enum 50501 "NB TC Kind"
{
    Extensible = true;
    value(0; Low) { Caption = 'Low Cap'; }
    value(1; High) { Caption = 'High Cap'; }
}

table 50500 "NB TC Row"
{
    Caption = 'TC Row Cap';
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Integer) { Caption = 'TC Key Cap'; }
        field(2; NoCap; Code[10]) { }
        field(3; Opt; Option)
        {
            OptionMembers = Draft,Posted;
            OptionCaption = 'Draft Cap,Posted Cap';
        }
        field(4; MLField; Text[20]) { CaptionML = ENU = 'ML Field', DAN = 'ML Felt'; }
        field(5; MLEnuOnly; Text[20]) { CaptionML = ENU = 'ML Enu Only'; }
        field(6; MLDeuOnly; Text[20]) { CaptionML = DEU = 'ML Nur Deutsch'; }
        field(7; St; Enum "NB TC Kind") { }
        field(8; NoUnit; Code[10]) { }
        field(9; MLWithUnit; Text[20]) { CaptionML = ENU = 'ML With Unit', DAN = 'ML Med Enhed'; }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }

    var
        TableCutLbl: Label 'Tc', MaxLength = 3;

    procedure TableCut(): Text
    begin
        exit(TableCutLbl);
    end;
}

table 50502 "NB TC Base"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Integer) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

tableextension 50503 "NB TC BaseExt" extends "NB TC Base"
{
    fields
    {
        field(50500; ExtNoCap; Code[10]) { DataClassification = SystemMetadata; }
    }
}

codeunit 50504 "NB TC Labels"
{
    var
        CutLbl: Label 'Abc', MaxLength = 3;
        CutByOneLbl: Label 'Ov', MaxLength = 6;
        ExactLbl: Label 'Ed', MaxLength = 6;
        ShortLbl: Label 'Short', MaxLength = 10;
        NoMaxLbl: Label 'Long';
        MissingWidthLbl: Label 'Mw', MaxLength = 6;
        OtherWidthLbl: Label 'Ow', MaxLength = 6;
        NonBmpLbl: Label 'Nb', MaxLength = 3;

    procedure Cut(): Text
    begin
        exit(CutLbl);
    end;

    procedure CutByOne(): Text
    begin
        exit(CutByOneLbl);
    end;

    procedure Exact(): Text
    begin
        exit(ExactLbl);
    end;

    procedure ShortText(): Text
    begin
        exit(ShortLbl);
    end;

    procedure NoMax(): Text
    begin
        exit(NoMaxLbl);
    end;

    procedure MissingWidth(): Text
    begin
        exit(MissingWidthLbl);
    end;

    procedure OtherWidth(): Text
    begin
        exit(OtherWidthLbl);
    end;

    procedure NonBmp(): Text
    begin
        exit(NonBmpLbl);
    end;

    procedure LocalCut(): Text
    var
        LocalLbl: Label 'Lc', MaxLength = 3;
    begin
        exit(LocalLbl);
    end;
}

page 50509 "NB TC Page"
{
    PageType = Card;
    SourceTable = "NB TC Row";

    var
        PageCutLbl: Label 'Pc', MaxLength = 3;

    procedure PageCut(): Text
    begin
        exit(PageCutLbl);
    end;
}

// A query column of a field without Caption and of a CaptionML field: a caption reader the probe does not measure.
query 50508 "NB TC Query"
{
    elements
    {
        dataitem(Row; "NB TC Row")
        {
            column(NoCap; NoCap) { }
            column(MLField; MLField) { }
        }
    }
}
