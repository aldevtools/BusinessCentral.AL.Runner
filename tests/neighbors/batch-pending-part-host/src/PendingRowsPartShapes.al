// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-testing-pages
// Scope: in-scope
// Fixtures used: none
// local object: the host pages (their type, their parts, the properties of the part Notes), the part pages and the tables below are
//   under test (log codeunit 62505, tables 62506-62509, pages 62568-62582, 62589, 62592, test codeunit 62506).
// Probe: the same question as PendingRowsAtPartCall.al (which test call on a page part stores what is pending on the page) for the
//   shapes that file does not have:
//   Shape_<host>_*: the part Notes has a SubPageView with where() (View) or sorting() (Sorted), a link to a constant and a field
//     (Const) or to a constant only (ConstOnly), a filter() link (Filter), a Provider (Provider), a Provider and a place in the
//     FactBoxes (FbxProvider), a temporary source table (Temp), or a field() link and a place in the FactBoxes (Fbx).
//   Same_*: the value typed is the stored one, typed once or changed and set back.
//   New_*: a new host row on a Card with ApplicationArea on its controls and not on the page.
//   HeldKey_*: the key typed again on a new host row that a part call stored.
//   Open_*: a TestPage that the test does not close.
//   Each cell records the log of the table triggers (H host, L line, N note, O other; .I insert, .M modify) and what the calls
//   answer at each step, and the stored rows at the end.
// Result: asserted; the values of one observe run on 28.5.
//   Shape_*: with Notes in the content area, the first call on it stores the edited or new host row and the edited row of another
//     part, and a call on another part stores the edited or new row of Notes. With Notes in the FactBoxes, a call on it leaves the
//     host row for Close and stores the edited row of another part; the edited or new row of Notes itself is not stored, neither at a
//     call on another part nor at Close, and Notes goes on showing the typed value.
//   Same_*: the stored value typed once stores nothing. A value changed and set back is stored at the part call.
//   New_*: the first SetValue inserts the row. A later call on a part modifies it; AsInteger() on a part field does so too.
//   HeldKey_*: the second key is not stored, and the parts stay on the stored key.
//   Open_*: without a part call the pending host row is stored when the TestPage goes out of scope.
// Not measured: a new note on the filter() link (Shape_Filter_NotesNewNote); what a TestPage left open stores at the end of a test.
// Order: not the order of the corpus file. The tests with no assumption row in differences.tsv stand first in the codeunit,
// so that main runs them before any test it refuses.
// BC versions: 27-29

codeunit 62505 "PPL Log"
{
    SingleInstance = true;

    var
        Txt: Text;

    procedure Add(S: Text)
    begin
        Txt += S + ';';
    end;

    procedure Take(): Text
    var
        R: Text;
    begin
        R := Txt;
        Txt := '';
        exit(R);
    end;
}

table 62506 "PPL Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Alt; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Log.Add('H.I:' + Show());
    end;

    trigger OnModify()
    begin
        Log.Add('H.M:' + Show());
    end;

    trigger OnRename()
    begin
        Log.Add('H.R:' + Show());
    end;

    procedure Show(): Text
    begin
        exit(Rec."No." + '/' + Rec.Name + '/' + Format(Rec.Qty) + '/' + Rec.Alt);
    end;

    var
        Log: Codeunit "PPL Log";
}

table 62507 "PPL Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Note; Text[30]) { }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Log.Add('L.I:' + Show());
    end;

    trigger OnModify()
    begin
        Log.Add('L.M:' + Show());
    end;

    trigger OnRename()
    begin
        Log.Add('L.R:' + Show());
    end;

    procedure Show(): Text
    begin
        exit(Rec."Doc No." + '/' + Format(Rec."Line No.") + '/' + Rec.Note);
    end;

    var
        Log: Codeunit "PPL Log";
}

table 62508 "PPL Note"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Type; Integer) { }
        field(2; "Doc No."; Code[10]) { }
        field(3; "Line No."; Integer) { }
        field(4; "No."; Integer) { }
        field(5; Note; Text[30]) { }
    }
    keys
    {
        key(PK; Type, "Doc No.", "Line No.", "No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Log.Add('N.I:' + Show());
    end;

    trigger OnModify()
    begin
        Log.Add('N.M:' + Show());
    end;

    trigger OnRename()
    begin
        Log.Add('N.R:' + Show());
    end;

    procedure Show(): Text
    begin
        exit(Format(Rec.Type) + '/' + Rec."Doc No." + '/' + Format(Rec."Line No.") + '/' + Format(Rec."No.") + '/' + Rec.Note);
    end;

    var
        Log: Codeunit "PPL Log";
}

table 62509 "PPL Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Note; Text[30]) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Log.Add('O.I:' + Show());
    end;

    trigger OnModify()
    begin
        Log.Add('O.M:' + Show());
    end;

    trigger OnRename()
    begin
        Log.Add('O.R:' + Show());
    end;

    procedure Show(): Text
    begin
        exit(Rec."Code" + '/' + Rec.Note);
    end;

    var
        Log: Codeunit "PPL Log";
}

