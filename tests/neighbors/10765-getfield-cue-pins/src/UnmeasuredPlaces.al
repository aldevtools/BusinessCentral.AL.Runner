// Places the probe does not measure: a long Integer in a cuegroup of a Worksheet and of a ListPart a Card shows keeps its own text,
// as on main, and a label in a wide cuegroup is refused (main showed `0`, which a label in a plain cuegroup does not show on BC).
page 97830 "NB Cue Worksheet"
{
    PageType = Worksheet;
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

page 97831 "NB Cue Lines Host"
{
    PageType = Card;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Lines; "LT GFI Cue Source Lines") { }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                label(WideLabel)
                {
                    Caption = 'Info';
                }
            }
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
    procedure WorksheetCue_LongInteger_KeepsItsText()
    var
        Pg: TestPage "NB Cue Worksheet";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('1000', Pg.Int1000.Value(), 'Int1000');
        Pg.Close();
    end;

    [Test]
    procedure ListPartOfCardCue_LongInteger_KeepsItsText()
    var
        Pg: TestPage "NB Cue Lines Host";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('1000', Pg.Lines.Int1000.Value(), 'Int1000');
        Pg.Close();
    end;

    [Test]
    procedure CardWideCue_Label_Refused()
    var
        Pg: TestPage "NB Cue Lines Host";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('0', Pg.WideLabel.Value(), 'WideLabel');
        Pg.Close();
    end;
}
