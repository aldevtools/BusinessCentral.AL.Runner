// Neighbors of the trigger bodies of the root-with-lines export ports (al-runner issue 6924). Own tables and ports; the two
// trigger bodies of "NB TB Report" are the ones the reporter listed, on own tables.
table 88900 "NB TB Head"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Test Mode"; Boolean) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 88901 "NB TB Line"
{
    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; "Source SystemId"; Guid) { }
    }
    keys { key(PK; "Head No.", "Line No.") { Clustered = true; } }
}

table 88902 "NB TB Source"
{
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 88903 "NB TB Blob"
{
    TableType = Temporary;
    fields
    {
        field(1; PK; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; PK) { Clustered = true; } }
}

codeunit 88904 "NB TB Helper"
{
    procedure Indicator(): Text
    begin
        exit('C');
    end;
}

xmlport 88910 "NB TB Report"
{
    // The reported bodies, no Encoding (UTF-16): locals, CurrentDateTime, Format with a picture, if/else on a root field; Clear and GetBySystemId of a local record of another table.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                var
                    Source: Record "NB TB Source";
                begin
                    Clear(Source);
                    Source.GetBySystemId(Desadv."Source SystemId");
                    MessageReferenceNumber := Source."No.";
                end;
            }

            trigger OnAfterGetRecord()
            var
                DT_DocumentDate: DateTime;
            begin
                DT_DocumentDate := CurrentDateTime();
                DocumentDate := FORMAT(DT_DocumentDate, 0, '<Year4><Month,2><Day,2><Hours24><Minutes,2><Seconds,2>');
                if Document."Test Mode" then
                    TestIndicator := 'T'
                else
                    TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88911 "NB TB Report Utf8"
{
    // The reported bodies with Encoding = UTF8.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                var
                    Source: Record "NB TB Source";
                begin
                    Clear(Source);
                    Source.GetBySystemId(Desadv."Source SystemId");
                    MessageReferenceNumber := Source."No.";
                end;
            }

            trigger OnAfterGetRecord()
            var
                DT_DocumentDate: DateTime;
            begin
                DT_DocumentDate := CurrentDateTime();
                DocumentDate := FORMAT(DT_DocumentDate, 0, '<Year4><Month,2><Day,2><Hours24><Minutes,2><Seconds,2>');
                if Document."Test Mode" then
                    TestIndicator := 'T'
                else
                    TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88912 "NB TB Root Sets Line"
{
    // A root trigger that reads a line text element in a loop: refused.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    MessageReferenceNumber := Format(Desadv."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            var
                N: Integer;
            begin
                for N := 1 to 2 do
                    Status := Status + 'r';
            end;
        }
    }
}

xmlport 88913 "NB TB Root Loop"
{
    // UTF8: the root trigger sets a line text element from a local built in a loop (target as ROZM_RootSetsLineText).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    MessageReferenceNumber := Format(Desadv."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            var
                N: Integer;
                T: Text;
            begin
                for N := 1 to 2 do
                    T := T + 'r';
                Status := T;
            end;
        }
    }
}

xmlport 88914 "NB TB Local Only"
{
    // UTF8: the root trigger only sets a local, no text element (text elements as ROZM_DecNoRootTrigger).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    MessageReferenceNumber := Format(Desadv."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            var
                N: Integer;
            begin
                N := 1;
            end;
        }
    }
}

xmlport 88920 "NB TB U16 Root Sets Line"
{
    // UTF-16: the root trigger sets a line text element: measured with Encoding = UTF8 only, refused.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    MessageReferenceNumber := Format(Desadv."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            var
                N: Integer;
            begin
                N := 1;
                Status := 'r';
            end;
        }
    }
}

xmlport 88921 "NB TB U16 Local Only"
{
    // UTF-16: a root trigger that sets no text element (measured, corpus PR 2361: UTF-16 behaves as UTF-8 in every cell).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    MessageReferenceNumber := Format(Desadv."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            var
                N: Integer;
            begin
                N := 1;
            end;
        }
    }
}

