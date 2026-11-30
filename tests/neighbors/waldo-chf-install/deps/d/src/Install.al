table 61840 "FP CHF TD"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Description; Text[100]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

xmlport 61841 "FP CHF D Port"
{
    Direction = Import;
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            tableelement(RowEl; "FP CHF TD")
            {
                XmlName = 'Row';
                fieldattribute(Code; RowEl."Code") { }
                fieldattribute(Description; RowEl.Description) { }

                trigger OnBeforeInsertRecord()
                begin
                    if RowEl."Code" = 'SKIP' then
                        currXMLport.Skip();
                end;
            }
        }
    }
}

table 61843 "FP CHF D Holder"
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { } }
}

// The static form: Xmlport.Import with the port's id and a stream built in code.
codeunit 61842 "FP CHF D Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Holder: Record "FP CHF D Holder";
        Out: OutStream;
        Source: InStream;
    begin
        Holder.Data.CreateOutStream(Out);
        Out.WriteText('<Root><Row Code="D" Description="static import"/><Row Code="SKIP" Description="skipped"/></Root>');
        Holder.Data.CreateInStream(Source);
        Xmlport.Import(Xmlport::"FP CHF D Port", Source);
    end;
}
