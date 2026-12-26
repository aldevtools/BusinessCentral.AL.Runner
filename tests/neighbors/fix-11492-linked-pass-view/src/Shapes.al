table 78974 "NV Mid"
{
    fields { field(1; Id; Integer) { } field(2; Parent; Integer) { } }
    keys { key(PK; Id) { } }
}
xmlport 78967 "NV Ref Text"
{
    Direction = Export;
    Format = VariableText; TextEncoding = UTF8;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(H; "NV Head")
            {
                fieldelement(H0; H.Id) { }
                tableelement(L; "NV Line")
                {
                    LinkTable = H;
                    LinkFields = Parent = field(Ref);
                    MinOccurs = Zero;
                    fieldelement(L0; L.Id) { }
                    trigger OnPreXmlItem()
                    begin
                        S.AtHead(H, L);
                    end;

                    trigger OnAfterGetRecord()
                    begin
                        S.Row(L.Id);
                        S.At('G', L);
                    end;
                }
            }
        }
    }
    procedure Held()
    begin
        S.Held(L);
    end;

    var
        S: Codeunit "NV State";
}
xmlport 78968 "NV Between Xml"
{
    Direction = Export;
    Format = Xml; Encoding = UTF8;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(H; "NV Head")
            {
                fieldattribute(H0; H.Id) { }
                textelement(Lines)
                {
                    tableelement(L; "NV Line")
                    {
                        LinkTable = H;
                        LinkFields = Parent = field(Ref);
                        MinOccurs = Zero;
                        fieldattribute(L0; L.Id) { }
                        trigger OnPreXmlItem()
                        begin
                            S.AtHead(H, L);
                        end;

                        trigger OnAfterGetRecord()
                        begin
                            S.Row(L.Id);
                            S.At('G', L);
                        end;
                    }
                }
            }
        }
    }
    procedure Held()
    begin
        S.Held(L);
    end;

    var
        S: Codeunit "NV State";
}
xmlport 78969 "NV Two Up Text"
{
    Direction = Export;
    Format = VariableText; TextEncoding = UTF8;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(H; "NV Head")
            {
                fieldelement(H0; H.Id) { }
                tableelement(M; "NV Mid")
                {
                    LinkTable = H;
                    LinkFields = Parent = field(Ref);
                    MinOccurs = Zero;
                    fieldelement(M0; M.Id) { }
                    tableelement(L; "NV Line")
                    {
                        LinkTable = H;
                        LinkFields = Parent = field(Ref);
                        MinOccurs = Zero;
                        fieldelement(L0; L.Id) { }
                        trigger OnPreXmlItem()
                        begin
                            S.AtHead(H, L);
                        end;

                        trigger OnAfterGetRecord()
                        begin
                            S.Row(L.Id);
                            S.At('G', L);
                        end;
                    }
                }
            }
        }
    }
    procedure Held()
    begin
        S.Held(L);
    end;

    var
        S: Codeunit "NV State";
}
xmlport 78970 "NV Two Up Xml"
{
    Direction = Export;
    Format = Xml; Encoding = UTF8;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(H; "NV Head")
            {
                fieldattribute(H0; H.Id) { }
                tableelement(M; "NV Mid")
                {
                    LinkTable = H;
                    LinkFields = Parent = field(Ref);
                    MinOccurs = Zero;
                    fieldattribute(M0; M.Id) { }
                    tableelement(L; "NV Line")
                    {
                        LinkTable = H;
                        LinkFields = Parent = field(Ref);
                        MinOccurs = Zero;
                        fieldattribute(L0; L.Id) { }
                        trigger OnPreXmlItem()
                        begin
                            S.AtHead(H, L);
                        end;

                        trigger OnAfterGetRecord()
                        begin
                            S.Row(L.Id);
                            S.At('G', L);
                        end;
                    }
                }
            }
        }
    }
    procedure Held()
    begin
        S.Held(L);
    end;

    var
        S: Codeunit "NV State";
}
xmlport 78971 "NV Once Text"
{
    Direction = Export;
    Format = VariableText; TextEncoding = UTF8;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(H; "NV Head")
            {
                fieldelement(H0; H.Id) { }
                tableelement(L; "NV Line")
                {
                    LinkTable = H;
                    LinkFields = Parent = field(Ref);
                    MaxOccurs = Once; MinOccurs = Zero;
                    fieldelement(L0; L.Id) { }
                    trigger OnPreXmlItem()
                    begin
                        S.AtHead(H, L);
                    end;

                    trigger OnAfterGetRecord()
                    begin
                        S.Row(L.Id);
                        S.At('G', L);
                    end;
                }
            }
        }
    }
    procedure Held()
    begin
        S.Held(L);
    end;

    var
        S: Codeunit "NV State";
}
xmlport 78972 "NV Once Xml"
{
    Direction = Export;
    Format = Xml; Encoding = UTF8;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(H; "NV Head")
            {
                fieldattribute(H0; H.Id) { }
                tableelement(L; "NV Line")
                {
                    LinkTable = H;
                    LinkFields = Parent = field(Ref);
                    MaxOccurs = Once; MinOccurs = Zero;
                    fieldattribute(L0; L.Id) { }
                    trigger OnPreXmlItem()
                    begin
                        S.AtHead(H, L);
                    end;

                    trigger OnAfterGetRecord()
                    begin
                        S.Row(L.Id);
                        S.At('G', L);
                    end;
                }
            }
        }
    }
    procedure Held()
    begin
        S.Held(L);
    end;

    var
        S: Codeunit "NV State";
}
xmlport 78973 "NV Ref Xml"
{
    Direction = Export;
    Format = Xml; Encoding = UTF8;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(H; "NV Head")
            {
                fieldattribute(H0; H.Id) { }
                tableelement(L; "NV Line")
                {
                    LinkTable = H;
                    LinkFields = Parent = field(Ref);
                    MinOccurs = Zero;
                    fieldattribute(L0; L.Id) { }
                    trigger OnPreXmlItem()
                    begin
                        S.AtHead(H, L);
                    end;

                    trigger OnAfterGetRecord()
                    begin
                        S.Row(L.Id);
                        S.At('G', L);
                    end;
                }
            }
        }
    }
    procedure Held()
    begin
        S.Held(L);
    end;

    var
        S: Codeunit "NV State";
}
codeunit 78975 "NV Shapes"
{
    procedure RunPort(Name: Text; Given: Text; Twice: Boolean; Held: Boolean)
    var
        L: Record "NV Line";
        TempBlob: Codeunit "Temp Blob";
        S: Codeunit "NV State";
        OutS: OutStream;
        RefText: XmlPort "NV Ref Text";
        BetweenXml: XmlPort "NV Between Xml";
        TwoUpText: XmlPort "NV Two Up Text";
        TwoUpXml: XmlPort "NV Two Up Xml";
        OnceText: XmlPort "NV Once Text";
        OnceXml: XmlPort "NV Once Xml";
        RefXml: XmlPort "NV Ref Xml";
    begin
        S.Act(Given, L);
        TempBlob.CreateOutStream(OutS);
        case Name of
            'Ref Text':
                begin
                    if Given <> '' then
                        RefText.SetTableView(L);
                    RefText.SetDestination(OutS);
                    RefText.Export();
                    if Twice then begin
                        RefText.SetDestination(OutS);
                        RefText.Export();
                    end;
                    if Held then
                        RefText.Held();
                end;
            'Between Xml':
                begin
                    if Given <> '' then
                        BetweenXml.SetTableView(L);
                    BetweenXml.SetDestination(OutS);
                    BetweenXml.Export();
                    if Twice then begin
                        BetweenXml.SetDestination(OutS);
                        BetweenXml.Export();
                    end;
                    if Held then
                        BetweenXml.Held();
                end;
            'Two Up Text':
                begin
                    if Given <> '' then
                        TwoUpText.SetTableView(L);
                    TwoUpText.SetDestination(OutS);
                    TwoUpText.Export();
                    if Twice then begin
                        TwoUpText.SetDestination(OutS);
                        TwoUpText.Export();
                    end;
                    if Held then
                        TwoUpText.Held();
                end;
            'Two Up Xml':
                begin
                    if Given <> '' then
                        TwoUpXml.SetTableView(L);
                    TwoUpXml.SetDestination(OutS);
                    TwoUpXml.Export();
                    if Twice then begin
                        TwoUpXml.SetDestination(OutS);
                        TwoUpXml.Export();
                    end;
                    if Held then
                        TwoUpXml.Held();
                end;
            'Once Text':
                begin
                    if Given <> '' then
                        OnceText.SetTableView(L);
                    OnceText.SetDestination(OutS);
                    OnceText.Export();
                    if Twice then begin
                        OnceText.SetDestination(OutS);
                        OnceText.Export();
                    end;
                    if Held then
                        OnceText.Held();
                end;
            'Once Xml':
                begin
                    if Given <> '' then
                        OnceXml.SetTableView(L);
                    OnceXml.SetDestination(OutS);
                    OnceXml.Export();
                    if Twice then begin
                        OnceXml.SetDestination(OutS);
                        OnceXml.Export();
                    end;
                    if Held then
                        OnceXml.Held();
                end;
            'Ref Xml':
                begin
                    if Given <> '' then
                        RefXml.SetTableView(L);
                    RefXml.SetDestination(OutS);
                    RefXml.Export();
                    if Twice then begin
                        RefXml.SetDestination(OutS);
                        RefXml.Export();
                    end;
                    if Held then
                        RefXml.Held();
                end;
        end;
        Error('rows=%1', S.Got());
    end;
}
