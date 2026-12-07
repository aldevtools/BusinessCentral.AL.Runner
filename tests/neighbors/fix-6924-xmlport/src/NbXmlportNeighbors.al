// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-minoccurs-property
// Scope: in-scope
// local object: neighbors of two al-runner issue 6924 changes: a leaf text element as a column of a VariableText export, and the
//   export of a root table element with MaxOccurs = Once and MinOccurs = Zero. The tests only run each port; the pinned ones also check
//   the text they pin.
// Fixtures used: own tables 88100-88101, xmlports 88110-88133, helper codeunit 88139, test codeunits 88140-88166.
// BC versions: 27, 28, 29

table 88100 "NB XM Shape"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Kind; Code[10]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 88101 "NB XM Blob"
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

xmlport 88110 "NB VT Text"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB XM Shape")
            {
                fieldelement(Id; Row.Id) { }
                textelement(Extra)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Extra := 'x';
                    end;
                }
            }
        }
    }
}

xmlport 88111 "NB VT Skip"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB XM Shape")
            {
                fieldelement(Id; Row.Id) { }
                textelement(Extra)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Extra := 'x';
                        currXMLport.Skip();
                    end;
                }
            }
        }
    }
}

xmlport 88112 "NB VT Break"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB XM Shape")
            {
                fieldelement(Id; Row.Id) { }
                textelement(Extra)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Extra := 'x';
                        currXMLport.Break();
                    end;
                }
            }
        }
    }
}

xmlport 88113 "NB VT Quit"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB XM Shape")
            {
                fieldelement(Id; Row.Id) { }
                textelement(Extra)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Extra := 'x';
                        currXMLport.Quit();
                    end;
                }
            }
        }
    }
}

xmlport 88114 "NB VT Unbound"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB XM Shape")
            {
                fieldelement(Id; Row.Id) { }
                textelement(Extra)
                {
                    Unbound = true;
                    trigger OnBeforePassVariable()
                    begin
                        Extra := 'x';
                    end;
                }
            }
        }
    }
}

xmlport 88115 "NB VT Two"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB XM Shape")
            {
                fieldelement(Id; Row.Id) { }
                textelement(Extra)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Extra := 'x';
                    end;
                }
            }
            tableelement(Row2; "NB XM Shape")
            {
                fieldelement(Name2; Row2.Name) { }
            }
        }
    }
}

xmlport 88116 "NB VT Nested"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB XM Shape")
            {
                fieldelement(Id; Row.Id) { }
                textelement(Extra)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Extra := 'x';
                    end;
                }
                tableelement(Inner; "NB XM Shape")
                {
                    LinkTable = Row;
                    LinkFields = Kind = field(Kind);
                    fieldelement(InnerName; Inner.Name) { }
                }
            }
        }
    }
}

xmlport 88117 "NB VT Fixed"
{
    Direction = Export;
    Format = FixedText;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB XM Shape")
            {
                fieldelement(Id; Row.Id) { Width = 3; }
                textelement(Extra)
                {
                    Width = 3;
                    trigger OnBeforePassVariable()
                    begin
                        Extra := 'x';
                    end;
                }
            }
        }
    }
}

xmlport 88118 "NB VT Attr"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB XM Shape")
            {
                fieldattribute(Id; Row.Id) { }
                fieldelement(Name; Row.Name) { }
            }
        }
    }
}

xmlport 88119 "NB VT Field"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB XM Shape")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Name; Row.Name) { }
            }
        }
    }
}

xmlport 88120 "NB XR Control"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

xmlport 88121 "NB XR Utf16"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

xmlport 88122 "NB XR Namespace"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;
    UseDefaultNamespace = true;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

xmlport 88123 "NB XR Both"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Both;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

xmlport 88124 "NB XR PreItem"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }
            trigger OnPreXmlItem()
            begin
            end;
        }
    }
}

xmlport 88125 "NB XR Unbounded"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Unbounded;
            MinOccurs = Zero;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

xmlport 88126 "NB XR Nested"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }
            tableelement(Inner; "NB XM Shape")
            {
                LinkTable = Party;
                LinkFields = Kind = field(Kind);
                fieldelement(InnerName; Inner.Name) { }
            }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

xmlport 88127 "NB XR NoEvaluate"
{
    Format = Xml;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

xmlport 88128 "NB XR Once"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Once;
            MinOccurs = Once;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

xmlport 88129 "NB XR FieldZero"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { MinOccurs = Zero; }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

xmlport 88130 "NB XR TextTrigger"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }
            textelement(Extra)
            {
                trigger OnBeforePassVariable()
                begin
                    Extra := 'x';
                end;
            }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

xmlport 88131 "NB XR Temp"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            UseTemporary = true;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

