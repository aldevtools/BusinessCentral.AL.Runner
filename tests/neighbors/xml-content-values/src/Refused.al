codeunit 50111 "NB Xml Content Refused"
{
    Subtype = Test;

    [Test]
    procedure RecordIdV()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        R: Record "Obs Xml Row" temporary;
        V: RecordId;
    begin
        R.PK := 3;
        V := R.RecordId();
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>Obs Xml Row: 3</a> n=1 empty=No | add <a>Obs Xml Row: 3</a> n=1 empty=No');
    end;

    [Test]
    procedure DocAddDate()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        Doc := XmlDocument.Create();
        asserterror Doc.Add(D1);
    end;

    [Test]
    procedure DocAddInt()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        Doc := XmlDocument.Create();
        asserterror Doc.Add(5);
    end;

    [Test]
    procedure DocCreateDate()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        asserterror Doc := XmlDocument.Create(D1);
    end;

    [Test]
    procedure DocAddZeroDate()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        Doc := XmlDocument.Create();
        asserterror Doc.Add(0D);
    end;

    [Test]
    procedure BeforeSelfBehindTextNode()
    var
        E: XmlElement;
        C: XmlElement;
    begin
        E := XmlElement.Create('r', '', 'x');
        C := XmlElement.Create('c');
        E.Add(C);
        C.AddBeforeSelf(5);
        Check(Dump(E), '<r>x5<c /></r> n=2 empty=No');
    end;

    [Test]
    procedure ReplaceWithBehindTextNode()
    var
        E: XmlElement;
        C: XmlElement;
    begin
        E := XmlElement.Create('r', '', 'x');
        C := XmlElement.Create('c');
        E.Add(C);
        C.ReplaceWith(5);
        Check(Dump(E), '<r>x5</r> n=1 empty=No');
    end;

    local procedure Dump(E: XmlElement): Text
    var
        L: XmlNodeList;
        S: Text;
    begin
        E.WriteTo(S);
        L := E.GetChildNodes();
        exit(StrSubstNo('%1 n=%2 empty=%3', S, L.Count(), E.IsEmpty()));
    end;

    local procedure Check(Actual: Text; Expected: Text)
    var
        C: Char;
        CR: Char;
    begin
        C := 10;
        CR := 13;
        Actual := Actual.Replace(Format(CR), '').Replace(Format(C), '').Replace('  <', '<');
        if Actual <> Expected then
            Error('got %1, expected %2', Actual, Expected);
    end;
}
