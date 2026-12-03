// Translated Labels with MaxLength in languages other than Danish: a de-DE unit (corpus PR 1896 LabelMaxLengthGeneralDa.al
// LabelGen_SecondTranslationFile measures the cut under 1031), a Label with no unit in the de-DE file, and an nl-NL unit
// (LabelGen_ThirdTranslationFile measures the cut under 1043).
codeunit 50540 "NB LML Labels"
{
    var
        DeCutLbl: Label 'Dc', MaxLength = 3;
        DeNoUnitLbl: Label 'Dn', MaxLength = 3;
        NlCutLbl: Label 'Nc', MaxLength = 3;

    procedure DeCut(): Text
    begin
        exit(DeCutLbl);
    end;

    procedure DeNoUnit(): Text
    begin
        exit(DeNoUnitLbl);
    end;

    procedure NlCut(): Text
    begin
        exit(NlCutLbl);
    end;
}