xmlport 88132 "NB XR Attr"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            fieldattribute(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

xmlport 88133 "NB XR View"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Shape")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            SourceTableView = sorting(Id);
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

codeunit 88139 "NB XM Helper"
{
    procedure Seed()
    var
        Shape: Record "NB XM Shape";
    begin
        Shape.DeleteAll();
        Shape.Id := 1;
        Shape.Name := 'A';
        Shape.Kind := 'K';
        Shape.Insert();
        Shape.Id := 2;
        Shape.Name := 'B';
        Shape.Insert();
    end;

    procedure SeedThree()
    var
        Shape: Record "NB XM Shape";
    begin
        Seed();
        Shape.Id := 3;
        Shape.Name := 'C';
        Shape.Insert();
    end;

    procedure ExportVT(PortId: Integer; var Buf: Record "NB XM Blob")
    var
        OutS: OutStream;
    begin
        Buf.DeleteAll();
        Buf.Code := 'X';
        Buf.Data.CreateOutStream(OutS);
        Xmlport.Export(PortId, OutS);
        Buf.Insert();
    end;

    procedure ExportXml(PortId: Integer; var Shape: Record "NB XM Shape"; var Buf: Record "NB XM Blob")
    var
        OutS: OutStream;
    begin
        Buf.DeleteAll();
        Buf.Code := 'X';
        Buf.Data.CreateOutStream(OutS);
        Xmlport.Export(PortId, OutS, Shape);
        Buf.Insert();
    end;

    procedure Check(var Buf: Record "NB XM Blob"; Expected: Text)
    var
        InS: InStream;
        Part: Text;
        Result: Text;
    begin
        Buf.Get('X');
        Buf.CalcFields(Data);
        Buf.Data.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Part);
            if Result <> '' then
                Result += '|';
            Result += Part;
        end;
        Expected := Expected.Replace('\r\n', '|');
        if Result <> Expected then
            Error('exported [%1] expected [%2]', Result, Expected);
    end;
}

codeunit 88140 "NB XM Tests 1"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_TwoRows()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT Text", Buf);
        Helper.Check(Buf, '1,x\r\n2,x');
    end;

}

codeunit 88141 "NB XM Tests 2"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_Skip()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT Skip", Buf);
    end;

}

codeunit 88142 "NB XM Tests 3"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_Break()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT Break", Buf);
    end;

}

codeunit 88143 "NB XM Tests 4"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_Quit()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT Quit", Buf);
    end;

}

codeunit 88144 "NB XM Tests 5"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_Unbound()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT Unbound", Buf);
    end;

}

codeunit 88145 "NB XM Tests 6"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_BesideSecondTable()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT Two", Buf);
    end;

}

codeunit 88146 "NB XM Tests 7"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_BesideNestedTable()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT Nested", Buf);
    end;

}

codeunit 88147 "NB XM Tests 8"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure FixedText_TextColumn()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT Fixed", Buf);
    end;

}

codeunit 88148 "NB XM Tests 9"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_FieldAttribute()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT Attr", Buf);
    end;

}

codeunit 88149 "NB XM Tests 10"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_FieldColumnsOnly()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT Field", Buf);
        Helper.Check(Buf, '1,A\r\n2,B');
    end;

}

codeunit 88150 "NB XM Tests 11"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_OneRow()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR Control", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;

}

codeunit 88151 "NB XM Tests 12"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_NoRow()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.SetRange(Id, 99);
        Helper.ExportXml(Xmlport::"NB XR Control", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
    end;

}

codeunit 88152 "NB XM Tests 13"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_TwoRows()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR Control", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;

}


codeunit 88154 "NB XM Tests 15"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Utf16()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR Utf16", Shape, Buf);
    end;

}

codeunit 88155 "NB XM Tests 16"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_DefaultNamespace()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR Namespace", Shape, Buf);
    end;

}

codeunit 88156 "NB XM Tests 17"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_DirectionBoth()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR Both", Shape, Buf);
    end;

}

codeunit 88157 "NB XM Tests 18"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_OnPreXmlItem()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR PreItem", Shape, Buf);
    end;

}

codeunit 88158 "NB XM Tests 19"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_MaxUnbounded()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR Unbounded", Shape, Buf);
    end;

}

codeunit 88159 "NB XM Tests 20"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_NestedTable()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR Nested", Shape, Buf);
    end;

}

codeunit 88160 "NB XM Tests 21"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_NoFormatEvaluate()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR NoEvaluate", Shape, Buf);
    end;

}

codeunit 88161 "NB XM Tests 22"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Once_OneRow()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR Once", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;

}

codeunit 88162 "NB XM Tests 23"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_FieldMinOccursZero()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR FieldZero", Shape, Buf);
    end;

}

codeunit 88163 "NB XM Tests 24"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_TextElementTrigger()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR TextTrigger", Shape, Buf);
    end;

}

codeunit 88164 "NB XM Tests 25"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Temporary()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR Temp", Shape, Buf);
    end;

}

codeunit 88165 "NB XM Tests 26"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_FieldAttribute()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR Attr", Shape, Buf);
    end;

}

codeunit 88166 "NB XM Tests 27"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_SourceTableView()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR View", Shape, Buf);
    end;
}
