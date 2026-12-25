codeunit 78867 "NFL Other App Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [TryFunction]
    local procedure TryOpen(var P: TestPage "NFO Card Both")
    begin
        P.OpenEdit();
        P.GoToKey('H1');
    end;

    [Test]
    procedure CardOfAnotherApp()
    var
        Head: Record "NFO Head";
        P: TestPage "NFO Card Both";
    begin
        Head.DeleteAll();
        Head."Code" := 'H1';
        Head.Insert();
        if not TryOpen(P) then
            Error('The page did not open.');
        P.Close();
    end;
}
