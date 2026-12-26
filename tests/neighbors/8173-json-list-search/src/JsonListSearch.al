// Shapes next to a List search of JsonTokens that ReadFrom filled (al-runner issue 8173): who reads the token and how, what happened to it
// before and afterwards, the other list types, and answers that look past a value no corpus cell searches. A result is
// "IndexOf/Contains/LastIndexOf/Remove/Count after Remove"; every expected value is what a local BC 28.5 gave.
codeunit 78690 "NB JL Helper"
{
    var
        Row: Record "NB JL Row" temporary;
        G: JsonToken;

    procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;

    procedure Tok(Json: Text): JsonToken
    var
        T: JsonToken;
    begin
        T.ReadFrom(Json);
        exit(T);
    end;

    procedure ReadInto(var T: JsonToken; Json: Text)
    begin
        T.ReadFrom(Json);
    end;

    [TryFunction]
    procedure TryRead(var T: JsonToken; Json: Text)
    begin
        T.ReadFrom(Json);
    end;

    procedure GlobalRead(Json: Text)
    begin
        G.ReadFrom(Json);
    end;

    procedure GlobalTok(): JsonToken
    begin
        exit(G);
    end;

    procedure Stream(Json: Text; var InS: InStream)
    var
        OutS: OutStream;
    begin
        Row.Data.CreateOutStream(OutS);
        OutS.WriteText(Json);
        Row.Data.CreateInStream(InS);
    end;

    procedure Search(L: List of [JsonToken]; Searched: JsonToken) Result: Text
    begin
        Result := Format(L.IndexOf(Searched)) + '/' + Format(L.Contains(Searched), 0, 9) + '/' + Format(L.LastIndexOf(Searched));
        Result += '/' + Format(L.Remove(Searched), 0, 9) + '/' + Format(L.Count());
    end;

    procedure TokS(Stored: JsonToken; Searched: JsonToken) Result: Text
    var
        L: List of [JsonToken];
    begin
        L.Add(Stored);
        Result := Format(L.IndexOf(Searched)) + '/' + Format(L.Contains(Searched), 0, 9) + '/' + Format(L.LastIndexOf(Searched));
        Result += '/' + Format(L.Remove(Searched), 0, 9) + '/' + Format(L.Count());
    end;

    procedure ValS(Stored: JsonValue; Searched: JsonValue) Result: Text
    var
        L: List of [JsonValue];
    begin
        L.Add(Stored);
        Result := Format(L.IndexOf(Searched)) + '/' + Format(L.Contains(Searched), 0, 9) + '/' + Format(L.LastIndexOf(Searched));
        Result += '/' + Format(L.Remove(Searched), 0, 9) + '/' + Format(L.Count());
    end;

    procedure ObjS(Stored: JsonObject; Searched: JsonObject) Result: Text
    var
        L: List of [JsonObject];
    begin
        L.Add(Stored);
        Result := Format(L.IndexOf(Searched)) + '/' + Format(L.Contains(Searched), 0, 9) + '/' + Format(L.LastIndexOf(Searched));
        Result += '/' + Format(L.Remove(Searched), 0, 9) + '/' + Format(L.Count());
    end;

    procedure ArrS(Stored: JsonArray; Searched: JsonArray) Result: Text
    var
        L: List of [JsonArray];
    begin
        L.Add(Stored);
        Result := Format(L.IndexOf(Searched)) + '/' + Format(L.Contains(Searched), 0, 9) + '/' + Format(L.LastIndexOf(Searched));
        Result += '/' + Format(L.Remove(Searched), 0, 9) + '/' + Format(L.Count());
    end;

    procedure Render(Member: Text; Content: JsonToken) Result: Text
    var
        Rep: Report "NB JL Own Payload";
        OutS: OutStream;
    begin
        Rep.SetPayload(Member, Content);
        Row.Data.CreateOutStream(OutS);
        ClearLastError();
        Result := Format(Rep.SaveAs('', ReportFormat::Xml, OutS), 0, 9);
        Result += ' ' + GetLastErrorText();
    end;

    procedure RenderExtended(Member: Text; Content: JsonToken) Result: Text
    var
        Rep: Report "NB JL Base";
        OutS: OutStream;
    begin
        Rep.SetPayload(Member, Content);
        Row.Data.CreateOutStream(OutS);
        ClearLastError();
        Result := Format(Rep.SaveAs('', ReportFormat::Xml, OutS), 0, 9);
        Result += ' ' + GetLastErrorText();
    end;
}

