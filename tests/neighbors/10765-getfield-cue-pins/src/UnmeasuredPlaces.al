// Places the probe does not measure: a long Integer in a cuegroup of a ListPart a Document shows and of a ListPlus keeps its own
// text, as on main.
page 97830 "NB Cue ListPlus"
{
    PageType = ListPlus;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(Int1000; Rec.Int1000) { }
            }
        }
    }
}

page 97831 "NB Cue Document Host"
{
    PageType = Document;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Lines; "LT GFI Cue Source Lines") { }
        }
    }
}

codeunit 97832 "NB Cue Place Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;

    local procedure Initialize()
    var
        Source: Record "LT GFI Cue Source Row";
    begin
        Source.DeleteAll();
        Source."No." := 'R1';
        Source.Int1000 := 1000;
        Source.Insert();
    end;

    [Test]
    procedure ListPlusCue_LongInteger_KeepsItsText()
    var
        Pg: TestPage "NB Cue ListPlus";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('1000', Pg.Int1000.Value(), 'Int1000');
        Pg.Close();
    end;

    [Test]
    procedure ListPartOfDocumentCue_LongInteger_KeepsItsText()
    var
        Pg: TestPage "NB Cue Document Host";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('1000', Pg.Lines.Int1000.Value(), 'Int1000');
        Pg.Close();
    end;
}
