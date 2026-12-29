// Pages with AutoSplitKey that no cell of corpus pull request 2824 measured: OnInsertRecord over a temporary table, a Document's
// part whose line New() started on a row, a Document's part over a temporary table, a ListPlus, and a List with another trigger,
// another property or a page extension. A test that ends with "OBS" has no BC result: it shows what the page and the trigger do,
// which must be what main shows.
page 50127 "ANU Temp List"
{
    PageType = List;
    SourceTable = "ANA Row";
    SourceTableTemporary = true;
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        Hosts: Codeunit "ANU Hosts";
    begin
        Hosts.Fill(Rec);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "ANA Log";
    begin
        Log.Add(Rec."Line No.", xRec."Line No.", xRec.Name, BelowxRec);
    end;
}

page 50128 "ANU Document"
{
    PageType = Document;
    SourceTable = "ANA Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            part(Lines; "ANA Insert Part") { SubPageLink = "Head Code" = field(Code); }
        }
    }
}

page 50129 "ANU List Plus"
{
    PageType = ListPlus;
    SourceTable = "ANA Row";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "ANA Log";
    begin
        Log.Add(Rec."Line No.", xRec."Line No.", xRec.Name, BelowxRec);
    end;
}

page 50130 "ANU Temp Part"
{
    PageType = ListPart;
    SourceTable = "ANA Row";
    SourceTableTemporary = true;
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        Hosts: Codeunit "ANU Hosts";
    begin
        Hosts.Fill(Rec);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "ANA Log";
    begin
        Log.Add(Rec."Line No.", xRec."Line No.", xRec.Name, BelowxRec);
    end;
}

page 50131 "ANU Temp Document"
{
    PageType = Document;
    SourceTable = "ANA Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            part(Lines; "ANU Temp Part") { }
        }
    }
}

// A List with a trigger the measured pages do not have.
page 50132 "ANU Trigger List"
{
    PageType = List;
    SourceTable = "ANA Row";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;
}

