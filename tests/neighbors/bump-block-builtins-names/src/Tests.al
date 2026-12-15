// The shapes next to the pinned rules of NavApp.ListResources(Filter): a package with a dotted folder, a blank, and names that differ only
// within a basename (`dup.lrc`, `dXup.lrc`, `a.b.lrc`, `xa.b.lrc`). Corpus PR 2271 measured every cell here on BC 28.5, for the same package, in a test, in
// ordinary code and in install code (27.5 and 29.0 to be read from its PR run); main answers none of the cells that differ the same.
codeunit 63210 "NBBN Tests"
{
    Subtype = Test;

    local procedure Listed(Filter: Text): Integer
    var
        Ordinary: Codeunit "NBBN Ordinary";
    begin
        exit(Ordinary.Listed(Filter));
    end;

    [Test]
    procedure Filter_Bare_EndsWith_NoBoundary()
    begin
        if Listed('a.b.lrc') <> 3 then
            Error('count %1', Listed('a.b.lrc'));
    end;

    [Test]
    procedure Filter_Bare_NotDXup()
    begin
        if Listed('dup.lrc') <> 3 then
            Error('count %1', Listed('dup.lrc'));
    end;

    [Test]
    procedure Filter_Bare_DottedFolder()
    begin
        if Listed('q.nbb') <> 2 then
            Error('count %1', Listed('q.nbb'));
    end;

    [Test]
    procedure Filter_Bare_Blank()
    begin
        if Listed('a b.nbb') <> 1 then
            Error('count %1', Listed('a b.nbb'));
    end;

    [Test]
    procedure Filter_Bare_Folder()
    begin
        if Listed('sub/q.nbb') <> 1 then
            Error('count %1', Listed('sub/q.nbb'));
    end;

    [Test]
    procedure Filter_Star_GapWithinBasename()
    begin
        if Listed('*m/dup.lrc') <> 3 then
            Error('count %1', Listed('*m/dup.lrc'));
    end;

    [Test]
    procedure Filter_Star_GapWithinBasename_Exact()
    begin
        if Listed('*m/dXup.lrc') <> 1 then
            Error('count %1', Listed('*m/dXup.lrc'));
    end;

    [Test]
    procedure Filter_Star_MultiDot()
    begin
        if Listed('*m/a.b.lrc') <> 2 then
            Error('count %1', Listed('*m/a.b.lrc'));
    end;

    [Test]
    procedure Filter_Star_Blank()
    begin
        if Listed('*a b.nbb') <> 1 then
            Error('count %1', Listed('*a b.nbb'));
    end;

    [Test]
    procedure Filter_Star_DottedFolder()
    begin
        if Listed('nrs.v1/*') <> 1 then
            Error('count %1', Listed('nrs.v1/*'));
    end;

    [Test]
    procedure Filter_Star_DottedFolderStem()
    begin
        if Listed('*v1/q.nbb') <> 1 then
            Error('count %1', Listed('*v1/q.nbb'));
    end;

    [Test]
    procedure Filter_QuestionMark_IsLiteral()
    begin
        if Listed('nrs/?.nbb') <> 0 then
            Error('count %1', Listed('nrs/?.nbb'));
    end;

    [Test]
    procedure Filter_MixedCase_Bare()
    begin
        if Listed('Q.nbb') <> 0 then
            Error('count %1', Listed('Q.nbb'));
    end;

    [Test]
    procedure Filter_MixedCase_Star()
    begin
        if Listed('*Q.nbb') <> 0 then
            Error('count %1', Listed('*Q.nbb'));
    end;

    [Test]
    procedure Filter_MixedCase_DottedFolder()
    begin
        if Listed('nrs.V1/*') <> 0 then
            Error('count %1', Listed('nrs.V1/*'));
    end;

    [Test]
    procedure Filter_TrailingStar_DotInLastSegment()
    begin
        if Listed('nrs/sub/q.nbb*') <> 0 then
            Error('count %1', Listed('nrs/sub/q.nbb*'));
    end;
}

// Ordinary code: a codeunit that is no test (the measured cells give the same lists there).
codeunit 63211 "NBBN Ordinary"
{
    procedure Listed(Filter: Text): Integer
    begin
        exit(NavApp.ListResources(Filter).Count());
    end;
}
