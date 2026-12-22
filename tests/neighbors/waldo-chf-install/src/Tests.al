// Issue 6924: four installs with no dependency path between them read their app's resources (A: ListResources and
// GetResource, B: GetResourceAsText, C: GetResourceAsJson of a missing file in a TryFunction) and import xml through an xmlport (A: SetSource and Import
// of an instance, D: the static Import), each with a Skip in OnBeforeInsertRecord. Each writes only its own table.
codeunit 61890 "FP CHF Tests"
{
    Subtype = Test;

    [Test]
    procedure RowsOfAImportedFromTheResource()
    var
        R: Record "FP CHF TA";
    begin
        R.Get('ONE');
        if R.Description <> 'from the resource' then
            Error('row ONE: %1', R.Description);
        if R.Get('SKIP') then
            Error('the skipped row was inserted');
    end;

    [Test]
    procedure RowOfBFromResourceText()
    var
        R: Record "FP CHF TB";
    begin
        R.Get('B');
        if R.Description <> 'text of b' then
            Error('row B: %1', R.Description);
    end;

    [Test]
    procedure RowOfCAfterMissingResourceJson()
    var
        R: Record "FP CHF TC";
    begin
        R.Get('C');
        if R.Description <> 'not found' then
            Error('row C: %1', R.Description);
    end;

    [Test]
    procedure RowsOfDFromTheStaticImport()
    var
        R: Record "FP CHF TD";
    begin
        R.Get('D');
        if R.Description <> 'static import' then
            Error('row D: %1', R.Description);
        if R.Get('SKIP') then
            Error('the skipped row was inserted');
    end;
}