xmlport 88922 "NB TB Reads Text"
{
    // A trigger that reads a text element: refused.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    MessageReferenceNumber := Format(Desadv."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := SenderID + 'x';
            end;
        }
    }
}

xmlport 88923 "NB TB Line Reads Root"
{
    // The line trigger reads a field of the root record: refused.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    MessageReferenceNumber := Document."No.";
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88924 "NB TB Calls Codeunit"
{
    // A root trigger that calls a procedure of a codeunit (measured, corpus PR 2361 XpRtCalls.al).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    MessageReferenceNumber := Format(Desadv."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            var
                Helper: Codeunit "NB TB Helper";
            begin
                TestIndicator := Helper.Indicator();
            end;
        }
    }
}

xmlport 88925 "NB TB Skips"
{
    // A line trigger that skips (XpRtSteps.al *_Skip).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    if Desadv."Line No." = 10 then
                        currXMLport.Skip();
                    MessageReferenceNumber := 'x';
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88926 "NB TB Writes"
{
    // A line trigger that inserts a row of another table (measured, corpus PR 2361 XpRtCalls.al insert-row mode).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                var
                    Source: Record "NB TB Source";
                begin
                    Source."No." := 'W' + Format(Desadv."Line No.");
                    Source.Insert();
                    MessageReferenceNumber := Source."No.";
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88927 "NB TB Commits"
{
    // A line trigger that commits (measured, corpus PR 2361 XpRtCommit.al).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Commit();
                    MessageReferenceNumber := 'c';
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88928 "NB TB Errors"
{
    // A line trigger whose Get fails: BC's own text and DB:RecordNotFound, the result of Export used or not (corpus PR 2564 XpRtEmpty.al *_Get).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                var
                    Source: Record "NB TB Source";
                begin
                    Source.Get('MISSING');
                    MessageReferenceNumber := Source."No.";
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88929 "NB TB Filters Own"
{
    // A line trigger that filters its own record: refused.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Desadv.SetRange("Line No.", 10);
                    MessageReferenceNumber := 'f';
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88930 "NB TB Assigns Field"
{
    // A root trigger that assigns a field of the root record: refused.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    MessageReferenceNumber := Format(Desadv."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            begin
                Document."Test Mode" := false;
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88931 "NB TB Validates Own"
{
    // A root trigger that calls Validate on the port's own record: not measured, refused.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

            }

            trigger OnAfterGetRecord()
            begin
                Document.Validate("Test Mode", true);
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88932 "NB TB Line View Key"
{
    // A line with a SourceTableView that has a filter and a key: a sorting with no order is not measured, refused.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                SourceTableView = sorting("Line No.") where("Line No." = filter(>= 10));
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88933 "NB TB Write Then Error"
{
    // A line trigger that inserts a row and then fails: an error after a write is not measured, refused.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                var
                    Source: Record "NB TB Source";
                begin
                    Source."No." := 'E' + Format(Desadv."Line No.");
                    Source.Insert();
                    Error('after write');
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88935 "NB TB Test Field"
{
    // A line trigger that inserts a row and then fails: an error after a write is not measured, refused.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                var
                    Source: Record "NB TB Source";
                begin
                    Source."No." := 'E' + Format(Desadv."Line No.");
                    Source.Insert();
                    Source.TestField("No.", 'NOPE');
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88934 "NB TB Xml Name"
{
    // The line table element has an XmlName that differs from its name and its trigger fails: not measured, refused.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                XmlName = 'Row';
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                var
                    Source: Record "NB TB Source";
                begin
                    Source.Get('MISSING');
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

page 88936 "NB TB Card"
{
    PageType = Card;
}

xmlport 88936 "NB TB Page Run"
{
    // A line trigger that opens a page no handler takes (corpus PR 2541, XpRtSteps.al *_PageRun).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Page.Run(Page::"NB TB Card");
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88937 "NB TB Page Modal"
{
    // A line trigger that opens a modal page no handler takes: not measured, refused.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Page.RunModal(Page::"NB TB Card");
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88938 "NB TB Line Stops"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    MessageReferenceNumber := Format(Desadv."Line No.");
                    if Desadv."Line No." = 20 then
                        Error('');
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

xmlport 88939 "NB TB Root Stops"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF16;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    MessageReferenceNumber := Format(Desadv."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
                Error('stop');
            end;
        }
    }
}

xmlport 88942 "NB TB View Link"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB TB Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(ReceiverID) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentDate) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(DocumentNumber) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(TestIndicator) { MinOccurs = Once; MaxOccurs = Once; }
            textelement(Version) { MinOccurs = Once; MaxOccurs = Once; }
            tableelement(Desadv; "NB TB Line")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                SourceTableView = where("Head No." = const('H01'));
                textelement(MessageReferenceNumber) { }
                textelement(referenceIdentification) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    MessageReferenceNumber := Format(Desadv."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            begin
                TestIndicator := 'P';
            end;
        }
    }
}

codeunit 88940 "NB TB Tests"
{
    Subtype = Test;

    local procedure Run(PortId: Integer; Encoding: TextEncoding) Doc: Text
    var
        Blob: Record "NB TB Blob";
        Head: Record "NB TB Head";
        OutS: OutStream;
        InS: InStream;
        Part: Text;
    begin
        Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Blob.Data.CreateOutStream(OutS);
        Xmlport.Export(PortId, OutS, Head);
        Blob.Data.CreateInStream(InS, Encoding);
        while not InS.EOS() do begin
            InS.ReadText(Part);
            Doc += Part;
        end;
    end;

    local procedure Has(Doc: Text; Part: Text)
    begin
        if StrPos(Doc, Part) = 0 then
            Error('missing %1 in %2', Part, Doc);
    end;

    local procedure HasDate(Doc: Text)
    var
        P: Integer;
        Stamp: Text;
        Number: BigInteger;
    begin
        // The clock is not fixed: the element holds 14 digits of the format picture and starts with this year.
        P := StrPos(Doc, '<DocumentDate>');
        if P = 0 then
            Error('missing DocumentDate in %1', Doc);
        Stamp := CopyStr(Doc, P + 14, 14);
        if (StrLen(Stamp) <> 14) or not Evaluate(Number, Stamp) or (CopyStr(Stamp, 1, 4) <> Format(Today(), 0, '<Year4>')) or (StrPos(Doc, '<DocumentDate>' + Stamp + '</DocumentDate>') = 0) then
            Error('wrong DocumentDate in %1', Doc);
    end;

    local procedure Seed()
    var
        Head: Record "NB TB Head";
        Line: Record "NB TB Line";
        Source: Record "NB TB Source";
        N: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Source.DeleteAll();
        Head."No." := 'H1';
        Head."Test Mode" := true;
        Head.Insert();
        Head."No." := 'H2';
        Head.Insert();
        for N := 1 to 2 do begin
            Source."No." := 'S' + Format(N);
            Source.Insert();
            Line."Head No." := 'H1';
            Line."Line No." := N * 10;
            Line."Source SystemId" := Source.SystemId;
            Line.Insert();
        end;
    end;

    [Test]
    procedure Report_Utf16()
    var
        Doc: Text;
    begin
        // The reported bodies, no Encoding (UTF-16): locals, CurrentDateTime, Format with a picture, if/else on a root field; Clear and GetBySystemId of a local record of another table.
        Doc := Run(Xmlport::"NB TB Report", TextEncoding::UTF16);
        Has(Doc, '<TestIndicator>T</TestIndicator>');
        HasDate(Doc);
        Has(Doc, '<MessageReferenceNumber>S1</MessageReferenceNumber>');
        Has(Doc, '<MessageReferenceNumber>S2</MessageReferenceNumber>');
    end;

    [Test]
    procedure Report_Utf8()
    var
        Doc: Text;
    begin
        // The reported bodies with Encoding = UTF8.
        Doc := Run(Xmlport::"NB TB Report Utf8", TextEncoding::UTF8);
        Has(Doc, '<TestIndicator>T</TestIndicator>');
        HasDate(Doc);
        Has(Doc, '<MessageReferenceNumber>S1</MessageReferenceNumber>');
        Has(Doc, '<MessageReferenceNumber>S2</MessageReferenceNumber>');
    end;

    [Test]
    procedure RootLoopSetsLineText_Utf8()
    var
        Doc: Text;
    begin
        // UTF8: the root trigger sets a line text element from a local built in a loop (target as ROZM_RootSetsLineText).
        Doc := Run(Xmlport::"NB TB Root Loop", TextEncoding::UTF8);
        Has(Doc, '<Status>rr</Status>');
    end;

    [Test]
    procedure RootLocalOnly_Utf8()
    var
        Doc: Text;
    begin
        // UTF8: the root trigger only sets a local, no text element (text elements as ROZM_DecNoRootTrigger).
        Doc := Run(Xmlport::"NB TB Local Only", TextEncoding::UTF8);
        Has(Doc, '<MessageReferenceNumber>10</MessageReferenceNumber>');
    end;

    [Test]
    procedure Served_CallsCodeunit()
    var
        Doc: Text;
    begin
        // A root trigger that calls a procedure of a codeunit: the call runs (corpus PR 2361, XpRtCalls.al CuRunRoot).
        Doc := Run(Xmlport::"NB TB Calls Codeunit", TextEncoding::UTF8);
        Has(Doc, '<TestIndicator>C</TestIndicator>');
        Has(Doc, '<MessageReferenceNumber>10</MessageReferenceNumber>');
        Has(Doc, '<MessageReferenceNumber>20</MessageReferenceNumber>');
    end;

    [Test]
    procedure Served_DatabaseWrite()
    var
        Doc: Text;
        Source: Record "NB TB Source";
    begin
        // A line trigger that inserts a row of another table: the rows are in the caller's transaction (XpRtCalls.al insert-row mode).
        Doc := Run(Xmlport::"NB TB Writes", TextEncoding::UTF8);
        Has(Doc, '<MessageReferenceNumber>W10</MessageReferenceNumber>');
        Has(Doc, '<MessageReferenceNumber>W20</MessageReferenceNumber>');
        Source.Get('W10');
        Source.Get('W20');
    end;

    [Test]
    procedure Served_Commit()
    var
        Doc: Text;
    begin
        // A line trigger that commits (XpRtCommit.al): the export finishes with the same document.
        Doc := Run(Xmlport::"NB TB Commits", TextEncoding::UTF8);
        Has(Doc, '<MessageReferenceNumber>c</MessageReferenceNumber>');
    end;

    [Test]
    procedure Served_ErrorUsedResult()
    var
        Blob: Record "NB TB Blob";
        Head: Record "NB TB Head";
        OutS: OutStream;
        InS: InStream;
        Part: Text;
        Doc: Text;
        Ok: Boolean;
    begin
        // A line trigger whose Get fails, the result of Export used: false, BC's text and code, the lines left out (XpRtEmpty.al *_First_Get).
        Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Blob.Data.CreateOutStream(OutS);
        ClearLastError();
        Ok := Xmlport.Export(Xmlport::"NB TB Errors", OutS, Head);
        if Ok then
            Error('Export returned true');
        if GetLastErrorText() <> 'The NB TB Source does not exist. Identification fields and values: No.=''MISSING''' then
            Error('got %1', GetLastErrorText());
        if GetLastErrorCode() <> 'DB:RecordNotFound' then
            Error('code %1', GetLastErrorCode());
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Part);
            Doc += Part;
        end;
        if (StrPos(Doc, '<TestIndicator>P</TestIndicator>') = 0) or (StrPos(Doc, '<Desadv>') <> 0) or (StrPos(Doc, '</Document>') = 0) then
            Error('got %1', Doc);
    end;

    [Test]
    procedure Served_GetFailUnusedResult()
    var
        Blob: Record "NB TB Blob";
        Head: Record "NB TB Head";
        OutS: OutStream;
    begin
        // A line trigger whose Get fails, the result of Export not used: the statement raises BC's text and code (XpRtEmpty.al *_Get_Unused).
        Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Blob.Data.CreateOutStream(OutS);
        ClearLastError();
        asserterror Xmlport.Export(Xmlport::"NB TB Errors", OutS, Head);
        if GetLastErrorText() <> 'The NB TB Source does not exist. Identification fields and values: No.=''MISSING''' then
            Error('got %1', GetLastErrorText());
        if GetLastErrorCode() <> 'DB:RecordNotFound' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure RootLocalOnly_Utf16()
    var
        Doc: Text;
    begin
        // UTF-16: a root trigger that sets no text element (UTF-16 = UTF-8 in every cell of corpus PR 2361).
        Doc := Run(Xmlport::"NB TB U16 Local Only", TextEncoding::UTF16);
        Has(Doc, '<TestIndicator />');
    end;

    [Test]
    procedure Served_Skip()
    var
        Doc: Text;
    begin
        // A line trigger that skips line 10: the document holds line 20 alone (XpRtSteps.al *_Skip).
        Doc := Run(Xmlport::"NB TB Skips", TextEncoding::UTF8);
        if (Doc.IndexOf('<Desadv>') = 0) or (Doc.IndexOf('<Desadv>') <> Doc.LastIndexOf('<Desadv>')) then
            Error('expected one line in %1', Doc);
    end;

    [Test]
    procedure Served_ErrorUnusedAfterWrite()
    var
        Blob: Record "NB TB Blob";
        Head: Record "NB TB Head";
        OutS: OutStream;
    begin
        // A line trigger that writes a row and then fails, the result of Export not used: the wrapped text is raised.
        Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Blob.Data.CreateOutStream(OutS);
        asserterror Xmlport.Export(Xmlport::"NB TB Write Then Error", OutS, Head);
        if GetLastErrorText() <> 'Could not process node Desadv. The following error occurred: after write' then
            Error('got %1', GetLastErrorText());
    end;

    [Test]
    procedure Served_PageRunUnhandled()
    var
        Blob: Record "NB TB Blob";
        Head: Record "NB TB Head";
        OutS: OutStream;
    begin
        // The wrapped "Unhandled UI" text, the result of Export used and not used (XpRtSteps.al *_PageRun).
        Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Blob.Data.CreateOutStream(OutS);
        if Xmlport.Export(Xmlport::"NB TB Page Run", OutS, Head) then
            Error('expected false');
        if GetLastErrorText() <> 'Could not process node Desadv. The following error occurred: Unhandled UI: Page 88936' then
            Error('got %1', GetLastErrorText());
        ClearLastError();
        asserterror Xmlport.Export(Xmlport::"NB TB Page Run", OutS, Head);
        if GetLastErrorText() <> 'Could not process node Desadv. The following error occurred: Unhandled UI: Page 88936' then
            Error('unused: got %1', GetLastErrorText());
    end;

    [Test]
    procedure Served_PartialAfterEmptyError()
    var
        Blob: Record "NB TB Blob";
        Head: Record "NB TB Head";
        OutS: OutStream;
        InS: InStream;
        Part: Text;
        Doc: Text;
    begin
        // Error('') in line 20: the wrapped exception text, the code, and the document without the failing line (corpus XpRtEmpty.al).
        Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Blob.Data.CreateOutStream(OutS);
        ClearLastError();
        if Xmlport.Export(Xmlport::"NB TB Line Stops", OutS, Head) then
            Error('expected false');
        if GetLastErrorText() <> 'Could not process node Desadv. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.' then
            Error('got %1', GetLastErrorText());
        if GetLastErrorCode() <> 'XmlPortNodeProcess:Dialog' then
            Error('code %1', GetLastErrorCode());
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Part);
            Doc += Part;
        end;
        Has(Doc, '<MessageReferenceNumber>10</MessageReferenceNumber>');
        Has(Doc, '</Document>');
        if Doc.Contains('>20<') then
            Error('the failing line is in %1', Doc);
    end;

    [Test]
    procedure Served_PartialAfterRootError()
    var
        Blob: Record "NB TB Blob";
        Head: Record "NB TB Head";
        OutS: OutStream;
        InS: InStream;
        Part: Text;
        Doc: Text;
    begin
        // An error in the root trigger leaves the XML declaration alone in the stream (corpus XpRtEmpty.al).
        Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Blob.Data.CreateOutStream(OutS);
        ClearLastError();
        if Xmlport.Export(Xmlport::"NB TB Root Stops", OutS, Head) then
            Error('expected false');
        if GetLastErrorText() <> 'Could not process node Document. The following error occurred: stop' then
            Error('got %1', GetLastErrorText());
        if GetLastErrorCode() <> 'XmlPortNodeProcess:Dialog' then
            Error('code %1', GetLastErrorCode());
        Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
        while not InS.EOS() do begin
            InS.ReadText(Part);
            Doc += Part;
        end;
        if Doc <> '<?xml version="1.0" encoding="UTF-16" standalone="no"?>' then
            Error('got %1', Doc);
    end;

    [Test]
    procedure Served_SecondExportKeepsPassedLineFilter()
    var
        Blob: Record "NB TB Blob";
        Line: Record "NB TB Line";
        Port: XmlPort "NB TB View Link";
        OutS: OutStream;
        InS: InStream;
        Part: Text;
        Doc: Text;
        N: Integer;
    begin
        // A passed filter on the link field that excludes the head still counts on a second export (corpus XpRtLink.al).
        Seed();
        Line.SetRange("Head No.", 'H2');
        Port.SetTableView(Line);
        for N := 1 to 2 do begin
            Clear(Blob);
            Blob.Data.CreateOutStream(OutS);
            Port.SetDestination(OutS);
            Port.Export();
            Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
            Doc := '';
            while not InS.EOS() do begin
                InS.ReadText(Part);
                Doc += Part;
            end;
            if Doc.Contains('>10<') then
                Error('export %1 wrote a line: %2', N, Doc);
        end;
    end;
}

codeunit 88941 "NB TB Refused"
{
    Subtype = Test;

    local procedure Run(PortId: Integer; Encoding: TextEncoding) Doc: Text
    var
        Blob: Record "NB TB Blob";
        Head: Record "NB TB Head";
        OutS: OutStream;
        InS: InStream;
        Part: Text;
    begin
        Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Blob.Data.CreateOutStream(OutS);
        Xmlport.Export(PortId, OutS, Head);
        Blob.Data.CreateInStream(InS, Encoding);
        while not InS.EOS() do begin
            InS.ReadText(Part);
            Doc += Part;
        end;
    end;

    local procedure Has(Doc: Text; Part: Text)
    begin
        if StrPos(Doc, Part) = 0 then
            Error('missing %1 in %2', Part, Doc);
    end;

    local procedure Seed()
    var
        Head: Record "NB TB Head";
        Line: Record "NB TB Line";
        Source: Record "NB TB Source";
        N: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Source.DeleteAll();
        Head."No." := 'H1';
        Head."Test Mode" := true;
        Head.Insert();
        Head."No." := 'H2';
        Head.Insert();
        for N := 1 to 2 do begin
            Source."No." := 'S' + Format(N);
            Source.Insert();
            Line."Head No." := 'H1';
            Line."Line No." := N * 10;
            Line."Source SystemId" := Source.SystemId;
            Line.Insert();
        end;
    end;

    [Test]
    procedure Refused_RootReadsLineText()
    var
        Doc: Text;
    begin
        // A root trigger that reads a line text element in a loop: refused.
        Doc := Run(Xmlport::"NB TB Root Sets Line", TextEncoding::UTF8);
    end;

    [Test]
    procedure Refused_Utf16RootSetsLineText()
    var
        Doc: Text;
    begin
        // UTF-16: the root trigger sets a line text element: measured with Encoding = UTF8 only, refused.
        Doc := Run(Xmlport::"NB TB U16 Root Sets Line", TextEncoding::UTF16);
    end;

    [Test]
    procedure Refused_ReadsTextElement()
    var
        Doc: Text;
    begin
        // A trigger that reads a text element: refused.
        Doc := Run(Xmlport::"NB TB Reads Text", TextEncoding::UTF8);
    end;

    [Test]
    procedure Refused_LineReadsRootField()
    var
        Doc: Text;
    begin
        // The line trigger reads a field of the root record: refused.
        Doc := Run(Xmlport::"NB TB Line Reads Root", TextEncoding::UTF8);
    end;

    [Test]
    procedure Refused_FiltersOwnRecord()
    var
        Doc: Text;
    begin
        // A line trigger that filters its own record: refused.
        Doc := Run(Xmlport::"NB TB Filters Own", TextEncoding::UTF8);
    end;

    [Test]
    procedure Refused_AssignsRootField()
    var
        Doc: Text;
    begin
        // A root trigger that assigns a field of the root record: refused.
        Doc := Run(Xmlport::"NB TB Assigns Field", TextEncoding::UTF8);
    end;

    [Test]
    procedure Refused_ValidatesOwnRecord()
    var
        Doc: Text;
    begin
        // A root trigger that validates a field of the port's own record: refused.
        Doc := Run(Xmlport::"NB TB Validates Own", TextEncoding::UTF8);
    end;

    [Test]
    procedure Refused_LineViewFilterAndKey()
    var
        Doc: Text;
    begin
        // A line view with a sorting and no order: refused.
        Doc := Run(Xmlport::"NB TB Line View Key", TextEncoding::UTF8);
    end;

    [Test]
    procedure Refused_OtherErrorKind()
    var
        Blob: Record "NB TB Blob";
        Head: Record "NB TB Head";
        OutS: OutStream;
        Ok: Boolean;
    begin
        // A line trigger whose TestField fails: neither Error(Text) nor Record.Get, not measured, refused.
        Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Blob.Data.CreateOutStream(OutS);
        Ok := Xmlport.Export(Xmlport::"NB TB Test Field", OutS, Head);
    end;

    [Test]
    procedure Refused_XmlNameDiffers()
    var
        Blob: Record "NB TB Blob";
        Head: Record "NB TB Head";
        OutS: OutStream;
        Ok: Boolean;
    begin
        // A line table element whose XmlName differs from its name, its trigger failing, the result of Export used: refused.
        Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Blob.Data.CreateOutStream(OutS);
        Ok := Xmlport.Export(Xmlport::"NB TB Xml Name", OutS, Head);
    end;

    [Test]
    procedure Refused_Utf16StaticNoRecord()
    var
        Blob: Record "NB TB Blob";
        OutS: OutStream;
    begin
        // UTF-16 static Export without a record: refused.
        Seed();
        Blob.Data.CreateOutStream(OutS);
        Xmlport.Export(Xmlport::"NB TB Report", OutS);
    end;

    [Test]
    procedure Refused_PageRunModalUnhandled()
    var
        Blob: Record "NB TB Blob";
        Head: Record "NB TB Head";
        OutS: OutStream;
        Ok: Boolean;
    begin
        // Page.RunModal is another statement than the measured Page.Run: refused.
        Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Blob.Data.CreateOutStream(OutS);
        Ok := Xmlport.Export(Xmlport::"NB TB Page Modal", OutS, Head);
    end;
}
