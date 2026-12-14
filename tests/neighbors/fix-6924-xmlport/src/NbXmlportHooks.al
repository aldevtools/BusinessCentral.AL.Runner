// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-maxoccurs-property
// Scope: in-scope
// local object: neighbors of the al-runner issue 6924 root Once/Zero export: Modify or Delete of the root table in OnAfterGetRecord when
//   the table has an OnModify trigger with a body, or a subscriber to OnAfterModifyEvent. Those get the record by var and the
//   corpus cells do not measure them (al-runner issue 10438): main's refusal stays, so the tests do not differ from main.
// Fixtures used: tables 88200-88201, xmlports 88200-88201, test codeunits 88200-88201, subscriber codeunit 88202.
// BC versions: 27, 28, 29

table 88200 "NB XM Hooked A"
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

    trigger OnModify()
    begin
        Kind := 'M';
    end;
}

table 88201 "NB XM Hooked B"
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

xmlport 88200 "NB XR Hook Trigger"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Hooked A")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }

            trigger OnAfterGetRecord()
            begin
                Party.Name := 'X';
                Party.Modify();
            end;
        }
    }
}

xmlport 88201 "NB XR Hook Event"
{
    Format = Xml;
    FormatEvaluate = Legacy;
    Direction = Export;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        tableelement(Party; "NB XM Hooked B")
        {
            MaxOccurs = Once;
            MinOccurs = Zero;
            fieldelement(Id; Party.Id) { }
            fieldelement(Name; Party.Name) { }

            trigger OnAfterGetRecord()
            begin
                Party.Name := 'X';
                Party.Modify();
            end;
        }
    }
}

codeunit 88200 "NB XM Tests 61"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Write_ModifyWithOnModifyTrigger()
    var
        Hooked: Record "NB XM Hooked A";
        Buf: Record "NB XM Blob";
        OutS: OutStream;
    begin
        Hooked.Id := 1;
        Hooked.Name := 'A';
        Hooked.Insert();
        Hooked.Id := 2;
        Hooked.Name := 'B';
        Hooked.Insert();
        Buf.Code := 'X';
        Buf.Data.CreateOutStream(OutS);
        Xmlport.Export(Xmlport::"NB XR Hook Trigger", OutS, Hooked);
        Buf.Insert();
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;
}

codeunit 88201 "NB XM Tests 62"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB XM Helper";

    [Test]
    procedure Root_Zero_Write_ModifyWithAfterModifySubscriber()
    var
        Hooked: Record "NB XM Hooked B";
        Buf: Record "NB XM Blob";
        OutS: OutStream;
    begin
        Hooked.Id := 1;
        Hooked.Name := 'A';
        Hooked.Insert();
        Hooked.Id := 2;
        Hooked.Name := 'B';
        Hooked.Insert();
        Buf.Code := 'X';
        Buf.Data.CreateOutStream(OutS);
        Xmlport.Export(Xmlport::"NB XR Hook Event", OutS, Hooked);
        Buf.Insert();
        Helper.Check(Buf, '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|<Party>|  <Id>1</Id>|  <Name>A</Name>|</Party>');
    end;
}

codeunit 88202 "NB XM Hook Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB XM Hooked B", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnAfterModify(var Rec: Record "NB XM Hooked B")
    begin
        Rec.Kind := 'S';
    end;
}
