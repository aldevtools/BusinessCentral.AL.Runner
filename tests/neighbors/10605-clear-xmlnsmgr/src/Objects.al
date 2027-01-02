codeunit 61201 "CXM Holder"
{
    var
        Mgr: XmlNamespaceManager;

    procedure Fill()
    begin
        Mgr.AddNamespace('a', 'urn:a');
    end;

    procedure Has(): Boolean
    begin
        exit(Mgr.HasNamespace('a'));
    end;
}
