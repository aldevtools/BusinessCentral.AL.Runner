// Neighbors of al-runner issue 10488: the first call on a part without a link on a TestPage's new host (OpenNew, or a row
// New() started). Corpus PR 2042 (pages/parts/NewHostUnlinkedPartRead.al), corpus PR 2048 (NewHostUnlinkedPartShapes.al) and
// corpus PR 2062 (NewHostUnlinkedPartRoutes.al) measure that BC inserts the host at Visible(), Editable(), First() and Last()
// of the part and at Visible(), Editable(), Value() and AsInteger() of a column, on a ListPlus, a Card and a Document host
// whose pages have no code and whose part is a plain ListPart in the content area; on a ListPlus host also with page triggers
// that log; for Visible() of the part also with page triggers that log (Document), a CardPart (Card), a SubPageView, two
// parts, OnModifyRecord or OnQueryClosePage (ListPlus), no insert for a part in the FactBoxes (Card) or for a row New()
// started after OpenView, nothing stored for an OnInsertRecord that answers false or an Error() of OnInsert, of OnInsertRecord
// or of an OnBeforeInsertEvent subscriber, and the row an OnInsert gives the part shown. Each test below changes one fact the
// rule reads, or makes a call it does not serve. Every test asserts the measured result (the host table's OnInsert ran, 1 host row right after the call; no row
// for a FactBox); a shape the evidence does not measure fails on main and is refused on the head, or gives main's result on
// both.

table 79600 "NB NU Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30])
        {
            DataClassification = SystemMetadata;
        }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No.");
    end;
}

table 79601 "NB NU Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(2; Note; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

codeunit 79602 "NB NU Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit('[' + Result + ']');
    end;
}

page 79603 "NB NU Lines"
{
    PageType = ListPart;
    SourceTable = "NB NU Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 79604 "NB NU Traced Lines"
{
    PageType = ListPart;
    SourceTable = "NB NU Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.OnAfterGetRecord:' + Format(Rec."Line No."));
    end;

    var
        Log: Codeunit "NB NU Log";
}

page 79605 "NB NU Info"
{
    PageType = CardPart;
    SourceTable = "NB NU Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }
}

page 79610 "NB NU ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

page 79611 "NB NU Card"
{
    PageType = Card;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

page 79612 "NB NU Document"
{
    PageType = Document;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

page 79613 "NB NU List"
{
    PageType = List;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

page 79614 "NB NU Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

page 79615 "NB NU Trigger ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('P.OnNewRecord');
    end;

    var
        Log: Codeunit "NB NU Log";
}

page 79616 "NB NU Traced Part ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Traced Lines") { ApplicationArea = All; }
        }
    }
}

page 79617 "NB NU View ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines")
            {
                ApplicationArea = All;
                SubPageView = where(Note = const('A'));
            }
        }
    }
}

page 79618 "NB NU Hidden ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines")
            {
                ApplicationArea = All;
                Visible = false;
            }
        }
    }
}

page 79619 "NB NU Two Parts ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Lines2; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

page 79620 "NB NU FactBox Card"
{
    PageType = Card;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB NU Info") { ApplicationArea = All; }
        }
    }
}

page 79621 "NB NU Linked Card"
{
    PageType = Card;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Linked Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }
}

page 79622 "NB NU Trigger Card"
{
    PageType = Card;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('P.OnNewRecord');
    end;
    var
        Log: Codeunit "NB NU Log";
}

page 79623 "NB NU Modify Trigger ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('P.OnModifyRecord');
        exit(true);
    end;
    var
        Log: Codeunit "NB NU Log";
}

page 79624 "NB NU View Document"
{
    PageType = Document;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines")
            {
                ApplicationArea = All;
                SubPageView = where(Note = const('A'));
            }
        }
    }
}

page 79625 "NB NU FactBox ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB NU Lines")
            {
                ApplicationArea = All;
            }
        }
    }
}

page 79626 "NB NU CardPart ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Info")
            {
                ApplicationArea = All;
            }
        }
    }
}

page 79627 "NB NU CardPart Card"
{
    PageType = Card;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Info") { ApplicationArea = All; }
        }
    }
}

codeunit 79629 "NB NU Library"
{
    var
        Log: Codeunit "NB NU Log";

    procedure Initialize()
    var
        Host: Record "NB NU Host";
        ErrorHost: Record "NB NU Error Host";
        SeedHost: Record "NB NU Seed Host";
        TestFieldHost: Record "NB NU TestField Host";
        SubHost: Record "NB NU Sub Host";
        AfterSubHost: Record "NB NU After Sub Host";
        KeyHost: Record "NB NU Key Host";
        ExtHost: Record "NB NU Ext Host";
        SibSeedHost: Record "NB NU Sib Seed Host";
        SibLine: Record "NB NU Sib Line";
        Other: Record "NB NU Other";
        ClearHost: Record "NB NU Clear Host";
        SubSeedHost: Record "NB NU Sub Seed Host";
        Line: Record "NB NU Line";
        RouteHost: Record "NB NU Route Host";
        NamedHost: Record "NB NU Named Host";
        InitHost: Record "NB NU Init Host";
        IntHost: Record "NB NU Int Host";
        PairHost: Record "NB NU Pair Host";
        AutoHost: Record "NB NU Auto Host";
        CapHost: Record "NB NU Cap Host";
        CapLine: Record "NB NU Cap Line";
        LinkedLine: Record "NB NU Linked Line";
        ROLine: Record "NB NU RO Line";
        InitLine: Record "NB NU Init Line";
        FlowLine: Record "NB NU Flow Line";
    begin
        LinkedLine.DeleteAll();
        ROLine.DeleteAll();
        InitLine.DeleteAll();
        FlowLine.DeleteAll();
        RouteHost.DeleteAll();
        NamedHost.DeleteAll();
        InitHost.DeleteAll();
        IntHost.DeleteAll();
        PairHost.DeleteAll();
        AutoHost.DeleteAll();
        CapHost.DeleteAll();
        CapLine.DeleteAll();
        ClearHost.DeleteAll();
        SubSeedHost.DeleteAll();
        SubHost.DeleteAll();
        AfterSubHost.DeleteAll();
        KeyHost.DeleteAll();
        ExtHost.DeleteAll();
        SibSeedHost.DeleteAll();
        SibLine.DeleteAll();
        Other.DeleteAll();
        Host.DeleteAll();
        ErrorHost.DeleteAll();
        SeedHost.DeleteAll();
        TestFieldHost.DeleteAll();
        Line.DeleteAll();
        Log.Take();
    end;

    procedure AddLine()
    var
        Line: Record "NB NU Line";
    begin
        Line."Line No." := 10000;
        Line.Note := 'A';
        Line.Insert();
    end;

    procedure CheckInserted()
    var
        Host: Record "NB NU Host";
        Seen: Text;
    begin
        Seen := Log.Take();
        if Seen <> '[H.OnInsert:;]' then
            Error('log after the read: %1', Seen);
        if Host.Count() <> 1 then
            Error('host rows after the read: %1', Host.Count());
    end;

    procedure AddHost()
    var
        Host: Record "NB NU Host";
    begin
        Host."No." := 'H1';
        Host.Insert();
        Log.Take();
    end;

    procedure CheckLog(Expected: Text)
    var
        Seen: Text;
    begin
        Seen := Log.Take();
        if Seen <> Expected then
            Error('log: %1, expected %2', Seen, Expected);
    end;

    procedure AddRouteHost()
    var
        Host: Record "NB NU Route Host";
    begin
        Host."No." := 'H1';
        Host.Insert();
        Log.Take();
    end;

    procedure CheckRouteHosts(Expected: Integer)
    var
        Host: Record "NB NU Route Host";
    begin
        if Host.Count() <> Expected then
            Error('route host rows: %1, expected %2', Host.Count(), Expected);
    end;

    procedure CheckRouteInserted()
    begin
        CheckLog('[H.OnInsert:/;]');
        CheckRouteHosts(1);
    end;

    procedure CheckHosts(Expected: Integer)
    var
        Host: Record "NB NU Host";
    begin
        if Host.Count() <> Expected then
            Error('host rows: %1, expected %2', Host.Count(), Expected);
    end;

    procedure CheckKeyHost(Expected: Text)
    var
        Host: Record "NB NU Key Host";
        Seen: Text;
    begin
        Seen := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Seen += '|' + Host."No.";
            until Host.Next() = 0;
        if Seen <> Expected then
            Error('key host rows: %1, expected %2', Seen, Expected);
    end;

    procedure CheckHostKeys(Expected: Text)
    var
        Host: Record "NB NU Host";
        Seen: Text;
    begin
        Seen := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Seen += '|' + Host."No.";
            until Host.Next() = 0;
        if Seen <> Expected then
            Error('host rows: %1, expected %2', Seen, Expected);
    end;

    procedure CheckOther(Expected: Integer)
    var
        Other: Record "NB NU Other";
    begin
        if Other.Count() <> Expected then
            Error('other rows: %1, expected %2', Other.Count(), Expected);
    end;

    procedure CheckNotInserted()
    var
        Host: Record "NB NU Host";
        Seen: Text;
    begin
        Seen := Log.Take();
        if Seen <> '[]' then
            Error('log after the read: %1', Seen);
        if not Host.IsEmpty() then
            Error('host rows after the read: %1', Host.Count());
    end;
}

