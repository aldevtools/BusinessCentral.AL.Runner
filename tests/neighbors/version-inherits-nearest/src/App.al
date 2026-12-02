// Neighbors of the per-version inheritance (ADR-015 amendment 2026-12-01): the neighbor runs use measured versions
// (27.5, 28.5, 29.0, 29.1 on a measured platform build), so main and head give the same outcome and the same marks.
codeunit 69790 "VIN Tests"
{
    Subtype = Test;

    [Test]
    procedure FeatureKeyGetKnownRow()
    var
        K: Record "Feature Key";
    begin
        if not K.Get('ConcurrentInventoryPosting') then
            Error('no row');
    end;

    [Test]
    procedure FeatureKeyCountIsNotZero()
    var
        K: Record "Feature Key";
    begin
        if K.Count() = 0 then
            Error('no rows');
    end;

    [Test]
    procedure FeatureKeyMissingRow()
    var
        K: Record "Feature Key";
    begin
        if K.Get('NoSuchFeatureKeyVin') then
            Error('row');
    end;

    [Test]
    procedure FeatureKeyEnabledOfSemanticMetadataSearch()
    var
        K: Record "Feature Key";
    begin
        K.Get('SemanticMetadataSearch');
        if Format(K.Enabled) = '' then
            Error('blank');
    end;

    [Test]
    procedure TryFunctionWriteErrorNamesScope()
    begin
        asserterror TryWrite();
    end;

    [TryFunction]
    local procedure TryWrite()
    var
        K: Record "Feature Key";
    begin
        K.Get('ConcurrentInventoryPosting');
        K.Enabled := K.Enabled::None;
        K.Modify();
    end;
}
