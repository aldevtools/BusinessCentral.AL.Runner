// What a started session does (one letter per step, CXM Number Session), and the declaration of the prefix xmlns.

table 61221 "CXM Mode"
{
    fields
    {
        field(1; "Key"; Code[10]) { }
        field(2; "Mode"; Code[20]) { }
    }
    keys
    {
        key(PK; "Key") { Clustered = true; }
    }
}

codeunit 61222 "CXM Declare"
{
    procedure Declare()
    var
        Manager: XmlNamespaceManager;
    begin
        Manager.AddNamespace('xmlns', 'urn:own');
    end;
}
