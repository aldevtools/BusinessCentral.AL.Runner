// Neighbor shapes of the own text of a container (cells O1 to O6 of corpus PR 2280 measure DefaultNamespace with
// UseDefaultNamespace = true). Not corpus files; not a pin. Each shape the cells did not measure refuses on main and on head.

xmlport 74796 "LT XNS Own Udn Only"
{
    // UseDefaultNamespace without DefaultNamespace (BC's own namespace of the port): not measured
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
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

xmlport 74797 "LT XNS Own Dn Only"
{
    // DefaultNamespace without UseDefaultNamespace: not measured
    Direction = Export;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;
    DefaultNamespace = 'urn:lt:xns:response';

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

codeunit 74798 "LT XNS Own Neighbor Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: Codeunit "LT XNS Helper";

    [Test]
    procedure Own_UseDefaultNamespaceAlone_Export()
    begin
        if Helper.TryExportRaw(Xmlport::"LT XNS Own Udn Only", TextEncoding::UTF8).StartsWith('error:') then
            Error('refused');
    end;

    [Test]
    procedure Own_DefaultNamespaceAlone_Export()
    begin
        if Helper.TryExportRaw(Xmlport::"LT XNS Own Dn Only", TextEncoding::UTF8).StartsWith('error:') then
            Error('refused');
    end;
}
