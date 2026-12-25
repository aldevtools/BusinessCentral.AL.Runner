// Shapes next to the cells of corpus PR 2447. Each is a chain of two steps that file measures on their own.
// Tests that main serves come first: after a refused one main flags the rest of the codeunit.
codeunit 79602 "WDE Neighbors"
{
    Subtype = Test;

    var
        Cell: Codeunit "WDE Cell";

    // The bytes of `P utf8 upper` (byte order mark, upper-case name) read back from an InStream.
    [Test]
    procedure ReadBack_Utf8Upper()
    var
        Doc: XmlDocument;
        InS: InStream;
        Txt: Text;
    begin
        Cell.Parsed('<?xml version="1.0" encoding="UTF-8"?><r/>', 1);
        Cell.CreateInStream(InS);
        XmlDocument.ReadFrom(InS, Doc);
        Doc.WriteTo(Txt);
        Cell.Same('text', '<?xml version="1.0" encoding="UTF-8"?>\r\n\r\n<r />', Cell.Show(Txt));
    end;

    // Spelling (`P utf8 upper`) and a line feed after the declaration (`L utf8 lower`): the text that WriteTo(Text) gives for a
    // document that declares UTF-8, read again.
    [Test]
    procedure RoundTrip_Utf8Upper()
    begin
        Cell.RoundTrip('<?xml version="1.0" encoding="UTF-8"?><r/>', '<?xml version="1.0" encoding="UTF-8"?>\r\n<r />');
        Cell.Check('<?xml version="1.0" encoding="UTF-8"?>\r\n\r\n<r />', 50, 'EFBBBF3C3F786D6C2076657273696F6E3D22312E302220656E636F64696E673D225554462D38223F3E0D0A0D0A3C72202F3E', 'ok');
    end;
}
