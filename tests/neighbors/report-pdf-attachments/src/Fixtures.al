codeunit 98700 "PATN State"
{
    SingleInstance = true;

    var
        Scenario: Text;

    procedure Set(Value: Text)
    begin
        Scenario := Value;
    end;

    procedure Get(): Text
    begin
        exit(Scenario);
    end;
}

table 98700 "PATN Picture"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Files; Media) { }
        field(3; Data; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

report 98700 "PATN Report"
{
    DefaultLayout = RDLC;
    RDLCLayout = './reports/PATNReport.rdl';

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Value; Loop.Number) { }
        }
    }

    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        State: Codeunit "PATN State";
        Pdf: Codeunit "PDF Document";
        Blob: Codeunit "Temp Blob";
        OutStr: OutStream;
        InStr: InStream;
        Name: Text;
    begin
        case State.Get() of
            '':
                exit;
            'ONE', 'UNMEASURED':
                Name := 'factur-x.xml';
            // The server refuses this payload: ToJson makes it an electronic invoice, and its only file is not one.
            'PRIMOTHER':
                Name := 'other.xml';
        end;
        Blob.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText('<doc/>');
        Blob.CreateInStream(InStr);
        Pdf.Initialize();
        Pdf.AddAttachment(Name, Enum::"PDF Attach. Data Relationship"::Alternative, 'text/xml', InStr, 'desc', true);
        Pdf.ToJson(RenderingPayload);
        // A version that no test measured.
        if State.Get() = 'UNMEASURED' then
            RenderingPayload.Replace('version', '2.0');
    end;
}

// Attaches its own file, then runs "PATN Report", which attaches what `State` asks for, inside the same save.
report 98702 "PATN Outer"
{
    DefaultLayout = RDLC;
    RDLCLayout = './reports/PATNReport.rdl';

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Value; Loop.Number) { }
        }
    }

    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Pdf: Codeunit "PDF Document";
        Blob: Codeunit "Temp Blob";
        OutStr: OutStream;
        InStr: InStream;
    begin
        Blob.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText('<outer/>');
        Blob.CreateInStream(InStr);
        Pdf.Initialize();
        Pdf.AddAttachment('a.xml', Enum::"PDF Attach. Data Relationship"::Alternative, 'text/xml', InStr, 'desc', false);
        Pdf.ToJson(RenderingPayload);
    end;

    trigger OnPostReport()
    begin
        Report.Run(Report::"PATN Report", false);
    end;
}

report 98703 "PATN Outer No Trigger"
{
    DefaultLayout = RDLC;
    RDLCLayout = './reports/PATNReport.rdl';

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Value; Loop.Number) { }
        }
    }

    trigger OnPostReport()
    begin
        Report.Run(Report::"PATN Report", false);
    end;
}

// Runs a report whose extension attaches a file, inside a save that already read its own list.
report 98704 "PATN Outer Of Extension"
{
    DefaultLayout = RDLC;
    RDLCLayout = './reports/PATNReport.rdl';

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Value; Loop.Number) { }
        }
    }

    trigger OnPreRendering(var RenderingPayload: JsonObject)
    begin
    end;

    trigger OnPostReport()
    begin
        Report.Run(Report::"PATN Extended", false);
    end;
}

report 98705 "PATN Extended"
{
    DefaultLayout = RDLC;
    RDLCLayout = './reports/PATNReport.rdl';

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Value; Loop.Number) { }
        }
    }
}

reportextension 98700 "PATN Extended Ext" extends "PATN Extended"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Pdf: Codeunit "PDF Document";
        Blob: Codeunit "Temp Blob";
        OutStr: OutStream;
        InStr: InStream;
    begin
        Blob.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText('<ext/>');
        Blob.CreateInStream(InStr);
        Pdf.Initialize();
        Pdf.AddAttachment('ext.xml', Enum::"PDF Attach. Data Relationship"::Alternative, 'text/xml', InStr, 'desc', false);
        Pdf.ToJson(RenderingPayload);
    end;
}

report 98701 "PATN No Trigger"
{
    DefaultLayout = RDLC;
    RDLCLayout = './reports/PATNReport.rdl';

    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Value; Loop.Number) { }
        }
    }
}
