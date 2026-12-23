// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-namespaces-property
// Scope: in-scope
// Fixtures used: none; every object here is local
// local object: the port's own definition (its Namespaces, its element nesting and its default namespace properties) is what the tests of XpNestedNsDepthTests.al, XpNestedNsAttrTableTests.al, XpNestedNsPrefixTests.al and XpNestedNsImportTests.al measure
// Probe: the ports, the row table and the log of those test files (al-runner issue 10851).
// BC versions: 27, 28, 29

table 74790 "LT XNS Row"
{
    // local object: the exported rows are what the table element cells measure
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 74782 "LT XNS Log"
{
    // local object: records the values the import assigns to the text elements
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(ElementName: Text; Value: Text)
    begin
        Entries += ElementName + '=' + Value + ';';
    end;

    procedure Clear()
    begin
        Entries := '';
    end;

    procedure Text(): Text
    begin
        exit(Entries);
    end;
}

// Cell D1: depth 1: root > Status (the layout of XpUnusedNsPrefix.al).
xmlport 74700 "LT XNS D1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                trigger OnBeforePassVariable()
                begin
                    Status := 'ok';
                end;
            }
        }
    }
}

// Cell D2: depth 2: root > Status > Severity (the reporter).
xmlport 74701 "LT XNS D2"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell D3: depth 3: root > Status > Detail > Severity.
xmlport 74702 "LT XNS D3"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Detail)
                {
                    textelement(Severity)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Severity := 'ok';
                        end;
                    }
                }
            }
        }
    }
}

// Cell D4: depth 4.
xmlport 74703 "LT XNS D4"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Detail)
                {
                    textelement(Reason)
                    {
                        textelement(Severity)
                        {
                            trigger OnBeforePassVariable()
                            begin
                                Severity := 'ok';
                            end;
                        }
                    }
                }
            }
        }
    }
}

// Cell L1: two leaves at depth 1.
xmlport 74704 "LT XNS L1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                trigger OnBeforePassVariable()
                begin
                    Status := 'status';
                end;
            }
            textelement(Severity)
            {
                trigger OnBeforePassVariable()
                begin
                    Severity := 'severity';
                end;
            }
        }
    }
}

// Cell L2: depth 2, two leaves in one group.
xmlport 74705 "LT XNS L2"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
                textelement(Detail)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Detail := 'detail';
                    end;
                }
            }
        }
    }
}

// Cell L3: depth 2, three leaves in one group.
xmlport 74706 "LT XNS L3"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
                textelement(Detail)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Detail := 'detail';
                    end;
                }
                textelement(Reason)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Reason := 'reason';
                    end;
                }
            }
        }
    }
}

// Cell L4: depth 3, two leaves in the inner group.
xmlport 74707 "LT XNS L4"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Detail)
                {
                    textelement(Severity)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Severity := 'severity';
                        end;
                    }
                    textelement(Reason)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Reason := 'reason';
                        end;
                    }
                }
            }
        }
    }
}

// Cell M1: a leaf and a group with a leaf below the root.
xmlport 74708 "LT XNS M1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Hint)
            {
                trigger OnBeforePassVariable()
                begin
                    Hint := 'hint';
                end;
            }
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
            }
        }
    }
}

// Cell M2: two groups with one leaf each.
xmlport 74709 "LT XNS M2"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
            }
            textelement(Detail)
            {
                textelement(Reason)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Reason := 'reason';
                    end;
                }
            }
        }
    }
}

// Cell M3: a group with a leaf and an inner group.
xmlport 74710 "LT XNS M3"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
                textelement(Detail)
                {
                    textelement(Reason)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Reason := 'reason';
                        end;
                    }
                }
            }
        }
    }
}

// Cell M4: a group with two inner groups.
xmlport 74711 "LT XNS M4"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Detail)
                {
                    textelement(Severity)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Severity := 'severity';
                        end;
                    }
                }
                textelement(Reason)
                {
                    textelement(Hint)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Hint := 'hint';
                        end;
                    }
                }
            }
        }
    }
}

// Cell M5: group first, leaf after it, at the root.
xmlport 74712 "LT XNS M5"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
            }
            textelement(Hint)
            {
                trigger OnBeforePassVariable()
                begin
                    Hint := 'hint';
                end;
            }
        }
    }
}

