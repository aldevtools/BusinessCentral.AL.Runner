// Review round 2 of runner PR 10778. The preset of a Page variable ends with the run that took it, so a later open of the
// same TestPage is not flagged (nothing is read before the first page closes). And the Worksheet Create action is flagged.
page 76201 "NB2 Card"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
}

page 76202 "NB2 Sheet"
{
    PageType = Worksheet;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

page 76203 "NB2 Launch"
{
    PageType = Card;
    ApplicationArea = All;
    layout { area(Content) { group(G) { field(X; X) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(ASheet) { ApplicationArea = All; RunObject = page "NB2 Sheet"; RunPageMode = Create; } } }
    var
        X: Integer;
}

page 76204 "NB2 Fact"
{
    PageType = CardPart;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    layout { area(Content) { field(FName; Rec.Name) { ApplicationArea = All; } } }
}

page 76205 "NB2 Host"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { part(Fact; "NB2 Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }
}

page 76206 "NB2 Array"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    layout { area(Content) { group(General) { field(A1; Arr[1]) { ApplicationArea = All; Editable = EditOk; } } } }

    trigger OnOpenPage()
    begin
        EditOk := true;
    end;

    var
        Arr: array[2] of Text;
        EditOk: Boolean;
}

codeunit 76201 "NB2 Preset Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    local procedure Init()
    var
        Row: Record "PAG OMx Row";
    begin
        Row.DeleteAll();
        Row."No." := 'R1';
        Row.Name := 'First';
        Row.Insert();
        Commit();
    end;

    [Test]
    procedure TrappedFalseRun_ThenOpenEditOfTheTestPage()
    var
        Pg: Page "NB2 Card";
        P: TestPage "NB2 Card";
    begin
        Init();
        Pg.Editable(false);
        P.Trap();
        Pg.Run();
        P.Close();
        P.OpenEdit();
        Assert.IsTrue(P.Editable(), 'page');
        Assert.IsTrue(P.NameF.Editable(), 'field');
    end;

    [Test]
    procedure TrappedFalseRun_ThenTrapOfASecondVariable()
    var
        Pg: Page "NB2 Card";
        Pg2: Page "NB2 Card";
        P: TestPage "NB2 Card";
    begin
        Init();
        Pg.Editable(false);
        P.Trap();
        Pg.Run();
        P.Close();
        P.Trap();
        Pg2.Run();
        Assert.IsTrue(P.Editable(), 'page');
        Assert.IsTrue(P.NameF.Editable(), 'field');
    end;

    [Test]
    procedure CreateActionOnAWorksheet()
    var
        L: TestPage "NB2 Launch";
    begin
        Init();
        L.OpenEdit();
        asserterror L.ASheet.Invoke();
        Assert.IsTrue(StrPos(GetLastErrorText(), 'Create') > 0, GetLastErrorText());
    end;

    [Test]
    procedure TrappedTrueRun_ThenOpenEditReadsAFactBoxField()
    var
        Pg: Page "NB2 Host";
        P: TestPage "NB2 Host";
    begin
        Init();
        Pg.Editable(true);
        P.Trap();
        Pg.Run();
        P.Close();
        P.OpenEdit();
        Assert.IsFalse(P.Fact.FName.Editable(), 'fact box field');
    end;

    [Test]
    procedure TrappedTrueRun_ThenOpenEditReadsAnArrayElement()
    var
        Pg: Page "NB2 Array";
        P: TestPage "NB2 Array";
    begin
        Init();
        Pg.Editable(true);
        P.Trap();
        Pg.Run();
        P.Close();
        P.OpenEdit();
        Assert.IsTrue(P.A1.Editable(), 'array element');
    end;

    [Test]
    procedure OpenEditReadsAFactBoxFieldWithNoRunBefore()
    var
        P: TestPage "NB2 Host";
    begin
        Init();
        P.OpenEdit();
        Assert.IsFalse(P.Fact.FName.Editable(), 'fact box field');
    end;
}