// The measured shape (corpus PR 2042 NewHostUnlinkedPart_ListPlus_PartVisible).
codeunit 79631 "NB NUT ListPlus"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure ListPlus_PartVisible()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// The measured shape (_ListPlus_PartEditable).
codeunit 79632 "NB NUT ListPlusEditable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure ListPlus_PartEditable()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Editable();
        Lib.CheckInserted();
        P.Close();
    end;
}

// The measured shape (_Card_PartVisible).
codeunit 79633 "NB NUT Card"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure Card_PartVisible()
    var
        P: TestPage "NB NU Card";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// The measured shape (_Document_PartVisible).
codeunit 79634 "NB NUT Document"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure Document_PartVisible()
    var
        P: TestPage "NB NU Document";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// Editable() on a Card host.
codeunit 79635 "NB NUT CardEditable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure Card_PartEditable()
    var
        P: TestPage "NB NU Card";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Editable();
        Lib.CheckInserted();
        P.Close();
    end;
}

// Editable() on a Document host.
codeunit 79636 "NB NUT DocumentEditable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure Document_PartEditable()
    var
        P: TestPage "NB NU Document";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Editable();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A List host.
codeunit 79637 "NB NUT ListHost"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure ListHost_PartVisible()
    var
        P: TestPage "NB NU List";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A Worksheet host.
codeunit 79638 "NB NUT WorksheetHost"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure WorksheetHost_PartVisible()
    var
        P: TestPage "NB NU Worksheet";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A host page with a trigger.
codeunit 79639 "NB NUT HostWithTrigger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure HostWithTrigger_PartVisible()
    var
        P: TestPage "NB NU Trigger ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A part page with a trigger.
codeunit 79640 "NB NUT PartWithTrigger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure PartWithTrigger_PartVisible()
    var
        P: TestPage "NB NU Traced Part ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A part control with a SubPageView.
codeunit 79641 "NB NUT PartWithSubPageView"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure PartWithSubPageView_PartVisible()
    var
        P: TestPage "NB NU View ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A part control with Visible = false.
codeunit 79642 "NB NUT PartVisibleFalse"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure PartVisibleFalse_PartVisible()
    var
        P: TestPage "NB NU Hidden ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A host with two parts without a link: the first Visible() inserts, the second nothing (corpus PR 2062
// TwoParts_ListPlus_PartVisible).
codeunit 79643 "NB NUT TwoParts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure TwoParts_PartVisible()
    var
        P: TestPage "NB NU Two Parts ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Lines2.Visible();
        Lib.CheckLog('[]');
        P.Close();
    end;
}

// A CardPart in the FactBoxes of a Card host: BC inserts nothing (corpus PR 2048 NewHostUnlinkedFactBox_Card_PartVisible).
codeunit 79644 "NB NUT FactBoxCardPart"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure FactBoxCardPart_PartVisible()
    var
        P: TestPage "NB NU FactBox Card";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Info.Visible();
        Lib.CheckNotInserted();
        P.Close();
    end;
}

// The part shows a row.
codeunit 79645 "NB NUT LineExists"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure LineExists_PartVisible()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        Lib.AddLine();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// Visible() of a column (corpus PR 2048 _ListPlus_ColumnVisible).
codeunit 79646 "NB NUT ColumnVisible"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure ColumnVisible()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Note.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// First() of the part (corpus PR 2048 _ListPlus_PartFirst).
codeunit 79647 "NB NUT PartFirst"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure PartFirst()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.First();
        Lib.CheckInserted();
        P.Close();
    end;
}

// Visible() after First() of the part: First() inserted the host (corpus PR 2048 _ListPlus_PartFirst), Visible() inserts nothing more.
codeunit 79648 "NB NUT FirstThenVisible"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure FirstThenVisible()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.First();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A host field typed before the read: kept as on main.
codeunit 79649 "NB NUT HostFieldTyped"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure HostFieldTyped_PartVisible()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        Log.Take();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// Visible() of a host field: no insert on main and head.
codeunit 79650 "NB NUT HostFieldVisible"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure HostFieldVisible()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Name.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A field-linked part on a Card: pinned before this change (R6920_*).
codeunit 79651 "NB NUT FieldLinkedCard"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure FieldLinkedCard_PartVisible()
    var
        P: TestPage "NB NU Linked Card";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// Last() of the part: BC inserts as at Visible() (corpus PR 2048 NewHostUnlinkedPart_ListPlus_PartLast).
codeunit 79652 "NB NUT PartLast"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";

    [Test]
    procedure PartLast()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Last();
        Lib.CheckInserted();
        P.Close();
    end;
}

// Editable() of a column: BC inserts as at Visible() (corpus PR 2048 NewHostUnlinkedPart_ListPlus_ColumnEditable).
codeunit 79653 "NB NUT ColumnEditable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";

    [Test]
    procedure ColumnEditable()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Note.Editable();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A Card host whose part shows a row.
codeunit 79654 "NB NUT CardLineExists"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";

    [Test]
    procedure CardLineExists()
    var
        P: TestPage "NB NU Card";
    begin
        Lib.Initialize();
        Lib.AddLine();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// Value() of a column (corpus PR 2048 _Document_ColumnValue).
codeunit 79655 "NB NUT ColumnValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";

    [Test]
    procedure ColumnValue()
    var
        P: TestPage "NB NU Document";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Note.Value();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A Card host with a page trigger (only ListPlus and Document hosts with triggers are measured).
codeunit 79656 "NB NUT CardWithTrigger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure CardWithTrigger_PartRead()
    var
        P: TestPage "NB NU Trigger Card";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A host with OnModifyRecord as its only page trigger (corpus PR 2062 ModifyTrigger_ListPlus_PartVisible).
codeunit 79657 "NB NUT HostModifyTrigger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure HostModifyTrigger_PartRead()
    var
        P: TestPage "NB NU Modify Trigger ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A part with a SubPageView on a Document host (only a ListPlus host is measured).
codeunit 79658 "NB NUT DocSubPageView"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure DocSubPageView_PartRead()
    var
        P: TestPage "NB NU View Document";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A ListPart in the FactBoxes of a ListPlus host (only a Card host is measured).
codeunit 79659 "NB NUT ListPlusFactBox"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure ListPlusFactBox_PartRead()
    var
        P: TestPage "NB NU FactBox ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A CardPart in the content of a ListPlus host (only a Card host is measured).
codeunit 79660 "NB NUT ListPlusCardPart"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure ListPlusCardPart_PartRead()
    var
        P: TestPage "NB NU CardPart ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// First() of a CardPart in the content of a Card host (only Visible() is measured).
codeunit 79661 "NB NUT CardPartFirst"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure CardPartFirst_PartRead()
    var
        P: TestPage "NB NU CardPart Card";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.First();
        Lib.CheckInserted();
        P.Close();
    end;
}

// OpenEdit on a stored host, then New(): BC inserts the new row (corpus PR 2062 Route_ListPlus_OpenEdit_HostRow_New_PartVisible).
codeunit 79662 "NB NUT OpenEditNew"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenEditNew_PartVisible()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        Lib.AddRouteHost();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckRouteHosts(2);
        P.Close();
    end;
}

// OpenNew, then New(): BC inserts the new row (corpus PR 2062 Route_ListPlus_OpenNew_New_PartVisible).
codeunit 79663 "NB NUT OpenNewNew"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenNewNew_PartVisible()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckRouteInserted();
        P.Close();
    end;
}

