// The objects of corpus PR 1862 (localization/app-xliff/TranslatedCaptionsDa.al) under other names, with the da-DK file in
// Translations/, plus the neighbor shapes: a field without a Caption and without a unit, a CaptionML field with a unit, a field a
// table extension declares, a Label without MaxLength.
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