// A List with a property the measured pages do not have.
page 50133 "ANU Property List"
{
    PageType = List;
    SourceTable = "ANA Row";
    AutoSplitKey = true;
    DelayedInsert = true;
    LinksAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

// A List with a page extension.
page 50134 "ANU Extended List"
{
    PageType = List;
    SourceTable = "ANA Row";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

pageextension 50132 "ANU List Extension" extends "ANU Extended List"
{
    layout
    {
        addlast(Rows)
        {
            field("Head Code"; Rec."Head Code") { ApplicationArea = All; }
        }
    }
}

codeunit 50122 "ANU Hosts"
{
    procedure Fill(var Row: Record "ANA Row")
    var
        Number: Integer;
    begin
        for Number := 1 to 3 do begin
            Row.Init();
            Row."Line No." := Number * 20000 - 10000;
            Row.Name := 'r';
            Row.Insert();
        end;
    end;

    procedure Modify(Number: Integer)
    var
        Row: Record "ANA Row";
    begin
        Row.SetRange("Line No.", Number);
        Row.FindFirst();
        Row.Name := 'm';
        Row.Modify();
    end;

    procedure Insert(HeadCode: Code[10]; Number: Integer)
    var
        Row: Record "ANA Row";
    begin
        Row."Head Code" := HeadCode;
        Row."Line No." := Number;
        Row.Name := 'c';
        Row.Insert();
    end;
}

codeunit 50123 "ANU Tests"
{
    Subtype = Test;

    local procedure Seed(HeadCode: Code[10])
    var
        Row: Record "ANA Row";
        Head: Record "ANA Head";
        Log: Codeunit "ANA Log";
        Hosts: Codeunit "ANU Hosts";
        Number: Integer;
    begin
        Row.DeleteAll();
        Head.DeleteAll();
        Head.Code := 'H';
        Head.Insert();
        for Number := 1 to 3 do
            Hosts.Insert(HeadCode, Number * 20000 - 10000);
        Log.Clear();
        Commit();
    end;

    local procedure Logged(): Text
    var
        Log: Codeunit "ANA Log";
    begin
        exit(Log.Get());
    end;

    [Test]
    procedure TempList_NewOnARow_SavedByAMove()
    var
        P: TestPage "ANU Temp List";
        Seen: Text;
    begin
        Seed('');
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('n');
        Seen := Format(P.Next()) + P."Line No.".Value;
        Seen += Format(P.Previous()) + P."Line No.".Value;
        Error('OBS %1 log %2', Seen, Logged());
    end;

    [Test]
    procedure TempList_LineAMoveStarted_SavedByAMove()
    var
        P: TestPage "ANU Temp List";
        Seen: Text;
    begin
        Seed('');
        P.OpenEdit();
        P.Last();
        P.Next();
        P.Name.SetValue('n');
        Seen := Format(P.Previous()) + P."Line No.".Value;
        Error('OBS %1 log %2', Seen, Logged());
    end;

    // The page has no SourceTableTemporary: its Rec is temporary because the record handed to Page.Run is.
    [Test]
    procedure ListRunOnATempRecord_NewOnARow_SavedByAMove()
    var
        TempRow: Record "ANA Row" temporary;
        P: TestPage "ANA Insert List";
        Hosts: Codeunit "ANU Hosts";
        Seen: Text;
    begin
        Seed('');
        Hosts.Fill(TempRow);
        P.Trap();
        Page.Run(Page::"ANA Insert List", TempRow);
        P.First();
        P.New();
        Hosts.Insert('', 15000);
        P.Name.SetValue('n');
        Seen := Format(P.Next()) + P."Line No.".Value;
        Error('OBS %1 log %2 temp %3', Seen, Logged(), TempRow.Count());
    end;

    [Test]
    procedure DocumentPart_NewOnARow_RowModifiedByCode()
    var
        P: TestPage "ANU Document";
        Hosts: Codeunit "ANU Hosts";
        Seen: Text;
    begin
        Seed('H');
        P.OpenEdit();
        P.Lines.First();
        P.Lines.New();
        Hosts.Modify(10000);
        P.Lines.Name.SetValue('n');
        Seen := Format(P.Lines.Next()) + P.Lines."Line No.".Value;
        Error('OBS %1 log %2', Seen, Logged());
    end;

    [Test]
    procedure DocumentPart_NewOnTheLastRow_SavedByAMove()
    var
        P: TestPage "ANU Document";
        Seen: Text;
    begin
        Seed('H');
        P.OpenEdit();
        P.Lines.Last();
        P.Lines.New();
        P.Lines.Name.SetValue('n');
        Seen := Format(P.Lines.Previous()) + P.Lines."Line No.".Value;
        Error('OBS %1 log %2', Seen, Logged());
    end;

    [Test]
    procedure TempDocumentPart_LineAMoveStarted_SavedByAMove()
    var
        P: TestPage "ANU Temp Document";
        Seen: Text;
    begin
        Seed('H');
        P.OpenEdit();
        P.Lines.Last();
        P.Lines.Next();
        P.Lines.Name.SetValue('n');
        Seen := Format(P.Lines.Previous()) + P.Lines."Line No.".Value;
        Error('OBS %1 log %2', Seen, Logged());
    end;

    [Test]
    procedure ListPlus_RowStoredWhileTheLineIsBlank()
    var
        P: TestPage "ANU List Plus";
        Hosts: Codeunit "ANU Hosts";
        Seen: Text;
    begin
        Seed('');
        P.OpenEdit();
        P.First();
        P.New();
        Hosts.Insert('', 15000);
        P.Name.SetValue('n');
        Seen := Format(P.Next()) + P."Line No.".Value;
        Seen += Format(P.Previous()) + P."Line No.".Value;
        Error('OBS %1 log %2', Seen, Logged());
    end;

    [Test]
    procedure ListPlus_LineAMoveStarted_SavedByAMove()
    var
        P: TestPage "ANU List Plus";
        Hosts: Codeunit "ANU Hosts";
        Seen: Text;
    begin
        Seed('');
        P.OpenEdit();
        P.Last();
        P.Next();
        Hosts.Modify(50000);
        P.Name.SetValue('n');
        Seen := Format(P.Previous()) + P."Line No.".Value;
        Error('OBS %1 log %2', Seen, Logged());
    end;

    [Test]
    procedure ListWithAnotherTrigger_RowStoredWhileTheLineIsBlank()
    var
        P: TestPage "ANU Trigger List";
        Hosts: Codeunit "ANU Hosts";
        Seen: Text;
    begin
        Seed('');
        P.OpenEdit();
        P.First();
        P.New();
        Hosts.Insert('', 15000);
        P.Name.SetValue('n');
        Seen := Format(P.Next()) + P."Line No.".Value;
        Seen += Format(P.Previous()) + P."Line No.".Value;
        Error('OBS %1', Seen);
    end;

    [Test]
    procedure ListWithAnotherProperty_RowStoredWhileTheLineIsBlank()
    var
        P: TestPage "ANU Property List";
        Hosts: Codeunit "ANU Hosts";
        Seen: Text;
    begin
        Seed('');
        P.OpenEdit();
        P.First();
        P.New();
        Hosts.Insert('', 15000);
        P.Name.SetValue('n');
        Seen := Format(P.Next()) + P."Line No.".Value;
        Seen += Format(P.Previous()) + P."Line No.".Value;
        Error('OBS %1', Seen);
    end;

    [Test]
    procedure ListWithAnExtension_RowStoredWhileTheLineIsBlank()
    var
        P: TestPage "ANU Extended List";
        Hosts: Codeunit "ANU Hosts";
        Seen: Text;
    begin
        Seed('');
        P.OpenEdit();
        P.First();
        P.New();
        Hosts.Insert('', 15000);
        P.Name.SetValue('n');
        Seen := Format(P.Next()) + P."Line No.".Value;
        Seen += Format(P.Previous()) + P."Line No.".Value;
        Error('OBS %1', Seen);
    end;
}
