// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-namespaces-property
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-usedefaultnamespace-property
// Scope: in-scope
// Fixtures used: Probe Observer (69160); the row table and the log of XpNestedNsPorts.al
// Probe: the ports of the cells K (a prefix with the uri of an element namespace) and O (own text of a container) of al-runner issue 10851 (builds on XpNestedNsPorts.al).
// BC versions: 27, 28, 29

// Cell K1: two prefixes, aa first, both with the default namespace uri, depth 2.
xmlport 74573 "LT XNS K1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:response', "bb" = 'urn:lt:xns:response';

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

// Cell K1b: the same two prefixes in the other order (bb first).
xmlport 74574 "LT XNS K1b"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "bb" = 'urn:lt:xns:response', "aa" = 'urn:lt:xns:response';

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

// Cell K2: UseDefaultNamespace alone (the namespace of the port is its own uri), a prefix with that uri.
xmlport 74575 "LT XNS K2"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'urn:microsoft-dynamics-nav/xmlports/x74575', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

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

// Cell K3: a prefix with the default namespace uri, table element with field attribute and field element.
xmlport 74576 "LT XNS K3"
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

// Cell K4: a prefix with the default namespace uri, text attribute without prefix on the group.
xmlport 74577 "LT XNS K4"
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
                        Severity := 'ok';
                    end;
                }
            }
        }
    }
}

// Cell K5: two prefixes with one uri and a prefix with the own uri of the port, no element uses them, the default namespace is another uri.
xmlport 74578 "LT XNS K5"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:shared', "bb" = 'urn:lt:xns:shared', "cc" = 'urn:microsoft-dynamics-nav/xmlports/x74578';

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

// Cell K6: the port of cell N6 with Direction Both and a log of the imported value.
xmlport 74579 "LT XNS K6"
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

// Cell K7a: the port of cell N7 (two prefixes, one uri) with Direction Both.
xmlport 74580 "LT XNS K7a"
{
    Direction = Both;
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

// Cell K7b: the port of cell N8 (a prefix with the own uri of the port) with Direction Both.
xmlport 74581 "LT XNS K7b"
{
    Direction = Both;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'urn:microsoft-dynamics-nav/xmlports/x74581', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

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

// Cell O1 Ns: container with own text, a child with a value, Namespaces as D2.
xmlport 74582 "LT XNS O1 Ns"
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

// Cell O1 Plain: container with own text, a child with a value, no Namespaces.
xmlport 74583 "LT XNS O1 Plain"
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

// Cell O2 Ns: container with own text, a child with an empty value, Namespaces as D2.
xmlport 74584 "LT XNS O2 Ns"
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
                trigger OnBeforePassVariable()
                begin
                    Status := 'grp';
                end;
            }
        }
    }
}

// Cell O2 Plain: container with own text, a child with an empty value, no Namespaces.
xmlport 74585 "LT XNS O2 Plain"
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
                textelement(Severity) { }
                trigger OnBeforePassVariable()
                begin
                    Status := 'grp';
                end;
            }
        }
    }
}

// Cell O3 Ns: container with own text, the only child skipped by its trigger, Namespaces as D2.
xmlport 74586 "LT XNS O3 Ns"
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
                        currXMLport.Skip();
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

// Cell O3 Plain: container with own text, the only child skipped by its trigger, no Namespaces.
xmlport 74587 "LT XNS O3 Plain"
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
                        currXMLport.Skip();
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

// Cell O4 Ns: container with own text, two children with values, Namespaces as D2.
xmlport 74588 "LT XNS O4 Ns"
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
                        Severity := 'a';
                    end;
                }
                textelement(Detail)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Detail := 'b';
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

// Cell O4 Plain: container with own text, two children with values, no Namespaces.
xmlport 74589 "LT XNS O4 Plain"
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
                        Severity := 'a';
                    end;
                }
                textelement(Detail)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Detail := 'b';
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

// Cell O5 Ns: container with own text, a child and a text attribute on the container, Namespaces as D2.
xmlport 74590 "LT XNS O5 Ns"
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
                trigger OnBeforePassVariable()
                begin
                    Status := 'grp';
                end;
            }
        }
    }
}

// Cell O5 Plain: container with own text, a child and a text attribute on the container, no Namespaces.
xmlport 74591 "LT XNS O5 Plain"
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
                trigger OnBeforePassVariable()
                begin
                    Status := 'grp';
                end;
            }
        }
    }
}

// Cell O6 Ns: container with own text, own text with markup characters and a child, Namespaces as D2.
xmlport 74592 "LT XNS O6 Ns"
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
                    Status := 'a<b&c';
                end;
            }
        }
    }
}

// Cell O6 Plain: container with own text, own text with markup characters and a child, no Namespaces.
xmlport 74593 "LT XNS O6 Plain"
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
                        Severity := 'severity';
                    end;
                }
                trigger OnBeforePassVariable()
                begin
                    Status := 'a<b&c';
                end;
            }
        }
    }
}
