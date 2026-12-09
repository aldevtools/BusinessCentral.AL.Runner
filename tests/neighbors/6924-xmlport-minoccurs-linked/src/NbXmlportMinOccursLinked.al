// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-minoccurs-property
// Scope: in-scope
// local object: neighbors of the al-runner issue 6924 changes to the export of a root table element with MaxOccurs = Once and MinOccurs = Zero
//   that has a linked line table element below it (corpus PR 2069, ROZL_*, texts copied from its asserts), and of the explicit
//   MinOccurs = Once on a linked table element of an export (XpNestedMinOnceExport.al NMO_LinkedMin_Export). The tests of the shapes
//   no cell measures only run the port: main and head refuse them alike.
// Fixtures used: tables 88300-88301, xmlports 88300-88337, helper codeunit 88300, test codeunits 88310-88313.
// BC versions: 27, 28, 29

table 88300 "NB ML Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 88301 "NB ML Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Head No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Qty; Integer) { }
    }

    keys
    {
        key(PK; "Head No.", "Line No.") { Clustered = true; }
    }
}

table 88302 "NB ML Blob"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

xmlport 88300 "NB ML Utf16 MinOnce"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88301 "NB ML Utf8 MinOnce"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, Encoding = UTF8, text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Encoding = UTF8;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88302 "NB ML Utf16 Default"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), no MinOccurs or MaxOccurs below the root (control).
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB ML Line")
            {
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88303 "NB ML Line MinZero"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Zero;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88304 "NB ML Line MaxOnce"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Once;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88305 "NB ML Element After Line"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }
            textelement(Trailer)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88306 "NB ML Field In Line"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                fieldelement(Qty; Line.Qty) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88307 "NB ML Unlinked Line"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88308 "NB ML Namespaced"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;
    Namespaces = cac = 'urn:nb:cac';

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88309 "NB ML Temp Line"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                UseTemporary = true;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88310 "NB ML Root Skip"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
                currXMLport.Skip();
            end;
        }
    }
}

xmlport 88311 "NB ML Root Post"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }

    trigger OnPostXmlPort()
    begin
        DocumentNumber := Document."No.";
    end;
}

xmlport 88312 "NB ML Root Const Body"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := 'X';
            end;
        }
    }
}

xmlport 88313 "NB ML Line Other Body"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty) + Format(Document.Name);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88314 "NB ML Mixed Text Declarations"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88315 "NB ML Import Port"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Import;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88316 "NB ML Both Port"
{
    // local object: root table element with MaxOccurs = Once and MinOccurs = Zero, no Encoding (UTF-16), text elements with MinOccurs = Once and MaxOccurs = Once, a linked line table element with MinOccurs = Once and MaxOccurs = Unbounded.
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Both;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference) { }
                textelement(Status) { }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88317 "NB ML Gate1 Linked Min"
{
    // The port of XpNestedMinOnceExport.al NMO_LinkedMin_Export: a linked line with MinOccurs = Once below a header table element.
    Direction = Export;
    Format = Xml;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Head; "NB ML Head")
            {
                fieldattribute(No; Head."No.") { }
                tableelement(Line; "NB ML Line")
                {
                    LinkTable = Head;
                    LinkFields = "Head No." = field("No.");
                    MinOccurs = Once;
                    fieldattribute(LineNo; Line."Line No.") { }
                    fieldelement(Qty; Line.Qty) { }
                }
            }
        }
    }
}

xmlport 88318 "NB ML Gate1 Import Min"
{
    // The same on an import port: an explicit MinOccurs = Once there is not measured.
    Direction = Import;
    Format = Xml;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Head; "NB ML Head")
            {
                fieldattribute(No; Head."No.") { }
                tableelement(Line; "NB ML Line")
                {
                    LinkTable = Head;
                    LinkFields = "Head No." = field("No.");
                    MinOccurs = Once;
                    fieldattribute(LineNo; Line."Line No.") { }
                    fieldelement(Qty; Line.Qty) { }
                }
            }
        }
    }
}

