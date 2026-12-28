// Another route to a leading text, refused on main and on head. A codeunit of its own: the refusal marks the tests that
// run after it in the same one.
codeunit 69861 "Line Break AddFirst"
{
    Subtype = Test;

    [Test]
    procedure Neighbor_BlankTextAddedFirst()
    var
        Doc: XmlDocument;
    begin
        XmlDocument.ReadFrom('<?xml version="1.0" encoding="utf-8"?><a/>', Doc);
        Doc.AddFirst(XmlText.Create(' '));
    end;
}
