// Filters on a package with names the pinned cells (session-system/NavAppResourceListJson.al:365-415) do not hold. Each test asserts
// the answer of the rule corpus PR 2299 measured (NavAppResourceMatrix.al): no `*` = the name contains the filter; with `*` = the
// name starts with the text before the first star, and each later character takes its first occurrence, gaps allowed. A test that main answers otherwise is
// listed in differences.tsv.
// Package: a.yaml, nrs/a.yaml, nrs/Upper.YAML, nrs/sub/a.yaml, nrs/sub/d.yaml, xnrs/a.yaml, root.txt, root.txt.bak, x.yaXml.
codeunit 63220 "NBLP Tests"
{
    Subtype = Test;

    local procedure Check(Filter: Text; Expected: Text)
    var
        Listed: List of [Text];
        Name: Text;
        Names: List of [Text];
    begin
        Listed := NavApp.ListResources(Filter);
        if Expected <> '' then
            Names := Expected.Split('|');
        if Listed.Count() <> Names.Count() then
            Error('count %1: %2', Listed.Count(), Listed);
        foreach Name in Names do
            if not Listed.Contains(Name) then
                Error('%1 missing: %2', Name, Listed);
    end;

    [Test]
    procedure Filter_Blank()
    begin
        Check('', 'a.yaml|nrs/a.yaml|nrs/Upper.YAML|nrs/sub/a.yaml|nrs/sub/d.yaml|xnrs/a.yaml|root.txt|root.txt.bak|x.yaXml');
    end;

    [Test]
    procedure Filter_Star()
    begin
        Check('*', 'a.yaml|nrs/a.yaml|nrs/Upper.YAML|nrs/sub/a.yaml|nrs/sub/d.yaml|xnrs/a.yaml|root.txt|root.txt.bak|x.yaXml');
    end;

    [Test]
    procedure Filter_BareName_RootAndDeeper()
    begin
        Check('a.yaml', 'a.yaml|nrs/a.yaml|nrs/sub/a.yaml|xnrs/a.yaml');
    end;

    [Test]
    procedure Filter_PathName_AlsoInLongerPath()
    begin
        Check('nrs/a.yaml', 'nrs/a.yaml|xnrs/a.yaml');
    end;

    [Test]
    procedure Filter_StarExtension_GapInName()
    begin
        Check('*.yaml', 'a.yaml|nrs/a.yaml|nrs/sub/a.yaml|nrs/sub/d.yaml|xnrs/a.yaml|x.yaXml');
    end;

    [Test]
    procedure Filter_RootName_AndItsPrefixName()
    begin
        Check('root.txt', 'root.txt|root.txt.bak');
    end;

    [Test]
    procedure Filter_PartialPath()
    begin
        Check('nrs/sub', 'nrs/sub/a.yaml|nrs/sub/d.yaml');
    end;

    [Test]
    procedure Filter_TrailingStarNeedsOneMore()
    begin
        Check('a.yaml*', '');
    end;

    [Test]
    procedure Filter_UpperCaseStar()
    begin
        Check('*.YAML', 'nrs/Upper.YAML');
    end;

    [Test]
    procedure Filter_WrongCaseStar()
    begin
        Check('NRS/*', '');
    end;

    [Test]
    procedure Filter_QuestionMark()
    begin
        Check('nrs/?.yaml', '');
    end;

    [Test]
    procedure Filter_Backslash()
    begin
        Check('nrs\*', '');
    end;

    [Test]
    procedure Filter_StarThenBareName()
    begin
        Check('*d.yaml', 'nrs/sub/d.yaml');
    end;
}