xmlport 88319 "NB ML Gate1 Unlinked Min"
{
    // An explicit MinOccurs = Once on an unlinked line without MaxOccurs: not measured (XpNestedMinOnceExport.al NMO_UnlinkedMin_Export has no asserted rows).
    Direction = Export;
    Format = Xml;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Head; "NB ML Head")
            {
                fieldattribute(No; Head."No.") { }
                tableelement(Line; "NB ML Line")
                {
                    MinOccurs = Once;
                    fieldattribute(LineNo; Line."Line No.") { }
                    fieldelement(Qty; Line.Qty) { }
                }
            }
        }
    }
}

codeunit 88300 "NB ML Helper"
{
    procedure Seed()
    var
        Head: Record "NB ML Head";
        Line: Record "NB ML Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        AddHead('H1');
        AddHead('H2');
        AddHead('H3');
        AddLine('H1', 10, 5);
        AddLine('H1', 20, 7);
        AddLine('H3', 10, 9);
    end;

    local procedure AddHead(No: Code[10])
    var
        Head: Record "NB ML Head";
    begin
        Head."No." := No;
        Head.Name := 'Name ' + No;
        Head.Insert();
    end;

    local procedure AddLine(HeadNo: Code[10]; LineNo: Integer; Qty: Integer)
    var
        Line: Record "NB ML Line";
    begin
        Line."Head No." := HeadNo;
        Line."Line No." := LineNo;
        Line.Qty := Qty;
        Line.Insert();
    end;

    procedure SeedNmo(WithRows: Boolean)
    begin
        Seed();
        if WithRows then begin
            AddHead('H0');
            AddLine('H2', 10, 7);
            AddLine('H2', 20, 8);
        end;
    end;

    procedure ExportHead(PortId: Integer; var Head: Record "NB ML Head"; var Buf: Record "NB ML Blob")
    var
        OutS: OutStream;
    begin
        Buf.DeleteAll();
        Buf.Code := 'X';
        Buf.Data.CreateOutStream(OutS);
        Xmlport.Export(PortId, OutS, Head);
        Buf.Insert();
    end;

    procedure ExportInstance(PortId: Integer; var Head: Record "NB ML Head"; var Buf: Record "NB ML Blob")
    var
        Port: XmlPort "NB ML Utf16 MinOnce";
        OutS: OutStream;
    begin
        Buf.DeleteAll();
        Buf.Code := 'X';
        Buf.Data.CreateOutStream(OutS);
        Port.SetTableView(Head);
        Port.SetDestination(OutS);
        Port.Export();
        Buf.Insert();
    end;

    procedure ExportPlain(PortId: Integer; var Buf: Record "NB ML Blob")
    var
        OutS: OutStream;
    begin
        Buf.DeleteAll();
        Buf.Code := 'X';
        Buf.Data.CreateOutStream(OutS);
        Xmlport.Export(PortId, OutS);
        Buf.Insert();
    end;

    procedure ImportRoot(PortId: Integer; var Buf: Record "NB ML Blob")
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Buf.DeleteAll();
        Buf.Code := 'X';
        Buf.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText('<?xml version="1.0" encoding="UTF-8"?><Root />');
        Buf.Insert();
        Buf.CalcFields(Data);
        Buf.Data.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(PortId, InS);
    end;

    procedure Check(var Buf: Record "NB ML Blob"; Utf16: Boolean; Expected: Text)
    var
        InS: InStream;
        Part: Text;
        Result: Text;
    begin
        Buf.Get('X');
        Buf.CalcFields(Data);
        if Utf16 then
            Buf.Data.CreateInStream(InS, TextEncoding::UTF16)
        else
            Buf.Data.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Part);
            if Result <> '' then
                Result += '|';
            Result += Part;
        end;
        if Result <> Expected then
            Error('exported [%1] expected [%2]', Result, Expected);
    end;
}