// OpenEdit on an empty host table, then New(): BC inserts the new row (corpus PR 2062 Route_ListPlus_OpenEdit_Empty_New_PartVisible).
codeunit 79664 "NB NUT OpenEditEmptyNew"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenEditEmptyNew_PartVisible()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckRouteInserted();
        P.Close();
    end;
}

table 79606 "NB NU Error Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name);
        Error('NB NU host insert failed');
    end;
}

table 79607 "NB NU Seed Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
        Line: Record "NB NU Line";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name);
        Line."Line No." := 10000;
        Line.Note := 'S';
        Line.Insert();
    end;
}

table 79608 "NB NU TestField Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No.");
        TestField(Name);
    end;
}

page 79665 "NB NU Veto ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('P.OnInsertRecord');
        exit(false);
    end;

    var
        Log: Codeunit "NB NU Log";
}

page 79666 "NB NU Error ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Error Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

page 79667 "NB NU Seed ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Seed Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

page 79668 "NB NU TestField ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU TestField Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

page 79669 "NB NU Close Trigger LP"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('P.OnQueryClosePage');
        exit(true);
    end;

    var
        Log: Codeunit "NB NU Log";
}

page 79670 "NB NU Linked Sibling LP"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Lines2; "NB NU Linked Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }
}

page 79671 "NB NU Seed Traced ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Seed Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Traced Lines") { ApplicationArea = All; }
        }
    }
}

page 79672 "NB NU Trigger Document"
{
    PageType = Document;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('P.OnNewRecord');
    end;

    var
        Log: Codeunit "NB NU Log";
}

// OnInsertRecord answers false: Visible() stores nothing, nor does Close (corpus PR 2062 Veto_ListPlus_PartVisible).
codeunit 79680 "NB NUT VetoVisible"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure Veto_PartVisible()
    var
        P: TestPage "NB NU Veto ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckLog('[P.OnInsertRecord;]');
        Lib.CheckHosts(0);
        P.Close();
        Lib.CheckLog('[]');
        Lib.CheckHosts(0);
    end;
}

// OnInsertRecord answers false at Editable() of the part (only Visible() is measured).
codeunit 79681 "NB NUT VetoEditable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure Veto_PartEditable()
    var
        P: TestPage "NB NU Veto ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Editable();
        Lib.CheckLog('[P.OnInsertRecord;]');
        Lib.CheckHosts(0);
        P.Close();
    end;
}

// A second Visible() after the vetoed insert (only Close is measured after it).
codeunit 79682 "NB NUT VetoTwice"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure VetoTwice_PartVisible()
    var
        P: TestPage "NB NU Veto ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckLog('[P.OnInsertRecord;]');
        P.Lines.Visible();
        Lib.CheckLog('[]');
        Lib.CheckHosts(0);
        P.Close();
    end;
}

// An Error() in the host table's OnInsert: Visible() answers, nothing is stored, nor at Close (corpus PR 2062 Error_ListPlus_PartVisible).
codeunit 79683 "NB NUT ErrorVisible"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure Error_PartVisible()
    var
        P: TestPage "NB NU Error ListPlus";
        ErrorHost: Record "NB NU Error Host";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        if not ErrorHost.IsEmpty() then
            Error('error host rows: %1', ErrorHost.Count());
        P.Close();
        Lib.CheckLog('[]');
        if not ErrorHost.IsEmpty() then
            Error('error host rows after Close: %1', ErrorHost.Count());
    end;
}

// An Error() in the host table's OnInsert at Value() of a column (only Visible() of the part is measured).
codeunit 79684 "NB NUT ErrorColumnValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure Error_ColumnValue()
    var
        P: TestPage "NB NU Error ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Note.Value();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;
}

// A TestField error in the host table's OnInsert (only an Error() is measured for a part without a link).
codeunit 79685 "NB NUT TestFieldVisible"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure TestField_PartVisible()
    var
        P: TestPage "NB NU TestField ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:;]');
        P.Close();
        Lib.CheckLog('[]');
    end;
}

// The host table's OnInsert inserts a line: the part shows it right after Visible() (corpus PR 2062 Seed_ListPlus_PartVisible).
codeunit 79686 "NB NUT SeedVisible"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure Seed_PartVisible()
    var
        P: TestPage "NB NU Seed ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        if P.Lines.Note.Value() <> 'S' then
            Error('part note after Visible(): %1', P.Lines.Note.Value());
        P.Close();
    end;
}

// The host table's OnInsert inserts a line, at First() of the part (only Visible() is measured).
codeunit 79687 "NB NUT SeedFirst"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure Seed_PartFirst()
    var
        P: TestPage "NB NU Seed ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.First();
        Lib.CheckLog('[H.OnInsert:/;]');
        if P.Lines.Note.Value() <> 'S' then
            Error('part note after First(): %1', P.Lines.Note.Value());
        P.Close();
    end;
}

// The host table's OnInsert inserts a line into a part with a trigger (only a part with no trigger is measured).
codeunit 79688 "NB NUT SeedTracedPart"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure SeedTracedPart_PartVisible()
    var
        P: TestPage "NB NU Seed Traced ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Visible();
        if P.Lines.Note.Value() <> 'S' then
            Error('part note after Visible(): %1', P.Lines.Note.Value());
        P.Close();
    end;
}

// AsInteger() of a column inserts the host and reads 0 (corpus PR 2062 AsInteger_ListPlus_Column).
codeunit 79689 "NB NUT AsIntegerColumn"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure AsInteger_Column()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        if P.Lines."Line No.".AsInteger() <> 0 then
            Error('AsInteger: %1', P.Lines."Line No.".AsInteger());
        Lib.CheckInserted();
        P.Close();
    end;
}

// Last() of the part on a ListPlus host with a page trigger (corpus PR 2062 Traced_ListPlus_PartLast).
codeunit 79690 "NB NUT HostTriggerLast"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure HostTrigger_PartLast()
    var
        P: TestPage "NB NU Trigger ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        if P.Lines.Last() then
            Error('Last() found a row');
        Lib.CheckInserted();
        P.Close();
    end;
}

// Editable() of a column on a ListPlus host with a page trigger (corpus PR 2062 Traced_ListPlus_ColumnEditable).
codeunit 79691 "NB NUT HostTriggerColEditable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure HostTrigger_ColumnEditable()
    var
        P: TestPage "NB NU Trigger ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Note.Editable();
        Lib.CheckInserted();
        P.Close();
    end;
}

// Editable() of the part on a Document host with a page trigger (only Visible() is measured there).
codeunit 79692 "NB NUT DocTriggerEditable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure DocumentTrigger_PartEditable()
    var
        P: TestPage "NB NU Trigger Document";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Editable();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A host with OnQueryClosePage as its only page trigger (corpus PR 2062 CloseTrigger_ListPlus_PartVisible).
codeunit 79693 "NB NUT CloseTrigger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure CloseTrigger_PartVisible()
    var
        P: TestPage "NB NU Close Trigger LP";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
        Lib.CheckLog('[P.OnQueryClosePage;]');
        Lib.CheckHosts(1);
    end;
}

// Editable() of the part on a host with OnModifyRecord (only Visible() is measured there).
codeunit 79694 "NB NUT ModifyTriggerEditable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure ModifyTrigger_PartEditable()
    var
        P: TestPage "NB NU Modify Trigger ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Editable();
        Lib.CheckInserted();
        P.Close();
    end;
}

// A host whose other part is linked by a field (only parts without a link are measured).
codeunit 79695 "NB NUT LinkedSibling"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure LinkedSibling_PartVisible()
    var
        P: TestPage "NB NU Linked Sibling LP";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// Editable() of the part on a host with two parts without a link (only Visible() is measured there).
codeunit 79696 "NB NUT TwoPartsEditable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure TwoParts_PartEditable()
    var
        P: TestPage "NB NU Two Parts ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Editable();
        Lib.CheckInserted();
        P.Close();
    end;
}

// OpenEdit on an empty host table, no New(): BC inserts nothing (corpus PR 2062 Route_ListPlus_OpenEdit_Empty_PartVisible).
codeunit 79697 "NB NUT OpenEditEmpty"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenEditEmpty_PartVisible()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.Lines.Visible();
        Lib.CheckNotInserted();
        P.Close();
        Lib.CheckNotInserted();
    end;
}

table 79609 "NB NU Sub Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name);
    end;
}

codeunit 79628 "NB NU Sub Host Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB NU Sub Host", 'OnBeforeInsertEvent', '', false, false)]
    local procedure Fail(var Rec: Record "NB NU Sub Host"; RunTrigger: Boolean)
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('S.OnBeforeInsertEvent');
        Error('NB NU subscriber failed');
    end;
}

