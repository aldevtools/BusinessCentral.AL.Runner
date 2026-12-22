// The outside reporter's repro of al-runner issue 8002 (the L1 shape), unchanged: two sequences made by install code with
// Insert(Name, 1, 1) and no Next; test a takes one Next, or three through a TryFunction; test b reads Current.
codeunit 91570 "PSQ Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    begin
        if not NumberSequence.Exists('PSQONE') then
            NumberSequence.Insert('PSQONE', 1, 1);
        if not NumberSequence.Exists('PSQTHREE') then
            NumberSequence.Insert('PSQTHREE', 1, 1);
    end;
}

codeunit 91571 "PSQ One Next"
{
    Subtype = Test;
    [Test]
    procedure A_TakesOneNext()
    begin
        NumberSequence.Next('PSQONE');
    end;

    [Test]
    procedure B_ReadsAfter()
    begin
        Error('MEASURED one-next b=%1', NumberSequence.Current('PSQONE'));
    end;
}

codeunit 91572 "PSQ Three Next Try"
{
    Subtype = Test;
    [Test]
    procedure A_TakesThreeNextInTry()
    begin
        if not TakeThree() then
            Error('MEASURED three-next try failed: %1', GetLastErrorText());
    end;

    [Test]
    procedure B_ReadsAfter()
    begin
        Error('MEASURED three-next b=%1', NumberSequence.Current('PSQTHREE'));
    end;

    [TryFunction]
    local procedure TakeThree()
    begin
        NumberSequence.Next('PSQTHREE');
        NumberSequence.Next('PSQTHREE');
        NumberSequence.Next('PSQTHREE');
    end;
}
