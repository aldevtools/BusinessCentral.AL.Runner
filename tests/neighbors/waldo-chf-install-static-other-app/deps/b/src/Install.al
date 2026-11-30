table 61920 "FP CHS TB"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Description; Text[100]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

// No trigger: an import through it runs none of B's code.
xmlport 61921 "FP CHS B Port"
{
    Direction = Import;
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            tableelement(RowEl; "FP CHS TB")
            {
                XmlName = 'Row';
                fieldattribute(Code; RowEl."Code") { }
                fieldattribute(Description; RowEl.Description) { }
            }
        }
    }
}

codeunit 61922 "FP CHS B Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP CHS TB";
    begin
        Row."Code" := 'B';
        Row.Description := 'install of b';
        Row.Insert();
    end;
}
