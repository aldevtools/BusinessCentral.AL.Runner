table 61810 "FP CHF TA"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Description; Text[100]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

xmlport 61811 "FP CHF A Port"
{
    Direction = Import;
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            tableelement(RowEl; "FP CHF TA")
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

// The shape of the CHF test app's install (issue 6924): list the app's resources, read one and import it through an
// xmlport instance (SetSource, Import) whose OnBeforeInsertRecord calls Skip.
codeunit 61812 "FP CHF A Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Port: XmlPort "FP CHF A Port";
        Names: List of [Text];
        Source: InStream;
    begin
        Names := NavApp.ListResources();
        NavApp.GetResource('suite.xml', Source);
        Port.SetSource(Source);
        Port.Import();
    end;
}
