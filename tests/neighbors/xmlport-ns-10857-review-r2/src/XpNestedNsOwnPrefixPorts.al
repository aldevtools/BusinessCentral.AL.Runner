// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-namespaces-property
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-usedefaultnamespace-property
// Scope: in-scope
// Fixtures used: none
// Probe: ports for the own text of a container together with a prefix relation (cells P1 to P11) and for three or more prefixes with the default namespace uri (cells W1 to W9), al-runner issue 10851.
// BC versions: 27, 28, 29

// Cell P1: own text, one prefix with the default namespace uri.
xmlport 67000 "LT XNS P1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:response';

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

// Cell P2: own text, two prefixes with the default namespace uri.
xmlport 67001 "LT XNS P2"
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

// Cell P3: own text, two prefixes with one other uri.
xmlport 67002 "LT XNS P3"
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

// Cell P4: own text, a prefix with the own namespace of the port.
xmlport 67003 "LT XNS P4"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "xsd" = 'urn:microsoft-dynamics-nav/xmlports/x67003', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';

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

// Cell P5: own text, prefix with the default uri, two children.
xmlport 67004 "LT XNS P5"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:response';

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

// Cell P6: own text, prefix with the default uri, the only child skipped.
xmlport 67005 "LT XNS P6"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:response';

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

// Cell P7: own text, prefix with the default uri, empty child.
xmlport 67006 "LT XNS P7"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:response';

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
                trigger OnBeforePassVariable()
                begin
                    Status := 'grp';
                end;
            }
        }
    }
}

// Cell P8: own text with markup characters, prefix with the default uri.
xmlport 67007 "LT XNS P8"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:response';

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

// Cell P9: own text, three children, unrelated prefixes.
xmlport 67008 "LT XNS P9"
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
                textelement(Code)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Code := 'c';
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

// Cell P10: own text, three children, prefix with the default uri.
xmlport 67009 "LT XNS P10"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:response';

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
                textelement(Code)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Code := 'c';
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

// Cell P11: own text, three children, the middle one skipped.
xmlport 67010 "LT XNS P11"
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
                        currXMLport.Skip();
                    end;
                }
                textelement(Code)
                {
                    trigger OnBeforePassVariable()
                    begin
                        Code := 'c';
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

// Cell W1: three prefixes with the default uri.
xmlport 67011 "LT XNS W1"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:response', "bb" = 'urn:lt:xns:response', "cc" = 'urn:lt:xns:response';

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

// Cell W2: three prefixes with the default uri, reversed.
xmlport 67012 "LT XNS W2"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "cc" = 'urn:lt:xns:response', "bb" = 'urn:lt:xns:response', "aa" = 'urn:lt:xns:response';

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

// Cell W3: three prefixes with the default uri, third order.
xmlport 67013 "LT XNS W3"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "bb" = 'urn:lt:xns:response', "cc" = 'urn:lt:xns:response', "aa" = 'urn:lt:xns:response';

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

// Cell W4: four prefixes with the default uri.
xmlport 67014 "LT XNS W4"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:response', "bb" = 'urn:lt:xns:response', "cc" = 'urn:lt:xns:response', "dd" = 'urn:lt:xns:response';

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

// Cell W5: four prefixes with the default uri, reversed.
xmlport 67015 "LT XNS W5"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "dd" = 'urn:lt:xns:response', "cc" = 'urn:lt:xns:response', "bb" = 'urn:lt:xns:response', "aa" = 'urn:lt:xns:response';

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

// Cell W6: another uri between the prefixes of the default uri.
xmlport 67016 "LT XNS W6"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:response', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance', "bb" = 'urn:lt:xns:response', "cc" = 'urn:lt:xns:response';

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

// Cell W7: another uri declared last.
xmlport 67017 "LT XNS W7"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:response', "bb" = 'urn:lt:xns:response', "zz" = 'urn:lt:xns:other';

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

// Cell W8: one prefix with the default uri, another uri after it.
xmlport 67018 "LT XNS W8"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "aa" = 'urn:lt:xns:response', "zz" = 'urn:lt:xns:other';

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

// Cell W9: one prefix with the default uri, another uri before it.
xmlport 67019 "LT XNS W9"
{
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';
    UseDefaultNamespace = true;
    Namespaces = "zz" = 'urn:lt:xns:other', "aa" = 'urn:lt:xns:response';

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

