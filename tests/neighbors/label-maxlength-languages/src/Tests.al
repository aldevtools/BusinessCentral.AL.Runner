// Each test reads its cell under one GlobalLanguage and restores 1033. De_, Nl_ and En_: cells corpus PR 1896 measures. Nb_: a
// shape outside the measured rule; it keeps main's answer.
codeunit 50541 "NB LML Tests"
{
    Subtype = Test;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        GlobalLanguage(1033);
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;

    [Test]
    procedure De_Label_LongerByThree()
    var
        L: Codeunit "NB LML Labels";
    begin
        // corpus PR 1896 LabelMaxLengthGeneralDa.al LabelGen_SecondTranslationFile
        GlobalLanguage(1031);
        Check(L.DeCut(), 'Ghi');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure En_Label_LongerByThree()
    var
        L: Codeunit "NB LML Labels";
    begin
        GlobalLanguage(1033);
        Check(L.DeCut(), 'Dc');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nb_De_Label_NoUnit()
    var
        L: Codeunit "NB LML Labels";
    begin
        GlobalLanguage(1031);
        Check(L.DeNoUnit(), 'Dn');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nl_Label_LongerByThree()
    var
        L: Codeunit "NB LML Labels";
    begin
        // corpus PR 1896 LabelMaxLengthGeneralDa.al LabelGen_ThirdTranslationFile
        GlobalLanguage(1043);
        Check(L.NlCut(), 'Abc');
        GlobalLanguage(1033);
    end;
}
