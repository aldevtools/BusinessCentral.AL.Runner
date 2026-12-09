// Neighbors of the fix for al-runner issue 10450, shapes the fix does not read: page kinds and value types corpus PR 2030
// does not measure (no declared PageType, a CardPart, DateTime and BigInteger variables, a static Report.RunModal request
// page). Written for this app. Each test A2 expects what main shows: the value of the test A1 is still stored. BC's result
// for these shapes is not measured; the fix leaves them as main had them (no row in differences.tsv).
page 50200 "PK NoType"
{
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    layout { area(Content) { field(EC; EV) { ApplicationArea = All; } } }
    var EV: Text[30];
}

page 50201 "PK DateTime"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    layout { area(Content) { field(DC; DV) { ApplicationArea = All; } } }
    var DV: DateTime;
}

page 50202 "PK BigInteger"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    layout { area(Content) { field(BC; BV) { ApplicationArea = All; } } }
    var BV: BigInteger;
}

page 50203 "PK Part"
{
    PageType = CardPart;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    layout { area(Content) { field(PC; PV) { ApplicationArea = All; } } }
    var PV: Text[30];
}

page 50204 "PK Host"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { part(PP; "PK Part") { ApplicationArea = All; } } }
}

report 50205 "PK Report"
{
    ProcessingOnly = true;
    UsageCategory = None;
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { field(RV; RVar) { ApplicationArea = All; } } }
    }
    var RVar: Text;
}

codeunit 50210 "PK Kinds"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        Seen: Text;
        Big: BigInteger;

    [RequestPageHandler]
    procedure Rq(var R: TestRequestPage "PK Report")
    begin
        Seen := 'E=[' + R.RV.Value() + ']';
        if Want <> '' then
            R.RV.SetValue(Want);
        R.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Rq')]
    procedure NoPageType_A1_Stores()
    var
        TP: TestPage "PK NoType";
    begin
        TP.OpenEdit();
        TP.EC.SetValue('va');
        TP.OK().Invoke();
    end;

    [Test]
    procedure NoPageType_A2_MainKeepsIt()
    var
        TP: TestPage "PK NoType";
    begin
        TP.OpenEdit();
        if TP.EC.Value() <> 'va' then
            Error('main keeps the value of A1, the page shows [%1]', TP.EC.Value());
        TP.OK().Invoke();
    end;

    [Test]
    procedure DateTime_A1_Stores()
    var
        TP: TestPage "PK DateTime";
    begin
        TP.OpenEdit();
        TP.DC.SetValue(CreateDateTime(20260101D, 120000T));
        TP.OK().Invoke();
    end;

    [Test]
    procedure DateTime_A2_MainKeepsIt()
    var
        TP: TestPage "PK DateTime";
    begin
        TP.OpenEdit();
        if TP.DC.Value() = '' then
            Error('main keeps the value of A1, the page shows []');
        TP.OK().Invoke();
    end;

    [Test]
    procedure BigInteger_A1_Stores()
    var
        TP: TestPage "PK BigInteger";
    begin
        Big := 5;
        TP.OpenEdit();
        TP.BC.SetValue(Big);
        TP.OK().Invoke();
    end;

    [Test]
    procedure BigInteger_A2_MainKeepsIt()
    var
        TP: TestPage "PK BigInteger";
    begin
        TP.OpenEdit();
        if TP.BC.Value() = '0' then
            Error('main keeps the value of A1, the page shows [0]');
        TP.OK().Invoke();
    end;

    [Test]
    procedure CardPart_A1_Stores()
    var
        TP: TestPage "PK Host";
    begin
        TP.OpenEdit();
        TP.PP.PC.SetValue('va');
        TP.OK().Invoke();
    end;

    [Test]
    procedure CardPart_A2_MainKeepsIt()
    var
        TP: TestPage "PK Host";
    begin
        TP.OpenEdit();
        if TP.PP.PC.Value() <> 'va' then
            Error('main keeps the value of A1, the part shows [%1]', TP.PP.PC.Value());
        TP.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Rq')]
    procedure StaticRunModalRequestPage_A1_Stores()
    begin
        Want := 'va';
        Report.RunModal(Report::"PK Report");
    end;

    [Test]
    [HandlerFunctions('Rq')]
    procedure StaticRunModalRequestPage_A2_MainKeepsIt()
    var
        OO: Record "Object Options";
    begin
        // The program reads the Object Options table, so the OK of A1 wrote a row: not the shape corpus PR 2030 measures.
        if OO.IsEmpty() then;
        Want := '';
        Report.RunModal(Report::"PK Report");
        if Seen <> 'E=[va]' then
            Error('main keeps the value of A1, the request page shows %1', Seen);
    end;
}
