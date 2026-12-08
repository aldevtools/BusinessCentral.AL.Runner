// Neighbors of al-runner issue 10488: the first call on a part without a link on a TestPage's new host (OpenNew). Corpus PR
// 2042 (pages/parts/NewHostUnlinkedPartRead.al) and corpus PR 2048 (NewHostUnlinkedPartShapes.al) measure that BC inserts the
// host at Visible(), Editable(), First() and Last() of the part and at Visible(), Editable() and Value() of a column, on a
// ListPlus, a Card and a Document host whose pages have no code and whose part is a plain ListPart in the content area; for
// Visible() of the part also with page triggers that log (ListPlus, Document), a CardPart (Card), a SubPageView (ListPlus),
// and no insert for a part in the FactBoxes (Card). Each test below changes one fact the rule reads, or makes a call it does
// not serve. Every test asserts the measured result (the host table's OnInsert ran, 1 host row right after the call; no row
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
        field(1; "Host No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(3; Note; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "Host No.", "Line No.") { Clustered = true; }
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
        Log.Add('L.OnAfterGetRecord');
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
            part(Lines; "NB NU Lines")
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
        Line: Record "NB NU Line";
    begin
        Host.DeleteAll();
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

// A host with two parts without a link.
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

// Last() of the part: a first call the probes do not measure, kept as on main (no insert).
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

// Editable() of a column: a first call the probes do not measure, kept as on main (no insert).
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

// A host with OnModifyRecord, a page trigger outside the traced ones.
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

// OpenEdit on a stored host, then New(): a new row OpenNew did not start.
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
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        Lib.AddHost();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// OpenNew, then New(): a new row OpenNew did not start.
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
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenNew();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}

// OpenEdit on an empty host table, then New().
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
        P: TestPage "NB NU ListPlus";
    begin
        Lib.Initialize();
        P.OpenEdit();
        P.New();
        Log.Take();
        P.Lines.Visible();
        Lib.CheckInserted();
        P.Close();
    end;
}
