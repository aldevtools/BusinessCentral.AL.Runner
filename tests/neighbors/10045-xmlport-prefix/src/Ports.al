table 50450 "NXP Item"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; Extra; Text[50]) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50449 "NXP Blob"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

xmlport 50451 "NXP All"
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
            tableelement(Item; "NXP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50452 "NXP All Three Fields"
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
            tableelement(Item; "NXP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Extra; Item.Extra) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50453 "NXP All Trigger"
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
            tableelement(Item; "NXP Item")
            {
                NamespacePrefix = 'p'; trigger OnBeforeInsertRecord() begin end;
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50454 "NXP All Lax"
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
            tableelement(Item; "NXP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50455 "NXP All MinOccurs"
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
            tableelement(Item; "NXP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; MinOccurs = Zero; }
            }
        }
    }
}

xmlport 50456 "NXP Two Ns"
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
            tableelement(Item; "NXP Item")
            {
                NamespacePrefix = 'q'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'q'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50457 "NXP Table Only"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            
            tableelement(Item; "NXP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { }
                fieldelement(Name; Item.Name) { }
            }
        }
    }
}

xmlport 50458 "NXP Fields Only"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            
            tableelement(Item; "NXP Item")
            {
                
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50459 "NXP Root Table One Field"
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
            tableelement(Item; "NXP Item")
            {
                NamespacePrefix = 'p'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { }
            }
        }
    }
}

xmlport 50460 "NXP One Field Of Two"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            
            tableelement(Item; "NXP Item")
            {
                
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { }
            }
        }
    }
}

xmlport 50461 "NXP Root Only Three Fields"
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
            tableelement(Item; "NXP Item")
            {
                
                fieldelement(Code; Item.Code) { }
                fieldelement(Name; Item.Name) { }
                fieldelement(Extra; Item.Extra) { }
            }
        }
    }
}

xmlport 50462 "NXP All XmlName"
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
            tableelement(Item; "NXP Item")
            {
                NamespacePrefix = 'p'; XmlName = 'Row'; 
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 50463 "NXP Root Only"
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
            tableelement(Item; "NXP Item")
            {
                
                fieldelement(Code; Item.Code) { }
                fieldelement(Name; Item.Name) { }
            }
        }
    }
}