table 79630 "NB NU After Sub Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No.");
    end;
}

codeunit 79675 "NB NU After Sub Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB NU After Sub Host", 'OnAfterInsertEvent', '', false, false)]
    local procedure Fail(var Rec: Record "NB NU After Sub Host"; RunTrigger: Boolean)
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('S.OnAfterInsertEvent');
        Error('NB NU subscriber failed');
    end;
}

page 79673 "NB NU Page Error ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('P.OnInsertRecord');
        Error('NB NU page insert failed');
    end;

    var
        Log: Codeunit "NB NU Log";
}

page 79674 "NB NU Sub Card"
{
    PageType = Card;
    SourceTable = "NB NU Sub Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

page 79676 "NB NU After Sub ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU After Sub Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

// A row New() started after OpenView: Visible() of the part inserts nothing (corpus PR 2062 Route_ListPlus_OpenView_HostRow_New_PartVisible); Editable() of the part is not measured there.
codeunit 79677 "NB NUT OpenViewNew"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenViewNew_PartVisible()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        Lib.AddHost();
        P.OpenView();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[]');
        Lib.CheckHosts(1);
        P.Close();
        Lib.CheckLog('[]');
        Lib.CheckHosts(1);
    end;

    [Test]
    procedure OpenViewNew_PartEditable()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        Lib.AddHost();
        P.OpenView();
        P.New();
        Log.Take();
        P.Lines.Editable();
        Lib.CheckLog('[]');
        Lib.CheckHosts(1);
        P.Close();
    end;
}

// A row New() started after OpenView on an empty host table: Visible() of the part inserts nothing (corpus PR 2062 Route_Card_OpenView_Empty_New_PartVisible).
codeunit 79678 "NB NUT OpenViewEmptyNew"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenViewEmptyNew_PartVisible()
    var
        P: TestPage "NB NU Card";
    begin
        Lib.Initialize();
        P.OpenView();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckNotInserted();
        P.Close();
        Lib.CheckNotInserted();
    end;
}

// An Error() of the host page's OnInsertRecord: Visible() answers, nothing is stored (corpus PR 2062 PageError_ListPlus_PartVisible).
codeunit 79679 "NB NUT PageErrorVisible"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure PageError_PartVisible()
    var
        P: TestPage "NB NU Page Error ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckLog('[P.OnInsertRecord;]');
        Lib.CheckHosts(0);
        P.Close();
        Lib.CheckLog('[]');
        Lib.CheckHosts(0);
    end;
}

// An Error() of an OnBeforeInsertEvent subscriber of the host table: Visible() answers, nothing is stored (corpus PR 2062 SubscriberError_Card_PartVisible).
codeunit 79698 "NB NUT SubscriberErrorVisible"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure SubscriberError_PartVisible()
    var
        P: TestPage "NB NU Sub Card";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckLog('[S.OnBeforeInsertEvent;]');
        P.Close();
        Lib.CheckLog('[]');
    end;
}

// An Error() of an OnAfterInsertEvent subscriber of the host table (only OnBeforeInsertEvent is measured).
codeunit 79699 "NB NUT AfterSubscriberError"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure AfterSubscriberError_PartVisible()
    var
        P: TestPage "NB NU After Sub ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:;S.OnAfterInsertEvent;]');
        P.Close();
    end;
}

table 79700 "NB NU Key Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name);
        if "No." = '' then
            "No." := 'K1';
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name);
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;
}

table 79701 "NB NU Ext Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No.");
    end;
}

tableextension 79702 "NB NU Ext Host Ext" extends "NB NU Ext Host"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('X.OnBeforeInsert');
        Error('NB NU extension insert failed');
    end;
}

table 79703 "NB NU Sib Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(2; Note; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

table 79704 "NB NU Sib Seed Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
        SibLine: Record "NB NU Sib Line";
    begin
        Log.Add('H.OnInsert:' + "No.");
        SibLine."Line No." := 10000;
        SibLine.Note := 'S';
        SibLine.Insert();
    end;
}

table 79705 "NB NU Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

page 79706 "NB NU Key ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Key Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

page 79707 "NB NU Ext Card"
{
    PageType = Card;
    SourceTable = "NB NU Ext Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

page 79708 "NB NU Sib Lines"
{
    PageType = ListPart;
    SourceTable = "NB NU Sib Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 79709 "NB NU Sib Seed ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Sib Seed Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(SibLines; "NB NU Sib Lines") { ApplicationArea = All; }
        }
    }
}

page 79710 "NB NU Seed Two Parts LP"
{
    PageType = ListPlus;
    SourceTable = "NB NU Seed Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(SibLines; "NB NU Sib Lines") { ApplicationArea = All; }
        }
    }
}

page 79711 "NB NU Write ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Other: Record "NB NU Other";
    begin
        Log.Add('P.OnInsertRecord:' + Rec."No.");
        Other."Entry No." := 1;
        Other.Insert();
        exit(true);
    end;

    var
        Log: Codeunit "NB NU Log";
}

page 79712 "NB NU Write Lines"
{
    PageType = ListPart;
    SourceTable = "NB NU Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Other: Record "NB NU Other";
    begin
        Log.Add('L.OnAfterGetCurrRecord:' + Format(Rec."Line No."));
        Other."Entry No." := Other.Count() + 1;
        Other.Insert();
    end;

    var
        Log: Codeunit "NB NU Log";
}

page 79713 "NB NU Write Part ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Write Lines") { ApplicationArea = All; }
        }
    }
}

// A row New() started after OpenView on an empty host table, then Editable() of the part (review round 3 H1; corpus PR 2062 round 8 RouteCall_ListPlus_OpenView_Empty_New_PartEditable).
codeunit 79714 "NB NUT OpenViewEmptyNewEdit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenViewEmptyNew_PartEditable()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenView();
        P.New();
        Log.Take();
        P.Lines.Editable();
        Lib.CheckNotInserted();
        P.Close();
        Lib.CheckNotInserted();
    end;
}

// An Error() of a table extension's OnBeforeInsert on the host table at Visible() of the part (review round 3 H2): not measured; the same Card shape as SubscriberErrorVisible.
codeunit 79715 "NB NUT ExtTriggerError"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure ExtTriggerError_PartVisible()
    var
        P: TestPage "NB NU Ext Card";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        if not P.Lines.Visible() then
            Error('Visible() answered false');
        Lib.CheckLog('[X.OnBeforeInsert;]');
        P.Close();
        Lib.CheckLog('[]');
    end;
}

// A key typed after Visible() inserted the host with its blank key: not kept (corpus PR 2048 NewHostUnlinkedPart_ListPlus_PartVisible_ThenKeyTyped; review round 3 H3).
codeunit 79716 "NB NUT BlankKeyThenKey"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure BlankKey_ThenKeyTyped()
    var
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P."No.".SetValue('A1');
        Lib.CheckLog('[]');
        Lib.CheckHostKeys('1|');
        if P."No.".Value() <> '' then
            Error('shown key: %1', P."No.".Value());
        P.Close();
        Lib.CheckLog('[]');
        Lib.CheckHostKeys('1|');
    end;
}

// The host table's OnInsert assigns the key, then a key typed after Visible() (review round 3 H3; corpus PR 2062 round 8 KeyAssigned_ListPlus_PartVisible_ThenKeyTyped).
codeunit 79717 "NB NUT KeyAssignedThenKey"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure KeyAssigned_ThenKeyTyped()
    var
        P: TestPage "NB NU Key ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckKeyHost('1|K1');
        P."No.".SetValue('A1');
        Lib.CheckLog('[]');
        Lib.CheckKeyHost('1|K1');
        if P."No.".Value() <> 'K1' then
            Error('shown key: %1', P."No.".Value());
        P.Close();
        Lib.CheckLog('[]');
        Lib.CheckKeyHost('1|K1');
    end;
}

// The host's OnInsert gives the called part a row while a second part shows another table (review round 3 H4): not measured.
codeunit 79718 "NB NUT SeedCalledTwoParts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure SeedCalledTwoParts_PartVisible()
    var
        P: TestPage "NB NU Seed Two Parts LP";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        if P.Lines.Note.Value() <> 'S' then
            Error('called part note: %1', P.Lines.Note.Value());
        P.Close();
    end;
}

