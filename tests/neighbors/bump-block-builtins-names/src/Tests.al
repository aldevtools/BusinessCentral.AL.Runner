// The shapes next to the measured rules of NavApp.ListResources(Filter) (corpus PR 2271, "PB Resource Tests"): a package that holds a
// name with a dotted folder or a blank. The measured rules read cells whose names have neither, so this package keeps the pinned rule
// (corpus:"LT NRS Resource Tests"/ListResources_PathFilters_TestSession) for every filter: the answers are the ones of main.
codeunit 63210 "NBBN Tests"
{
    Subtype = Test;

    local procedure Listed(Filter: Text): Integer
    begin
        exit(NavApp.ListResources(Filter).Count());
    end;

    [Test]
    procedure Filter_DottedFolder_Star_KeepsMains()
    begin
        if Listed('nrs.v1/*') <> 1 then
            Error('count %1', Listed('nrs.v1/*'));
    end;

    [Test]
    procedure Filter_DottedFolder_Bare_KeepsMains()
    begin
        // `q.nbb` is one folder deep in `nrs.v1/q.nbb`; `nrs/sub/q.nbb` is two deep and the pinned rule does not find it.
        if Listed('q.nbb') <> 1 then
            Error('count %1', Listed('q.nbb'));
    end;

    [Test]
    procedure Filter_BlankName_Bare_KeepsMains()
    begin
        if Listed('a b.nbb') <> 0 then
            Error('count %1', Listed('a b.nbb'));
    end;

    [Test]
    procedure Filter_BareName_OneDeep_KeepsMains()
    begin
        if Listed('z.nbb') <> 1 then
            Error('count %1', Listed('z.nbb'));
    end;
}
