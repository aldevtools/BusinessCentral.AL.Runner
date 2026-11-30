// Review of al-runner PR 9816: four installs with no dependency path between them. A imports rows into B's table
// through B's port by number (Xmlport.Import(61921, ...)); the port has no trigger. Whether the port exists when A
// installs depends on the install order, so the install order matters and the runner must not place these installs.
codeunit 61950 "FP CHS Tests"
{
    Subtype = Test;

    [Test]
    procedure RowOfBImportedByA()
    var
        R: Record "FP CHS TB";
    begin
        R.Get('FROM-A');
        if R.Description <> 'imported by A' then
            Error('row FROM-A: %1', R.Description);
    end;

    [Test]
    procedure RowOfBFromItsInstall()
    var
        R: Record "FP CHS TB";
    begin
        R.Get('B');
    end;

    [Test]
    procedure RowOfC()
    var
        R: Record "FP CHS TC";
    begin
        R.Get('C');
    end;

    [Test]
    procedure RowOfD()
    var
        R: Record "FP CHS TD";
    begin
        R.Get('D');
    end;
}