table 78691 "NB JL Row"
{
    TableType = Temporary;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; "Entry No.") { }
    }
}

report 78690 "NB JL Own Payload"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Number; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(No; Number) { }
        }
    }

    trigger OnPreRendering(var RenderingPayload: JsonObject)
    begin
        RenderingPayload.Add(Member, Content);
    end;

    var
        Member: Text;
        Content: JsonToken;

    procedure SetPayload(NewMember: Text; NewContent: JsonToken)
    begin
        Member := NewMember;
        Content := NewContent;
    end;

    procedure GetPayload(var OutMember: Text; var OutContent: JsonToken)
    begin
        OutMember := Member;
        OutContent := Content;
    end;
}

report 78691 "NB JL Base"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Number; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(No; Number) { }
        }
    }

    var
        Member: Text;
        Content: JsonToken;

    procedure SetPayload(NewMember: Text; NewContent: JsonToken)
    begin
        Member := NewMember;
        Content := NewContent;
    end;

    procedure GetPayload(var OutMember: Text; var OutContent: JsonToken)
    begin
        OutMember := Member;
        OutContent := Content;
    end;
}

reportextension 78692 "NB JL Extension" extends "NB JL Base"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        PayloadMember: Text;
        PayloadContent: JsonToken;
    begin
        GetPayload(PayloadMember, PayloadContent);
        RenderingPayload.Add(PayloadMember, PayloadContent);
    end;
}

