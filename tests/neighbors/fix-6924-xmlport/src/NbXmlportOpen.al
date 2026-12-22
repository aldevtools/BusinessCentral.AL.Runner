// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-maxoccurs-property
// Scope: in-scope
// local object: neighbors of the al-runner issue 6924 root Once/Zero export, fix round 4: bodies of OnAfterGetRecord whose operation
//   no corpus cell measures (Reset, key assign, Rename, SetFilter or SetRange on the key field, Init, TransferFields, Validate, a
//   procedure that does one of them). Main refuses the root; head keeps main's refusal (follow-up issue: measure them). No test asserts a
//   result: the value on BC is not measured.
// Fixtures used: table 88100 and helper codeunit 88139 (NbXmlportNeighbors.al), xmlports 88164-88175, codeunits 88199, 88210, 88211, test codeunits 88198 and 88153 (the log call alone, so no refused test runs before it).
// BC versions: 27, 28, 29

xmlport 88164 "NB XR Open 1"
{
    // W9: Reset of the record (the caller's filter dropped)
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
                Party.Reset();
            end;
        }
    }
}

xmlport 88165 "NB XR Open 2"
{
    // W11: a key field assigned without Modify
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
                Party.Id := 9;
            end;
        }
    }
}

xmlport 88166 "NB XR Open 3"
{
    // W12: Rename of the current row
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
                Party.Rename(9);
            end;
        }
    }
}

xmlport 88167 "NB XR Open 4"
{
    // SetFilter on the key field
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
                Party.SetFilter(Id, '>1');
            end;
        }
    }
}

xmlport 88168 "NB XR Open 5"
{
    // SetRange on the key field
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
                Party.SetRange(Id, 2, 3);
            end;
        }
    }
}

xmlport 88169 "NB XR Open 6"
{
    // Init of the record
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
                Party.Init();
            end;
        }
    }
}

xmlport 88170 "NB XR Open 7"
{
    // TransferFields from another row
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
                Other.Get(3);
                Party.TransferFields(Other);
            end;
        }
    }
}

xmlport 88171 "NB XR Open 8"
{
    // Validate of a non-key field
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
                Party.Validate(Name, 'X');
            end;
        }
    }
}

xmlport 88172 "NB XR Open 9"
{
    // a local procedure that resets the record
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
                ResetParty();
            end;
        }
    }

    local procedure ResetParty()
    begin
        Party.Reset();
    end;
}

xmlport 88173 "NB XR Log Call"
{
    // The measured shape of the log codeunit of corpus PR 2016: a procedure that touches no record, in a body and in a case.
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
                Log.Add('agr:' + Party.Name);
                case Log.GetMode() of
                    0:
                        Party.Name := 'X';
                end;
            end;
        }
    }

    var
        Log: Codeunit "NB XM Log";
}

xmlport 88174 "NB XR Open 10"
{
    // a direct call of an event publisher (its subscriber deletes rows of the table)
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
                Pub.OnRaise();
            end;
        }
    }

    var
        Pub: Codeunit "NB XM Pub";
}

xmlport 88175 "NB XR Open 11"
{
    // a call of a plain procedure that calls an event publisher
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
                ViaProcedure();
            end;
        }
    }

    var
        Pub: Codeunit "NB XM Pub";

    local procedure ViaProcedure()
    begin
        Pub.Raise();
    end;
}

codeunit 88210 "NB XM Pub"
{
    procedure Raise()
    begin
        OnRaise();
    end;

    [IntegrationEvent(false, false)]
    procedure OnRaise()
    begin
    end;
}

codeunit 88211 "NB XM Pub Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB XM Pub", 'OnRaise', '', false, false)]
    local procedure OnRaiseDeleteAll()
    var
        Other: Record "NB XM Shape";
    begin
        Other.DeleteAll();
    end;
}

codeunit 88199 "NB XM Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        Mode: Integer;

    procedure Add(Line: Text)
    begin
        if Lines <> '' then
            Lines += '|';
        Lines += Line;
    end;

    procedure GetMode(): Integer
    begin
        exit(Mode);
    end;
}

codeunit 88198 "NB XM Tests 59"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Open_Reset()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Open 1", Shape, Buf);
    end;

    [Test]
    procedure Root_Zero_Open_KeyAssign()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Open 2", Shape, Buf);
    end;

    [Test]
    procedure Root_Zero_Open_Rename()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Open 3", Shape, Buf);
    end;

    [Test]
    procedure Root_Zero_Open_SetFilterKey()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Open 4", Shape, Buf);
    end;

    [Test]
    procedure Root_Zero_Open_SetRangeKey()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Open 5", Shape, Buf);
    end;

    [Test]
    procedure Root_Zero_Open_Init()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Open 6", Shape, Buf);
    end;

    [Test]
    procedure Root_Zero_Open_TransferFields()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Open 7", Shape, Buf);
    end;

    [Test]
    procedure Root_Zero_Open_Validate()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Open 8", Shape, Buf);
    end;

    [Test]
    procedure Root_Zero_Open_ProcedureCall()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Open 9", Shape, Buf);
    end;

    [Test]
    procedure Root_Zero_Open_PublisherCall()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Open 10", Shape, Buf);
    end;

    [Test]
    procedure Root_Zero_Open_ProcedureCallsPublisher()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.SeedThree();
        Helper.ExportXml(Xmlport::"NB XR Open 11", Shape, Buf);
    end;
}

codeunit 88153 "NB XM Tests 60"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_LogCall()
    var
        Shape: Record "NB XM Shape";
        Buf: Record "NB XM Blob";
    begin
        Helper.Seed();
        Helper.ExportXml(Xmlport::"NB XR Log Call", Shape, Buf);
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>X</Name>|</Party>');
    end;
}
