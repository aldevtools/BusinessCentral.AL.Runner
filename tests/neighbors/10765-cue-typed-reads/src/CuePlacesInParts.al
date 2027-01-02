// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/
//   dev-itpro/developer/methods-auto/testfield/testfield-value-method (and AsInteger, AsDecimal, AsBoolean, AsDate, AsTime, AssertEquals)
// Scope: in-scope (Cloud-compatible); a cut of corpus PR 3315, TestCuePlaces.al and TestCuePlacesInParts.al: six types, fewer sources
// Fixtures used: Assert; BC versions: 27.5+
//
// Area: the same answers in a CardPart and a ListPart that each of six page kinds shows.
// Result: a part answers as the page does alone, and a part without a row on a host with one holds 0.
// local object: the host page kinds are what is under test
page 70113 "TP Cue In Card Host"
{
    PageType = Card;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Cards; "TP Cue In CardPart") { SubPageLink = "No." = field("Part No."); }
            part(Lines; "TP Cue In ListPart") { SubPageLink = "No." = field("Part No."); }
        }
    }
}

page 70114 "TP Cue In Document Host"
{
    PageType = Document;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Cards; "TP Cue In CardPart") { SubPageLink = "No." = field("Part No."); }
            part(Lines; "TP Cue In ListPart") { SubPageLink = "No." = field("Part No."); }
        }
    }
}

page 70115 "TP Cue In List Host"
{
    PageType = List;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Cards; "TP Cue In CardPart") { SubPageLink = "No." = field("Part No."); }
            part(Lines; "TP Cue In ListPart") { SubPageLink = "No." = field("Part No."); }
        }
    }
}

page 70116 "TP Cue In ListPlus Host"
{
    PageType = ListPlus;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Cards; "TP Cue In CardPart") { SubPageLink = "No." = field("Part No."); }
            part(Lines; "TP Cue In ListPart") { SubPageLink = "No." = field("Part No."); }
        }
    }
}

page 70117 "TP Cue In Worksheet Host"
{
    PageType = Worksheet;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Cards; "TP Cue In CardPart") { SubPageLink = "No." = field("Part No."); }
            part(Lines; "TP Cue In ListPart") { SubPageLink = "No." = field("Part No."); }
        }
    }
}

page 70118 "TP Cue In NavigatePage Host"
{
    PageType = NavigatePage;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Cards; "TP Cue In CardPart") { SubPageLink = "No." = field("Part No."); }
            part(Lines; "TP Cue In ListPart") { SubPageLink = "No." = field("Part No."); }
        }
    }
}