codeunit 78692 "NB JL Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure FirstRead_Statement()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('1');
        R := H.TokS(T, H.Tok('1'));
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure FirstRead_UsedResult()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        if T.ReadFrom('1') then R := H.TokS(T, H.Tok('1'));
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure FirstRead_Text()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('"x"');
        R := H.TokS(H.Tok('"x"'), T);
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure FirstRead_Null()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('null');
        R := H.TokS(H.Tok('null'), T);
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure FirstRead_VarParameter()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        H.ReadInto(T, '[1]');
        R := H.TokS(T, H.Tok('[1]'));
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure FirstRead_Global()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        H.GlobalRead('1');
        R := H.TokS(H.GlobalTok(), H.Tok('1'));
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure FirstRead_OtherNameBefore()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T2 := T;
        T.ReadFrom('1');
        R := H.TokS(T2, H.Tok('1'));
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure FirstRead_Stream()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        H.Stream('1', InS);
        T.ReadFrom(InS);
        R := H.TokS(T, H.Tok('1'));
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure FirstRead_TryFunction()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        if H.TryRead(T, '1') then;
        R := H.TokS(T, H.Tok('1'));
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure AfterClear()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        if T.IsValue() then;
        Clear(T);
        T.ReadFrom('1');
        R := H.TokS(T, H.Tok('1'));
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure ReadTwice()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('[9]');
        T.ReadFrom('1');
        R := H.TokS(T, H.Tok('1'));
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure FailedReadAfterwards()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('1');
        if T.ReadFrom('not json') then;
        R := H.TokS(T, H.Tok('1'));
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure Cloned()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T2.ReadFrom('1');
        T := T2.Clone();
        R := H.TokS(T, H.Tok('1'));
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure ArrayElement()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        Ar[2].ReadFrom('1');
        R := H.TokS(Ar[2], H.Tok('1'));
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure MemberOfAnObject()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('1');
        O.Add('k', T);
        O2.ReadFrom('{"k":1}');
        R := H.ObjS(O, O2);
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure AsValue_TextInAValueList()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.ValS(H.Tok('"x"').AsValue(), H.Tok('"x"').AsValue());
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure AsObject_InAnObjectList()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.ObjS(H.Tok('{"a":1}').AsObject(), H.Tok('{"a":1.0}').AsObject());
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure AsArray_InAnArrayList()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.ArrS(H.Tok('[1,2]').AsArray(), H.Tok('[2,1]').AsArray());
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure SecondElement_LastIndex()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        L.Add(H.Tok('2'));
        L.Add(H.Tok('1'));
        L.Add(H.Tok('1'));
        R := H.Search(L, H.Tok('1'));
        H.AreEqual('2/true/3/true/2', R);
    end;

    [Test]
    procedure OneAgainstOnePointZero()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(H.Tok('1'), H.Tok('1.0'));
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure SameVariable_Decimal()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('1.5');
        R := H.TokS(T, T);
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure SameVariable_False()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('false');
        R := H.TokS(T, T);
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure SameVariable_DecimalInAnArray()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('[1.5]');
        R := H.TokS(T, T);
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure OtherKey_Decimal()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(H.Tok('{"a":1.5}'), H.Tok('{"b":1}'));
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure OtherKey_NestedDecimal()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(H.Tok('{"n":{"a":1.5}}'), H.Tok('{"n":{}}'));
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure OtherKind_ObjectOfADecimalAgainstNull()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(H.Tok('{"a":1.5}'), H.Tok('null'));
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure Shorter_OneAgainstTheSameTwice()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(H.Tok('[1]'), H.Tok('[1,1]'));
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure Shorter_TwoAgainstThree()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(H.Tok('[1,2]'), H.Tok('[1,2,3]'));
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure Shorter_EmptyAgainstNull()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(H.Tok('[]'), H.Tok('[null]'));
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure Shorter_InAnArrayList()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.ArrS(H.Tok('[1]').AsArray(), H.Tok('[1,1]').AsArray());
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure TrueAgainstItsText()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(H.Tok('true'), H.Tok('"true"'));
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure FalseAgainstItsText()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(H.Tok('false'), H.Tok('"false"'));
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure TrueAgainstItsText_InAValueList()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.ValS(H.Tok('true').AsValue(), H.Tok('"true"').AsValue());
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure OtherKey_InATokenList()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(H.Tok('{"a":1}'), H.Tok('{"b":1}'));
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure OtherText_InAValueList()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.ValS(H.Tok('"x"').AsValue(), H.Tok('"X"').AsValue());
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure TextInAnArrayList()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.ArrS(H.Tok('["x"]').AsArray(), H.Tok('["x"]').AsArray());
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure Payload_WrongKind_OwnTrigger()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('5');
        R := H.Render('version', T);
        H.AreEqual('false Unable to deserialize report rendering payload.', R);
    end;

    [Test]
    procedure Payload_RightKind_ExtensionTrigger()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('"1"');
        R := H.RenderExtended('version', T);
        H.AreEqual('true ', R);
    end;

    [Test]
    procedure Payload_WrongKind_ExtensionTrigger()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('5');
        R := H.RenderExtended('version', T);
        H.AreEqual('false Unable to deserialize report rendering payload.', R);
    end;
}

// Main answers these through the assumption: the first answers without it, the next three keep it, the last two are cells of the corpus.
codeunit 78693 "NB JL Answered Before"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure Payload_RightKind_OwnTrigger()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('"1"');
        R := H.Render('version', T);
        H.AreEqual('true ', R);
    end;

    [Test]
    procedure SameVariable_ObjectOfADecimal()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        O.ReadFrom('{"a":1.5}');
        R := H.ObjS(O, O);
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure SameVariable_ValueSetToADecimal()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        V.SetValue(1.5);
        R := H.ValS(V, V);
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure OtherKey_ObjectOfADecimal()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        O.ReadFrom('{"a":1.5}');
        O2.ReadFrom('{"b":1}');
        R := H.ObjS(O, O2);
        H.AreEqual('0/false/0/false/1', R);
    end;

    [Test]
    procedure EqualObjects()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        O.ReadFrom('{"a":1}');
        O2.Add('a', 1);
        R := H.ObjS(O, O2);
        H.AreEqual('1/true/1/true/0', R);
    end;

    [Test]
    procedure EqualArrays()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        A.Add(1);
        A2.Add(1);
        R := H.ArrS(A, A2);
        H.AreEqual('1/true/1/true/0', R);
    end;
}