// The host's OnInsert gives only the other part a row (review round 3 H4): not measured.
codeunit 79719 "NB NUT SeedSibling"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure SeedSibling_PartVisible()
    var
        P: TestPage "NB NU Sib Seed ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:;]');
        if P.SibLines.Note.Value() <> 'S' then
            Error('other part note: %1', P.SibLines.Note.Value());
        P.Close();
    end;
}

// The host page's OnInsertRecord writes a row of another table (review round 3 H5): not measured; the logging body is HostWithTrigger.
codeunit 79720 "NB NUT PageWritesOther"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure PageWritesOther_PartVisible()
    var
        P: TestPage "NB NU Write ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[P.OnInsertRecord:;H.OnInsert:;]');
        Lib.CheckHosts(1);
        Lib.CheckOther(1);
        P.Close();
    end;
}

// The part's OnAfterGetCurrRecord writes a row of another table, then Last() of the part (review round 3 H5): not measured; the logging body is PartWithTrigger.
codeunit 79721 "NB NUT PartLastWrites"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure PartLastWrites_PartLast()
    var
        P: TestPage "NB NU Write Part ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Last();
        Lib.CheckHosts(1);
        P.Close();
    end;
}

// Last() of the part as the first call on a row New() started (review round 3 H6; corpus PR 2062 round 8 RouteCall_ListPlus_*_PartLast).
codeunit 79722 "NB NUT RouteLast"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenNewNew_PartLast()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Last();
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckRouteHosts(1);
        P.Close();
    end;

    [Test]
    procedure OpenEditNew_PartLast()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        Lib.AddRouteHost();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Last();
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckRouteHosts(2);
        P.Close();
    end;

    [Test]
    procedure OpenEditEmptyNew_PartLast()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Last();
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckRouteHosts(1);
        P.Close();
    end;
}

// Value() of a column as the first call on a row New() started (review round 3 H6; corpus PR 2062 round 8 RouteCall_ListPlus_*_ColumnValue).
codeunit 79723 "NB NUT RouteColumnValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenNewNew_ColumnValue()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Note.Value();
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckRouteHosts(1);
        P.Close();
    end;

    [Test]
    procedure OpenEditNew_ColumnValue()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        Lib.AddRouteHost();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Note.Value();
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckRouteHosts(2);
        P.Close();
    end;

    [Test]
    procedure OpenEditEmptyNew_ColumnValue()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Note.Value();
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckRouteHosts(1);
        P.Close();
    end;
}

// Visible() of the part on a row New() started after OpenEdit, on a host with a page trigger (review round 3 H6): the routes are measured on plain pages only.
codeunit 79724 "NB NUT OpenEditNewTraced"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenEditNewTraced_PartVisible()
    var
        P: TestPage "NB NU Trigger ListPlus";
    begin
        Lib.Initialize();
        Lib.AddHost();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:;]');
        Lib.CheckHosts(2);
        P.Close();
    end;
}

// The host table's OnInsert assigns the key K1, then an OnAfterInsertEvent subscriber clears the key in the page's Rec after
// the store took K1 (review round 4 H2): the shown key is no longer the stored one. Not measured.
table 79725 "NB NU Clear Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No.");
        if "No." = '' then
            "No." := 'K1';
    end;
}

codeunit 79726 "NB NU Clear Host Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB NU Clear Host", 'OnAfterInsertEvent', '', false, false)]
    local procedure ClearKey(var Rec: Record "NB NU Clear Host"; RunTrigger: Boolean)
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('S.OnAfterInsertEvent:' + Rec."No.");
        Rec."No." := '';
    end;
}

page 79727 "NB NU Clear ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Clear Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

codeunit 79728 "NB NUT KeyClearedAfterInsert"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure KeyCleared_ThenKeyTyped()
    var
        P: TestPage "NB NU Clear ListPlus";
        Host: Record "NB NU Clear Host";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:;S.OnAfterInsertEvent:K1;]');
        if not Host.Get('K1') then
            Error('no stored host K1');
        P."No.".SetValue('A1');
        if Host.Count() <> 1 then
            Error('host rows after the typed key: %1', Host.Count());
        P.Close();
    end;
}

// The same line insert as "NB NU Seed Host"'s OnInsert, from an OnBeforeInsertEvent subscriber of the host table instead
// (review round 4 H3): only the seed from the table's OnInsert is measured.
table 79729 "NB NU Sub Seed Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No.");
    end;
}

codeunit 79730 "NB NU Sub Seed Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB NU Sub Seed Host", 'OnBeforeInsertEvent', '', false, false)]
    local procedure Seed(var Rec: Record "NB NU Sub Seed Host"; RunTrigger: Boolean)
    var
        Log: Codeunit "NB NU Log";
        Line: Record "NB NU Line";
    begin
        Log.Add('S.OnBeforeInsertEvent');
        Line."Line No." := 10000;
        Line.Note := 'S';
        Line.Insert();
    end;
}

page 79731 "NB NU Sub Seed ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Sub Seed Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

codeunit 79732 "NB NUT SubscriberSeed"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure SubscriberSeed_PartVisible()
    var
        P: TestPage "NB NU Sub Seed ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckLog('[S.OnBeforeInsertEvent;H.OnInsert:;]');
        if P.Lines.Note.Value() <> 'S' then
            Error('part note after Visible(): %1', P.Lines.Note.Value());
        P.Close();
    end;
}

// The table's OnInsert seeds the part's line on a row New() started (review round 4 H4): the seed is measured on the row
// OpenNew opened alone (corpus PR 2062 Seed_*), the routes with a host-only insert (Route_*).
codeunit 79733 "NB NUT SeedNewRoute"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenNewNew_Seed_PartVisible()
    var
        P: TestPage "NB NU Seed ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        if P.Lines.Note.Value() <> 'S' then
            Error('part note after Visible(): %1', P.Lines.Note.Value());
        P.Close();
    end;

    [Test]
    procedure OpenEditNew_Seed_PartVisible()
    var
        P: TestPage "NB NU Seed ListPlus";
        SeedHost: Record "NB NU Seed Host";
    begin
        Lib.Initialize();
        SeedHost."No." := 'H1';
        SeedHost.Insert(false);
        P.OpenEdit();
        P.New();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        if P.Lines.Note.Value() <> 'S' then
            Error('part note after Visible(): %1', P.Lines.Note.Value());
        P.Close();
    end;

    [Test]
    procedure OpenEditEmptyNew_Seed_PartVisible()
    var
        P: TestPage "NB NU Seed ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        if P.Lines.Note.Value() <> 'S' then
            Error('part note after Visible(): %1', P.Lines.Note.Value());
        P.Close();
    end;
}

// A key or a name typed after the first Visible() of the part stored a row New() started (review round 5 H1): what a typed
// edit does on that stored row is measured on the row OpenNew opened alone (corpus PR 2048 _ThenKeyTyped, corpus PR 2062
// KeyAssigned_*); the New() routes are measured up to Close (Route_*).
codeunit 79734 "NB NUT NewRowThenTyped"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenEditNew_ThenKeyTyped()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        Lib.AddRouteHost();
        P.OpenEdit();
        P.New();
        P.Lines.Visible();
        Lib.CheckRouteHosts(2);
        P."No.".SetValue('A1');
        Lib.CheckRouteHosts(2);
        P.Close();
    end;

    [Test]
    procedure OpenNewNew_ThenNameTyped()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        P.Lines.Visible();
        Lib.CheckRouteHosts(1);
        P.Name.SetValue('N1');
        P.Close();
        Lib.CheckRouteHosts(1);
    end;

    [Test]
    procedure OpenEditEmptyNew_ThenKeyTyped()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        P.Lines.Visible();
        Lib.CheckRouteHosts(1);
        P."No.".SetValue('A1');
        Lib.CheckRouteHosts(1);
        P.Close();
    end;
}

// The host table's OnInsert raises on a row New() started (review round 5): the swallow is measured at Visible() of the
// part on the row OpenNew opened alone (corpus PR 2062 Error_*).
codeunit 79735 "NB NUT NewRowError"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenNewNew_Error_PartVisible()
    var
        P: TestPage "NB NU Error ListPlus";
        ErrorHost: Record "NB NU Error Host";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        if not ErrorHost.IsEmpty() then
            Error('error host rows: %1', ErrorHost.Count());
        P.Close();
    end;
}

