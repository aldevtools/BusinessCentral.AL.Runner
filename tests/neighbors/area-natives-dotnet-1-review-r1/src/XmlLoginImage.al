// Copilot review of train 9671, comment 1: an XmlNode global of a SingleInstance codeunit that the company open's code
// cleared (Clear, ClearAll) or that a SelectSingleNode found nothing for. The first test codeunit's session runs the
// open; the later ones get the login image of it. Each reader of the "emptied" mark answers (or refuses) the same in
// every session and on main: a never-assigned node answers, a cleared one refuses.
codeunit 61950 "XR Login Keeper"
{
    SingleInstance = true;

    var
        Cleared: XmlNode;
        Missing: XmlNode;
        Untouched: XmlNode;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnOpen()
    var
        D: XmlDocument;
    begin
        Clear(Cleared);
        XmlDocument.ReadFrom('<a/>', D);
        if D.SelectSingleNode('b', Missing) then;
    end;

    procedure ClearedIsText(): Boolean begin exit(Cleared.IsXmlText()); end;
    procedure ClearedIsDocument(): Boolean begin exit(Cleared.IsXmlDocument()); end;
    procedure ClearedHasParent(): Boolean var P: XmlElement; begin exit(Cleared.GetParent(P)); end;
    procedure MissingIsText(): Boolean begin exit(Missing.IsXmlText()); end;
    procedure MissingIsDocument(): Boolean begin exit(Missing.IsXmlDocument()); end;
    procedure UntouchedIsText(): Boolean begin exit(Untouched.IsXmlText()); end;
    procedure UntouchedIsDocument(): Boolean begin exit(Untouched.IsXmlDocument()); end;
}

// ClearAll in the company open, on a codeunit whose globals include an XmlNode (al-vm slot_default.rs marks it).
codeunit 61951 "XR Login ClearAll"
{
    SingleInstance = true;

    var
        Node: XmlNode;
        Count: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnOpen()
    begin
        Count += 1;
        ClearAll();
    end;

    procedure NodeIsText(): Boolean begin exit(Node.IsXmlText()); end;
    procedure NodeIsDocument(): Boolean begin exit(Node.IsXmlDocument()); end;
}

codeunit 61952 "XR Login First"
{
    Subtype = Test;

    var
        Keeper: Codeunit "XR Login Keeper";
        Wiped: Codeunit "XR Login ClearAll";

    [Test] procedure ClearedIsText() begin if Keeper.ClearedIsText() then Error('text'); end;
    [Test] procedure ClearedIsDocument() begin if Keeper.ClearedIsDocument() then Error('document'); end;
    [Test] procedure ClearedHasParent() begin if Keeper.ClearedHasParent() then Error('parent'); end;
    [Test] procedure MissingIsText() begin if Keeper.MissingIsText() then Error('text'); end;
    [Test] procedure MissingIsDocument() begin if Keeper.MissingIsDocument() then Error('document'); end;
    [Test] procedure UntouchedIsText() begin if Keeper.UntouchedIsText() then Error('text'); end;
    [Test] procedure UntouchedIsDocument() begin if Keeper.UntouchedIsDocument() then Error('document'); end;
    [Test] procedure ClearAllIsText() begin if Wiped.NodeIsText() then Error('text'); end;
    [Test] procedure ClearAllIsDocument() begin if Wiped.NodeIsDocument() then Error('document'); end;
}

// The same reads in a later session: the one the login image of the first session's open is thawed into.
codeunit 61953 "XR Login Thawed"
{
    Subtype = Test;

    var
        Keeper: Codeunit "XR Login Keeper";
        Wiped: Codeunit "XR Login ClearAll";

    [Test] procedure ClearedIsText() begin if Keeper.ClearedIsText() then Error('text'); end;
    [Test] procedure ClearedIsDocument() begin if Keeper.ClearedIsDocument() then Error('document'); end;
    [Test] procedure ClearedHasParent() begin if Keeper.ClearedHasParent() then Error('parent'); end;
    [Test] procedure MissingIsText() begin if Keeper.MissingIsText() then Error('text'); end;
    [Test] procedure MissingIsDocument() begin if Keeper.MissingIsDocument() then Error('document'); end;
    [Test] procedure UntouchedIsText() begin if Keeper.UntouchedIsText() then Error('text'); end;
    [Test] procedure UntouchedIsDocument() begin if Keeper.UntouchedIsDocument() then Error('document'); end;
    [Test] procedure ClearAllIsText() begin if Wiped.NodeIsText() then Error('text'); end;
    [Test] procedure ClearAllIsDocument() begin if Wiped.NodeIsDocument() then Error('document'); end;
}
