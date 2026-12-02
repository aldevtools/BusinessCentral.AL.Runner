table 61850 "FP CHF TE"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Description; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 61851 "FP CHF E Holder"
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { } }
}

xmlport 61852 "FP CHF E Port"
{
    Direction = Export;
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            tableelement(RowEl; "FP CHF TE")
            {
                XmlName = 'Row';
                fieldattribute(Code; RowEl."Code") { }
            }
        }
    }
}

// Xmlport.Export is not kept: it still touches everything.
codeunit 61853 "FP CHF E Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP CHF TE";
        Holder: Record "FP CHF E Holder";
        Port: XmlPort "FP CHF E Port";
        Out: OutStream;
    begin
        Row."Code" := 'E';
        Row.Insert();
        Holder.Data.CreateOutStream(Out);
        Port.SetDestination(Out);
        Port.Export();
        Row.Description := 'exported';
        Row.Modify();
    end;
}
