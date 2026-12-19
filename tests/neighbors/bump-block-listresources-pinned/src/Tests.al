// A pinned ListResources filter (session-system/NavAppResourceListJson.al:365-412) on a package that is not the pinned one keeps the
// answer of main: case ignored, `?` any character, the whole name matched. Each test asserts main's count; head must give the same.
// Package: nrs/a.yaml, nrs/Upper.YAML, nrs/sub/d.yaml, root.txt.
codeunit 63220 "NBLP Tests"
{
    Subtype = Test;

    local procedure Listed(Filter: Text): Integer
    begin
        exit(NavApp.ListResources(Filter).Count());
    end;

    [Test]
    procedure Filter_Blank()
    begin
        if Listed('') <> 0 then
            Error('count %1', Listed(''));
    end;

    [Test]
    procedure Filter_Star()
    begin
        if Listed('*') <> 4 then
            Error('count %1', Listed('*'));
    end;

    [Test]
    procedure Filter_UpperCaseStar()
    begin
        if Listed('*.YAML') <> 3 then
            Error('count %1', Listed('*.YAML'));
    end;

    [Test]
    procedure Filter_QuestionMark()
    begin
        if Listed('nrs/?.yaml') <> 1 then
            Error('count %1', Listed('nrs/?.yaml'));
    end;

    [Test]
    procedure Filter_QuestionMarkAfterStar()
    begin
        if Listed('nrs/*/?.yaml') <> 1 then
            Error('count %1', Listed('nrs/*/?.yaml'));
    end;

    [Test]
    procedure Filter_BareName_OneFolderDeep()
    begin
        if Listed('a.yaml') <> 0 then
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
    procedure Filter_Backslash()
    begin
        if Listed('nrs\*') <> 0 then
            Error('count %1', Listed('nrs\*'));
    end;

    [Test]
    procedure Filter_WrongCaseStar()
    begin
        if Listed('NRS/*') <> 3 then
            Error('count %1', Listed('NRS/*'));
    end;

    [Test]
    procedure Filter_BareName_TwoFoldersDeep()
    begin
        if Listed('d.yaml') <> 0 then
            Error('count %1', Listed('d.yaml'));
    end;

    [Test]
    procedure Filter_StarFree_PartOfName()
    begin
        if Listed('nrs/sub') <> 0 then
            Error('count %1', Listed('nrs/sub'));
    end;
}
