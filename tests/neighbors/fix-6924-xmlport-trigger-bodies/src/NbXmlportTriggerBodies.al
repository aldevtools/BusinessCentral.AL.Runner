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
    // UTF-16: a root trigger that sets no text element: not a ROZL_* port, refused.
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
    // A trigger that calls a procedure of a codeunit: refused.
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
    // A line trigger that skips: refused.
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
    // A line trigger that inserts a row of another table: the write is not measured, refused when it happens.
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
    // A line trigger that commits: refused when it happens.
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
    // A line trigger whose Get fails: the error is not measured, refused when it happens.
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
    procedure Refused_Utf16RootLocalOnly()
    var
        Doc: Text;
    begin
        // UTF-16: a root trigger that sets no text element: not a ROZL_* port, refused.
        Doc := Run(Xmlport::"NB TB U16 Local Only", TextEncoding::UTF16);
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
    procedure Refused_CallsCodeunit()
    var
        Doc: Text;
    begin
        // A trigger that calls a procedure of a codeunit: refused.
        Doc := Run(Xmlport::"NB TB Calls Codeunit", TextEncoding::UTF8);
    end;

    [Test]
    procedure Refused_Skip()
    var
        Doc: Text;
    begin
        // A line trigger that skips: refused.
        Doc := Run(Xmlport::"NB TB Skips", TextEncoding::UTF8);
    end;

    [Test]
    procedure Refused_DatabaseWrite()
    var
        Doc: Text;
    begin
        // A line trigger that inserts a row of another table: the write is not measured, refused when it happens.
        Doc := Run(Xmlport::"NB TB Writes", TextEncoding::UTF8);
    end;

    [Test]
    procedure Refused_Commit()
    var
        Doc: Text;
    begin
        // A line trigger that commits: refused when it happens.
        Doc := Run(Xmlport::"NB TB Commits", TextEncoding::UTF8);
    end;

    [Test]
    procedure Refused_Error()
    var
        Doc: Text;
    begin
        // A line trigger whose Get fails: the error is not measured, refused when it happens.
        Doc := Run(Xmlport::"NB TB Errors", TextEncoding::UTF8);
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
}