page 62568 "PPL Lines"
{
    PageType = ListPart;
    SourceTable = "PPL Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(KeyCtl; Rec."Line No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 62569 "PPL Notes"
{
    PageType = ListPart;
    SourceTable = "PPL Note";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(KeyCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 62570 "PPL Others"
{
    PageType = ListPart;
    SourceTable = "PPL Other";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(KeyCtl; Rec."Code") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 62571 "PPL Temporary Notes"
{
    PageType = ListPart;
    SourceTable = "PPL Note";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(KeyCtl; Rec."No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Note: Record "PPL Note";
    begin
        if Note.FindSet() then
            repeat
                Rec := Note;
                Rec.Insert();
            until Note.Next() = 0;
        if Rec.FindFirst() then;
    end;
}

page 62572 "PPL Card View"
{
    PageType = Card;
    SourceTable = "PPL Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(AltCtl; Rec.Alt) { ApplicationArea = All; }
            part(Lines; "PPL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Notes; "PPL Notes")
            {
                ApplicationArea = All;
                SubPageView = where(Type = const(1));
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPL Others")
            {
                ApplicationArea = All;
            }
        }
    }
}

page 62573 "PPL Card Sorted"
{
    PageType = Card;
    SourceTable = "PPL Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(AltCtl; Rec.Alt) { ApplicationArea = All; }
            part(Lines; "PPL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Notes; "PPL Notes")
            {
                ApplicationArea = All;
                SubPageView = sorting(Type, "Doc No.", "Line No.", "No.") order(descending);
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPL Others")
            {
                ApplicationArea = All;
            }
        }
    }
}

page 62574 "PPL Card Const"
{
    PageType = Card;
    SourceTable = "PPL Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(AltCtl; Rec.Alt) { ApplicationArea = All; }
            part(Lines; "PPL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Notes; "PPL Notes")
            {
                ApplicationArea = All;
                SubPageLink = Type = const(1), "Doc No." = field("No.");
            }
            part(Others; "PPL Others")
            {
                ApplicationArea = All;
            }
        }
    }
}

page 62575 "PPL Card Const Only"
{
    PageType = Card;
    SourceTable = "PPL Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(AltCtl; Rec.Alt) { ApplicationArea = All; }
            part(Lines; "PPL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Notes; "PPL Notes")
            {
                ApplicationArea = All;
                SubPageLink = Type = const(1);
            }
            part(Others; "PPL Others")
            {
                ApplicationArea = All;
            }
        }
    }
}

page 62576 "PPL Card Filter"
{
    PageType = Card;
    SourceTable = "PPL Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(AltCtl; Rec.Alt) { ApplicationArea = All; }
            part(Lines; "PPL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Notes; "PPL Notes")
            {
                ApplicationArea = All;
                SubPageLink = Type = filter(1 | 2), "Doc No." = field("No.");
            }
            part(Others; "PPL Others")
            {
                ApplicationArea = All;
            }
        }
    }
}

page 62577 "PPL Card Provider"
{
    PageType = Card;
    SourceTable = "PPL Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(AltCtl; Rec.Alt) { ApplicationArea = All; }
            part(Lines; "PPL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Notes; "PPL Notes")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Doc No." = field("Doc No."), "Line No." = field("Line No.");
            }
            part(Others; "PPL Others")
            {
                ApplicationArea = All;
            }
        }
    }
}

page 62578 "PPL Card Fbx Provider"
{
    PageType = Card;
    SourceTable = "PPL Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(AltCtl; Rec.Alt) { ApplicationArea = All; }
            part(Lines; "PPL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPL Others")
            {
                ApplicationArea = All;
            }
        }
        area(FactBoxes)
        {
            part(Notes; "PPL Notes")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Doc No." = field("Doc No."), "Line No." = field("Line No.");
            }
        }
    }
}

page 62579 "PPL Card Temporary"
{
    PageType = Card;
    SourceTable = "PPL Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(AltCtl; Rec.Alt) { ApplicationArea = All; }
            part(Lines; "PPL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Notes; "PPL Temporary Notes")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPL Others")
            {
                ApplicationArea = All;
            }
        }
    }
}

