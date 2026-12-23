codeunit 77200 "NB SL Earlier"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Earlier_Save()
    var
        Row: Record "NB SL Row";
    begin
        Row.Id := 100;
        Row.Insert();
        Report.SaveAsPdf(Report::"NB SL Word", 'nb-sl-earlier.pdf');
    end;
}