// Cell G0: depth 1 element with no trigger and no children.
xmlport 74713 "LT XNS G0"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status) { }
        }
    }
}

// Cell G1: group with a child that has no trigger.
xmlport 74714 "LT XNS G1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity) { }
            }
        }
    }
}

// Cell G2: group with its own trigger and a child.
xmlport 74715 "LT XNS G2"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
                trigger OnBeforePassVariable()
                begin
                    Status := 'grp';
                end;
            }
        }
    }
}

// Cell G3: leaf with an empty value, depth 2.
xmlport 74716 "LT XNS G3"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := '';
                    end;
                }
            }
        }
    }
}

// Cell G4: two leaves, one empty, depth 2.
xmlport 74717 "LT XNS G4"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := '';
                    end;
                }
                textelement(Detail)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Detail := 'detail';
                    end;
                }
            }
        }
    }
}

// Cell A1: root text attribute, group, leaf.
xmlport 74718 "LT XNS A1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textattribute(Ver)
            {
                trigger OnBeforePassVariable()
                begin
                    Ver := 'v1';
                end;
            }
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
            }
        }
    }
}

// Cell A2: text attribute on the group, leaf below.
xmlport 74719 "LT XNS A2"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textattribute(Ver)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Ver := 'v1';
                    end;
                }
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
            }
        }
    }
}

// Cell A3: text attribute on a leaf at depth 2.
xmlport 74720 "LT XNS A3"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    textattribute(Ver)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Ver := 'v1';
                        end;
                    }
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell A4: text attribute with the second prefix on the group.
xmlport 74721 "LT XNS A4"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textattribute(Ver)
                {
                    NamespacePrefix = 'xsi';
                    trigger OnBeforePassVariable()
                    begin
                        Ver := 'v1';
                    end;
                }
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
            }
        }
    }
}

// Cell A5: text attribute on a leaf at depth 1.
xmlport 74722 "LT XNS A5"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textattribute(Ver)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Ver := 'v1';
                    end;
                }
                trigger OnBeforePassVariable()
                begin
                    Status := 'ok';
                end;
            }
        }
    }
}

// Cell A6: text attributes on root and group, depth 3.
xmlport 74723 "LT XNS A6"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textattribute(Ver)
            {
                trigger OnBeforePassVariable()
                begin
                    Ver := 'v1';
                end;
            }
            textelement(Status)
            {
                textattribute(Lvl)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Lvl := 'v2';
                    end;
                }
                textelement(Detail)
                {
                    textelement(Severity)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Severity := 'severity';
                        end;
                    }
                }
            }
        }
    }
}

// Cell T1: table element below the root, field attribute and field element (the layout of XpUnusedNsPrefix.al).
xmlport 74724 "LT XNS T1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            tableelement(Rw; "LT XNS Row")
            {
                XmlName = 'Item';
                fieldattribute(Id; Rw.Id) { }
                fieldelement(Name; Rw.Name) { }
            }
        }
    }
}

// Cell T2: table element below a group.
xmlport 74725 "LT XNS T2"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                tableelement(Rw; "LT XNS Row")
                {
                    XmlName = 'Item';
                    fieldattribute(Id; Rw.Id) { }
                    fieldelement(Name; Rw.Name) { }
                }
            }
        }
    }
}

// Cell T3: table element with two field elements below the root.
xmlport 74726 "LT XNS T3"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            tableelement(Rw; "LT XNS Row")
            {
                XmlName = 'Item';
                fieldelement(Id; Rw.Id) { }
                fieldelement(Name; Rw.Name) { }
            }
        }
    }
}

// Cell T4: table element below two groups.
xmlport 74727 "LT XNS T4"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Detail)
                {
                    tableelement(Rw; "LT XNS Row")
                    {
                        XmlName = 'Item';
                        fieldattribute(Id; Rw.Id) { }
                        fieldelement(Name; Rw.Name) { }
                    }
                }
            }
        }
    }
}

