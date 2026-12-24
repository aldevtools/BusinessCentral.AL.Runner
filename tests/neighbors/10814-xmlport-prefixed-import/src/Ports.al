// Import of documents with a namespace prefix next to the shapes of corpus:"LT XpW Import": where a document that is not
// well-formed breaks off, what a field element holds beside its text, and the declarations of a fields-only port.
table 50100 "NB XP Item"
{
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; Qty; Integer) { }
        field(4; Data; Blob) { }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

codeunit 50101 "NB XP Log"
{
    SingleInstance = true;

    var
        Trace: Text;
        TheDoc: Text;
        ThePort: Integer;

    procedure Setup(PortId: Integer; Doc: Text)
    begin
        Trace := '';
        ThePort := PortId;
        TheDoc := Doc;
    end;

    procedure Add(Line: Text)
    begin
        Trace += Line + ',';
    end;

    procedure Dump(): Text
    begin
        exit(Trace);
    end;

    procedure Doc(): Text
    begin
        exit(TheDoc);
    end;

    procedure PortId(): Integer
    begin
        exit(ThePort);
    end;
}

codeunit 50102 "NB XP Runner"
{
    trigger OnRun()
    var
        Holder: Record "NB XP Item" temporary;
        Log: Codeunit "NB XP Log";
        OutS: OutStream;
        InS: InStream;
    begin
        Holder.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Log.Doc());
        Holder.Data.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(Log.PortId(), InS);
    end;
}

xmlport 50110 "NB XP Strict"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p'; 
            tableelement(Item; "NB XP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                begin
                    Log.Add('Init');
                end;

                trigger OnBeforeInsertRecord()
                begin
                    Log.Add('Before ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                begin
                    Log.Add('After ' + Item.Code);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB XP Log";

    trigger OnPreXmlPort()
    begin
        Log.Add('Pre');
    end;

    trigger OnPostXmlPort()
    begin
        Log.Add('Post');
    end;
}

xmlport 50111 "NB XP Lax"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;
    UseLax = true;
    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p'; 
            tableelement(Item; "NB XP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                begin
                    Log.Add('Init');
                end;

                trigger OnBeforeInsertRecord()
                begin
                    Log.Add('Before ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                begin
                    Log.Add('After ' + Item.Code);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB XP Log";

    trigger OnPreXmlPort()
    begin
        Log.Add('Pre');
    end;

    trigger OnPostXmlPort()
    begin
        Log.Add('Post');
    end;
}

xmlport 50112 "NB XP Two"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp', q = 'urn:xq';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p'; 
            tableelement(Item; "NB XP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'q'; }
                trigger OnAfterInitRecord()
                begin
                    Log.Add('Init');
                end;

                trigger OnBeforeInsertRecord()
                begin
                    Log.Add('Before ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                begin
                    Log.Add('After ' + Item.Code);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB XP Log";

    trigger OnPreXmlPort()
    begin
        Log.Add('Pre');
    end;

    trigger OnPostXmlPort()
    begin
        Log.Add('Post');
    end;
}

xmlport 50113 "NB XP Attr"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p'; 
            tableelement(Item; "NB XP Item")
            {
                NamespacePrefix = 'p'; 
                fieldattribute(Code; Item.Code) { }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                begin
                    Log.Add('Init');
                end;

                trigger OnBeforeInsertRecord()
                begin
                    Log.Add('Before ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                begin
                    Log.Add('After ' + Item.Code);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB XP Log";

    trigger OnPreXmlPort()
    begin
        Log.Add('Pre');
    end;

    trigger OnPostXmlPort()
    begin
        Log.Add('Post');
    end;
}

xmlport 50114 "NB XP Break"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p'; 
            tableelement(Item; "NB XP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                begin
                    Log.Add('Init');
                end;

                trigger OnBeforeInsertRecord()
                begin
                    Log.Add('Before ' + Item.Code);
                    if Item.Code = 'R2' then
                        currXMLport.Break();
                end;

                trigger OnAfterInsertRecord()
                begin
                    Log.Add('After ' + Item.Code);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB XP Log";

    trigger OnPreXmlPort()
    begin
        Log.Add('Pre');
    end;

    trigger OnPostXmlPort()
    begin
        Log.Add('Post');
    end;
}

xmlport 50115 "NB XP Quit"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p'; 
            tableelement(Item; "NB XP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                begin
                    Log.Add('Init');
                end;

                trigger OnBeforeInsertRecord()
                begin
                    Log.Add('Before ' + Item.Code);
                    if Item.Code = 'R2' then
                        currXMLport.Quit();
                end;

                trigger OnAfterInsertRecord()
                begin
                    Log.Add('After ' + Item.Code);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB XP Log";

    trigger OnPreXmlPort()
    begin
        Log.Add('Pre');
    end;

    trigger OnPostXmlPort()
    begin
        Log.Add('Post');
    end;
}

xmlport 50116 "NB XP Optional First"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p'; 
            tableelement(Item; "NB XP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; MinOccurs = Zero; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                begin
                    Log.Add('Init');
                end;

                trigger OnBeforeInsertRecord()
                begin
                    Log.Add('Before ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                begin
                    Log.Add('After ' + Item.Code);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB XP Log";

    trigger OnPreXmlPort()
    begin
        Log.Add('Pre');
    end;

    trigger OnPostXmlPort()
    begin
        Log.Add('Post');
    end;
}

xmlport 50117 "NB XP Fields Only"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            tableelement(Item; "NB XP Item")
            {
                    fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                trigger OnBeforeInsertRecord()
                begin
                    Log.Add('Before ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                begin
                    Log.Add('After ' + Item.Code);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB XP Log";

    trigger OnPreXmlPort()
    begin
        Log.Add('Pre');
    end;

    trigger OnPostXmlPort()
    begin
        Log.Add('Post');
    end;
}

xmlport 50118 "NB XP One"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p'; 
            tableelement(Item; "NB XP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                begin
                    Log.Add('Init');
                end;

                trigger OnBeforeInsertRecord()
                begin
                    Log.Add('Before ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                begin
                    Log.Add('After ' + Item.Code);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB XP Log";

    trigger OnPreXmlPort()
    begin
        Log.Add('Pre');
    end;

    trigger OnPostXmlPort()
    begin
        Log.Add('Post');
    end;
}

xmlport 50119 "NB XP Skip"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p'; 
            tableelement(Item; "NB XP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                begin
                    Log.Add('Init');
                end;

                trigger OnBeforeInsertRecord()
                begin
                    Log.Add('Before ' + Item.Code);
                    if Item.Code = 'R2' then
                        currXMLport.Skip();
                end;

                trigger OnAfterInsertRecord()
                begin
                    Log.Add('After ' + Item.Code);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB XP Log";

    trigger OnPreXmlPort()
    begin
        Log.Add('Pre');
    end;

    trigger OnPostXmlPort()
    begin
        Log.Add('Post');
    end;
}
