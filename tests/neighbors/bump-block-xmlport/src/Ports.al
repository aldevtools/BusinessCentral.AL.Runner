table 50480 "NXB Item"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; Qty; Integer) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50481 "NXB Blob"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// the measured layout: root, table and field elements with the prefix p (XpPrefixedImportWhole.al xmlport 74157)
xmlport 50482 "NXB Three Fields"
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
            tableelement(Item; "NXB Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

// two field elements: the layout of the measured cells has three
xmlport 50483 "NXB Two Fields"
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
            tableelement(Item; "NXB Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
            }
        }
    }
}

codeunit 50489 "NXB Insert Counter"
{
    SingleInstance = true;

    var
        Inserts: Integer;

    procedure Reset()
    begin
        Inserts := 0;
    end;

    procedure Count(): Integer
    begin
        exit(Inserts);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXB Item", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "NXB Item")
    begin
        Inserts += 1;
    end;
}
