// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-fielddelimiter-property
// Scope: in-scope
// local object: more neighbors of the al-runner issue 6924 changes (text element column states, root table element rows and flow
//   requests). The values are the ones of corpus PR 2016, XpTextTableDelimiterAndStates.al and XpRootTableOnceZeroRows.al.
// Fixtures used: own tables 88100-88101 and helper codeunit 88139 (NbXmlportNeighbors.al), xmlports 88134-88153, test codeunits
//   88167-88187.
// BC versions: 27, 28, 29

xmlport 88134 "NB VT DefaultDelim"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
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
                        Extra := 'a,b"c';
                    end;
                }
                fieldelement(Name; Row.Name) { }
            }
        }
    }
}

xmlport 88135 "NB VT DeclaredDelim"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '''';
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
                fieldelement(Name; Row.Name) { }
            }
        }
    }
}

xmlport 88136 "NB VT SetDelim"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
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
                fieldelement(Name; Row.Name) { }
            }
        }
    }

    trigger OnPreXmlPort()
    begin
        currXMLport.FieldDelimiter('''');
    end;
}

xmlport 88137 "NB VT TwoCharDelim"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = 'ab';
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
                fieldelement(Name; Row.Name) { }
            }
        }
    }
}

xmlport 88138 "NB VT NeverAssigned"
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
                }
                fieldelement(Name; Row.Name) { }
            }
        }
    }
}

xmlport 88141 "NB VT MinZero"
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
                    MinOccurs = Zero;
                    trigger OnBeforePassVariable()
                    begin
                        Extra := 'x';
                    end;
                }
                fieldelement(Name; Row.Name) { }
            }
        }
    }
}

xmlport 88142 "NB VT BigText"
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
                    TextType = BigText;
                    trigger OnBeforePassVariable()
                    begin
                        Clear(Extra);
                        Extra.AddText('big');
                    end;
                }
                fieldelement(Name; Row.Name) { }
            }
        }
    }
}

xmlport 88143 "NB VT FirstCol"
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
                textelement(Extra)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Extra := 'x';
                    end;
                }
                fieldelement(Id; Row.Id) { }
                fieldelement(Name; Row.Name) { }
            }
        }
    }
}

xmlport 88144 "NB VT AfterGet"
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
                }
                fieldelement(Name; Row.Name) { }
                trigger OnAfterGetRecord()
                begin
                    Extra := 'r' + Format(Row.Id);
                end;
            }
        }
    }
}

xmlport 88145 "NB XR NoTrig"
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
        }
    }
}

xmlport 88146 "NB XR Skip1"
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
                if Party.Id = 1 then
                    currXMLport.Skip();
            end;
        }
    }
}

xmlport 88147 "NB XR Break1"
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
                if Party.Id = 1 then
                    currXMLport.Break();
            end;
        }
    }
}

xmlport 88148 "NB XR Quit1"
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
                if Party.Id = 1 then
                    currXMLport.Quit();
            end;
        }
    }
}

xmlport 88149 "NB XR PostTwo"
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

    trigger OnPostXmlPort()
    begin
        if Party.Id <> 2 then
            Error('post saw %1', Party.Id);
    end;
}

xmlport 88150 "NB XR PostBreak"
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
                if Party.Id = 1 then
                    currXMLport.Break();
            end;
        }
    }

    trigger OnPostXmlPort()
    begin
        if Party.Id <> 1 then
            Error('post saw %1', Party.Id);
    end;
}

xmlport 88151 "NB XR PostQuit"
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
                if Party.Id = 1 then
                    currXMLport.Quit();
            end;
        }
    }

    trigger OnPostXmlPort()
    begin
        Error('post ran');
    end;
}

xmlport 88152 "NB XR TextUnbounded"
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
                MaxOccurs = Unbounded;
            }
            trigger OnAfterGetRecord()
            begin
            end;
        }
    }
}

xmlport 88153 "NB XR Skip2"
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
                if Party.Id = 2 then
                    currXMLport.Skip();
            end;
        }
    }
}

codeunit 88167 "NB XM Tests 28"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_DefaultDelimiter()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT DefaultDelim", Buf);
        Helper.Check(Buf, '"1","a,b"c","A"\r\n"2","a,b"c","B"');
    end;
}

codeunit 88168 "NB XM Tests 29"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_DeclaredDelimiter()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT DeclaredDelim", Buf);
        Helper.Check(Buf, '''1'',''x'',''A''\r\n''2'',''x'',''B''');
    end;
}

codeunit 88169 "NB XM Tests 30"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_DelimiterSetInOnPre()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT SetDelim", Buf);
        Helper.Check(Buf, '''1'',''x'',''A''\r\n''2'',''x'',''B''');
    end;
}

codeunit 88170 "NB XM Tests 31"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_TwoCharDelimiter()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT TwoCharDelim", Buf);
    end;
}

codeunit 88171 "NB XM Tests 32"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_NeverAssigned()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT NeverAssigned", Buf);
        Helper.Check(Buf, '1,,A\r\n2,,B');
    end;
}

codeunit 88172 "NB XM Tests 33"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_MinOccursZero()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT MinZero", Buf);
        Helper.Check(Buf, '1,x,A\r\n2,x,B');
    end;
}

codeunit 88173 "NB XM Tests 34"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_BigText()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT BigText", Buf);
        Helper.Check(Buf, '1,big,A\r\n2,big,B');
    end;
}

codeunit 88174 "NB XM Tests 35"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_FirstColumn()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT FirstCol", Buf);
        Helper.Check(Buf, 'x,1,A\r\nx,2,B');
    end;
}

codeunit 88175 "NB XM Tests 36"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure VT_TextColumn_AfterGetRecord()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportVT(Xmlport::"NB VT AfterGet", Buf);
        Helper.Check(Buf, '1,r1,A\r\n2,r2,B');
    end;
}

codeunit 88176 "NB XM Tests 37"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_NoTrigger_TwoRows()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR NoTrig", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;
}

codeunit 88177 "NB XM Tests 38"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_NoTrigger_NoRow()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.SetRange(Id, 99);
        Helper.ExportXml(Xmlport::"NB XR NoTrig", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
    end;
}

codeunit 88178 "NB XM Tests 39"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_ThreeRows()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Control", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;
}

codeunit 88179 "NB XM Tests 40"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Skip_ThreeRows()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Skip1", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
    end;
}

codeunit 88180 "NB XM Tests 41"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Skip_OneRow()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Shape.Get(1);
        Shape.SetRecFilter();
        Helper.ExportXml(Xmlport::"NB XR Skip1", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
    end;
}

codeunit 88181 "NB XM Tests 42"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Break_TwoRows()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR Break1", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
    end;
}

codeunit 88182 "NB XM Tests 43"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Quit_TwoRows()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR Quit1", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
    end;
}

codeunit 88183 "NB XM Tests 44"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_SkipAtSecondRow()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Skip2", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;
}

codeunit 88184 "NB XM Tests 45"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_PostSeesSecondRow()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR PostTwo", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;
}

codeunit 88185 "NB XM Tests 46"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_PostSeesFirstAfterBreak()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR PostBreak", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
    end;
}

codeunit 88186 "NB XM Tests 47"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_PostNotRunAfterQuit()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR PostQuit", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>');
    end;
}

codeunit 88187 "NB XM Tests 48"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_TextChildMaxOccursUnbounded()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR TextUnbounded", Shape, Buf);
    end;
}

