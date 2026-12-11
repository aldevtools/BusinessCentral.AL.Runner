// The shapes of review round 5 of runner PR 10543 that keep main's answer, and the one the round-4b head broke.
// - HIGH 1: a part over stored lines linked to its Document host, whose OnOpenPage gets line 12 of A. The host's Next and
//   GoToRecord to B: main reads the part for B (lines 21 to 25); the round-4b head kept the lines of A. The head reads it as
//   main again (no probe measured the host move of a linked part: probe PR 2173 measures it).
// - HIGH 3: a part whose Rec its host's code left on row 25 of 30 (no OnOpenPage of the part): its First and Last walk as
//   on main; the round-4b head read them as the moved-Rec part's Last.
// - HIGH 6: a value typed into a host field whose OnValidate runs, then the close: the round-4b head read the part's row at
//   the close as after a plain write; the head reads nothing more there, as main (round 6, HIGH 4: no refusal).
// - HIGH 5: a part in a second key whose page extension, not the page, declares OnAfterGetCurrRecord: main's path, as main.
// Past the open of the linked part (probe PR 2119 OpenEdit_Document_LinkedStoredPartGetDay2 measured it), each test expects
// main's values: none is BC's yet (probe PR 2173 measures HIGH 1 and 3).

// Stored lines of a host row.
table 70640 "NB534R Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; "No."; Integer) { }
    }

    keys
    {
        key(PK; Code, "No.") { Clustered = true; }
    }
}

// The hosts' rows.
table 70641 "NB534R Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

// Rows numbered by No. with a second key on Seq (Seq = No.).
table 70642 "NB534R Seq Row"
{
    TableType = Temporary;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Seq; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(BySeq; Seq) { }
    }
}

// The log.
codeunit 70643 "NB534R Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

// A ListPart over the stored lines whose OnOpenPage gets line 12 of A.
page 70644 "NB534R Linked Part"
{
    PageType = ListPart;
    SourceTable = "NB534R Line";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Get('A', 12);
        Log.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('P' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NB534R Log";
}

// A Document host of part 70644, linked by Code.
page 70645 "NB534R Linked Host"
{
    PageType = Document;
    SourceTable = "NB534R Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }
}

// A ListPart without OnOpenPage: its host's code fills rows 1 to 30 and leaves Rec on row 25.
page 70646 "NB534R Left Part"
{
    PageType = ListPart;
    SourceTable = "NB534R Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('P' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NB534R Log";

    procedure FillAndLeave()
    var
        No: Integer;
    begin
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Seq := No;
            Rec.Insert();
        end;
        Rec.Get(25);
    end;
}

// A Card host without a source table whose OnOpenPage fills part 70646.
page 70647 "NB534R Left Host"
{
    PageType = Card;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Lines; "NB534R Left Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.FillAndLeave();
    end;
}

// A ListPart in the second key whose OnOpenPage fills rows 1 to 7 and gets row 5; its extension logs OnAfterGetCurrRecord.
page 70648 "NB534R Ext Curr Part"
{
    PageType = ListPart;
    SourceTable = "NB534R Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.SetCurrentKey(Seq);
        for No := 1 to 7 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Seq := No;
            Rec.Insert();
        end;
        Rec.Get(5);
        Log.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('P' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NB534R Log";
}

pageextension 70649 "NB534R Ext Curr" extends "NB534R Ext Curr Part"
{
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB534R Log";
    begin
        Log.Add('C' + Format(Rec."No."));
    end;
}

// A ListPlus host of part 70648 that asks nothing.
page 70650 "NB534R Ext Curr Host"
{
    PageType = ListPlus;
    SourceTable = "NB534R Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R Ext Curr Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of part 70604 (NB534C List Part) whose Note field validates: the write of Note runs the page's OnValidate.
page 70652 "NB534R Validate Host"
{
    PageType = ListPlus;
    SourceTable = "NB534C Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Note; Rec.Note)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    Walker: Codeunit "NB534C Walker";
                begin
                    Walker.Add('V');
                end;
            }
            part(Lines; "NB534C List Part") { ApplicationArea = All; }
        }
    }
}