page 62589 "PPL Card Fbx"
{
    PageType = Card;
    SourceTable = "PPL Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(AltCtl; Rec.Alt) { ApplicationArea = All; }
            part(Lines; "PPL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPL Others")
            {
                ApplicationArea = All;
            }
        }
        area(FactBoxes)
        {
            part(Notes; "PPL Notes")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }
}

page 62592 "PPL List"
{
    PageType = List;
    SourceTable = "PPL Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(AltCtl; Rec.Alt) { ApplicationArea = All; }
            part(Lines; "PPL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPL Others")
            {
                ApplicationArea = All;
            }
        }
    }
}

page 62580 "PPL Document"
{
    PageType = Document;
    SourceTable = "PPL Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(AltCtl; Rec.Alt) { ApplicationArea = All; }
            part(Lines; "PPL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPL Others")
            {
                ApplicationArea = All;
            }
        }
    }
}

page 62581 "PPL New Card"
{
    PageType = Card;
    SourceTable = "PPL Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(AltCtl; Rec.Alt) { ApplicationArea = All; }
            part(Lines; "PPL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Free; "PPL Lines")
            {
                ApplicationArea = All;
            }
        }
    }
}

codeunit 62506 "PPL Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "PPL Log";
        Seen: Text;

    [Test]
    procedure Shape_Provider_NotesEdit_Close()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        P.Close();
        Snap('close');
        Expect('typed=[] close=[N.M:1/H1/10/1/x;] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/x,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_NotesNewKey_Close()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        P.Close();
        Snap('close');
        Expect('typed=[] close=[N.I:0/H1/10/7/;] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,0/H1/10/7/,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_NotesNewNote_Close()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        P.Close();
        Snap('close');
        Expect('typed=[N.I:0/H1/10/7/;] close=[N.M:0/H1/10/7/x;] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,0/H1/10/7/x,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_NotesEdit_NotesValue()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]x| call=[] close=[N.M:1/H1/10/1/x;] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/x,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_NotesEdit_NotesNext()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.Next()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]Yes| call=[N.M:1/H1/10/1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/x,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_NewHost_NotesValue()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenNew();
        P.NoCtl.SetValue('K1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]| call=[] close=[H.I:K1//0/;] rows=H1/S1/0/,H2/S2/0/,K1//0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_NotesEdit_OthersValue()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_NotesNewKey_OthersValue()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_NotesNewNote_OthersValue()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_NotesEdit_Close()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        P.Close();
        Snap('close');
        Expect('typed=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_NotesNewKey_Close()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        P.Close();
        Snap('close');
        Expect('typed=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_NotesNewNote_Close()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        P.Close();
        Snap('close');
        Expect('typed=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_NotesEdit_NotesValue()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]x| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_NotesEdit_OthersValue_NotesValue()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('again');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[]x| again=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_NotesEdit_NotesNext()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.Next()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]Yes| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_NotesEdit_LinesValue()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]a| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_NotesNewKey_LinesValue()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]a| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Fbx_NewHost_NotesValue()
    var
        P: TestPage "PPL Card Fbx";
    begin
        Setup();
        P.OpenNew();
        P.NoCtl.SetValue('K1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]| call=[] close=[H.I:K1//0/;] rows=H1/S1/0/,H2/S2/0/,K1//0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Fbx_NotesEdit_OthersValue()
    var
        P: TestPage "PPL Card Fbx";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Fbx_NotesNewKey_OthersValue()
    var
        P: TestPage "PPL Card Fbx";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Fbx_NotesNewNote_OthersValue()
    var
        P: TestPage "PPL Card Fbx";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Fbx_NotesEdit_Close()
    var
        P: TestPage "PPL Card Fbx";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        P.Close();
        Snap('close');
        Expect('typed=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Fbx_NotesNewKey_Close()
    var
        P: TestPage "PPL Card Fbx";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        P.Close();
        Snap('close');
        Expect('typed=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Fbx_NotesNewNote_Close()
    var
        P: TestPage "PPL Card Fbx";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        P.Close();
        Snap('close');
        Expect('typed=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Fbx_NotesEdit_NotesValue()
    var
        P: TestPage "PPL Card Fbx";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]x| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Fbx_NotesEdit_OthersValue_NotesValue()
    var
        P: TestPage "PPL Card Fbx";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('again');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[]x| again=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Fbx_NotesEdit_NotesNext()
    var
        P: TestPage "PPL Card Fbx";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.Next()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]Yes| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Same_Document_Once_LinesValue()
    var
        P: TestPage "PPL Document";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('S1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]a| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Same_Document_Once_LinesVisible()
    var
        P: TestPage "PPL Document";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('S1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Visible()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]Yes| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Same_Document_Once_OthersValue()
    var
        P: TestPage "PPL Document";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('S1');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Same_Card_OthersOnce_LinesValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        P.OpenEdit();
        P.Others.NoteCtl.SetValue('o1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]a| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure New_Enabled_LinesValue()
    var
        P: TestPage "PPL New Card";
    begin
        Setup();
        P.OpenNew();
        P.New();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.QtyCtl.Enabled()) + '|';
        Snap('enabled');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[H.I://0/;]Yes| enabled=[]| call=[H.M:/N1/0/;] close=[] rows=/N1/0/,H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure New_CodeRestored_LinesValue()
    var
        P: TestPage "PPL New Card";
    begin
        Setup();
        P.OpenNew();
        P.New();
        P.AltCtl.SetValue('C1');
        Snap('alt');
        P.AltCtl.SetValue(' ');
        Snap('back');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('alt=[H.I://0/;] back=[]| call=[H.M://0/;] close=[] rows=//0/,H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure New_IntegerRestored_LinesValue()
    var
        P: TestPage "PPL New Card";
    begin
        Setup();
        P.OpenNew();
        P.New();
        P.QtyCtl.SetValue(5);
        Snap('qty');
        P.QtyCtl.SetValue(0);
        Snap('back');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('qty=[H.I://0/;] back=[]| call=[H.M://0/;] close=[] rows=//0/,H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure New_FreeAsInteger()
    var
        P: TestPage "PPL New Card";
    begin
        Setup();
        P.OpenNew();
        P.New();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Free.KeyCtl.AsInteger()) + '|';
        Snap('integer');
        P.Close();
        Snap('close');
        Expect('typed=[H.I://0/;]10| integer=[H.M:/N1/0/;] close=[] rows=/N1/0/,H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure New_FreeAsInteger_FreeValue()
    var
        P: TestPage "PPL New Card";
    begin
        Setup();
        P.OpenNew();
        P.New();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Free.KeyCtl.AsInteger()) + '|';
        Snap('integer');
        Seen += Format(P.Free.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[H.I://0/;]10| integer=[H.M:/N1/0/;]a| call=[] close=[] rows=/N1/0/,H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure New_FreeAsInteger_LinesValue()
    var
        P: TestPage "PPL New Card";
    begin
        Setup();
        P.OpenNew();
        P.New();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Free.KeyCtl.AsInteger()) + '|';
        Snap('integer');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[H.I://0/;]10| integer=[H.M:/N1/0/;]| call=[] close=[] rows=/N1/0/,H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Open_Document_Get()
    var
        Host: Record "PPL Host";
    begin
        Setup();
        LeaveDocument(false);
        Snap('left');
        Host.Get('H1');
        Seen += Host.Name + '|';
        Expect('typed=[] call=[] left=[H.M:H1/N1/0/;]N1| rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Open_Card_Get()
    var
        Host: Record "PPL Host";
    begin
        Setup();
        LeaveCard(false);
        Snap('left');
        Host.Get('H1');
        Seen += Host.Name + '|';
        Expect('typed=[] call=[] left=[H.M:H1/N1/0/;]N1| rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_View_HostEdit_NotesValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[H.M:H1/N1/0/;] close=[] rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_View_NewHost_NotesValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        P.OpenNew();
        P.NoCtl.SetValue('K1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]| call=[H.I:K1//0/;] close=[] rows=H1/S1/0/,H2/S2/0/,K1//0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_View_OthersEdit_NotesValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        P.OpenEdit();
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[O.M:O1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/x,O2/o2,');
    end;

    [Test]
    procedure Shape_View_NotesEdit_OthersValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.M:1/H1/10/1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/x,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_View_NotesNewKey_OthersValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.I:1/H1/0/7/;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/0/7/,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_View_NotesNewNote_OthersValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[N.I:1/H1/0/7/;]o1| call=[N.M:1/H1/0/7/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/0/7/x,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Sorted_HostEdit_NotesValue()
    var
        P: TestPage "PPL Card Sorted";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]m1| call=[H.M:H1/N1/0/;] close=[] rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Sorted_NewHost_NotesValue()
    var
        P: TestPage "PPL Card Sorted";
    begin
        Setup();
        P.OpenNew();
        P.NoCtl.SetValue('K1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]| call=[H.I:K1//0/;] close=[] rows=H1/S1/0/,H2/S2/0/,K1//0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Sorted_OthersEdit_NotesValue()
    var
        P: TestPage "PPL Card Sorted";
    begin
        Setup();
        P.OpenEdit();
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]m1| call=[O.M:O1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/x,O2/o2,');
    end;

    [Test]
    procedure Shape_Sorted_NotesEdit_OthersValue()
    var
        P: TestPage "PPL Card Sorted";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.M:2/H1/10/1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/x,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Sorted_NotesNewKey_OthersValue()
    var
        P: TestPage "PPL Card Sorted";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.I:0/H1/0/7/;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,0/H1/0/7/,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Sorted_NotesNewNote_OthersValue()
    var
        P: TestPage "PPL Card Sorted";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[N.I:0/H1/0/7/;]o1| call=[N.M:0/H1/0/7/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,0/H1/0/7/x,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Const_HostEdit_NotesValue()
    var
        P: TestPage "PPL Card Const";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[H.M:H1/N1/0/;] close=[] rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Const_NewHost_NotesValue()
    var
        P: TestPage "PPL Card Const";
    begin
        Setup();
        P.OpenNew();
        P.NoCtl.SetValue('K1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]| call=[H.I:K1//0/;] close=[] rows=H1/S1/0/,H2/S2/0/,K1//0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Const_OthersEdit_NotesValue()
    var
        P: TestPage "PPL Card Const";
    begin
        Setup();
        P.OpenEdit();
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[O.M:O1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/x,O2/o2,');
    end;

    [Test]
    procedure Shape_Const_NotesEdit_OthersValue()
    var
        P: TestPage "PPL Card Const";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.M:1/H1/10/1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/x,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Const_NotesNewKey_OthersValue()
    var
        P: TestPage "PPL Card Const";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.I:1/H1/0/7/;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/0/7/,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Const_NotesNewNote_OthersValue()
    var
        P: TestPage "PPL Card Const";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[N.I:1/H1/0/7/;]o1| call=[N.M:1/H1/0/7/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/0/7/x,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_ConstOnly_HostEdit_NotesValue()
    var
        P: TestPage "PPL Card Const Only";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[H.M:H1/N1/0/;] close=[] rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_ConstOnly_NewHost_NotesValue()
    var
        P: TestPage "PPL Card Const Only";
    begin
        Setup();
        P.OpenNew();
        P.NoCtl.SetValue('K1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[H.I:K1//0/;] close=[] rows=H1/S1/0/,H2/S2/0/,K1//0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_ConstOnly_OthersEdit_NotesValue()
    var
        P: TestPage "PPL Card Const Only";
    begin
        Setup();
        P.OpenEdit();
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[O.M:O1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/x,O2/o2,');
    end;

    [Test]
    procedure Shape_ConstOnly_NotesEdit_OthersValue()
    var
        P: TestPage "PPL Card Const Only";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.M:1/H1/10/1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/x,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_ConstOnly_NotesNewKey_OthersValue()
    var
        P: TestPage "PPL Card Const Only";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.I:1//0/7/;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1//0/7/,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_ConstOnly_NotesNewNote_OthersValue()
    var
        P: TestPage "PPL Card Const Only";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[N.I:1//0/7/;]o1| call=[N.M:1//0/7/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1//0/7/x,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Filter_HostEdit_NotesValue()
    var
        P: TestPage "PPL Card Filter";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[H.M:H1/N1/0/;] close=[] rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Filter_NewHost_NotesValue()
    var
        P: TestPage "PPL Card Filter";
    begin
        Setup();
        P.OpenNew();
        P.NoCtl.SetValue('K1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]| call=[H.I:K1//0/;] close=[] rows=H1/S1/0/,H2/S2/0/,K1//0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Filter_OthersEdit_NotesValue()
    var
        P: TestPage "PPL Card Filter";
    begin
        Setup();
        P.OpenEdit();
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[O.M:O1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/x,O2/o2,');
    end;

    [Test]
    procedure Shape_Filter_NotesEdit_OthersValue()
    var
        P: TestPage "PPL Card Filter";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.M:1/H1/10/1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/x,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Filter_NotesNewKey_OthersValue()
    var
        P: TestPage "PPL Card Filter";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.I:0/H1/0/7/;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,0/H1/0/7/,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_HostEdit_NotesValue()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[H.M:H1/N1/0/;] close=[] rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_NewHost_NotesValue()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenNew();
        P.NoCtl.SetValue('K1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]| call=[H.I:K1//0/;] close=[] rows=H1/S1/0/,H2/S2/0/,K1//0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_OthersEdit_NotesValue()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[O.M:O1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/x,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_NotesEdit_OthersValue()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.M:1/H1/10/1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/x,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_NotesNewKey_OthersValue()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.I:0/H1/10/7/;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,0/H1/10/7/,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_NotesNewNote_OthersValue()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[N.I:0/H1/10/7/;]o1| call=[N.M:0/H1/10/7/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,0/H1/10/7/x,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_NotesEdit_OthersValue_NotesValue()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('again');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.M:1/H1/10/1/x;]x| again=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/x,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_NotesEdit_LinesValue()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]a| call=[N.M:1/H1/10/1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/x,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_NotesNewKey_LinesValue()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]a| call=[N.I:0/H1/10/7/;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,0/H1/10/7/,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Provider_LinesEdit_NotesValue()
    var
        P: TestPage "PPL Card Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Lines.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[L.M:H1/10/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/x,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_HostEdit_NotesValue()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[] close=[H.M:H1/N1/0/;] rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_OthersEdit_NotesValue()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[O.M:O1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/x,O2/o2,');
    end;

    [Test]
    procedure Shape_FbxProvider_LinesEdit_NotesValue()
    var
        P: TestPage "PPL Card Fbx Provider";
    begin
        Setup();
        P.OpenEdit();
        P.Lines.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[L.M:H1/10/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/x,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Temp_HostEdit_NotesValue()
    var
        P: TestPage "PPL Card Temporary";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[H.M:H1/N1/0/;] close=[] rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Temp_NewHost_NotesValue()
    var
        P: TestPage "PPL Card Temporary";
    begin
        Setup();
        P.OpenNew();
        P.NoCtl.SetValue('K1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]| call=[H.I:K1//0/;] close=[] rows=H1/S1/0/,H2/S2/0/,K1//0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Temp_OthersEdit_NotesValue()
    var
        P: TestPage "PPL Card Temporary";
    begin
        Setup();
        P.OpenEdit();
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[O.M:O1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/x,O2/o2,');
    end;

    [Test]
    procedure Shape_Temp_NotesEdit_OthersValue()
    var
        P: TestPage "PPL Card Temporary";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.M:1/H1/10/1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Temp_NotesNewKey_OthersValue()
    var
        P: TestPage "PPL Card Temporary";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[N.I:0/H1/0/7/;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Temp_NotesNewNote_OthersValue()
    var
        P: TestPage "PPL Card Temporary";
    begin
        Setup();
        P.OpenEdit();
        P.Notes.New();
        P.Notes.KeyCtl.SetValue(7);
        P.Notes.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[N.I:0/H1/0/7/;]o1| call=[N.M:0/H1/0/7/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Fbx_HostEdit_NotesValue()
    var
        P: TestPage "PPL Card Fbx";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[] close=[H.M:H1/N1/0/;] rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Shape_Fbx_OthersEdit_NotesValue()
    var
        P: TestPage "PPL Card Fbx";
    begin
        Setup();
        P.OpenEdit();
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]n1| call=[O.M:O1/x;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/x,O2/o2,');
    end;

    [Test]
    procedure Same_Document_SetBack_LinesValue()
    var
        P: TestPage "PPL Document";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        P.NameCtl.SetValue('S1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]a| call=[H.M:H1/S1/0/;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Same_Card_Once_LinesValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('S1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]a| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Same_Card_Once_OthersValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('S1');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]o1| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Same_Card_SetBack_LinesValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        P.NameCtl.SetValue('S1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]a| call=[H.M:H1/S1/0/;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Same_List_Once_LinesValue()
    var
        P: TestPage "PPL List";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('S1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]a| call=[] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Same_List_SetBack_LinesValue()
    var
        P: TestPage "PPL List";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        P.NameCtl.SetValue('S1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]a| call=[H.M:H1/S1/0/;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Same_Card_OthersSetBack_LinesValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        P.OpenEdit();
        P.Others.NoteCtl.SetValue('x');
        P.Others.NoteCtl.SetValue('o1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[]a| call=[O.M:O1/o1;] close=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure New_SecondFieldRestored_LinesValue()
    var
        P: TestPage "PPL New Card";
    begin
        Setup();
        P.OpenNew();
        P.New();
        P.AltCtl.SetValue('C1');
        Snap('alt');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        P.AltCtl.SetValue(' ');
        Snap('back');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('alt=[H.I://0/;] typed=[] back=[]| call=[H.M:/N1/0/;] close=[] rows=/N1/0/,H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure New_LinesAsInteger()
    var
        P: TestPage "PPL New Card";
    begin
        Setup();
        AddLine('', 5, 'z');
        P.OpenNew();
        P.New();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.KeyCtl.AsInteger()) + '|';
        Snap('integer');
        P.Close();
        Snap('close');
        Expect('typed=[H.I://0/;]5| integer=[H.M:/N1/0/;] close=[] rows=/N1/0/,H1/S1/0/,H2/S2/0/,/5/z,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure New_LinesAsInteger_LinesValue()
    var
        P: TestPage "PPL New Card";
    begin
        Setup();
        AddLine('', 5, 'z');
        P.OpenNew();
        P.New();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.KeyCtl.AsInteger()) + '|';
        Snap('integer');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('typed=[H.I://0/;]5| integer=[H.M:/N1/0/;]z| call=[] close=[] rows=/N1/0/,H1/S1/0/,H2/S2/0/,/5/z,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure HeldKey_LinesValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        AddLine('H8', 5, 'y');
        AddLine('H9', 6, 'z');
        P.OpenNew();
        P.NoCtl.SetValue('H9');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.NoCtl.SetValue('H8');
        Snap('again');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('read');
        Seen += Format(P.NoCtl.Value()) + '|';
        P.Close();
        Snap('close');
        Expect('z| call=[H.I:H9//0/;] again=[]z| read=[]H9| close=[] rows=H1/S1/0/,H2/S2/0/,H9//0/,H1/10/a,H1/20/b,H8/5/y,H9/6/z,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure HeldKey_LinesNext()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        AddLine('H8', 5, 'y');
        AddLine('H9', 6, 'z');
        P.OpenNew();
        P.NoCtl.SetValue('H9');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.NoCtl.SetValue('H8');
        Snap('again');
        Seen += Format(P.Lines.Next()) + '|';
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('next');
        P.Close();
        Snap('close');
        Expect('z| call=[H.I:H9//0/;] again=[]Yes|| next=[] close=[] rows=H1/S1/0/,H2/S2/0/,H9//0/,H1/10/a,H1/20/b,H8/5/y,H9/6/z,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure HeldKey_LinesNew()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        AddLine('H8', 5, 'y');
        AddLine('H9', 6, 'z');
        P.OpenNew();
        P.NoCtl.SetValue('H9');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.NoCtl.SetValue('H8');
        Snap('again');
        P.Lines.New();
        P.Lines.KeyCtl.SetValue(7);
        P.Lines.NoteCtl.SetValue('x');
        Snap('line');
        P.Close();
        Snap('close');
        Expect('z| call=[H.I:H9//0/;] again=[] line=[L.I:H9/7/;] close=[L.M:H9/7/x;] rows=H1/S1/0/,H2/S2/0/,H9//0/,H1/10/a,H1/20/b,H8/5/y,H9/6/z,H9/7/x,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure HeldKey_LinesSetValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        AddLine('H8', 5, 'y');
        AddLine('H9', 6, 'z');
        P.OpenNew();
        P.NoCtl.SetValue('H9');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.NoCtl.SetValue('H8');
        Snap('again');
        P.Lines.NoteCtl.SetValue('x');
        Snap('line');
        P.Close();
        Snap('close');
        Expect('z| call=[H.I:H9//0/;] again=[] line=[] close=[L.M:H9/6/x;] rows=H1/S1/0/,H2/S2/0/,H9//0/,H1/10/a,H1/20/b,H8/5/y,H9/6/x,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure HeldKey_NotesValue()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        AddLine('H8', 5, 'y');
        AddLine('H9', 6, 'z');
        P.OpenNew();
        P.NoCtl.SetValue('H9');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.NoCtl.SetValue('H8');
        Snap('again');
        Seen += Format(P.Notes.NoteCtl.Value()) + '|';
        Snap('read');
        P.Close();
        Snap('close');
        Expect('z| call=[H.I:H9//0/;] again=[]| read=[] close=[] rows=H1/S1/0/,H2/S2/0/,H9//0/,H1/10/a,H1/20/b,H8/5/y,H9/6/z,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Open_Document_LinesVisible_Get()
    var
        Host: Record "PPL Host";
    begin
        Setup();
        LeaveDocument(true);
        Snap('left');
        Host.Get('H1');
        Seen += Host.Name + '|';
        Expect('typed=[]Yes| call=[H.M:H1/N1/0/;] left=[]N1| rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Open_Card_LinesVisible_Get()
    var
        Host: Record "PPL Host";
    begin
        Setup();
        LeaveCard(true);
        Snap('left');
        Host.Get('H1');
        Seen += Host.Name + '|';
        Expect('typed=[]Yes| call=[H.M:H1/N1/0/;] left=[]N1| rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Open_Document_LinesVisible()
    var
        P: TestPage "PPL Document";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Visible()) + '|';
        Snap('call');
        Expect('typed=[]Yes| call=[H.M:H1/N1/0/;] rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Open_Document_NoPartCall()
    var
        P: TestPage "PPL Document";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Expect('typed=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Open_Card_LinesVisible()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Visible()) + '|';
        Snap('call');
        Expect('typed=[]Yes| call=[H.M:H1/N1/0/;] rows=H1/N1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    [Test]
    procedure Open_Card_NoPartCall()
    var
        P: TestPage "PPL Card View";
    begin
        Setup();
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Expect('typed=[] rows=H1/S1/0/,H2/S2/0/,H1/10/a,H1/20/b,1/H1/10/1/n1,1/H1/10/2/n2,1/H1/20/1/n3,1/H2/10/1/n4,2/H1/10/1/m1,O1/o1,O2/o2,');
    end;

    local procedure LeaveDocument(PartCall: Boolean)
    var
        P: TestPage "PPL Document";
    begin
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        if PartCall then
            Seen += Format(P.Lines.NoteCtl.Visible()) + '|';
        Snap('call');
    end;

    local procedure LeaveCard(PartCall: Boolean)
    var
        P: TestPage "PPL Card View";
    begin
        P.OpenEdit();
        P.NameCtl.SetValue('N1');
        Snap('typed');
        if PartCall then
            Seen += Format(P.Lines.NoteCtl.Visible()) + '|';
        Snap('call');
    end;

    local procedure Setup()
    var
        Host: Record "PPL Host";
        Line: Record "PPL Line";
        Note: Record "PPL Note";
        Other: Record "PPL Other";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        Note.DeleteAll();
        Other.DeleteAll();
        Host."No." := 'H1';
        Host.Name := 'S1';
        Host.Insert();
        Host."No." := 'H2';
        Host.Name := 'S2';
        Host.Insert();
        AddLine('H1', 10, 'a');
        AddLine('H1', 20, 'b');
        AddNote(1, 'H1', 10, 1, 'n1');
        AddNote(1, 'H1', 10, 2, 'n2');
        AddNote(1, 'H1', 20, 1, 'n3');
        AddNote(1, 'H2', 10, 1, 'n4');
        AddNote(2, 'H1', 10, 1, 'm1');
        Other.Code := 'O1';
        Other.Note := 'o1';
        Other.Insert();
        Other.Code := 'O2';
        Other.Note := 'o2';
        Other.Insert();
        Seen := '';
        Log.Take();
    end;

    local procedure AddLine(Doc: Code[10]; No: Integer; Note: Text[30])
    var
        Line: Record "PPL Line";
    begin
        Line."Doc No." := Doc;
        Line."Line No." := No;
        Line.Note := Note;
        Line.Insert();
    end;

    local procedure AddNote(NoteType: Integer; Doc: Code[10]; LineNo: Integer; No: Integer; Note: Text[30])
    var
        NoteRec: Record "PPL Note";
    begin
        NoteRec.Type := NoteType;
        NoteRec."Doc No." := Doc;
        NoteRec."Line No." := LineNo;
        NoteRec."No." := No;
        NoteRec.Note := Note;
        NoteRec.Insert();
    end;

    local procedure Snap(Tag: Text)
    begin
        Seen += ' ' + Tag + '=[' + Log.Take() + ']';
    end;

    local procedure Expect(Expected: Text)
    var
        Host: Record "PPL Host";
        Line: Record "PPL Line";
        Note: Record "PPL Note";
        Other: Record "PPL Other";
    begin
        Seen += ' rows=';
        if Host.FindSet() then
            repeat
                Seen += Host.Show() + ',';
            until Host.Next() = 0;
        if Line.FindSet() then
            repeat
                Seen += Line.Show() + ',';
            until Line.Next() = 0;
        if Note.FindSet() then
            repeat
                Seen += Note.Show() + ',';
            until Note.Next() = 0;
        if Other.FindSet() then
            repeat
                Seen += Other.Show() + ',';
            until Other.Next() = 0;
        if Seen.Trim() <> Expected then
            Error('%1', Seen);
    end;
}