// Cell T5: a text leaf and a table element below the root.
xmlport 74728 "LT XNS T5"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Hint)
            {
                trigger OnBeforePassVariable()
                begin
                    Hint := 'hint';
                end;
            }
            tableelement(Rw; "LT XNS Row")
            {
                XmlName = 'Item';
                fieldattribute(Id; Rw.Id) { }
                fieldelement(Name; Rw.Name) { }
            }
        }
    }
}

// Cell T6: table element below a group, a text leaf after it.
xmlport 74729 "LT XNS T6"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                tableelement(Rw; "LT XNS Row")
                {
                    XmlName = 'Item';
                    fieldattribute(Id; Rw.Id) { }
                    fieldelement(Name; Rw.Name) { }
                }
            }
            textelement(Hint)
            {
                trigger OnBeforePassVariable()
                begin
                    Hint := 'hint';
                end;
            }
        }
    }
}

// Cell T7: text group with a leaf inside a table element.
xmlport 74730 "LT XNS T7"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            tableelement(Rw; "LT XNS Row")
            {
                XmlName = 'Item';
                fieldattribute(Id; Rw.Id) { }
                textelement(Status)
                {
                    textelement(Severity)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Severity := 'severity';
                        end;
                    }
                }
                fieldelement(Name; Rw.Name) { }
            }
        }
    }
}

// Cell T8: table element below a group, no rows.
xmlport 74731 "LT XNS T8"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                tableelement(Rw; "LT XNS Row")
                {
                    XmlName = 'Item';
                    fieldattribute(Id; Rw.Id) { }
                    fieldelement(Name; Rw.Name) { }
                }
            }
        }
    }
}

// Cell T9: table element below the root, no rows.
xmlport 74732 "LT XNS T9"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            tableelement(Rw; "LT XNS Row")
            {
                XmlName = 'Item';
                fieldattribute(Id; Rw.Id) { }
                fieldelement(Name; Rw.Name) { }
            }
        }
    }
}

// Cell T10: table element below a group, one row.
xmlport 74733 "LT XNS T10"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                tableelement(Rw; "LT XNS Row")
                {
                    XmlName = 'Item';
                    fieldattribute(Id; Rw.Id) { }
                    fieldelement(Name; Rw.Name) { }
                }
            }
        }
    }
}

// Cell T11: table element with a text leaf inside, below a group.
xmlport 74734 "LT XNS T11"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                tableelement(Rw; "LT XNS Row")
                {
                    XmlName = 'Item';
                    textelement(Tag)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Tag := 'tag';
                        end;
                    }
                    fieldelement(Name; Rw.Name) { }
                }
            }
        }
    }
}

// Cell P1: xsi on the group, depth 2.
xmlport 74735 "LT XNS P1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                NamespacePrefix = 'xsi';
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
            }
        }
    }
}

// Cell P2: xsi on the leaf, depth 2.
xmlport 74736 "LT XNS P2"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    NamespacePrefix = 'xsi';
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
            }
        }
    }
}

// Cell P3: xsd on the group and xsi on the leaf.
xmlport 74737 "LT XNS P3"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                NamespacePrefix = 'xsd';
                textelement(Severity)
                {
                    NamespacePrefix = 'xsi';
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
            }
        }
    }
}

// Cell P4: xsd on the root, depth 2.
xmlport 74738 "LT XNS P4"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            NamespacePrefix = 'xsd';
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
            }
        }
    }
}

// Cell P5: xsd on the root, xsi on the depth 2 leaf.
xmlport 74739 "LT XNS P5"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            NamespacePrefix = 'xsd';
            textelement(Status)
            {
                textelement(Severity)
                {
                    NamespacePrefix = 'xsi';
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
            }
        }
    }
}

// Cell P6: xsi on the depth 3 leaf.
xmlport 74740 "LT XNS P6"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Detail)
                {
                    textelement(Severity)
                    {
                        NamespacePrefix = 'xsi';
                        trigger OnBeforePassVariable()
                        begin
                            Severity := 'severity';
                        end;
                    }
                }
            }
        }
    }
}

// Cell P7: xsi on the middle group, depth 3.
xmlport 74741 "LT XNS P7"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Detail)
                {
                    NamespacePrefix = 'xsi';
                    textelement(Severity)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Severity := 'severity';
                        end;
                    }
                }
            }
        }
    }
}

