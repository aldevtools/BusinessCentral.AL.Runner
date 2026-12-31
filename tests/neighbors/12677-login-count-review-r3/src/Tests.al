/// Review round 3 of PR 12721: a value the login made from what an earlier login left. BC logs in more than once before
/// the first test, how often depends on the tool that publishes the apps.
codeunit 81300 "LCR Count"
{
    Subtype = Test;

    var
        Api: Codeunit "LCR Api";

    [Test]
    procedure Test_Settled1_Mode()
    begin
        // BC: 'again' on both routes, with one, two and three apps.
        Expect(Api.Value('Mode'), 'again');
    end;

    [Test]
    procedure Test_Settled2_FixedAndInit()
    begin
        Expect(Api.Value('Fixed') + Api.Value('Init'), 'vx');
    end;

    [Test]
    procedure Test_Settled3_HasTheCount()
    begin
        if not Api.Has('Count') then
            Error('Count is not there');
    end;

    [Test]
    procedure Test_Counted1_Count()
    begin
        // BC: 5, 7 or 9 on one route, 10 to 15 on the other. Refused.
        Error('Count %1', Api.Value('Count'));
    end;

    [Test]
    procedure Test_Counted2_Total()
    begin
        // BC: one more than the count. Refused.
        Error('Total %1', Api.Value('Total'));
    end;

    [Test]
    procedure Test_Counted3_ToggleContains()
    begin
        // BC: there after an odd number of logins. Refused.
        Error('Toggle %1', Api.Has('Toggle'));
    end;

    [Test]
    procedure Test_Counted4_GlobalCopy()
    var
        Copies: Codeunit "LCR Copies";
    begin
        // BC: the count of the test session's own login. Refused.
        Error('Copy %1', Copies.Get());
    end;

    [Test]
    procedure Test_Counted5_ToggleOfTheTest()
    begin
        Api.Put('Toggle', 'mine');
        Expect(Api.Value('Toggle'), 'mine');
    end;

    [Test]
    procedure Test_Settled4_TheTestsOwnCount()
    begin
        Api.Put('Count', 'mine');
        Expect(Api.Value('Count'), 'mine');
    end;

    local procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected %1, got %2', Expected, Actual);
    end;
}

/// Its reach has no isolated storage: main runs it, and it stays without a mark.
codeunit 81301 "LCR No Storage"
{
    Subtype = Test;

    [Test]
    procedure Test_NoStorage1_Clean()
    begin
        if 1 + 1 <> 2 then
            Error('no');
    end;
}
