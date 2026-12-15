// The shapes next to the pinned ListResources filter (session-system/NavAppResourceListJson.al:365-412): case, `?`, `\`, `""`, a bare name.
// Package: nrs/a.yaml, nrs/Upper.YAML, nrs/sub/d.yaml, root.txt.
codeunit 63220 "NBLP Tests"
{
    Subtype = Test;

    local procedure Listed(Filter: Text): Integer
    begin
        exit(NavApp.ListResources(Filter).Count());
    end;

    [Test]
    procedure Filter_Blank_ListsAll()
    begin
        if Listed('') <> 4 then
            Error('count %1', Listed(''));
    end;

    [Test]
    procedure Filter_Star_ListsAll()
    begin
        if Listed('*') <> 4 then
            Error('count %1', Listed('*'));
    end;

    [Test]
    procedure Filter_UpperCaseStar_IsCaseSensitive()
    begin
        if Listed('*.YAML') <> 1 then
            Error('count %1', Listed('*.YAML'));
    end;

    [Test]
    procedure Filter_QuestionMark_IsLiteral()
    begin
        if Listed('nrs/?.yaml') <> 0 then
            Error('count %1', Listed('nrs/?.yaml'));
    end;

    [Test]
    procedure Filter_BareName_OneFolderDeep()
    begin
        if Listed('a.yaml') <> 1 then
            Error('count %1', Listed('a.yaml'));
    end;

    [Test]
    procedure Filter_BareName_RootFile()
    begin
        if Listed('root.txt') <> 1 then
            Error('count %1', Listed('root.txt'));
    end;

    [Test]
    procedure Filter_StarThenBareName()
    begin
        if Listed('*d.yaml') <> 1 then
            Error('count %1', Listed('*d.yaml'));
    end;

    [Test]
    procedure Filter_Backslash_IsLiteral()
    begin
        if Listed('nrs\*') <> 0 then
            Error('count %1', Listed('nrs\*'));
    end;

    [Test]
    procedure Filter_WrongCase_FindsNothing()
    begin
        if Listed('NRS/*') <> 0 then
            Error('count %1', Listed('NRS/*'));
    end;

    // A bare name that also names a file two folders deep: not measured, the call refuses.
    [Test]
    procedure Filter_BareName_TwoFoldersDeep()
    begin
        if Listed('d.yaml') <> 0 then
            Error('count %1', Listed('d.yaml'));
    end;

    // A star-free filter that is only part of a name: BC lists names that contain it (corpus PR 2299), not measured here, the call refuses.
    [Test]
    procedure Filter_StarFree_PartOfName()
    begin
        if Listed('nrs/sub') <> 0 then
            Error('count %1', Listed('nrs/sub'));
    end;
}