// Cell P8: xsi on the second leaf of a group.
xmlport 74742 "LT XNS P8"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
                textelement(Detail)
                {
                    NamespacePrefix = 'xsi';
                    trigger OnBeforePassVariable()
                    begin
                        Detail := 'detail';
                    end;
                }
            }
        }
    }
}

// Cell P9: both prefixes used, one per leaf of a group.
xmlport 74743 "LT XNS P9"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    NamespacePrefix = 'xsd';
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
                textelement(Detail)
                {
                    NamespacePrefix = 'xsi';
                    trigger OnBeforePassVariable()
                    begin
                        Detail := 'detail';
                    end;
                }
            }
        }
    }
}

// Cell N1: one unused prefix, depth 2.
xmlport 74744 "LT XNS N1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell N3: three unused prefixes, depth 2.
xmlport 74745 "LT XNS N3"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance', "lt" = 'urn:lt:xns:third';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell N4: prefixes in the other order, depth 2.
xmlport 74746 "LT XNS N4"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsi" = 'http://www.w3.org/2001/XMLSchema-instance', "xsd" = 'http://www.w3.org/2001/XMLSchema';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell N5: other prefix names and uris, depth 2.
xmlport 74747 "LT XNS N5"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:a', "bb" = 'urn:lt:xns:b';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell N6: a prefix with the default namespace uri, depth 2.
xmlport 74748 "LT XNS N6"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'urn:lt:xns:response', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell N7: two prefixes with one uri, depth 2.
xmlport 74749 "LT XNS N7"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell N8: a prefix with the namespace of the port itself, depth 2.
xmlport 74750 "LT XNS N8"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'urn:microsoft-dynamics-nav/xmlports/x74750', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell N9: one prefix with the default namespace uri, depth 1.
xmlport 74751 "LT XNS N9"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'urn:lt:xns:response';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                trigger OnBeforePassVariable()
                begin
                    Status := 'ok';
                end;
            }
        }
    }
}

// Cell N10: no Namespaces, depth 2.
xmlport 74752 "LT XNS N10"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell N11: a prefix with the namespace of the port itself, depth 1.
xmlport 74753 "LT XNS N11"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'urn:microsoft-dynamics-nav/xmlports/x74753';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                trigger OnBeforePassVariable()
                begin
                    Status := 'ok';
                end;
            }
        }
    }
}

// Cell Z1: no DefaultNamespace, no UseDefaultNamespace, depth 2.
xmlport 74754 "LT XNS Z1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell Z2: DefaultNamespace, UseDefaultNamespace = false, depth 2.
xmlport 74755 "LT XNS Z2"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = false;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell Z3: UseDefaultNamespace = true, no DefaultNamespace, depth 2.
xmlport 74756 "LT XNS Z3"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell Z4: no default namespace properties, depth 3.
xmlport 74757 "LT XNS Z4"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Detail)
                {
                    textelement(Severity)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Severity := 'ok';
                        end;
                    }
                }
            }
        }
    }
}

// Cell Z5: DefaultNamespace, UseDefaultNamespace = false, depth 3.
xmlport 74758 "LT XNS Z5"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = false;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Detail)
                {
                    textelement(Severity)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Severity := 'ok';
                        end;
                    }
                }
            }
        }
    }
}

// Cell Z6: UseDefaultNamespace = true, no DefaultNamespace, depth 3.
xmlport 74759 "LT XNS Z6"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Detail)
                {
                    textelement(Severity)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Severity := 'ok';
                        end;
                    }
                }
            }
        }
    }
}

// Cell Z7: DefaultNamespace alone, no UseDefaultNamespace, depth 2.
xmlport 74760 "LT XNS Z7"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell Z8: no default namespace properties, two leaves in a group.
xmlport 74761 "LT XNS Z8"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
                textelement(Detail)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Detail := 'detail';
                    end;
                }
            }
        }
    }
}

// Cell E1: UTF-16, depth 2.
xmlport 74762 "LT XNS E1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF16;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell E2: UTF-16, depth 3, two leaves.
xmlport 74763 "LT XNS E2"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF16;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Detail)
                {
                    textelement(Severity)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Severity := 'severity';
                        end;
                    }
                    textelement(Reason)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Reason := 'reason';
                        end;
                    }
                }
            }
        }
    }
}

