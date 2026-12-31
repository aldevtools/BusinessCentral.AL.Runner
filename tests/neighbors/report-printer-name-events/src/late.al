// What a run keeps from main, and a binding too late to hear the events. No refused test and no download subscriber here.
codeunit 50412 "PN Late Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PN Log";

    local procedure Seed()
    var
        Row: Record "PN Row";
        Printer: Record "Printer Selection";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        Printer.DeleteAll();
        Log.Take();
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure BoundInPreReport_IsTooLate()
    var
        NameSub: Codeunit "PN Name Sub";
    begin
        Seed();
        BindSubscription(NameSub);
        Report.Run(Report::"PN Late Binder");
        Same('PRE;', Log.Take());
    end;

    [Test]
    procedure LayoutSelectionRow_KeepsMain()
    var
        Selection: Record "Report Layout Selection";
        NameSub: Codeunit "PN Name Sub";
    begin
        Seed();
        Selection."Report ID" := Report::"PN Rdlc";
        Selection."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(Selection."Company Name"));
        Selection.Type := Selection.Type::"RDLC (built-in)";
        Selection.Insert();
        BindSubscription(NameSub);
        Report.Run(Report::"PN Rdlc");
        Same('', NameSub.Take());
    end;
}