// A static Caption() read after the first Visible() of the part stored a row New() started (review round 6 H2): it reads
// metadata alone, so it goes on as on main; the log and the rows are those of the Route_* cells that go straight to Close.
codeunit 79736 "NB NUT NewRowCaption"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenNewNew_Caption()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        P.Lines.Visible();
        if P.Name.Caption() = '' then
            Error('empty caption');
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckRouteHosts(1);
        P.Close();
        Lib.CheckLog('[]');
        Lib.CheckRouteHosts(1);
    end;

    [Test]
    procedure OpenEditNew_Caption()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        Lib.AddRouteHost();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Visible();
        if P.Name.Caption() = '' then
            Error('empty caption');
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckRouteHosts(2);
        P.Close();
        Lib.CheckLog('[]');
        Lib.CheckRouteHosts(2);
    end;

    [Test]
    procedure OpenEditEmptyNew_Caption()
    var
        P: TestPage "NB NU Route ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        P.Lines.Visible();
        if P.Name.Caption() = '' then
            Error('empty caption');
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckRouteHosts(1);
        P.Close();
        Lib.CheckLog('[]');
        Lib.CheckRouteHosts(1);
    end;
}

// The host table's OnInsert assigns the key K1 on a row New() started (review round 6 H3): the New() routes are measured
// with a blank key (corpus PR 2062 Route_*), the assigned key on the row OpenNew opened alone (KeyAssigned_*).
codeunit 79737 "NB NUT NewRowKeyAssigned"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenNewNew_KeyAssigned()
    var
        P: TestPage "NB NU Key ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckKeyHost('1|K1');
        P.Close();
    end;

    [Test]
    procedure OpenEditNew_KeyAssigned()
    var
        P: TestPage "NB NU Key ListPlus";
        KeyHost: Record "NB NU Key Host";
    begin
        Lib.Initialize();
        KeyHost."No." := 'H1';
        KeyHost.Insert(false);
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckKeyHost('2|H1|K1');
        P.Close();
    end;

    [Test]
    procedure OpenEditEmptyNew_KeyAssigned()
    var
        P: TestPage "NB NU Key ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        Lib.CheckKeyHost('1|K1');
        P.Close();
    end;
}

// Review round 4 of PR 10508 (H2): the served New() routes above run on "NB NU Route Host", the shape of corpus PR 2062's
// "LT NHR Host" (an OnInsert and an OnModify that log the key and the name), the one host table those routes measure.

table 79738 "NB NU Route Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name);
    end;
}

page 79739 "NB NU Route ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Route Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

// H2: one fact of the host table changed at a time; BC's insert of these rows is not measured. Main inserts nothing, the head
// refuses at the call.

table 79740 "NB NU Named Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name);
        Name := 'N1';
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name);
    end;
}

page 79740 "NB NU Named ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Named Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

table 79741 "NB NU Init Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; InitValue = 'I1'; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name);
    end;
}

page 79741 "NB NU Init ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Init Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

table 79742 "NB NU Int Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + Format("No.") + '/' + Name);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnModify:' + Format("No.") + '/' + Name);
    end;
}

page 79742 "NB NU Int ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Int Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

table 79743 "NB NU Pair Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; "Sub No."; Code[20]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.", "Sub No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name);
    end;
}

page 79743 "NB NU Pair ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Pair Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

table 79744 "NB NU Auto Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Entry; Integer) { DataClassification = SystemMetadata; AutoIncrement = true; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name);
    end;
}

page 79744 "NB NU Auto ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Auto Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

codeunit 79745 "NB NUT NewRowHostTables"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenNewNew_InsertSetsName()
    var
        P: TestPage "NB NU Named ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditNew_InsertSetsName()
    var
        P: TestPage "NB NU Named ListPlus";
        Host: Record "NB NU Named Host";
    begin
        Lib.Initialize();
        Host."No." := 'H1';
        Host.Insert();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditEmptyNew_InsertSetsName()
    var
        P: TestPage "NB NU Named ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenNew_InsertSetsName()
    var
        P: TestPage "NB NU Named ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenNewNew_NameInitValue()
    var
        P: TestPage "NB NU Init ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenNewNew_IntegerKey()
    var
        P: TestPage "NB NU Int ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenNewNew_PairKey()
    var
        P: TestPage "NB NU Pair ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenNewNew_AutoIncrement()
    var
        P: TestPage "NB NU Auto ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;
}

// H3: a column of the part with a property other than ApplicationArea; whether the first call inserts is not measured. Main
// inserts nothing, the head refuses at the call.

page 79746 "NB NU RO Lines"
{
    PageType = ListPart;
    SourceTable = "NB NU Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; Editable = false; }
            }
        }
    }
}

page 79747 "NB NU RO Rows Lines"
{
    PageType = ListPart;
    SourceTable = "NB NU Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = false;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 79748 "NB NU Hidden Lines"
{
    PageType = ListPart;
    SourceTable = "NB NU Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; Visible = false; }
            }
        }
    }
}

page 79750 "NB NU RO ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Route Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU RO Lines") { ApplicationArea = All; }
        }
    }
}

page 79751 "NB NU RO Rows ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Route Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU RO Rows Lines") { ApplicationArea = All; }
        }
    }
}

page 79752 "NB NU HiddenCol ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Route Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Hidden Lines") { ApplicationArea = All; }
        }
    }
}

codeunit 79749 "NB NUT NewRowColumnProps"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenNewNew_ReadOnlyColumn_Editable()
    var
        P: TestPage "NB NU RO ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Note.Editable();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenNewNew_ReadOnlyRepeater_Editable()
    var
        P: TestPage "NB NU RO Rows ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Note.Editable();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenNewNew_HiddenColumn_Visible()
    var
        P: TestPage "NB NU HiddenCol ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Note.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditNew_ReadOnlyColumn_Editable()
    var
        P: TestPage "NB NU RO ListPlus";
    begin
        Lib.Initialize();
        Lib.AddRouteHost();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Note.Editable();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditNew_ReadOnlyRepeater_Editable()
    var
        P: TestPage "NB NU RO Rows ListPlus";
    begin
        Lib.Initialize();
        Lib.AddRouteHost();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Note.Editable();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditNew_HiddenColumn_Visible()
    var
        P: TestPage "NB NU HiddenCol ListPlus";
    begin
        Lib.Initialize();
        Lib.AddRouteHost();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Note.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditEmptyNew_ReadOnlyColumn_Editable()
    var
        P: TestPage "NB NU RO ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Note.Editable();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditEmptyNew_ReadOnlyRepeater_Editable()
    var
        P: TestPage "NB NU RO Rows ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Note.Editable();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditEmptyNew_HiddenColumn_Visible()
    var
        P: TestPage "NB NU HiddenCol ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Note.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;
}

// H1: a literal own-area CaptionClass on a field; its Caption() raises OnResolveCaptionClass, whose subscribers can read the
// row the call stored (this app declares none: a subscriber needs the System Application, and the head refuses the read
// before any is raised). On a part column after the store, and on a host field (the host table is not a measured one).
table 79753 "NB NU Cap Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(2; Note; Text[30]) { DataClassification = SystemMetadata; CaptionClass = 'NB10488,Note'; }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

page 79753 "NB NU Cap Lines"
{
    PageType = ListPart;
    SourceTable = "NB NU Cap Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 79754 "NB NU Cap ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Route Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Cap Lines") { ApplicationArea = All; }
        }
    }
}

table 79756 "NB NU Cap Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; CaptionClass = 'NB10488,Name'; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnInsert:' + "No." + '/' + Name);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB NU Log";
    begin
        Log.Add('H.OnModify:' + "No." + '/' + Name);
    end;
}

page 79756 "NB NU Cap Host ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Cap Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

codeunit 79757 "NB NUT NewRowLiteralCaption"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenNewNew_PartColumnLiteralCaption()
    var
        P: TestPage "NB NU Cap ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        if P.Lines.Note.Caption() = '' then
            Error('empty caption');
        Lib.CheckLog('[]');
        P.Close();
    end;

    [Test]
    procedure OpenEditNew_PartColumnLiteralCaption()
    var
        P: TestPage "NB NU Cap ListPlus";
    begin
        Lib.Initialize();
        Lib.AddRouteHost();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        if P.Lines.Note.Caption() = '' then
            Error('empty caption');
        Lib.CheckLog('[]');
        P.Close();
    end;

    [Test]
    procedure OpenEditEmptyNew_PartColumnLiteralCaption()
    var
        P: TestPage "NB NU Cap ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        if P.Lines.Note.Caption() = '' then
            Error('empty caption');
        Lib.CheckLog('[]');
        P.Close();
    end;

    [Test]
    procedure OpenNewNew_HostFieldLiteralCaption()
    var
        P: TestPage "NB NU Cap Host ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckLog('[H.OnInsert:/;]');
        if P.Name.Caption() = '' then
            Error('empty caption');
        Lib.CheckLog('[]');
        P.Close();
    end;
}