// Cell X1: XmlName on the group and the leaf.
xmlport 74764 "LT XNS X1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                XmlName = 'State';
                textelement(Severity)
                {
                    XmlName = 'Sev';
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
            }
        }
    }
}

// Cell X2: MinOccurs = Zero on the group and the leaf, the leaf has a value.
xmlport 74765 "LT XNS X2"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                MinOccurs = Zero;
                textelement(Severity)
                {
                    MinOccurs = Zero;
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                }
            }
        }
    }
}

// Cell X3: MinOccurs = Zero on the group and the leaf, the leaf is empty.
xmlport 74766 "LT XNS X3"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                MinOccurs = Zero;
                textelement(Severity)
                {
                    MinOccurs = Zero;
                    trigger OnBeforePassVariable()
                    begin
                        Severity := '';
                    end;
                }
            }
        }
    }
}

// Cell X4: OnPreXmlPort and OnPostXmlPort triggers, depth 2.
xmlport 74767 "LT XNS X4"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                }
            }
        }
    }

    trigger OnPreXmlPort()
    begin
    end;

    trigger OnPostXmlPort()
    begin
    end;
}

// Cell X5: a leaf value with markup characters, depth 2.
xmlport 74768 "LT XNS X5"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'a<b&c';
                    end;
                }
            }
        }
    }
}

// Cell B1: Both, depth 1.
xmlport 74769 "LT XNS B1"
{
    Direction = Both;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                trigger OnBeforePassVariable()
                begin
                    Status := 'ok';
                end;
                trigger OnAfterAssignVariable()
                var
                    Log: Codeunit "LT XNS Log";
                begin
                    Log.Add('Status', Status);
                end;
            }
        }
    }
}

// Cell B2: Both, depth 2.
xmlport 74770 "LT XNS B2"
{
    Direction = Both;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                    trigger OnAfterAssignVariable()
                    var
                        Log: Codeunit "LT XNS Log";
                    begin
                        Log.Add('Severity', Severity);
                    end;
                }
            }
        }
    }
}

// Cell B3: Both, depth 3.
xmlport 74771 "LT XNS B3"
{
    Direction = Both;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Detail)
                {
                    textelement(Severity)
                    {
                        trigger OnBeforePassVariable()
                        begin
                            Severity := 'ok';
                        end;
                        trigger OnAfterAssignVariable()
                        var
                            Log: Codeunit "LT XNS Log";
                        begin
                            Log.Add('Severity', Severity);
                        end;
                    }
                }
            }
        }
    }
}

// Cell B4: Both, depth 2, two leaves.
xmlport 74772 "LT XNS B4"
{
    Direction = Both;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                    trigger OnAfterAssignVariable()
                    var
                        Log: Codeunit "LT XNS Log";
                    begin
                        Log.Add('Severity', Severity);
                    end;
                }
                textelement(Detail)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Detail := 'detail';
                    end;
                    trigger OnAfterAssignVariable()
                    var
                        Log: Codeunit "LT XNS Log";
                    begin
                        Log.Add('Detail', Detail);
                    end;
                }
            }
        }
    }
}

// Cell B5: Import only, depth 2, two leaves.
xmlport 74773 "LT XNS B5"
{
    Direction = Import;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'severity';
                    end;
                    trigger OnAfterAssignVariable()
                    var
                        Log: Codeunit "LT XNS Log";
                    begin
                        Log.Add('Severity', Severity);
                    end;
                }
                textelement(Detail)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Detail := 'detail';
                    end;
                    trigger OnAfterAssignVariable()
                    var
                        Log: Codeunit "LT XNS Log";
                    begin
                        Log.Add('Detail', Detail);
                    end;
                }
            }
        }
    }
}

// Cell B6: Both, depth 2, no default namespace properties.
xmlport 74774 "LT XNS B6"
{
    Direction = Both;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

    schema
    {
        textelement(Response)
        {
            textelement(Status)
            {
                textelement(Severity)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Severity := 'ok';
                    end;
                    trigger OnAfterAssignVariable()
                    var
                        Log: Codeunit "LT XNS Log";
                    begin
                        Log.Add('Severity', Severity);
                    end;
                }
            }
        }
    }
}
