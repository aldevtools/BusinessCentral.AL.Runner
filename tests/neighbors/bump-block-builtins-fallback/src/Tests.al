// A package with an underscore in a name: no cell of corpus PR 2271 or of the pin has one, so NavApp.ListResources(Filter) keeps main's
// matcher for every filter (any letter case, `?` stands for one character, the whole name): the answers are the ones of main.
codeunit 63220 "NBBF Tests"
{
    Subtype = Test;

    local procedure Listed(Filter: Text): Integer
    begin
        exit(NavApp.ListResources(Filter).Count());
    end;

    [Test]
    procedure Filter_AnyCase_QuestionMark_KeepsMains()
    begin
        if Listed('NRS/?.NBB') <> 1 then
            Error('count %1', Listed('NRS/?.NBB'));
    end;

    [Test]
    procedure Filter_Bare_KeepsMains()
    begin
        if Listed('c.nbb') <> 0 then
            Error('count %1', Listed('c.nbb'));
    end;

    [Test]
    procedure Filter_Star_KeepsMains()
    begin
        if Listed('*.nbb') <> 2 then
            Error('count %1', Listed('*.nbb'));
    end;
}
