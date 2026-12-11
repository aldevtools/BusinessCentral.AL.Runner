// Review of runner PR 10543, round 4b, HIGH 2: a write to another table between the open read of a stored linked part and its
// second read. The Document host 70612 shows the stored part 70582 (OnOpenPage gets day 2, the host's OnAfterGetRecord asks its
// Update(false)) and a second part, over the host's table, whose OnAfterGetRecord writes a row of the log table 70610. The write leaves the stored part's
// rows as they were, so its second read runs as without it. Nothing is asserted: BC's log of this shape is not measured.

// A log the second part writes to.
table 70610 "NB534W Log Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; What; Text[30]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

// A ListPart over the host rows whose OnAfterGetRecord writes a row of the log.
page 70611 "NB534W Logging Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Day Host";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Entry: Record "NB534W Log Entry";
    begin
        Entry.Init();
        Entry."Entry No." := Entry.Count() + 1;
        Entry.What := 'read ' + Rec.Code;
        Entry.Insert();
    end;
}

// Host 70584 with the logging part after the stored part.
page 70612 "NB534W Two Part Doc Host"
{
    PageType = Document;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534L Stored Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
            part(Logger; "NB534W Logging Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

codeunit 70613 "NB534W Other Table Tests"
{
    Subtype = Test;

    // Opens host 70612 on 30 stored days, day 2 got, the stored part asked Update(false); nothing is asserted.
    [Test]
    procedure OpenEdit_Document_StoredPart_SecondPartWritesLog()
    var
        Walker: Codeunit "NB534L Walker";
        Entry: Record "NB534W Log Entry";
        Host: TestPage "NB534W Two Part Doc Host";
    begin
        Entry.DeleteAll();
        Walker.Prepare(30, 2, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Clean();
        Entry.DeleteAll();
    end;
}
