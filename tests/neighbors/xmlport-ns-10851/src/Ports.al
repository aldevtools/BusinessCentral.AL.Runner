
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
// Refused neighbor R1: empty uri
xmlport 74801 "LT XNS R1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = '';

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


// Refused neighbor R2: prefix xml
xmlport 74802 "LT XNS R2"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xml" = 'http://www.w3.org/2001/XMLSchema';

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


// Refused neighbor R3: three prefixes sharing one uri
xmlport 74803 "LT XNS R3"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "b" = 'urn:lt:xns:b', "c" = 'urn:lt:xns:b', "d" = 'urn:lt:xns:b';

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


// Refused neighbor R4: two prefixes equal to DefaultNamespace
xmlport 74804 "LT XNS R4"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'urn:lt:xns:response', "b" = 'urn:lt:xns:response';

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


// Refused neighbor R5: DefaultNamespace without UseDefaultNamespace and a prefix with the DefaultNamespace uri
xmlport 74805 "LT XNS R5"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = false;
    Namespaces = "own" = 'urn:lt:xns:response', "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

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


// Refused neighbor R6: UseDefaultNamespace alone and a prefix with an own-namespace uri
xmlport 74806 "LT XNS R6"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    UseDefaultNamespace = true;
    Namespaces = "own" = 'urn:microsoft-dynamics-nav/xmlports/x74806', "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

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


// Refused neighbor R7: text attribute naming the first prefix
xmlport 74807 "LT XNS R7"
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
                    NamespacePrefix = 'xsd';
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


// Refused neighbor R8: MinOccurs on a table element
xmlport 74808 "LT XNS R8"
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
                MinOccurs = Zero;
                fieldattribute(Id; Rw.Id) { }
                fieldelement(Name; Rw.Name) { }
            }
        }
    }
}


// Refused neighbor R9: OnPreXmlPort with a body
xmlport 74809 "LT XNS R9"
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
        Message('pre');
    end;

    trigger OnPostXmlPort()
    begin
    end;
}


// Refused neighbor R10: XmlName that is no plain name
xmlport 74810 "LT XNS R10"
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
                XmlName = '1 State';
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


// Refused neighbor R12: Both-less text attribute naming the only prefix
xmlport 74812 "LT XNS R12"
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
                textattribute(Ver)
                {
                    NamespacePrefix = 'xsd';
                }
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


// Refused neighbor R13: text attribute inside a table element
xmlport 74813 "LT XNS R13"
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
                    textattribute(Mk) { }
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


// Refused neighbor R14: Format VariableText
xmlport 74814 "LT XNS R14"
{
    Direction = Export;
    Format = VariableText;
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


// Cell H1: the table element of T1 with a hyphenated XmlName (a legal XML name; main served the layout of XUP_Table_Export with any XmlName).
xmlport 74815 "LT XNS H1"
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
                XmlName = 'Line-Item';
                fieldattribute(Id; Rw.Id) { }
                fieldelement(Name; Rw.Name) { }
            }
        }
    }
}

// Refused neighbor R15: a prefix with the uri of DefaultNamespace in a port that imports (cell K6 of corpus PR 2280 is not measured)
xmlport 74819 "LT XNS R15"
{
    Direction = Both;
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

// Refused neighbor R16: a prefix with the uri of DefaultNamespace and a table element (cell K3 is not measured)
xmlport 74816 "LT XNS R16"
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
            tableelement(Rw; "LT XNS Row")
            {
                XmlName = 'Item';
                fieldattribute(Id; Rw.Id) { }
                fieldelement(Name; Rw.Name) { }
            }
        }
    }
}

// Refused neighbor R17: a pair of equal uris beside a prefix with BC's own namespace (cell K5 is not measured)
xmlport 74817 "LT XNS R17"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:p', "bb" = 'urn:p', "cc" = 'urn:microsoft-dynamics-nav/xmlports/x74817';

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
