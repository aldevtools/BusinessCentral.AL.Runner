table 61870 "FP CHF TG"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Description; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 61871 "FP CHF G Holder"
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { } }
}

xmlport 61872 "FP CHF G Port"
{
    Direction = Import;
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            tableelement(RowEl; "FP CHF TG")
            {
                XmlName = 'Row';
                fieldattribute(Code; RowEl."Code") { }

                trigger OnBeforeInsertRecord()
                begin
                    if RowEl."Code" = 'STOP' then
                        currXMLport.Break();
                end;
            }
        }
    }
}

// An import whose trigger calls Break: Import is kept, Break is not, so the install still touches everything.
codeunit 61873 "FP CHF G Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Holder: Record "FP CHF G Holder";
        Port: XmlPort "FP CHF G Port";
        Out: OutStream;
        Source: InStream;
    begin
        Holder.Data.CreateOutStream(Out);
        Out.WriteText('<Root><Row Code="G"/><Row Code="STOP"/><Row Code="AFTER"/></Root>');
        Holder.Data.CreateInStream(Source);
        Port.SetSource(Source);
        Port.Import();
    end;
}