// Each stays refused, in a codeunit of its own: a refused step flags the tests behind it.
codeunit 78694 "NB JL R NeverAssigned"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure NeverAssigned()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(T, H.Tok('null'));
        H.AreEqual('refused', R);
    end;
}

codeunit 78695 "NB JL R NeverAssigned_SameVari"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure NeverAssigned_SameVariable()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(T, T);
        H.AreEqual('refused', R);
    end;
}

codeunit 78696 "NB JL R Touched"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure Touched()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        if T.IsValue() then;
        R := H.TokS(T, H.Tok('null'));
        H.AreEqual('refused', R);
    end;
}

codeunit 78697 "NB JL R Touched_Read"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure Touched_ReadAfterwards()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        if T.IsValue() then;
        T.ReadFrom('1');
        R := H.TokS(T, H.Tok('1'));
        H.AreEqual('refused', R);
    end;
}

codeunit 78698 "NB JL R AsValue_Read"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure AsValueBefore_ReadAfterwards()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        V := T.AsValue();
        T.ReadFrom('1');
        R := H.TokS(T, H.Tok('1'));
        H.AreEqual('refused', R);
    end;
}

codeunit 78699 "NB JL R FailedRead_Read"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure FailedReadBefore_ReadAfterwards()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        if T.ReadFrom('not json') then;
        T.ReadFrom('1');
        R := H.TokS(T, H.Tok('1'));
        H.AreEqual('refused', R);
    end;
}

codeunit 78700 "NB JL R Touched_SetValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure Touched_SetValue()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        V := T.AsValue();
        V.SetValue(1);
        R := H.ValS(V, H.Tok('1').AsValue());
        H.AreEqual('refused', R);
    end;
}

codeunit 78701 "NB JL R Touched_MemberOfAnObje"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure Touched_MemberOfAnObject()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        if T.IsValue() then;
        O.Add('k', T);
        O2.ReadFrom('{"k":null}');
        R := H.ObjS(O, O2);
        H.AreEqual('refused', R);
    end;
}

codeunit 78702 "NB JL R TwoDecimals"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure TwoDecimals()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(H.Tok('1.5'), H.Tok('1.5'));
        H.AreEqual('refused', R);
    end;
}

codeunit 78703 "NB JL R TwoFalse"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure TwoFalse()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        R := H.TokS(H.Tok('false'), H.Tok('false'));
        H.AreEqual('refused', R);
    end;
}

codeunit 78704 "NB JL R NegativeZero"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure NegativeZero()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('-0.0');
        R := H.TokS(T, T);
        H.AreEqual('refused', R);
    end;
}

codeunit 78705 "NB JL R Payload_NullAttachment"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure Payload_NullAttachment_OwnTrigger()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        T.ReadFrom('null');
        A.Add(T);
        R := H.Render('attachments', A.AsToken());
        H.AreEqual('refused', R);
    end;
}

codeunit 78706 "NB JL R Undefined"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NB JL Helper";

    [Test]
    procedure Undefined()
    var
        T, T2: JsonToken;
        Ar: array[2] of JsonToken;
        V: JsonValue;
        O, O2: JsonObject;
        A, A2: JsonArray;
        L: List of [JsonToken];
        InS: InStream;
        R: Text;
    begin
        V.SetValueToUndefined();
        R := H.ValS(V, V);
        H.AreEqual('refused', R);
    end;
}