codeunit 88310 "NB ML Served"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB ML Helper";

    [Test]
    procedure ROZL_Utf16MinOnce_OneHeadTwoLines()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Helper.ExportHead(Xmlport::"NB ML Utf16 MinOnce", Head, Buf);
        Helper.Check(Buf, true, '<?xml version="1.0" encoding="UTF-16" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
    end;

    [Test]
    procedure ROZL_Utf16MinOnce_OneHeadNoLines()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.Get('H2');
        Head.SetRecFilter();
        Helper.ExportHead(Xmlport::"NB ML Utf16 MinOnce", Head, Buf);
        Helper.Check(Buf, true, '<?xml version="1.0" encoding="UTF-16" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
    end;

    [Test]
    procedure ROZL_Utf16MinOnce_NoHead()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetRange("No.", 'NONE');
        Helper.ExportHead(Xmlport::"NB ML Utf16 MinOnce", Head, Buf);
        Helper.Check(Buf, true, '<?xml version="1.0" encoding="UTF-16" standalone="no"?>');
    end;

    [Test]
    procedure ROZL_Utf16MinOnce_TwoHeads()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H2|H3');
        Helper.ExportHead(Xmlport::"NB ML Utf16 MinOnce", Head, Buf);
        Helper.Check(Buf, true, '<?xml version="1.0" encoding="UTF-16" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
    end;

    [Test]
    procedure ROZL_Utf8MinOnce_OneHeadTwoLines()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Helper.ExportHead(Xmlport::"NB ML Utf8 MinOnce", Head, Buf);
        Helper.Check(Buf, false, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
    end;

    [Test]
    procedure ROZL_Utf8MinOnce_OneHeadNoLines()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.Get('H2');
        Head.SetRecFilter();
        Helper.ExportHead(Xmlport::"NB ML Utf8 MinOnce", Head, Buf);
        Helper.Check(Buf, false, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
    end;

    [Test]
    procedure ROZL_Utf8MinOnce_NoHead()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetRange("No.", 'NONE');
        Helper.ExportHead(Xmlport::"NB ML Utf8 MinOnce", Head, Buf);
        Helper.Check(Buf, false, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
    end;

    [Test]
    procedure ROZL_Utf8MinOnce_TwoHeads()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H2|H3');
        Helper.ExportHead(Xmlport::"NB ML Utf8 MinOnce", Head, Buf);
        Helper.Check(Buf, false, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
    end;

    [Test]
    procedure ROZL_Utf16Default_OneHeadTwoLines()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.Get('H1');
        Head.SetRecFilter();
        Helper.ExportHead(Xmlport::"NB ML Utf16 Default", Head, Buf);
        Helper.Check(Buf, true, '<?xml version="1.0" encoding="UTF-16" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H1</DocumentNumber>|  <Line>|    <Reference>10/5</Reference>|    <Status />|  </Line>|  <Line>|    <Reference>20/7</Reference>|    <Status />|  </Line>|</Document>');
    end;

    [Test]
    procedure ROZL_Utf16Default_OneHeadNoLines()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.Get('H2');
        Head.SetRecFilter();
        Helper.ExportHead(Xmlport::"NB ML Utf16 Default", Head, Buf);
        Helper.Check(Buf, true, '<?xml version="1.0" encoding="UTF-16" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
    end;

    [Test]
    procedure ROZL_Utf16Default_NoHead()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetRange("No.", 'NONE');
        Helper.ExportHead(Xmlport::"NB ML Utf16 Default", Head, Buf);
        Helper.Check(Buf, true, '<?xml version="1.0" encoding="UTF-16" standalone="no"?>');
    end;

    [Test]
    procedure ROZL_Utf16Default_TwoHeads()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H2|H3');
        Helper.ExportHead(Xmlport::"NB ML Utf16 Default", Head, Buf);
        Helper.Check(Buf, true, '<?xml version="1.0" encoding="UTF-16" standalone="no"?>|<Document>|  <SenderID />|  <DocumentNumber>H2</DocumentNumber>|  <Line>|    <Reference />|    <Status />|  </Line>|</Document>');
    end;
}

codeunit 88311 "NB ML Neighbors"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB ML Helper";

    [Test]
    procedure Refused_LineMinZero()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Line MinZero", Head, Buf);
    end;

    [Test]
    procedure Refused_LineMaxOnce()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Line MaxOnce", Head, Buf);
    end;

    [Test]
    procedure Refused_ElementAfterLine()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Element After Line", Head, Buf);
    end;

    [Test]
    procedure Refused_FieldInLine()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Field In Line", Head, Buf);
    end;

    [Test]
    procedure Refused_UnlinkedLine()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Unlinked Line", Head, Buf);
    end;

    [Test]
    procedure Refused_Namespaced()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Namespaced", Head, Buf);
    end;

    [Test]
    procedure Refused_TempLine()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Temp Line", Head, Buf);
    end;

    [Test]
    procedure Refused_RootSkip()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Root Skip", Head, Buf);
    end;

    [Test]
    procedure Refused_RootPost()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Root Post", Head, Buf);
    end;

    [Test]
    procedure Refused_RootConstBody()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Root Const Body", Head, Buf);
    end;

    [Test]
    procedure Refused_LineOtherBody()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Line Other Body", Head, Buf);
    end;

    [Test]
    procedure Refused_MixedTextDeclarations()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Mixed Text Declarations", Head, Buf);
    end;

    [Test]
    procedure Refused_BothPort()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Both Port", Head, Buf);
    end;

    [Test]
    procedure Refused_ThreeHeads()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1|H2|H3');
        Helper.ExportHead(Xmlport::"NB ML Utf16 MinOnce", Head, Buf);
    end;

    [Test]
    procedure Refused_Gate1UnlinkedMin()
    var
        Buf: Record "NB ML Blob";
    begin
        Helper.SeedNmo(true);
        Helper.ExportPlain(Xmlport::"NB ML Gate1 Unlinked Min", Buf);
    end;

    [Test]
    procedure Refused_ImportPortOfRootOnce()
    var
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Helper.ImportRoot(Xmlport::"NB ML Import Port", Buf);
    end;

    [Test]
    procedure Refused_Gate1ImportPort()
    var
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Helper.ImportRoot(Xmlport::"NB ML Gate1 Import Min", Buf);
    end;
}

codeunit 88312 "NB ML Gate1"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB ML Helper";

    [Test]
    procedure Gate1_LinkedMin_Rows()
    var
        Buf: Record "NB ML Blob";
    begin
        Helper.SeedNmo(true);
        Helper.ExportPlain(Xmlport::"NB ML Gate1 Linked Min", Buf);
        Helper.Check(Buf, true, '<?xml version="1.0" encoding="UTF-16" standalone="no"?>|<Root>|  <Head No="H0">|    <Line LineNo="0">|      <Qty>0</Qty>|    </Line>|  </Head>|  <Head No="H1">|    <Line LineNo="10">|      <Qty>5</Qty>|    </Line>|    <Line LineNo="20">|      <Qty>7</Qty>|    </Line>|  </Head>|  <Head No="H2">|    <Line LineNo="10">|      <Qty>7</Qty>|    </Line>|    <Line LineNo="20">|      <Qty>8</Qty>|    </Line>|  </Head>|  <Head No="H3">|    <Line LineNo="10">|      <Qty>9</Qty>|    </Line>|  </Head>|</Root>');
    end;

    [Test]
    procedure Gate1_LinkedMin_NoRows()
    var
        Buf: Record "NB ML Blob";
        Head: Record "NB ML Head";
        Line: Record "NB ML Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Helper.ExportPlain(Xmlport::"NB ML Gate1 Linked Min", Buf);
        Helper.Check(Buf, true, '<?xml version="1.0" encoding="UTF-16" standalone="no"?>|<Root>|  <Head No="">|    <Line LineNo="0">|      <Qty>0</Qty>|    </Line>|  </Head>|</Root>');
    end;
}

xmlport 88320 "NB ML Root Declared Line Bare"
{
    // local object: root texts declared, line and line texts bare
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88321 "NB ML Root Bare Line Declared"
{
    // local object: root texts bare, line with MinOccurs = Once and MaxOccurs = Unbounded
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88322 "NB ML Line Min Only"
{
    // local object: root texts bare, line with MinOccurs = Once only
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB ML Line")
            {
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88323 "NB ML Line Max Only"
{
    // local object: root texts bare, line with MaxOccurs = Unbounded only
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88324 "NB ML Root Text Min Only"
{
    // local object: root texts with MinOccurs = Once only, line bare
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88325 "NB ML Line Text Min"
{
    // local object: root texts and line bare, line texts with MinOccurs = Once
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB ML Line")
            {
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    MinOccurs = Once;
                }
                textelement(Status)
                {
                    MinOccurs = Once;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88326 "NB ML Line Text Min Declared"
{
    // local object: all declared as the cells, line texts with MinOccurs = Once
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                    MinOccurs = Once;
                }
                textelement(Status)
                {
                    MinOccurs = Once;
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88327 "NB ML Line No Trigger"
{
    // local object: all declared as the cells, the line without OnAfterGetRecord
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88328 "NB ML Line No Trigger Bare"
{
    // local object: nothing declared as the control, the line without OnAfterGetRecord
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
            }
            tableelement(Line; "NB ML Line")
            {
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88329 "NB ML Root Sets Line Text"
{
    // local object: as the cells, the root trigger assigns the text element of the line
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                Reference := Document."No.";
            end;
        }
    }
}

xmlport 88330 "NB ML Line Sets Root Text"
{
    // local object: as the cells, the line trigger assigns a text element of the root
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }

                trigger OnAfterGetRecord()
                begin
                    DocumentNumber := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88331 "NB ML Both Set Same"
{
    // local object: as the cells, both triggers assign the same root text element
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }

                trigger OnAfterGetRecord()
                begin
                    DocumentNumber := Format(Line."Line No.");
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }
}

xmlport 88332 "NB ML Port Pre"
{
    // local object: as the cells, with an OnPreXmlPort
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }

    trigger OnPreXmlPort()
    begin
    end;
}

xmlport 88333 "NB ML Port Init"
{
    // local object: as the cells, with an OnInitXmlPort
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }

    trigger OnInitXmlPort()
    begin
    end;
}

xmlport 88334 "NB ML Port Procedure"
{
    // local object: as the cells, with a procedure
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }

    procedure Unused()
    begin
    end;
}

xmlport 88335 "NB ML Port Request Page"
{
    // local object: as the cells, with a request page that has content
    Format = Xml;
    FormatEvaluate = Legacy;
    UseRequestPage = false;
    Direction = Export;

    schema
    {
        tableelement(Document; "NB ML Head")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            textelement(SenderID)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            textelement(DocumentNumber)
            {
                TextType = Text;
                MinOccurs = Once;
                MaxOccurs = Once;
            }
            tableelement(Line; "NB ML Line")
            {
                MaxOccurs = Unbounded;
                MinOccurs = Once;
                LinkTable = Document;
                LinkFields = "Head No." = field("No.");
                textelement(Reference)
                {
                }
                textelement(Status)
                {
                }

                trigger OnAfterGetRecord()
                begin
                    Reference := Format(Line."Line No.") + '/' + Format(Line.Qty);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                DocumentNumber := Document."No.";
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Flag; Flag)
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    var
        Flag: Boolean;
}

xmlport 88336 "NB ML Gate1 Temp Linked Min"
{
    // NMO_LinkedMin_Export with a temporary line: not measured.
    Direction = Export;
    Format = Xml;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Head; "NB ML Head")
            {
                fieldattribute(No; Head."No.") { }
                tableelement(Line; "NB ML Line")
                {
                    LinkTable = Head;
                    LinkFields = "Head No." = field("No.");
                    MinOccurs = Once;
                    UseTemporary = true;
                    fieldattribute(LineNo; Line."Line No.") { }
                    fieldelement(Qty; Line.Qty) { }
                }
            }
        }
    }
}

xmlport 88337 "NB ML Gate1 View Linked Min"
{
    // NMO_LinkedMin_Export with a SourceTableView on the line: not measured.
    Direction = Export;
    Format = Xml;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Head; "NB ML Head")
            {
                fieldattribute(No; Head."No.") { }
                tableelement(Line; "NB ML Line")
                {
                    LinkTable = Head;
                    LinkFields = "Head No." = field("No.");
                    MinOccurs = Once;
                    SourceTableView = where(Qty = const(5));
                    fieldattribute(LineNo; Line."Line No.") { }
                    fieldelement(Qty; Line.Qty) { }
                }
            }
        }
    }
}

codeunit 88313 "NB ML Neighbors R1"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB ML Helper";

    [Test]
    procedure Refused_RootDeclaredLineBare()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Root Declared Line Bare", Head, Buf);
    end;

    [Test]
    procedure Refused_RootBareLineDeclared()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Root Bare Line Declared", Head, Buf);
    end;

    [Test]
    procedure Refused_LineMinOnly()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Line Min Only", Head, Buf);
    end;

    [Test]
    procedure Refused_LineMaxOnly()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Line Max Only", Head, Buf);
    end;

    [Test]
    procedure Refused_RootTextMinOnly()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Root Text Min Only", Head, Buf);
    end;

    [Test]
    procedure Refused_LineTextMin()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Line Text Min", Head, Buf);
    end;

    [Test]
    procedure Refused_LineTextMinDeclared()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Line Text Min Declared", Head, Buf);
    end;

    [Test]
    procedure Refused_LineNoTrigger()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Line No Trigger", Head, Buf);
    end;

    [Test]
    procedure Refused_LineNoTriggerBare()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Line No Trigger Bare", Head, Buf);
    end;

    [Test]
    procedure Refused_RootSetsLineText()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Root Sets Line Text", Head, Buf);
    end;

    [Test]
    procedure Refused_LineSetsRootText()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Line Sets Root Text", Head, Buf);
    end;

    [Test]
    procedure Refused_BothSetSame()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Both Set Same", Head, Buf);
    end;

    [Test]
    procedure Refused_PortPre()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Port Pre", Head, Buf);
    end;

    [Test]
    procedure Refused_PortInit()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Port Init", Head, Buf);
    end;

    [Test]
    procedure Refused_PortProcedure()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Port Procedure", Head, Buf);
    end;

    [Test]
    procedure Refused_PortRequestPage()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportHead(Xmlport::"NB ML Port Request Page", Head, Buf);
    end;

    [Test]
    procedure Refused_Gate1TempLinkedMin()
    var
        Buf: Record "NB ML Blob";
    begin
        Helper.SeedNmo(true);
        Helper.ExportPlain(Xmlport::"NB ML Gate1 Temp Linked Min", Buf);
    end;

    [Test]
    procedure Refused_Gate1ViewLinkedMin()
    var
        Buf: Record "NB ML Blob";
    begin
        Helper.SeedNmo(true);
        Helper.ExportPlain(Xmlport::"NB ML Gate1 View Linked Min", Buf);
    end;

    [Test]
    procedure Refused_InstanceForm()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetFilter("No.", 'H1');
        Helper.ExportInstance(Xmlport::"NB ML Utf16 MinOnce", Head, Buf);
    end;

    [Test]
    procedure Refused_StaticWithoutRecord()
    var
        Buf: Record "NB ML Blob";
        Head: Record "NB ML Head";
    begin
        Helper.Seed();
        Head.DeleteAll();
        Helper.ExportPlain(Xmlport::"NB ML Utf16 MinOnce", Buf);
    end;

    [Test]
    procedure Refused_TwoHeadsNoFilter()
    var
        Head: Record "NB ML Head";
        Buf: Record "NB ML Blob";
    begin
        Helper.Seed();
        Head.SetRange("No.", 'H3');
        Head.DeleteAll();
        Head.Reset();
        Helper.ExportHead(Xmlport::"NB ML Utf16 MinOnce", Head, Buf);
    end;
}