codeunit 70153 "TP Cue Place Part Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;
        CuePlaceValues: Codeunit "TP Cue Place Values";

    local procedure Initialize()
    var
        Row: Record "TP Cue Place Row";
    begin
        Row.DeleteAll();
    end;

    local procedure Store(Number: Integer; PartNo: Code[20])
    var
        Row: Record "TP Cue Place Row";
    begin
        Row."No." := 'R1';
        Row."Part No." := PartNo;
        Row.TextValue := 'Alpha';
        Row.IntValue := Number;
        Row.OptValue := Number;
        Row.EnumValue := Enum::"TP Cue Place Kind".FromInteger(Number);
        Row.DecValue := 1.5;
        Row.DateValue := 20260131D;
        Row.IntBlank := Number;
        Row.Insert();
    end;

    // A CardPart that a Card shows, a plain cuegroup, a stored row.
    [Test]
    procedure CardPartOfCard_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPartOfCard(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart that a Card shows, a wide cuegroup, a stored row.
    [Test]
    procedure CardPartOfCard_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPartOfCard(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart that a Card shows, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPartOfCard_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPartOfCard(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart that a Card shows, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPartOfCard_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPartOfCard(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart that a Card shows, a plain cuegroup, an empty table.
    [Test]
    procedure CardPartOfCard_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPartOfCard(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a Card shows, a wide cuegroup, an empty table.
    [Test]
    procedure CardPartOfCard_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPartOfCard(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a Card shows, a plain cuegroup, a host with a row and a part without one.
    [Test]
    procedure CardPartOfCard_Plain_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckCardPartOfCard(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a Card shows, a wide cuegroup, a host with a row and a part without one.
    [Test]
    procedure CardPartOfCard_Wide_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckCardPartOfCard(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a Card shows, a plain cuegroup, a stored row.
    [Test]
    procedure ListPartOfCard_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPartOfCard(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart that a Card shows, a wide cuegroup, a stored row.
    [Test]
    procedure ListPartOfCard_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPartOfCard(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart that a Card shows, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPartOfCard_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPartOfCard(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart that a Card shows, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPartOfCard_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPartOfCard(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart that a Card shows, a plain cuegroup, an empty table.
    [Test]
    procedure ListPartOfCard_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPartOfCard(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a Card shows, a wide cuegroup, an empty table.
    [Test]
    procedure ListPartOfCard_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPartOfCard(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a Card shows, a plain cuegroup, a host with a row and a part without one.
    [Test]
    procedure ListPartOfCard_Plain_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckListPartOfCard(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a Card shows, a wide cuegroup, a host with a row and a part without one.
    [Test]
    procedure ListPartOfCard_Wide_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In Card Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckListPartOfCard(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a Document shows, a plain cuegroup, a stored row.
    [Test]
    procedure CardPartOfDocument_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPartOfDocument(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart that a Document shows, a wide cuegroup, a stored row.
    [Test]
    procedure CardPartOfDocument_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPartOfDocument(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart that a Document shows, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPartOfDocument_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPartOfDocument(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart that a Document shows, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPartOfDocument_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPartOfDocument(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart that a Document shows, a plain cuegroup, an empty table.
    [Test]
    procedure CardPartOfDocument_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPartOfDocument(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a Document shows, a wide cuegroup, an empty table.
    [Test]
    procedure CardPartOfDocument_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPartOfDocument(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a Document shows, a plain cuegroup, a host with a row and a part without one.
    [Test]
    procedure CardPartOfDocument_Plain_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckCardPartOfDocument(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a Document shows, a wide cuegroup, a host with a row and a part without one.
    [Test]
    procedure CardPartOfDocument_Wide_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckCardPartOfDocument(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a Document shows, a plain cuegroup, a stored row.
    [Test]
    procedure ListPartOfDocument_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPartOfDocument(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart that a Document shows, a wide cuegroup, a stored row.
    [Test]
    procedure ListPartOfDocument_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPartOfDocument(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart that a Document shows, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPartOfDocument_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPartOfDocument(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart that a Document shows, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPartOfDocument_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPartOfDocument(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart that a Document shows, a plain cuegroup, an empty table.
    [Test]
    procedure ListPartOfDocument_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPartOfDocument(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a Document shows, a wide cuegroup, an empty table.
    [Test]
    procedure ListPartOfDocument_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPartOfDocument(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a Document shows, a plain cuegroup, a host with a row and a part without one.
    [Test]
    procedure ListPartOfDocument_Plain_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckListPartOfDocument(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a Document shows, a wide cuegroup, a host with a row and a part without one.
    [Test]
    procedure ListPartOfDocument_Wide_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In Document Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckListPartOfDocument(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a List shows, a plain cuegroup, a stored row.
    [Test]
    procedure CardPartOfList_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPartOfList(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart that a List shows, a wide cuegroup, a stored row.
    [Test]
    procedure CardPartOfList_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPartOfList(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart that a List shows, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPartOfList_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPartOfList(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart that a List shows, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPartOfList_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPartOfList(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart that a List shows, a plain cuegroup, an empty table.
    [Test]
    procedure CardPartOfList_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPartOfList(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a List shows, a wide cuegroup, an empty table.
    [Test]
    procedure CardPartOfList_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPartOfList(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a List shows, a plain cuegroup, a host with a row and a part without one.
    [Test]
    procedure CardPartOfList_Plain_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckCardPartOfList(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a List shows, a wide cuegroup, a host with a row and a part without one.
    [Test]
    procedure CardPartOfList_Wide_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckCardPartOfList(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a List shows, a plain cuegroup, a stored row.
    [Test]
    procedure ListPartOfList_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPartOfList(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart that a List shows, a wide cuegroup, a stored row.
    [Test]
    procedure ListPartOfList_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPartOfList(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart that a List shows, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPartOfList_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPartOfList(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart that a List shows, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPartOfList_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPartOfList(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart that a List shows, a plain cuegroup, an empty table.
    [Test]
    procedure ListPartOfList_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPartOfList(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a List shows, a wide cuegroup, an empty table.
    [Test]
    procedure ListPartOfList_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPartOfList(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a List shows, a plain cuegroup, a host with a row and a part without one.
    [Test]
    procedure ListPartOfList_Plain_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckListPartOfList(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a List shows, a wide cuegroup, a host with a row and a part without one.
    [Test]
    procedure ListPartOfList_Wide_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In List Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckListPartOfList(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a ListPlus shows, a plain cuegroup, a stored row.
    [Test]
    procedure CardPartOfListPlus_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPartOfListPlus(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart that a ListPlus shows, a wide cuegroup, a stored row.
    [Test]
    procedure CardPartOfListPlus_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPartOfListPlus(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart that a ListPlus shows, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPartOfListPlus_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPartOfListPlus(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart that a ListPlus shows, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPartOfListPlus_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPartOfListPlus(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart that a ListPlus shows, a plain cuegroup, an empty table.
    [Test]
    procedure CardPartOfListPlus_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPartOfListPlus(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a ListPlus shows, a wide cuegroup, an empty table.
    [Test]
    procedure CardPartOfListPlus_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPartOfListPlus(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a ListPlus shows, a plain cuegroup, a host with a row and a part without one.
    [Test]
    procedure CardPartOfListPlus_Plain_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckCardPartOfListPlus(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a ListPlus shows, a wide cuegroup, a host with a row and a part without one.
    [Test]
    procedure CardPartOfListPlus_Wide_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckCardPartOfListPlus(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a ListPlus shows, a plain cuegroup, a stored row.
    [Test]
    procedure ListPartOfListPlus_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPartOfListPlus(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart that a ListPlus shows, a wide cuegroup, a stored row.
    [Test]
    procedure ListPartOfListPlus_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPartOfListPlus(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart that a ListPlus shows, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPartOfListPlus_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPartOfListPlus(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart that a ListPlus shows, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPartOfListPlus_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPartOfListPlus(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart that a ListPlus shows, a plain cuegroup, an empty table.
    [Test]
    procedure ListPartOfListPlus_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPartOfListPlus(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a ListPlus shows, a wide cuegroup, an empty table.
    [Test]
    procedure ListPartOfListPlus_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPartOfListPlus(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a ListPlus shows, a plain cuegroup, a host with a row and a part without one.
    [Test]
    procedure ListPartOfListPlus_Plain_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckListPartOfListPlus(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a ListPlus shows, a wide cuegroup, a host with a row and a part without one.
    [Test]
    procedure ListPartOfListPlus_Wide_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In ListPlus Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckListPartOfListPlus(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a Worksheet shows, a plain cuegroup, a stored row.
    [Test]
    procedure CardPartOfWorksheet_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPartOfWorksheet(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart that a Worksheet shows, a wide cuegroup, a stored row.
    [Test]
    procedure CardPartOfWorksheet_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPartOfWorksheet(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart that a Worksheet shows, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPartOfWorksheet_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPartOfWorksheet(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart that a Worksheet shows, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPartOfWorksheet_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPartOfWorksheet(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart that a Worksheet shows, a plain cuegroup, an empty table.
    [Test]
    procedure CardPartOfWorksheet_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPartOfWorksheet(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a Worksheet shows, a wide cuegroup, an empty table.
    [Test]
    procedure CardPartOfWorksheet_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPartOfWorksheet(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a Worksheet shows, a plain cuegroup, a host with a row and a part without one.
    [Test]
    procedure CardPartOfWorksheet_Plain_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckCardPartOfWorksheet(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a Worksheet shows, a wide cuegroup, a host with a row and a part without one.
    [Test]
    procedure CardPartOfWorksheet_Wide_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckCardPartOfWorksheet(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a Worksheet shows, a plain cuegroup, a stored row.
    [Test]
    procedure ListPartOfWorksheet_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPartOfWorksheet(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart that a Worksheet shows, a wide cuegroup, a stored row.
    [Test]
    procedure ListPartOfWorksheet_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPartOfWorksheet(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart that a Worksheet shows, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPartOfWorksheet_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPartOfWorksheet(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart that a Worksheet shows, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPartOfWorksheet_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPartOfWorksheet(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart that a Worksheet shows, a plain cuegroup, an empty table.
    [Test]
    procedure ListPartOfWorksheet_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPartOfWorksheet(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a Worksheet shows, a wide cuegroup, an empty table.
    [Test]
    procedure ListPartOfWorksheet_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPartOfWorksheet(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a Worksheet shows, a plain cuegroup, a host with a row and a part without one.
    [Test]
    procedure ListPartOfWorksheet_Plain_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckListPartOfWorksheet(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a Worksheet shows, a wide cuegroup, a host with a row and a part without one.
    [Test]
    procedure ListPartOfWorksheet_Wide_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In Worksheet Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckListPartOfWorksheet(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a NavigatePage shows, a plain cuegroup, a stored row.
    [Test]
    procedure CardPartOfNavigatePage_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPartOfNavigatePage(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart that a NavigatePage shows, a wide cuegroup, a stored row.
    [Test]
    procedure CardPartOfNavigatePage_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPartOfNavigatePage(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart that a NavigatePage shows, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPartOfNavigatePage_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPartOfNavigatePage(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart that a NavigatePage shows, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPartOfNavigatePage_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPartOfNavigatePage(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart that a NavigatePage shows, a plain cuegroup, an empty table.
    [Test]
    procedure CardPartOfNavigatePage_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPartOfNavigatePage(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a NavigatePage shows, a wide cuegroup, an empty table.
    [Test]
    procedure CardPartOfNavigatePage_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPartOfNavigatePage(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a NavigatePage shows, a plain cuegroup, a host with a row and a part without one.
    [Test]
    procedure CardPartOfNavigatePage_Plain_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckCardPartOfNavigatePage(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart that a NavigatePage shows, a wide cuegroup, a host with a row and a part without one.
    [Test]
    procedure CardPartOfNavigatePage_Wide_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckCardPartOfNavigatePage(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a NavigatePage shows, a plain cuegroup, a stored row.
    [Test]
    procedure ListPartOfNavigatePage_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPartOfNavigatePage(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart that a NavigatePage shows, a wide cuegroup, a stored row.
    [Test]
    procedure ListPartOfNavigatePage_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPartOfNavigatePage(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart that a NavigatePage shows, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPartOfNavigatePage_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPartOfNavigatePage(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart that a NavigatePage shows, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPartOfNavigatePage_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPartOfNavigatePage(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart that a NavigatePage shows, a plain cuegroup, an empty table.
    [Test]
    procedure ListPartOfNavigatePage_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPartOfNavigatePage(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a NavigatePage shows, a wide cuegroup, an empty table.
    [Test]
    procedure ListPartOfNavigatePage_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPartOfNavigatePage(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a NavigatePage shows, a plain cuegroup, a host with a row and a part without one.
    [Test]
    procedure ListPartOfNavigatePage_Plain_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckListPartOfNavigatePage(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart that a NavigatePage shows, a wide cuegroup, a host with a row and a part without one.
    [Test]
    procedure ListPartOfNavigatePage_Wide_PartWithoutRow()
    var
        Pg: TestPage "TP Cue In NavigatePage Host";
    begin
        Initialize();
        Store(1, 'X');
        Pg.OpenView();
        CheckListPartOfNavigatePage(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    local procedure HeldStoredRow(): Text
    begin
        exit('0|1|1|1|1.50|0|0|1|1|1|1.50|0|0|1|1|1|1.50|0|0|1|1|1|1.50|0|1|1|1.50');
    end;

    local procedure HeldLongNumber(): Text
    begin
        exit('0|999+|999+|999+|1.50|0|0|999+|999+|999+|1.50|0|0|999+|999+|999+|1.50|0|0|999+|999+|999+|1.50|0|999+|999+|1.50');
    end;

    local procedure HeldNoRow(): Text
    begin
        exit('0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0');
    end;

    local procedure CheckCardPartOfCard(var Pg: TestPage "TP Cue In Card Host"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '919299156,833514106,326613714,1956879330,499240821,1570485939,1229332608,379863738,15815538,454340910,1648416649,60308271,1064028598,45676320,917850312,659940184,323205329,459237479,1854972821,122809109,914346909,374082149,1583142678,530472276,1317380307,227426724,1265737422'.Split(',')
        else
            Ids := '1648929435,1045727509,1837265309,829127787,1721099380,844197526,91215439,1058145377,1066706953,178375743,853328608,1936540126,130999585,1387246177,1395807753,1458091345,1882652098,1931375264,1258210782,650622772,1649893956,898937036,95290309,1368353107,1022169900,1860813045,1619079067'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryCardPartOfCard(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryCardPartOfCard(var Pg: TestPage "TP Cue In Card Host"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.Cards.GetField(Id).Value();
            2:
                Shown := Format(Pg.Cards.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.Cards.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.Cards.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.Cards.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.Cards.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.Cards.GetField(Id).AssertEquals('0');
            8:
                Pg.Cards.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckListPartOfCard(var Pg: TestPage "TP Cue In Card Host"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '1276952311,1743834407,1152917551,1953269561,1556072056,310040918,1423474749,1828249523,990316059,1502337331,1445640692,290802078,1286781277,1763569251,1139450709,712306285,1929669918,1718545140,1297054930,315837112,1385201184,1215817056,399411975,1267979183,1206108888,73011481,1897517527'.Split(',')
        else
            Ids := '235321248,2066344294,1122244178,1051889650,797791383,1986097841,1679320836,1974433738,21559874,689973774,2007207429,1482973789,121649686,691905172,973731068,577093660,1415056739,460520235,817644583,1518522055,927605199,241569431,2030386490,810113976,1973688065,738520912,1125119390'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryListPartOfCard(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryListPartOfCard(var Pg: TestPage "TP Cue In Card Host"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.Lines.GetField(Id).Value();
            2:
                Shown := Format(Pg.Lines.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.Lines.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.Lines.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.Lines.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.Lines.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.Lines.GetField(Id).AssertEquals('0');
            8:
                Pg.Lines.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckCardPartOfDocument(var Pg: TestPage "TP Cue In Document Host"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '919299156,833514106,326613714,1956879330,499240821,1570485939,1229332608,379863738,15815538,454340910,1648416649,60308271,1064028598,45676320,917850312,659940184,323205329,459237479,1854972821,122809109,914346909,374082149,1583142678,530472276,1317380307,227426724,1265737422'.Split(',')
        else
            Ids := '1648929435,1045727509,1837265309,829127787,1721099380,844197526,91215439,1058145377,1066706953,178375743,853328608,1936540126,130999585,1387246177,1395807753,1458091345,1882652098,1931375264,1258210782,650622772,1649893956,898937036,95290309,1368353107,1022169900,1860813045,1619079067'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryCardPartOfDocument(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryCardPartOfDocument(var Pg: TestPage "TP Cue In Document Host"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.Cards.GetField(Id).Value();
            2:
                Shown := Format(Pg.Cards.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.Cards.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.Cards.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.Cards.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.Cards.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.Cards.GetField(Id).AssertEquals('0');
            8:
                Pg.Cards.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckListPartOfDocument(var Pg: TestPage "TP Cue In Document Host"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '1276952311,1743834407,1152917551,1953269561,1556072056,310040918,1423474749,1828249523,990316059,1502337331,1445640692,290802078,1286781277,1763569251,1139450709,712306285,1929669918,1718545140,1297054930,315837112,1385201184,1215817056,399411975,1267979183,1206108888,73011481,1897517527'.Split(',')
        else
            Ids := '235321248,2066344294,1122244178,1051889650,797791383,1986097841,1679320836,1974433738,21559874,689973774,2007207429,1482973789,121649686,691905172,973731068,577093660,1415056739,460520235,817644583,1518522055,927605199,241569431,2030386490,810113976,1973688065,738520912,1125119390'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryListPartOfDocument(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryListPartOfDocument(var Pg: TestPage "TP Cue In Document Host"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.Lines.GetField(Id).Value();
            2:
                Shown := Format(Pg.Lines.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.Lines.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.Lines.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.Lines.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.Lines.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.Lines.GetField(Id).AssertEquals('0');
            8:
                Pg.Lines.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckCardPartOfList(var Pg: TestPage "TP Cue In List Host"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '919299156,833514106,326613714,1956879330,499240821,1570485939,1229332608,379863738,15815538,454340910,1648416649,60308271,1064028598,45676320,917850312,659940184,323205329,459237479,1854972821,122809109,914346909,374082149,1583142678,530472276,1317380307,227426724,1265737422'.Split(',')
        else
            Ids := '1648929435,1045727509,1837265309,829127787,1721099380,844197526,91215439,1058145377,1066706953,178375743,853328608,1936540126,130999585,1387246177,1395807753,1458091345,1882652098,1931375264,1258210782,650622772,1649893956,898937036,95290309,1368353107,1022169900,1860813045,1619079067'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryCardPartOfList(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryCardPartOfList(var Pg: TestPage "TP Cue In List Host"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.Cards.GetField(Id).Value();
            2:
                Shown := Format(Pg.Cards.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.Cards.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.Cards.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.Cards.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.Cards.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.Cards.GetField(Id).AssertEquals('0');
            8:
                Pg.Cards.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckListPartOfList(var Pg: TestPage "TP Cue In List Host"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '1276952311,1743834407,1152917551,1953269561,1556072056,310040918,1423474749,1828249523,990316059,1502337331,1445640692,290802078,1286781277,1763569251,1139450709,712306285,1929669918,1718545140,1297054930,315837112,1385201184,1215817056,399411975,1267979183,1206108888,73011481,1897517527'.Split(',')
        else
            Ids := '235321248,2066344294,1122244178,1051889650,797791383,1986097841,1679320836,1974433738,21559874,689973774,2007207429,1482973789,121649686,691905172,973731068,577093660,1415056739,460520235,817644583,1518522055,927605199,241569431,2030386490,810113976,1973688065,738520912,1125119390'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryListPartOfList(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryListPartOfList(var Pg: TestPage "TP Cue In List Host"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.Lines.GetField(Id).Value();
            2:
                Shown := Format(Pg.Lines.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.Lines.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.Lines.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.Lines.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.Lines.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.Lines.GetField(Id).AssertEquals('0');
            8:
                Pg.Lines.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckCardPartOfListPlus(var Pg: TestPage "TP Cue In ListPlus Host"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '919299156,833514106,326613714,1956879330,499240821,1570485939,1229332608,379863738,15815538,454340910,1648416649,60308271,1064028598,45676320,917850312,659940184,323205329,459237479,1854972821,122809109,914346909,374082149,1583142678,530472276,1317380307,227426724,1265737422'.Split(',')
        else
            Ids := '1648929435,1045727509,1837265309,829127787,1721099380,844197526,91215439,1058145377,1066706953,178375743,853328608,1936540126,130999585,1387246177,1395807753,1458091345,1882652098,1931375264,1258210782,650622772,1649893956,898937036,95290309,1368353107,1022169900,1860813045,1619079067'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryCardPartOfListPlus(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryCardPartOfListPlus(var Pg: TestPage "TP Cue In ListPlus Host"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.Cards.GetField(Id).Value();
            2:
                Shown := Format(Pg.Cards.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.Cards.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.Cards.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.Cards.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.Cards.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.Cards.GetField(Id).AssertEquals('0');
            8:
                Pg.Cards.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckListPartOfListPlus(var Pg: TestPage "TP Cue In ListPlus Host"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '1276952311,1743834407,1152917551,1953269561,1556072056,310040918,1423474749,1828249523,990316059,1502337331,1445640692,290802078,1286781277,1763569251,1139450709,712306285,1929669918,1718545140,1297054930,315837112,1385201184,1215817056,399411975,1267979183,1206108888,73011481,1897517527'.Split(',')
        else
            Ids := '235321248,2066344294,1122244178,1051889650,797791383,1986097841,1679320836,1974433738,21559874,689973774,2007207429,1482973789,121649686,691905172,973731068,577093660,1415056739,460520235,817644583,1518522055,927605199,241569431,2030386490,810113976,1973688065,738520912,1125119390'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryListPartOfListPlus(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryListPartOfListPlus(var Pg: TestPage "TP Cue In ListPlus Host"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.Lines.GetField(Id).Value();
            2:
                Shown := Format(Pg.Lines.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.Lines.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.Lines.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.Lines.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.Lines.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.Lines.GetField(Id).AssertEquals('0');
            8:
                Pg.Lines.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckCardPartOfWorksheet(var Pg: TestPage "TP Cue In Worksheet Host"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '919299156,833514106,326613714,1956879330,499240821,1570485939,1229332608,379863738,15815538,454340910,1648416649,60308271,1064028598,45676320,917850312,659940184,323205329,459237479,1854972821,122809109,914346909,374082149,1583142678,530472276,1317380307,227426724,1265737422'.Split(',')
        else
            Ids := '1648929435,1045727509,1837265309,829127787,1721099380,844197526,91215439,1058145377,1066706953,178375743,853328608,1936540126,130999585,1387246177,1395807753,1458091345,1882652098,1931375264,1258210782,650622772,1649893956,898937036,95290309,1368353107,1022169900,1860813045,1619079067'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryCardPartOfWorksheet(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryCardPartOfWorksheet(var Pg: TestPage "TP Cue In Worksheet Host"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.Cards.GetField(Id).Value();
            2:
                Shown := Format(Pg.Cards.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.Cards.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.Cards.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.Cards.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.Cards.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.Cards.GetField(Id).AssertEquals('0');
            8:
                Pg.Cards.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckListPartOfWorksheet(var Pg: TestPage "TP Cue In Worksheet Host"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '1276952311,1743834407,1152917551,1953269561,1556072056,310040918,1423474749,1828249523,990316059,1502337331,1445640692,290802078,1286781277,1763569251,1139450709,712306285,1929669918,1718545140,1297054930,315837112,1385201184,1215817056,399411975,1267979183,1206108888,73011481,1897517527'.Split(',')
        else
            Ids := '235321248,2066344294,1122244178,1051889650,797791383,1986097841,1679320836,1974433738,21559874,689973774,2007207429,1482973789,121649686,691905172,973731068,577093660,1415056739,460520235,817644583,1518522055,927605199,241569431,2030386490,810113976,1973688065,738520912,1125119390'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryListPartOfWorksheet(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryListPartOfWorksheet(var Pg: TestPage "TP Cue In Worksheet Host"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.Lines.GetField(Id).Value();
            2:
                Shown := Format(Pg.Lines.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.Lines.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.Lines.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.Lines.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.Lines.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.Lines.GetField(Id).AssertEquals('0');
            8:
                Pg.Lines.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckCardPartOfNavigatePage(var Pg: TestPage "TP Cue In NavigatePage Host"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '919299156,833514106,326613714,1956879330,499240821,1570485939,1229332608,379863738,15815538,454340910,1648416649,60308271,1064028598,45676320,917850312,659940184,323205329,459237479,1854972821,122809109,914346909,374082149,1583142678,530472276,1317380307,227426724,1265737422'.Split(',')
        else
            Ids := '1648929435,1045727509,1837265309,829127787,1721099380,844197526,91215439,1058145377,1066706953,178375743,853328608,1936540126,130999585,1387246177,1395807753,1458091345,1882652098,1931375264,1258210782,650622772,1649893956,898937036,95290309,1368353107,1022169900,1860813045,1619079067'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryCardPartOfNavigatePage(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryCardPartOfNavigatePage(var Pg: TestPage "TP Cue In NavigatePage Host"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.Cards.GetField(Id).Value();
            2:
                Shown := Format(Pg.Cards.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.Cards.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.Cards.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.Cards.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.Cards.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.Cards.GetField(Id).AssertEquals('0');
            8:
                Pg.Cards.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckListPartOfNavigatePage(var Pg: TestPage "TP Cue In NavigatePage Host"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '1276952311,1743834407,1152917551,1953269561,1556072056,310040918,1423474749,1828249523,990316059,1502337331,1445640692,290802078,1286781277,1763569251,1139450709,712306285,1929669918,1718545140,1297054930,315837112,1385201184,1215817056,399411975,1267979183,1206108888,73011481,1897517527'.Split(',')
        else
            Ids := '235321248,2066344294,1122244178,1051889650,797791383,1986097841,1679320836,1974433738,21559874,689973774,2007207429,1482973789,121649686,691905172,973731068,577093660,1415056739,460520235,817644583,1518522055,927605199,241569431,2030386490,810113976,1973688065,738520912,1125119390'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryListPartOfNavigatePage(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryListPartOfNavigatePage(var Pg: TestPage "TP Cue In NavigatePage Host"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.Lines.GetField(Id).Value();
            2:
                Shown := Format(Pg.Lines.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.Lines.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.Lines.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.Lines.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.Lines.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.Lines.GetField(Id).AssertEquals('0');
            8:
                Pg.Lines.GetField(Id).AssertEquals('');
        end;
    end;
}
