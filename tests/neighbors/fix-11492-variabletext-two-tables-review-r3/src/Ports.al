// The ports of the "XTSWrite" tests: one table element over three records, whose triggers write its record.
xmlport 78961 "XTSW Var"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8; FieldDelimiter = '<None>'; FieldSeparator = ','; RecordSeparator = '!'; TableSeparator = '#';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "XTS WHead")
            {
                MinOccurs = Zero;
                fieldelement(F0; H.Id)
                {
                    trigger OnBeforePassField()
                    begin
                        if S.Field(H, 0) then
                            currXMLport.Quit();
                    end;
                }
                fieldelement(F1; H.Name)
                {
                    trigger OnBeforePassField()
                    begin
                        if S.Field(H, 1) then
                            currXMLport.Quit();
                    end;
                }
                trigger OnPreXmlItem()
                begin
                    S.Pre();
                end;

                trigger OnAfterGetRecord()
                begin
                    if S.Get(H) then
                        currXMLport.Break();
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        S.Post(H);
    end;

    var
        S: Codeunit "XTSW State";
}

xmlport 78962 "XTSW Xml"
{
    Direction = Export;
    Format = Xml;
    UseRequestPage = false;
    

    schema
    {
        textelement(Root)
        {
            tableelement(H; "XTS WHead")
            {
                MinOccurs = Zero;
                fieldelement(F0; H.Id)
                {
                    trigger OnBeforePassField()
                    begin
                        if S.Field(H, 0) then
                            currXMLport.Quit();
                    end;
                }
                fieldelement(F1; H.Name)
                {
                    trigger OnBeforePassField()
                    begin
                        if S.Field(H, 1) then
                            currXMLport.Quit();
                    end;
                }
                trigger OnPreXmlItem()
                begin
                    S.Pre();
                end;

                trigger OnAfterGetRecord()
                begin
                    if S.Get(H) then
                        currXMLport.Break();
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        S.Post(H);
    end;

    var
        S: Codeunit "XTSW State";
}
