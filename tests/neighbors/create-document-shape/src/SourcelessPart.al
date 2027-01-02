// Moves on a host with a part that has no source table: the part rules of a Create page are not asked there.
table 54795 "N12785 SPRow"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { } }
}

page 54800 "N12785 SPBare"
{
    PageType = CardPart;
    layout { area(Content) { field(Shown; Text_) { } } }
    var
        Text_: Text;
}

page 54801 "N12785 SPHost"
{
    PageType = Card;
    SourceTable = "N12785 SPRow";
    layout
    {
        area(Content) { field("No."; Rec."No.") { } }
        area(FactBoxes) { part(Bare; "N12785 SPBare") { } }
    }
}

codeunit 54783 "N12785 Sourceless Part"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure HostMoves()
    var
        R: Record "N12785 SPRow";
        P: TestPage "N12785 SPHost";
    begin
        R.DeleteAll();
        R."No." := 'A';
        R.Insert();
        R."No." := 'B';
        R.Insert();
        P.OpenEdit();
        P.First();
        P.Next();
        P.Bare.Shown.AssertEquals('');
        P.Previous();
        P.Last();
        P."No.".AssertEquals('B');
    end;

    [Test]
    [HandlerFunctions('MoveOnRequestPage')]
    procedure MovesOnARequestPageWithoutSource()
    begin
        Report.Run(Report::"N12785 SPReport");
    end;

    [RequestPageHandler]
    procedure MoveOnRequestPage(var RP: TestRequestPage "N12785 SPReport")
    begin
        if not RP.First() then
            Error('First() answered No');
        RP.Cancel().Invoke();
    end;
}

report 54802 "N12785 SPReport"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Row; "N12785 SPRow") { }
    }
    requestpage
    {
        layout
        {
            area(Content) { field(Shown; Text_) { } }
        }
        var
            Text_: Text;
    }
}
