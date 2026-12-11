// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-maxoccurs-property
// Scope: in-scope
// local object: neighbors of the al-runner issue 6924 root Once/Zero export: an OnAfterGetRecord that writes the table or moves the
//   record. The values are the ones of corpus PR 2016, XpRootTableOnceZeroRows.al (ROR_Write_*).
// Fixtures used: table 88100 and helper codeunit 88139 (NbXmlportNeighbors.al), xmlports 88154-88163, test codeunits 88188-88197.
// BC versions: 27, 28, 29

xmlport 88154 "NB XR Write 1"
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
            var
                Other: Record "NB XM Shape";
            begin
                Party.Name := 'X';
            end;
        }
    }

    trigger OnPostXmlPort()
    begin
        if (Party.Id <> 2) or (Party.Name <> 'B') then
            Error('post saw %1 %2', Party.Id, Party.Name);
    end;
}

codeunit 88188 "NB XM Tests 49"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Write_W1_NameAssignedNoModify()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR Write 1", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>X</Name>|</Party>');
    end;
}

xmlport 88155 "NB XR Write 2"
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
            var
                Other: Record "NB XM Shape";
            begin
                Party.Kind := 'Z';
                Party.Modify();
            end;
        }
    }

    trigger OnPostXmlPort()
    begin
        if (Party.Id <> 2) or (Party.Name <> 'B') then
            Error('post saw %1 %2', Party.Id, Party.Name);
    end;
}

codeunit 88189 "NB XM Tests 50"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Write_W2_ModifyNonKeyField()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR Write 2", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
        Shape.Get(1); if Shape.Kind <> 'Z' then Error('kind %1', Shape.Kind);
    end;
}

xmlport 88156 "NB XR Write 3"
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
            var
                Other: Record "NB XM Shape";
            begin
                Other.Get(2);
                Other.Name := 'O';
                Other.Modify();
            end;
        }
    }

    trigger OnPostXmlPort()
    begin
        if (Party.Id <> 2) or (Party.Name <> 'O') then
            Error('post saw %1 %2', Party.Id, Party.Name);
    end;
}

codeunit 88190 "NB XM Tests 51"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Write_W3_OtherVariableModifiesSecondRow()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR Write 3", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;
}

xmlport 88157 "NB XR Write 4"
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
            var
                Other: Record "NB XM Shape";
            begin
                Party.Delete();
            end;
        }
    }

    trigger OnPostXmlPort()
    begin
        if (Party.Id <> 2) or (Party.Name <> 'B') then
            Error('post saw %1 %2', Party.Id, Party.Name);
    end;
}

codeunit 88191 "NB XM Tests 52"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Write_W4_DeleteCurrentRow()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR Write 4", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
        if Shape.Get(1) then Error('row 1 still there');
    end;
}

xmlport 88158 "NB XR Write 5"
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
            var
                Other: Record "NB XM Shape";
            begin
                Other.Get(2);
                Other.Delete();
            end;
        }
    }

    trigger OnPostXmlPort()
    begin
        if (Party.Id <> 3) or (Party.Name <> 'C') then
            Error('post saw %1 %2', Party.Id, Party.Name);
    end;
}

codeunit 88192 "NB XM Tests 53"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Write_W5_OtherVariableDeletesSecondRow()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Write 5", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;
}

xmlport 88159 "NB XR Write 6"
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
            var
                Other: Record "NB XM Shape";
            begin
                Party.Get(3);
            end;
        }
    }

    trigger OnPostXmlPort()
    begin
        if (Party.Id <> 3) or (Party.Name <> 'C') then
            Error('post saw %1 %2', Party.Id, Party.Name);
    end;
}

codeunit 88193 "NB XM Tests 54"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Write_W6_GetThirdRow()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Write 6", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>3</Id>|  <Name>C</Name>|</Party>');
    end;
}

xmlport 88160 "NB XR Write 7"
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
            var
                Other: Record "NB XM Shape";
            begin
                Party.Next();
            end;
        }
    }

    trigger OnPostXmlPort()
    begin
        if (Party.Id <> 3) or (Party.Name <> 'C') then
            Error('post saw %1 %2', Party.Id, Party.Name);
    end;
}

codeunit 88194 "NB XM Tests 55"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Write_W6_NextInBody()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Write 7", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>2</Id>|  <Name>B</Name>|</Party>');
    end;
}

xmlport 88161 "NB XR Write 8"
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
            var
                Other: Record "NB XM Shape";
            begin
                Party.SetRange(Name, 'C');
            end;
        }
    }

    trigger OnPostXmlPort()
    begin
        if (Party.Id <> 3) or (Party.Name <> 'C') then
            Error('post saw %1 %2', Party.Id, Party.Name);
    end;
}

codeunit 88195 "NB XM Tests 56"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Write_W7_SetRangeExcludesSecondRow()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Write 8", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;
}

xmlport 88162 "NB XR Write 9"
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
            var
                Other: Record "NB XM Shape";
            begin
                Party.SetCurrentKey(Name);
                Party.Ascending(false);
            end;
        }
    }

    trigger OnPostXmlPort()
    begin
        if (Party.Id <> 1) or (Party.Name <> 'A') then
            Error('post saw %1 %2', Party.Id, Party.Name);
    end;
}

codeunit 88196 "NB XM Tests 57"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Write_W8_SetCurrentKeyDescending()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Write 9", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;
}

xmlport 88163 "NB XR Write 10"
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
            var
                Other: Record "NB XM Shape";
            begin
                Other.Get(2);
                Other.Delete();
            end;
        }
    }
}

codeunit 88197 "NB XM Tests 58"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Write_TwoRows_NoPost()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR Write 10", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;
}
