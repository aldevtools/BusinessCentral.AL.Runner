// Neighbor of Page.Run(card, V), V a Variant that holds a RecordRef never opened (al-runner issue 10647): the same call in install
// code, which runs in no test method and which no corpus cell measures. It keeps main's refusal, so the test that reads what the
// install code wrote has the same outcome on both sides. The other test needs none of it and passes.

table 70740 "NB PI Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Result; Text[250]) { }
    }

    keys { key(PK; "No.") { Clustered = true; } }
}

page 70740 "NB PI Card"
{
    PageType = Card;
    SourceTable = "NB PI Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }
}

codeunit 70740 "NB PI Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "NB PI Row";
        R: RecordRef;
        V: Variant;
    begin
        V := R;
        Row."No." := 'INSTALL';
        if not TryRun(V) then
            Row.Result := CopyStr(GetLastErrorText(), 1, 250);
        Row.Insert();
    end;

    [TryFunction]
    local procedure TryRun(var V: Variant)
    begin
        Page.Run(Page::"NB PI Card", V);
    end;
}

codeunit 70741 "NB PI Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Main_NoInstallResultRead()
    var
        N: Integer;
    begin
        N := 2;
        if N + N <> 4 then
            Error('got %1', N + N);
    end;

    [Test]
    procedure Install_ResultOfPageRun()
    var
        Row: Record "NB PI Row";
    begin
        Row.Get('INSTALL');
        if Row.Result = '' then
            Error('no error in install code');
    end;
}
