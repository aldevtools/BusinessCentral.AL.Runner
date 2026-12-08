// Review round 1 of the writes-join redesign (2026-12-06), and owner decision 2026-12-07: a value marked by the assumed
// read of User Login in another company that reaches an effect the marks do not follow refuses the test. RV Row.V is
// marked by install code in My Company that read User Login there. RV Tests holds the shapes the marks follow (the test runs and is flagged); Refused.al holds the
// shapes that refuse. The review's repro tests keep their names; the other rows are the ones the review asked for.
table 53290 "RV Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 53291 "RV Buf"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    procedure SetV(NewV: Text)
    begin
        Rec.V := NewV;
    end;
}

table 53292 "RV IntBuf"
{
    TableType = Temporary;
    fields
    {
        field(1; K; Integer) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53293 "RV Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        UserLogin: RecordRef;
        R: Record "RV Row";
        Answer: Text;
    begin
        UserLogin.Open(9008);
        Answer := 'no row';
        if not UserLogin.IsEmpty() then
            Answer := 'row';
        R.K := 'M';
        R.V := Answer;
        if R.Insert() then;
    end;
}

page 53294 "RV Buf Card"
{
    PageType = Card;
    SourceTable = "RV Buf";

    layout
    {
        area(Content)
        {
            field(K; Rec.K) { }
            field(V; Rec.V) { }
            field(Shown; Shown) { }
        }
    }

    trigger OnAfterGetRecord()
    var
        R2: Record "RV Row";
    begin
        R2.ChangeCompany('My Company');
        R2.Get('M');
        Shown := R2.V;
    end;

    var
        Shown: Text;
}

// H1: a write through one handle of a Json or Xml tree, or of a header list, read through another. H4 guard (R4): a
// record with marks in its buffer, returned through a result register.
codeunit 53295 "RV Tests"
{
    Subtype = Test;

    local procedure Open(var R: Record "RV Row")
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
    end;

    // Control: the marked field decides a jump.
    [Test]
    procedure C0_Control_Jump()
    var
        R: Record "RV Row";
    begin
        Open(R);
        if R.V <> '' then
            exit;
    end;

    // Table procedure on the record writes Rec; the caller's read decides a jump.
    [Test]
    procedure T1_TableProcWritesRec_Jump()
    var
        R: Record "RV Row";
        B: Record "RV Buf";
    begin
        Open(R);
        B.SetV(R.V);
        if B.V = '' then
            Error('not set');
    end;

    // Json control: the marked value added to the parent directly.
    [Test]
    procedure J0_JsonParentWrite_Jump()
    var
        R: Record "RV Row";
        JObj: JsonObject;
        Txt: Text;
    begin
        Open(R);
        JObj.Add('x', R.V);
        JObj.WriteTo(Txt);
        if StrPos(Txt, 'row') = 0 then
            Error('not written: %1', Txt);
    end;

    // Json: a write through a handle on a child object; the parent's WriteTo decides a jump.
    [Test]
    procedure J1_JsonChildWrite_ParentWriteTo_Jump()
    var
        R: Record "RV Row";
        JObj: JsonObject;
        Child: JsonObject;
        Tok: JsonToken;
        Txt: Text;
    begin
        Open(R);
        JObj.ReadFrom('{"c":{}}');
        JObj.Get('c', Tok);
        Child := Tok.AsObject();
        Child.Add('x', R.V);
        JObj.WriteTo(Txt);
        if StrPos(Txt, 'row') = 0 then
            Error('not shared: %1', Txt);
    end;

    // H1: SelectToken hands out a handle on a node of the tree.
    [Test]
    procedure J2_JsonSelectTokenWrite_ParentWriteTo_Jump()
    var
        R: Record "RV Row";
        JObj: JsonObject;
        Tok: JsonToken;
        Txt: Text;
    begin
        Open(R);
        JObj.ReadFrom('{"c":{}}');
        JObj.SelectToken('$.c', Tok);
        Tok.AsObject().Add('x', R.V);
        JObj.WriteTo(Txt);
        if StrPos(Txt, 'row') = 0 then
            Error('not shared: %1', Txt);
    end;

    // H1: an element object of an array.
    [Test]
    procedure J3_JsonArrayElementWrite_ArrayWriteTo_Jump()
    var
        R: Record "RV Row";
        Arr: JsonArray;
        Tok: JsonToken;
        Txt: Text;
    begin
        Open(R);
        Arr.ReadFrom('[{}]');
        Arr.Get(0, Tok);
        Tok.AsObject().Add('x', R.V);
        Arr.WriteTo(Txt);
        if StrPos(Txt, 'row') = 0 then
            Error('not shared: %1', Txt);
    end;

    // H1: a child array of an array.
    [Test]
    procedure J4_JsonChildArrayWrite_OuterWriteTo_Jump()
    var
        R: Record "RV Row";
        Arr: JsonArray;
        Tok: JsonToken;
        Txt: Text;
    begin
        Open(R);
        Arr.ReadFrom('[[]]');
        Arr.Get(0, Tok);
        Tok.AsArray().Add(R.V);
        Arr.WriteTo(Txt);
        if StrPos(Txt, 'row') = 0 then
            Error('not shared: %1', Txt);
    end;

    // H1: two levels down; the write joins every node above it.
    [Test]
    procedure J5_JsonGrandchildWrite_RootWriteTo_Jump()
    var
        R: Record "RV Row";
        JObj: JsonObject;
        Tok: JsonToken;
        Txt: Text;
    begin
        Open(R);
        JObj.ReadFrom('{"a":{"b":{}}}');
        JObj.SelectToken('$.a.b', Tok);
        Tok.AsObject().Add('x', R.V);
        JObj.WriteTo(Txt);
        if StrPos(Txt, 'row') = 0 then
            Error('not shared: %1', Txt);
    end;

    // H1: a node taken off its tree keeps the marks written through it.
    [Test]
    procedure J6_JsonChildWrite_Removed_ChildWriteTo_Jump()
    var
        R: Record "RV Row";
        JObj: JsonObject;
        Child: JsonObject;
        Tok: JsonToken;
        Txt: Text;
    begin
        Open(R);
        JObj.ReadFrom('{"c":{}}');
        JObj.Get('c', Tok);
        Child := Tok.AsObject();
        Child.Add('x', R.V);
        JObj.Remove('c');
        Child.WriteTo(Txt);
        if StrPos(Txt, 'row') = 0 then
            Error('not kept: %1', Txt);
    end;

    // H1: a read of a child after a write through its parent's handle on a sibling (the nodes above are joined).
    [Test]
    procedure J7_JsonParentWrite_ChildPath_Jump()
    var
        R: Record "RV Row";
        JObj: JsonObject;
        Tok: JsonToken;
    begin
        Open(R);
        JObj.ReadFrom('{"c":{}}');
        JObj.Get('c', Tok);
        JObj.Add('x', R.V);
        if Tok.Path() = '' then
            Error('no path');
    end;

    // Xml: a write through the root element; the document's WriteTo decides a jump.
    [Test]
    procedure X1_XmlRootWrite_DocWriteTo_Jump()
    var
        R: Record "RV Row";
        Doc: XmlDocument;
        Root: XmlElement;
        Txt: Text;
    begin
        Open(R);
        XmlDocument.ReadFrom('<a/>', Doc);
        Doc.GetRoot(Root);
        Root.Add(XmlText.Create(R.V));
        Doc.WriteTo(Txt);
        if StrPos(Txt, 'row') = 0 then
            Error('not shared: %1', Txt);
    end;

    // H1: SelectSingleNode hands out a node of the document.
    [Test]
    procedure X2_XmlSelectSingleNodeWrite_DocWriteTo_Jump()
    var
        R: Record "RV Row";
        Doc: XmlDocument;
        Node: XmlNode;
        Txt: Text;
    begin
        Open(R);
        XmlDocument.ReadFrom('<a><b/></a>', Doc);
        Doc.SelectSingleNode('/a/b', Node);
        Node.AsXmlElement().Add(XmlText.Create(R.V));
        Doc.WriteTo(Txt);
        if StrPos(Txt, 'row') = 0 then
            Error('not shared: %1', Txt);
    end;

    // H1: an item of GetChildElements.
    [Test]
    procedure X3_XmlChildElementWrite_ParentWriteTo_Jump()
    var
        R: Record "RV Row";
        Doc: XmlDocument;
        Root: XmlElement;
        Kids: XmlNodeList;
        Node: XmlNode;
        Txt: Text;
    begin
        Open(R);
        XmlDocument.ReadFrom('<a><b/></a>', Doc);
        Doc.GetRoot(Root);
        Kids := Root.GetChildElements();
        Kids.Get(1, Node);
        Node.AsXmlElement().Add(XmlText.Create(R.V));
        Root.WriteTo(Txt);
        if StrPos(Txt, 'row') = 0 then
            Error('not shared: %1', Txt);
    end;

    // H1: the attribute collection is a view on its element.
    [Test]
    procedure X4_XmlAttributesSet_ElementWriteTo_Jump()
    var
        R: Record "RV Row";
        Doc: XmlDocument;
        Root: XmlElement;
        Attrs: XmlAttributeCollection;
        Txt: Text;
    begin
        Open(R);
        XmlDocument.ReadFrom('<a/>', Doc);
        Doc.GetRoot(Root);
        Attrs := Root.Attributes();
        Attrs.Set('x', R.V);
        Doc.WriteTo(Txt);
        if StrPos(Txt, 'row') = 0 then
            Error('not shared: %1', Txt);
    end;

    // HttpHeaders: a header added through one handle on the content's headers, read through another.
    [Test]
    procedure H1_HttpHeadersTwoHandles_Jump()
    var
        R: Record "RV Row";
        Content: HttpContent;
        H: HttpHeaders;
        H2: HttpHeaders;
        Values: array[1] of Text;
    begin
        Open(R);
        Content.GetHeaders(H);
        H.Add('X-A', R.V);
        Content.GetHeaders(H2);
        H2.GetValues('X-A', Values);
        if Values[1] = '' then
            Error('not shared');
    end;

    // H1: two handles on a request's headers.
    [Test]
    procedure H2_HttpRequestHeadersTwoHandles_Jump()
    var
        R: Record "RV Row";
        Request: HttpRequestMessage;
        H: HttpHeaders;
        H2: HttpHeaders;
        Values: array[1] of Text;
    begin
        Open(R);
        Request.GetHeaders(H);
        H.Add('X-A', R.V);
        Request.GetHeaders(H2);
        H2.GetValues('X-A', Values);
        if Values[1] = '' then
            Error('not shared');
    end;

    // H1: two handles on a client's default request headers.
    [Test]
    procedure H3_HttpClientDefaultHeadersTwoHandles_Jump()
    var
        R: Record "RV Row";
        Client: HttpClient;
        H: HttpHeaders;
        H2: HttpHeaders;
        Values: array[1] of Text;
    begin
        Open(R);
        H := Client.DefaultRequestHeaders();
        H.Add('X-A', R.V);
        H2 := Client.DefaultRequestHeaders();
        H2.GetValues('X-A', Values);
        if Values[1] = '' then
            Error('not shared');
    end;

    // H2: telemetry takes a marked text; no test can read it, so the test runs and nothing flags.
    [Test]
    procedure L1_TelemetryTakesMarked_NoRead()
    var
        R: Record "RV Row";
    begin
        Open(R);
        Session.LogMessage('RV1', R.V, Verbosity::Normal, DataClassification::SystemMetadata, TelemetryScope::ExtensionPublisher, 'k', 'v');
    end;

    // H2 control: the same insert without the trigger.
    [Test]
    procedure T3_MarkedInsertNoTrigger()
    var
        R: Record "RV Row";
        T: Record "RV Trig";
        Ok: Boolean;
    begin
        Open(R);
        T.K := 'T3';
        T.V := R.V;
        Ok := T.Insert(false);
    end;

    // H3 guard: ModifyAll under a marked filter; the rows it writes store the marks.
    [Test]
    procedure D5_ModifyAllMarkedFilter_OtherVariableRead_Jump()
    var
        R: Record "RV Row";
        A: Record "RV IntRow";
        B: Record "RV IntRow";
        Ok: Boolean;
    begin
        Open(R);
        A.K := 'D5';
        A.N := 6;
        Ok := A.Insert();
        A.SetRange(N, StrLen(R.V));
        A.ModifyAll(N, 7);
        B.Get('D5');
        if B.N <> 7 then
            Error('not modified');
    end;

    local procedure MarkedRowC()
    var
        R: Record "RV Row";
        Row: Record "RV IntRow";
        Ok: Boolean;
    begin
        Open(R);
        Row.K := 'C';
        Row.N := StrLen(R.V);
        Ok := Row.Insert();
    end;

    local procedure GetCopied(): Record "RV IntRow"
    var
        Src: Record "RV IntRow";
        B: Record "RV IntRow";
        RR: RecordRef;
    begin
        Src.Get('C');
        RR.GetTable(Src);
        RR.SetTable(B);
        exit(B);
    end;

    // H4 guard: a record filled through RecordRef.SetTable, returned, its field read off the call's result.
    [Test]
    procedure R4_SetTableHandBack_ExitField_Jump()
    begin
        MarkedRowC();
        if GetCopied().N > 0 then
            exit;
    end;
}