codeunit 70651 "NB534R Review Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "NB534L Check";

    // Host rows A and B; lines 11 to 15 of A and 21 to 25 of B; an empty log.
    local procedure Initialize()
    var
        HostRow: Record "NB534R Host";
        Line: Record "NB534R Line";
        Log: Codeunit "NB534R Log";
        No: Integer;
    begin
        Cleanup();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        for No := 1 to 5 do begin
            Line.Code := 'A';
            Line."No." := 10 + No;
            Line.Insert();
            Line.Code := 'B';
            Line."No." := 20 + No;
            Line.Insert();
        end;
        Log.Take();
    end;

    local procedure Cleanup()
    var
        HostRow: Record "NB534R Host";
        Line: Record "NB534R Line";
    begin
        HostRow.DeleteAll();
        Line.DeleteAll();
    end;

    // HIGH 1: the linked part opens on line 12 of A, as BC does, and reads for B after the host's Next, as main does.
    [Test]
    procedure OpenEdit_LinkedPart_HostNext_ReadsForB()
    var
        Log: Codeunit "NB534R Log";
        Host: TestPage "NB534R Linked Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('next', 'Yes|B|21|P21;P22;P23;P24;P25;P21;');
        Observer.Expect('close', '');
        Initialize();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Log.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Log.Take());
        Host.Close();
        Observer.Observe('close', Log.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 1: the linked part opens on line 12 of A, as BC does, and reads for B after the host's GoToRecord, as main does.
    [Test]
    procedure OpenEdit_LinkedPart_HostGoToRecord_ReadsForB()
    var
        HostRow: Record "NB534R Host";
        Log: Codeunit "NB534R Log";
        Host: TestPage "NB534R Linked Host";
    begin
        Observer.Start();
        Observer.Expect('open', '12|O12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('gotorecord', 'Yes|B|21|P21;P22;P23;P24;P25;P21;');
        Observer.Expect('close', '');
        Initialize();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Log.Take());
        HostRow.Get('B');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Log.Take());
        Host.Close();
        Observer.Observe('close', Log.Take());
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 3: First and Last of a part its host's code left on row 25 of 30.
    [Test]
    procedure OpenEdit_HostLeftPart_FirstThenLast_AsMain()
    var
        Log: Codeunit "NB534R Log";
        Host: TestPage "NB534R Left Host";
    begin
        Observer.Start();
        Observer.Expect('first', 'Yes|1|P5;P4;P3;P2;P1;P1;');
        Observer.Expect('last', 'Yes|30|');
        Initialize();
        Host.OpenEdit();
        Log.Take();
        Observer.Observe('first', Format(Host.Lines.First()) + '|' + Host.Lines."No.".Value() + '|' + Log.Take());
        Observer.Observe('last', Format(Host.Lines.Last()) + '|' + Host.Lines."No.".Value() + '|' + Log.Take());
        Host.Close();
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 5: a part in the second key whose extension declares OnAfterGetCurrRecord keeps main's path.
    [Test]
    procedure OpenEdit_ExtensionCurrRecordPart_AsMain()
    var
        Log: Codeunit "NB534R Log";
        Host: TestPage "NB534R Ext Curr Host";
    begin
        Observer.Start();
        Observer.Expect('open', '1|O5;P1;P2;P3;P4;P5;P6;P7;P1;C1;');
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Log.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Log.Take());
        Host.Close();
        Cleanup();
        Observer.Finish();
    end;

    // HIGH 6: a value typed into a host field whose OnValidate runs, then the close: nothing more read, as on main.
    [Test]
    procedure OpenEdit_ValidatedHostSetValue_ThenClose_ReadsAsMain()
    var
        HostRow: Record "NB534C Host Row";
        Walker: Codeunit "NB534C Walker";
        Host: TestPage "NB534R Validate Host";
    begin
        Observer.Start();
        Observer.Expect('setvalue', 'V;');
        Observer.Expect('close', '');
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.Setup(30, 2, 0, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Walker.Take();
        Host.Note.SetValue('X');
        Observer.Observe('setvalue', Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        HostRow.DeleteAll();
        Observer.Finish();
    end;
}
