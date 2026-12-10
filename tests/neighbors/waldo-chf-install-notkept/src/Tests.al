// Issue 6924, the methods next to the kept ones: Xmlport.Export (E), NavApp.IsInstalling (F) and Xmlport.Break in an
// import trigger (G) still touch everything. Three tied installs have all their orders tried on main and on head.
codeunit 61880 "FP CHF NotKept Tests"
{
    Subtype = Test;

    [Test]
    procedure RowOfEAfterExport()
    var
        R: Record "FP CHF TE";
    begin
        R.Get('E');
        if R.Description <> 'exported' then
            Error('row E: %1', R.Description);
    end;

    [Test]
    procedure RowOfFExists()
    var
        R: Record "FP CHF TF";
    begin
        R.Get('F');
    end;

    [Test]
    procedure RowsOfGBeforeBreak()
    var
        R: Record "FP CHF TG";
    begin
        R.Get('G');
        if R.Get('AFTER') then
            Error('a row after Break was inserted');
    end;
}