// The field-linked parts above show "NB NU Linked Line", the shape "NB NU Line" had before review round 8 made it the
// probes' line table ("LT NHR Line": "Line No." and Note, keyed by "Line No.").

table 79769 "NB NU Linked Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Host No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(3; Note; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "Host No.", "Line No.") { Clustered = true; }
    }
}

page 79769 "NB NU Linked Lines"
{
    PageType = ListPart;
    SourceTable = "NB NU Linked Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

// Review round 5 of PR 10508 (H1): one fact of the part's table changed at a time (Editable = false on the field behind a
// column, an InitValue, a FlowField column). Main inserts nothing, the head refuses at the call.

table 79758 "NB NU RO Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(2; Note; Text[30]) { DataClassification = SystemMetadata; Editable = false; }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

table 79759 "NB NU Init Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(2; Note; Text[30]) { DataClassification = SystemMetadata; InitValue = 'I'; }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

table 79760 "NB NU Flow Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(2; Note; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Hosts; Integer) { FieldClass = FlowField; CalcFormula = count("NB NU Route Host"); }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

page 79758 "NB NU RO Field Lines"
{
    PageType = ListPart;
    SourceTable = "NB NU RO Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 79759 "NB NU Init Lines"
{
    PageType = ListPart;
    SourceTable = "NB NU Init Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 79760 "NB NU Flow Lines"
{
    PageType = ListPart;
    SourceTable = "NB NU Flow Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field(Hosts; Rec.Hosts) { ApplicationArea = All; }
            }
        }
    }
}

page 79761 "NB NU RO Field ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Route Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU RO Field Lines") { ApplicationArea = All; }
        }
    }
}

page 79762 "NB NU Init Lines ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Route Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Init Lines") { ApplicationArea = All; }
        }
    }
}

page 79763 "NB NU Flow ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Route Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Flow Lines") { ApplicationArea = All; }
        }
    }
}

codeunit 79764 "NB NUT PartTableFacts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure OpenNew_ReadOnlyField_Editable()
    var
        P: TestPage "NB NU RO Field ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Note.Editable();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenNew_InitValueField_Value()
    var
        P: TestPage "NB NU Init Lines ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Note.Value();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenNew_FlowFieldColumn_Value()
    var
        P: TestPage "NB NU Flow ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Hosts.Value();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenNewNew_ReadOnlyField_Editable()
    var
        P: TestPage "NB NU RO Field ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Note.Editable();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenNewNew_InitValueField_Value()
    var
        P: TestPage "NB NU Init Lines ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Note.Value();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenNewNew_FlowFieldColumn_Value()
    var
        P: TestPage "NB NU Flow ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Hosts.Value();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditNew_ReadOnlyField_Editable()
    var
        P: TestPage "NB NU RO Field ListPlus";
    begin
        Lib.Initialize();
        Lib.AddRouteHost();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Note.Editable();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditNew_InitValueField_Value()
    var
        P: TestPage "NB NU Init Lines ListPlus";
    begin
        Lib.Initialize();
        Lib.AddRouteHost();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Note.Value();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditNew_FlowFieldColumn_Value()
    var
        P: TestPage "NB NU Flow ListPlus";
    begin
        Lib.Initialize();
        Lib.AddRouteHost();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Hosts.Value();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditEmptyNew_ReadOnlyField_Editable()
    var
        P: TestPage "NB NU RO Field ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Note.Editable();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditEmptyNew_InitValueField_Value()
    var
        P: TestPage "NB NU Init Lines ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Note.Value();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;

    [Test]
    procedure OpenEditEmptyNew_FlowFieldColumn_Value()
    var
        P: TestPage "NB NU Flow ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Hosts.Value();
        Lib.CheckLog('[H.OnInsert:/;]');
        P.Close();
    end;
}

// Review round 5 of PR 10508 (H2): a second part without a link next to the plain one (TwoParts_ListPlus_PartVisible), with
// a control property on its column or repeater. Main inserts nothing, the head refuses at Visible() of the first part.

page 79765 "NB NU Two RO ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Lines2; "NB NU RO Lines") { ApplicationArea = All; }
        }
    }
}

page 79766 "NB NU Two Hidden ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Lines2; "NB NU Hidden Lines") { ApplicationArea = All; }
        }
    }
}

page 79767 "NB NU Two RO Rows ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Lines2; "NB NU RO Rows Lines") { ApplicationArea = All; }
        }
    }
}

codeunit 79768 "NB NUT TwoPartsProps"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";
        Log: Codeunit "NB NU Log";

    [Test]
    procedure SecondPartReadOnlyColumn_PartVisible()
    var
        P: TestPage "NB NU Two RO ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;

    [Test]
    procedure SecondPartHiddenColumn_PartVisible()
    var
        P: TestPage "NB NU Two Hidden ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;

    [Test]
    procedure SecondPartReadOnlyRepeater_PartVisible()
    var
        P: TestPage "NB NU Two RO Rows ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// Review round 6 of PR 10508 (Codex round 6 H1): a CardPart without a SourceTable, which has no Rec. No probe measures it;
// main inserts nothing and answers the call, the head refuses (the round 8 head read the part's Rec and panicked).
page 79770 "NB NU NoSource Part"
{
    PageType = CardPart;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Info; InfoText) { ApplicationArea = All; }
        }
    }

    var
        InfoText: Text[30];
}

page 79771 "NB NU NoSource Card"
{
    PageType = Card;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU NoSource Part") { ApplicationArea = All; }
        }
    }
}

page 79772 "NB NU NoSource FactBox Card"
{
    PageType = Card;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB NU NoSource Part") { ApplicationArea = All; }
        }
    }
}

page 79773 "NB NU NoSource Route ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Route Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU NoSource Part") { ApplicationArea = All; }
        }
    }
}

codeunit 79774 "NB NUT NoSourcePart"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";

    [Test]
    procedure Card_NoSourcePart_PartVisible()
    var
        P: TestPage "NB NU NoSource Card";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckHosts(0);
        P.Close();
    end;

    [Test]
    procedure Card_NoSourcePart_ControlValue()
    var
        P: TestPage "NB NU NoSource Card";
    begin
        Lib.Initialize();
        P.OpenNew();
        if P.Lines.Info.Value() <> '' then
            Error('info: %1', P.Lines.Info.Value());
        Lib.CheckHosts(0);
        P.Close();
    end;

    [Test]
    procedure CardFactBox_NoSourcePart_PartVisible()
    var
        P: TestPage "NB NU NoSource FactBox Card";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckHosts(0);
        P.Close();
    end;

    [Test]
    procedure OpenEditNew_NoSourcePart_PartVisible()
    var
        P: TestPage "NB NU NoSource Route ListPlus";
    begin
        Lib.Initialize();
        Lib.AddRouteHost();
        P.OpenEdit();
        P.New();
        P.Lines.Visible();
        Lib.CheckRouteHosts(1);
        P.Close();
    end;
}

page 79775 "NB NU NoSource Empty Part"
{
    PageType = ListPart;
    UsageCategory = None;
}

page 79776 "NB NU NoSource Two ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Empty; "NB NU NoSource Empty Part") { ApplicationArea = All; }
        }
    }
}

// Review round 10 (Codex round 7): the line part next to a part page without a SourceTable (H1, corpus PR 2162
// TwoParts_Empty_ListPlus_LinesFirst_PartVisible: the line part's Visible() inserts the host, the other part's then
// nothing), and the first calls on a part page without a SourceTable that corpus PR 2162 does not measure (its cells
// measure Visible() of the part and Value() of a field).
codeunit 79777 "NB NUT NoSourceTwoParts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";

    [Test]
    procedure TwoParts_EmptySibling_LinesVisible()
    var
        P: TestPage "NB NU NoSource Two ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Empty.Visible();
        Lib.CheckLog('[]');
        Lib.CheckHosts(1);
        P.Close();
    end;

    [Test]
    procedure Card_NoSourcePart_PartEditable()
    var
        P: TestPage "NB NU NoSource Card";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Editable();
        Lib.CheckHosts(0);
        P.Close();
    end;

    [Test]
    procedure Card_NoSourcePart_ControlVisible()
    var
        P: TestPage "NB NU NoSource Card";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Info.Visible();
        Lib.CheckHosts(0);
        P.Close();
    end;
}

page 79778 "NB NU NoSource Decimal Part"
{
    PageType = CardPart;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Amount; AmountValue) { ApplicationArea = All; }
        }
    }

    var
        AmountValue: Decimal;
}

page 79779 "NB NU NoSource Dec ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Amount; "NB NU NoSource Decimal Part") { ApplicationArea = All; }
        }
    }
}

page 79780 "NB NU NoSource FB ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Info; "NB NU NoSource Part") { ApplicationArea = All; }
        }
    }
}

// The line part's first Visible() next to a part without a SourceTable: a CardPart whose field is a Decimal page variable,
// and the CardPart in the FactBoxes. BC inserts the host (corpus PR 2162 Multi_LinesDecimal_Lines_Rest,
// Multi_LinesFB_Lines_Rest: `[H.OnInsert:/;]`).
codeunit 79781 "NB NUT NoSourceSiblingEdges"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";

    [Test]
    procedure DecimalSibling_LinesVisible()
    var
        P: TestPage "NB NU NoSource Dec ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;

    [Test]
    procedure FactBoxSibling_LinesVisible()
    var
        P: TestPage "NB NU NoSource FB ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

page 79782 "NB NU NoSource Four ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Info1; "NB NU NoSource Part") { ApplicationArea = All; }
            part(Info2; "NB NU NoSource Part") { ApplicationArea = All; }
            part(Info3; "NB NU NoSource Part") { ApplicationArea = All; }
            part(Info4; "NB NU NoSource Part") { ApplicationArea = All; }
        }
    }
}

page 79783 "NB NU NoSource Mix ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Lines2; "NB NU Lines") { ApplicationArea = All; }
            part(Info; "NB NU NoSource Part") { ApplicationArea = All; }
        }
    }
}

page 79784 "NB NU NoSource Eleven Part"
{
    PageType = CardPart;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Note1; Value1) { ApplicationArea = All; }
            field(Note2; Value2) { ApplicationArea = All; }
            field(Note3; Value3) { ApplicationArea = All; }
            field(Note4; Value4) { ApplicationArea = All; }
            field(Note5; Value5) { ApplicationArea = All; }
            field(Note6; Value6) { ApplicationArea = All; }
            field(Note7; Value7) { ApplicationArea = All; }
            field(Note8; Value8) { ApplicationArea = All; }
            field(Note9; Value9) { ApplicationArea = All; }
            field(Note10; Value10) { ApplicationArea = All; }
            field(Note11; Value11) { ApplicationArea = All; }
        }
    }

    var
        Value1: Text[30];
        Value2: Text[30];
        Value3: Text[30];
        Value4: Text[30];
        Value5: Text[30];
        Value6: Text[30];
        Value7: Text[30];
        Value8: Text[30];
        Value9: Text[30];
        Value10: Text[30];
        Value11: Text[30];
}

page 79785 "NB NU NoSource Eleven ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Eleven; "NB NU NoSource Eleven Part") { ApplicationArea = All; }
        }
    }
}

// The line part's first Visible() beside four parts without a SourceTable, beside a second line part and one of them, and
// beside a CardPart with eleven fields. BC inserts the host (corpus PR 2162 Multi_LinesFour_Lines_Rest,
// Multi_LinesMix_Lines_Rest, Multi_LinesEleven_Lines_Rest: `[H.OnInsert:/;]`).
codeunit 79786 "NB NUT NoSourceSiblingBounds"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";

    [Test]
    procedure FourSiblings_LinesVisible()
    var
        P: TestPage "NB NU NoSource Four ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;

    [Test]
    procedure MixedSiblings_LinesVisible()
    var
        P: TestPage "NB NU NoSource Mix ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;

    [Test]
    procedure ElevenFieldSibling_LinesVisible()
    var
        P: TestPage "NB NU NoSource Eleven ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

page 79787 "NB NU NoSource Ten Mixed Part"
{
    PageType = CardPart;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Note1; Value1) { ApplicationArea = All; }
            field(Note2; Value2) { ApplicationArea = All; }
            field(Note3; Value3) { ApplicationArea = All; }
            field(Note4; Value4) { ApplicationArea = All; }
            field(Qty1; Qty1) { ApplicationArea = All; }
            field(Qty2; Qty2) { ApplicationArea = All; }
            field(Flag1; Flag1) { ApplicationArea = All; }
            field(Flag2; Flag2) { ApplicationArea = All; }
            field(Day1; Day1) { ApplicationArea = All; }
            field(Day2; Day2) { ApplicationArea = All; }
        }
    }

    var
        Value1: Text[30];
        Value2: Text[30];
        Value3: Text[30];
        Value4: Text[30];
        Qty1: Integer;
        Qty2: Integer;
        Flag1: Boolean;
        Flag2: Boolean;
        Day1: Date;
        Day2: Date;
}

page 79788 "NB NU NoSource Combo ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(TenA; "NB NU NoSource Ten Mixed Part") { ApplicationArea = All; }
            part(TenB; "NB NU NoSource Ten Mixed Part") { ApplicationArea = All; }
            part(TenC; "NB NU NoSource Ten Mixed Part") { ApplicationArea = All; }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
        }
    }
}

// Review rounds 13 and 14 (Codex rounds 10 and 11, MED 1): three CardParts of ten fields each that mix all four measured
// types, declared before the line part, read line part first and last. Corpus PR 2162 round 7 measures this shape
// (Multi_MixTenLines_Lines_Mixes, Multi_MixTenLines_Mixes_Lines).
codeunit 79789 "NB NUT NoSourceSiblingCombos"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";

    [Test]
    procedure ThreeTenFieldSiblings_LinesFirst()
    var
        P: TestPage "NB NU NoSource Combo ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.TenA.Visible();
        P.TenB.Visible();
        P.TenC.Visible();
        Lib.CheckLog('[]');
        Lib.CheckHosts(1);
        P.Close();
    end;

    [Test]
    procedure ThreeTenFieldSiblings_LinesLast()
    var
        P: TestPage "NB NU NoSource Combo ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.TenA.Visible();
        P.TenB.Visible();
        P.TenC.Visible();
        Lib.CheckHosts(0);
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

page 79790 "NB NU NoSource Option Part"
{
    PageType = CardPart;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Kind; KindValue) { ApplicationArea = All; }
        }
    }

    var
        KindValue: Option First,Second;
}

page 79791 "NB NU NoSource Bare Part"
{
    PageType = CardPart;
    UsageCategory = None;
}

page 79792 "NB NU NoSource Trigger Part"
{
    PageType = CardPart;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Info; InfoText) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        InfoText := '';
    end;

    var
        InfoText: Text[30];
}

page 79793 "NB NU NoSource Field ListPart"
{
    PageType = ListPart;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Info; InfoText) { ApplicationArea = All; }
        }
    }

    var
        InfoText: Text[30];
}

page 79794 "NB NU NoSource Opt ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Other; "NB NU NoSource Option Part") { ApplicationArea = All; }
        }
    }
}

page 79795 "NB NU NoSource Bare ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Other; "NB NU NoSource Bare Part") { ApplicationArea = All; }
        }
    }
}

page 79796 "NB NU NoSource Trg ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Other; "NB NU NoSource Trigger Part") { ApplicationArea = All; }
        }
    }
}

page 79797 "NB NU NoSource LPF ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB NU Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB NU Lines") { ApplicationArea = All; }
            part(Other; "NB NU NoSource Field ListPart") { ApplicationArea = All; }
        }
    }
}

// The line part's first Visible() beside a part without a SourceTable of a kind corpus PR 2162 does not measure: a
// CardPart with an Option field, a CardPart with no field, a CardPart with a page trigger, a ListPart with a field. The call
// refuses. Each test expects the insert BC shows beside every measured kind (NewHostNoSourcePartSiblings.al Multi_*), the
// same expectation as the other refused neighbors; no cell measures these kinds.
codeunit 79798 "NB NUT NoSourceSiblingKinds"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB NU Library";

    [Test]
    procedure OptionSibling_LinesVisible()
    var
        P: TestPage "NB NU NoSource Opt ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;

    [Test]
    procedure NoFieldSibling_LinesVisible()
    var
        P: TestPage "NB NU NoSource Bare ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;

    [Test]
    procedure TriggerSibling_LinesVisible()
    var
        P: TestPage "NB NU NoSource Trg ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;

    [Test]
    procedure ListPartFieldSibling_LinesVisible()
    var
        P: TestPage "NB NU NoSource LPF ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}
