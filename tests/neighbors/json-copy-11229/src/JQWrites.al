// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/jsonvalue/jsonvalue-setvaluetonull-method
// Scope: in-scope (Cloud-compatible)
// Fixtures used: ALT Blob (60008)
//
// Writes through an element of a CopyArray copy or of an array passed by value: ReadFrom(InStream), ReadFromYaml,
// SetValueToNull, SetValueToUndefined and a ReadFrom that fails (runner issue 11229).
// Each value: source | copy | root.
// BC versions: 27, 28, 29 (values read on 28.5; 27.5 and 29.0 by corpus CI)
// local object: the write cells codeunits hold the array copies and the writes through them that are under test.

codeunit 66815 "JQ JO Write Cells"
{
    var
        Rec: Record "ALT Blob";

    local procedure Stream(var IStr: InStream; T: Text)
    var
        OStr: OutStream;
    begin
        Rec.DeleteAll();
        Rec.Code := 'JQWRITES';
        Rec.Data.CreateOutStream(OStr);
        OStr.WriteText(T);
        Rec.Insert();
        Rec.CalcFields(Data);
        Rec.Data.CreateInStream(IStr);
    end;

    local procedure Txt(var X: JsonObject): Text
    var
        S: Text;
    begin
        if not X.WriteTo(S) then
            exit('<wf>');
        exit(S);
    end;

    local procedure CopyArr_Init_InStrD_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_InStrD(): Text
    var
        G: array[3] of JsonObject;
        L: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_InStrD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_InStrD_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_InStrD_Callee(var Src: array[3] of JsonObject; A: array[3] of JsonObject; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_InStrD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_InStrD(): Text
    var
        G: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        
        exit(ByValArr_Init_InStrD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_InStrD_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_InStrD(): Text
    var
        G: array[3] of JsonObject;
        L: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_InStrD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_InStrD_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_InStrD_Callee(var Src: array[3] of JsonObject; A: array[3] of JsonObject; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_InStrD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_InStrD(): Text
    var
        G: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_InStrD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_InStrS_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_InStrS(): Text
    var
        G: array[3] of JsonObject;
        L: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_InStrS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_InStrS_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_InStrS_Callee(var Src: array[3] of JsonObject; A: array[3] of JsonObject; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_InStrS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_InStrS(): Text
    var
        G: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        
        exit(ByValArr_Init_InStrS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_InStrS_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_InStrS(): Text
    var
        G: array[3] of JsonObject;
        L: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_InStrS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_InStrS_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_InStrS_Callee(var Src: array[3] of JsonObject; A: array[3] of JsonObject; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_InStrS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_InStrS(): Text
    var
        G: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_InStrS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_YamlD_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        A.ReadFromYaml('rf: 1');
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_YamlD(): Text
    var
        G: array[3] of JsonObject;
        L: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_YamlD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_YamlD_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        A.ReadFromYaml('rf: 1');
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_YamlD_Callee(var Src: array[3] of JsonObject; A: array[3] of JsonObject; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_YamlD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_YamlD(): Text
    var
        G: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        
        exit(ByValArr_Init_YamlD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_YamlD_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        A.ReadFromYaml('rf: 1');
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_YamlD(): Text
    var
        G: array[3] of JsonObject;
        L: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_YamlD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_YamlD_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        A.ReadFromYaml('rf: 1');
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_YamlD_Callee(var Src: array[3] of JsonObject; A: array[3] of JsonObject; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_YamlD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_YamlD(): Text
    var
        G: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_YamlD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_YamlS_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        S.ReadFromYaml('rf: 1');
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_YamlS(): Text
    var
        G: array[3] of JsonObject;
        L: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_YamlS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_YamlS_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        S.ReadFromYaml('rf: 1');
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_YamlS_Callee(var Src: array[3] of JsonObject; A: array[3] of JsonObject; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_YamlS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_YamlS(): Text
    var
        G: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        
        exit(ByValArr_Init_YamlS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_YamlS_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        S.ReadFromYaml('rf: 1');
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_YamlS(): Text
    var
        G: array[3] of JsonObject;
        L: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_YamlS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_YamlS_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        S.ReadFromYaml('rf: 1');
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_YamlS_Callee(var Src: array[3] of JsonObject; A: array[3] of JsonObject; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_YamlS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_YamlS(): Text
    var
        G: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_YamlS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_BadD_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.Add('x', 1);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_BadD(): Text
    var
        G: array[3] of JsonObject;
        L: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_BadD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_BadD_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.Add('x', 1);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_BadD_Callee(var Src: array[3] of JsonObject; A: array[3] of JsonObject; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_BadD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_BadD(): Text
    var
        G: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        
        exit(ByValArr_Init_BadD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_BadD_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.Add('x', 1);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_BadD(): Text
    var
        G: array[3] of JsonObject;
        L: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_BadD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_BadD_Ops(var S: JsonObject; var A: JsonObject; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.Add('x', 1);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_BadD_Callee(var Src: array[3] of JsonObject; A: array[3] of JsonObject; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_BadD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_BadD(): Text
    var
        G: array[3] of JsonObject;
        Root: JsonObject;
    begin
        G[2].Add('k', 'b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_BadD_Callee(G, G, Root));
    end;
}

codeunit 66816 "JQ JO Write Tests"
{
    Subtype = Test;

    var
        C: Codeunit "JQ JO Write Cells";
        Assert: Codeunit Assert;

    [Test]
    procedure CopyArr_Init_InStrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {}', C.CopyArr_Init_InStrD(), 'CopyArr_Init_InStrD');
    end;

    [Test]
    procedure ByValArr_Init_InStrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {}', C.ByValArr_Init_InStrD(), 'ByValArr_Init_InStrD');
    end;

    [Test]
    procedure CopyArr_Att_InStrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {"g":{"k":"b"}}', C.CopyArr_Att_InStrD(), 'CopyArr_Att_InStrD');
    end;

    [Test]
    procedure ByValArr_Att_InStrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {"g":{"k":"b"}}', C.ByValArr_Att_InStrD(), 'ByValArr_Att_InStrD');
    end;

    [Test]
    procedure CopyArr_Init_InStrS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {}', C.CopyArr_Init_InStrS(), 'CopyArr_Init_InStrS');
    end;

    [Test]
    procedure ByValArr_Init_InStrS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {}', C.ByValArr_Init_InStrS(), 'ByValArr_Init_InStrS');
    end;

    [Test]
    procedure CopyArr_Att_InStrS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {"g":{"k":"b"}}', C.CopyArr_Att_InStrS(), 'CopyArr_Att_InStrS');
    end;

    [Test]
    procedure ByValArr_Att_InStrS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {"g":{"k":"b"}}', C.ByValArr_Att_InStrS(), 'ByValArr_Att_InStrS');
    end;

    [Test]
    procedure CopyArr_Init_YamlD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":"1"} | {}', C.CopyArr_Init_YamlD(), 'CopyArr_Init_YamlD');
    end;

    [Test]
    procedure ByValArr_Init_YamlD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":"1"} | {}', C.ByValArr_Init_YamlD(), 'ByValArr_Init_YamlD');
    end;

    [Test]
    procedure CopyArr_Att_YamlD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":"1"} | {"g":{"k":"b"}}', C.CopyArr_Att_YamlD(), 'CopyArr_Att_YamlD');
    end;

    [Test]
    procedure ByValArr_Att_YamlD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":"1"} | {"g":{"k":"b"}}', C.ByValArr_Att_YamlD(), 'ByValArr_Att_YamlD');
    end;

    [Test]
    procedure CopyArr_Init_YamlS()
    begin
        Assert.AreEqual('{"rf":"1"} | {"k":"b"} | {}', C.CopyArr_Init_YamlS(), 'CopyArr_Init_YamlS');
    end;

    [Test]
    procedure ByValArr_Init_YamlS()
    begin
        Assert.AreEqual('{"rf":"1"} | {"k":"b"} | {}', C.ByValArr_Init_YamlS(), 'ByValArr_Init_YamlS');
    end;

    [Test]
    procedure CopyArr_Att_YamlS()
    begin
        Assert.AreEqual('{"rf":"1"} | {"k":"b"} | {"g":{"k":"b"}}', C.CopyArr_Att_YamlS(), 'CopyArr_Att_YamlS');
    end;

    [Test]
    procedure ByValArr_Att_YamlS()
    begin
        Assert.AreEqual('{"rf":"1"} | {"k":"b"} | {"g":{"k":"b"}}', C.ByValArr_Att_YamlS(), 'ByValArr_Att_YamlS');
    end;

    [Test]
    procedure CopyArr_Init_BadD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {}', C.CopyArr_Init_BadD(), 'CopyArr_Init_BadD');
    end;

    [Test]
    procedure ByValArr_Init_BadD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {}', C.ByValArr_Init_BadD(), 'ByValArr_Init_BadD');
    end;

    [Test]
    procedure CopyArr_Att_BadD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}}', C.CopyArr_Att_BadD(), 'CopyArr_Att_BadD');
    end;

    [Test]
    procedure ByValArr_Att_BadD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}}', C.ByValArr_Att_BadD(), 'ByValArr_Att_BadD');
    end;

}

codeunit 66817 "JQ JA Write Cells"
{
    var
        Rec: Record "ALT Blob";

    local procedure Stream(var IStr: InStream; T: Text)
    var
        OStr: OutStream;
    begin
        Rec.DeleteAll();
        Rec.Code := 'JQWRITES';
        Rec.Data.CreateOutStream(OStr);
        OStr.WriteText(T);
        Rec.Insert();
        Rec.CalcFields(Data);
        Rec.Data.CreateInStream(IStr);
    end;

    local procedure Txt(var X: JsonArray): Text
    var
        S: Text;
    begin
        if not X.WriteTo(S) then
            exit('<wf>');
        exit(S);
    end;

    local procedure CopyArr_Init_InStrD_Ops(var S: JsonArray; var A: JsonArray; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '[9]');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_InStrD(): Text
    var
        G: array[3] of JsonArray;
        L: array[3] of JsonArray;
        Root: JsonObject;
    begin
        G[2].Add('b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_InStrD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_InStrD_Ops(var S: JsonArray; var A: JsonArray; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '[9]');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_InStrD_Callee(var Src: array[3] of JsonArray; A: array[3] of JsonArray; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_InStrD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_InStrD(): Text
    var
        G: array[3] of JsonArray;
        Root: JsonObject;
    begin
        G[2].Add('b');
        
        exit(ByValArr_Init_InStrD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_InStrD_Ops(var S: JsonArray; var A: JsonArray; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '[9]');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_InStrD(): Text
    var
        G: array[3] of JsonArray;
        L: array[3] of JsonArray;
        Root: JsonObject;
    begin
        G[2].Add('b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_InStrD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_InStrD_Ops(var S: JsonArray; var A: JsonArray; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '[9]');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_InStrD_Callee(var Src: array[3] of JsonArray; A: array[3] of JsonArray; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_InStrD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_InStrD(): Text
    var
        G: array[3] of JsonArray;
        Root: JsonObject;
    begin
        G[2].Add('b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_InStrD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_InStrS_Ops(var S: JsonArray; var A: JsonArray; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '[9]');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_InStrS(): Text
    var
        G: array[3] of JsonArray;
        L: array[3] of JsonArray;
        Root: JsonObject;
    begin
        G[2].Add('b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_InStrS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_InStrS_Ops(var S: JsonArray; var A: JsonArray; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '[9]');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_InStrS_Callee(var Src: array[3] of JsonArray; A: array[3] of JsonArray; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_InStrS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_InStrS(): Text
    var
        G: array[3] of JsonArray;
        Root: JsonObject;
    begin
        G[2].Add('b');
        
        exit(ByValArr_Init_InStrS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_InStrS_Ops(var S: JsonArray; var A: JsonArray; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '[9]');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_InStrS(): Text
    var
        G: array[3] of JsonArray;
        L: array[3] of JsonArray;
        Root: JsonObject;
    begin
        G[2].Add('b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_InStrS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_InStrS_Ops(var S: JsonArray; var A: JsonArray; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '[9]');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_InStrS_Callee(var Src: array[3] of JsonArray; A: array[3] of JsonArray; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_InStrS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_InStrS(): Text
    var
        G: array[3] of JsonArray;
        Root: JsonObject;
    begin
        G[2].Add('b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_InStrS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_BadD_Ops(var S: JsonArray; var A: JsonArray; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.Add(1);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_BadD(): Text
    var
        G: array[3] of JsonArray;
        L: array[3] of JsonArray;
        Root: JsonObject;
    begin
        G[2].Add('b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_BadD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_BadD_Ops(var S: JsonArray; var A: JsonArray; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.Add(1);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_BadD_Callee(var Src: array[3] of JsonArray; A: array[3] of JsonArray; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_BadD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_BadD(): Text
    var
        G: array[3] of JsonArray;
        Root: JsonObject;
    begin
        G[2].Add('b');
        
        exit(ByValArr_Init_BadD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_BadD_Ops(var S: JsonArray; var A: JsonArray; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.Add(1);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_BadD(): Text
    var
        G: array[3] of JsonArray;
        L: array[3] of JsonArray;
        Root: JsonObject;
    begin
        G[2].Add('b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_BadD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_BadD_Ops(var S: JsonArray; var A: JsonArray; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.Add(1);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_BadD_Callee(var Src: array[3] of JsonArray; A: array[3] of JsonArray; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_BadD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_BadD(): Text
    var
        G: array[3] of JsonArray;
        Root: JsonObject;
    begin
        G[2].Add('b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_BadD_Callee(G, G, Root));
    end;
}

codeunit 66818 "JQ JA Write Tests"
{
    Subtype = Test;

    var
        C: Codeunit "JQ JA Write Cells";
        Assert: Codeunit Assert;

    [Test]
    procedure CopyArr_Init_InStrD()
    begin
        Assert.AreEqual('["b"] | [9] | {}', C.CopyArr_Init_InStrD(), 'CopyArr_Init_InStrD');
    end;

    [Test]
    procedure ByValArr_Init_InStrD()
    begin
        Assert.AreEqual('["b"] | [9] | {}', C.ByValArr_Init_InStrD(), 'ByValArr_Init_InStrD');
    end;

    [Test]
    procedure CopyArr_Att_InStrD()
    begin
        Assert.AreEqual('["b"] | [9] | {"g":["b"]}', C.CopyArr_Att_InStrD(), 'CopyArr_Att_InStrD');
    end;

    [Test]
    procedure ByValArr_Att_InStrD()
    begin
        Assert.AreEqual('["b"] | [9] | {"g":["b"]}', C.ByValArr_Att_InStrD(), 'ByValArr_Att_InStrD');
    end;

    [Test]
    procedure CopyArr_Init_InStrS()
    begin
        Assert.AreEqual('[9] | ["b"] | {}', C.CopyArr_Init_InStrS(), 'CopyArr_Init_InStrS');
    end;

    [Test]
    procedure ByValArr_Init_InStrS()
    begin
        Assert.AreEqual('[9] | ["b"] | {}', C.ByValArr_Init_InStrS(), 'ByValArr_Init_InStrS');
    end;

    [Test]
    procedure CopyArr_Att_InStrS()
    begin
        Assert.AreEqual('[9] | ["b"] | {"g":["b"]}', C.CopyArr_Att_InStrS(), 'CopyArr_Att_InStrS');
    end;

    [Test]
    procedure ByValArr_Att_InStrS()
    begin
        Assert.AreEqual('[9] | ["b"] | {"g":["b"]}', C.ByValArr_Att_InStrS(), 'ByValArr_Att_InStrS');
    end;

    [Test]
    procedure CopyArr_Init_BadD()
    begin
        Assert.AreEqual('["b",1] | ["b",1] | {}', C.CopyArr_Init_BadD(), 'CopyArr_Init_BadD');
    end;

    [Test]
    procedure ByValArr_Init_BadD()
    begin
        Assert.AreEqual('["b",1] | ["b",1] | {}', C.ByValArr_Init_BadD(), 'ByValArr_Init_BadD');
    end;

    [Test]
    procedure CopyArr_Att_BadD()
    begin
        Assert.AreEqual('["b",1] | ["b",1] | {"g":["b",1]}', C.CopyArr_Att_BadD(), 'CopyArr_Att_BadD');
    end;

    [Test]
    procedure ByValArr_Att_BadD()
    begin
        Assert.AreEqual('["b",1] | ["b",1] | {"g":["b",1]}', C.ByValArr_Att_BadD(), 'ByValArr_Att_BadD');
    end;

}

codeunit 66819 "JQ JT Write Cells"
{
    var
        Rec: Record "ALT Blob";

    local procedure Stream(var IStr: InStream; T: Text)
    var
        OStr: OutStream;
    begin
        Rec.DeleteAll();
        Rec.Code := 'JQWRITES';
        Rec.Data.CreateOutStream(OStr);
        OStr.WriteText(T);
        Rec.Insert();
        Rec.CalcFields(Data);
        Rec.Data.CreateInStream(IStr);
    end;

    local procedure Txt(var X: JsonToken): Text
    var
        S: Text;
    begin
        if not X.WriteTo(S) then
            exit('<wf>');
        exit(S);
    end;

    local procedure CopyArr_Init_InStrD_Ops(var S: JsonToken; var A: JsonToken; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_InStrD(): Text
    var
        G: array[3] of JsonToken;
        L: array[3] of JsonToken;
        Root: JsonObject;
    begin
        G[2].ReadFrom('{"k":"b"}');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_InStrD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_InStrD_Ops(var S: JsonToken; var A: JsonToken; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_InStrD_Callee(var Src: array[3] of JsonToken; A: array[3] of JsonToken; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_InStrD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_InStrD(): Text
    var
        G: array[3] of JsonToken;
        Root: JsonObject;
    begin
        G[2].ReadFrom('{"k":"b"}');
        
        exit(ByValArr_Init_InStrD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_InStrD_Ops(var S: JsonToken; var A: JsonToken; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_InStrD(): Text
    var
        G: array[3] of JsonToken;
        L: array[3] of JsonToken;
        Root: JsonObject;
    begin
        G[2].ReadFrom('{"k":"b"}');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_InStrD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_InStrD_Ops(var S: JsonToken; var A: JsonToken; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_InStrD_Callee(var Src: array[3] of JsonToken; A: array[3] of JsonToken; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_InStrD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_InStrD(): Text
    var
        G: array[3] of JsonToken;
        Root: JsonObject;
    begin
        G[2].ReadFrom('{"k":"b"}');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_InStrD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_InStrS_Ops(var S: JsonToken; var A: JsonToken; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_InStrS(): Text
    var
        G: array[3] of JsonToken;
        L: array[3] of JsonToken;
        Root: JsonObject;
    begin
        G[2].ReadFrom('{"k":"b"}');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_InStrS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_InStrS_Ops(var S: JsonToken; var A: JsonToken; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_InStrS_Callee(var Src: array[3] of JsonToken; A: array[3] of JsonToken; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_InStrS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_InStrS(): Text
    var
        G: array[3] of JsonToken;
        Root: JsonObject;
    begin
        G[2].ReadFrom('{"k":"b"}');
        
        exit(ByValArr_Init_InStrS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_InStrS_Ops(var S: JsonToken; var A: JsonToken; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_InStrS(): Text
    var
        G: array[3] of JsonToken;
        L: array[3] of JsonToken;
        Root: JsonObject;
    begin
        G[2].ReadFrom('{"k":"b"}');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_InStrS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_InStrS_Ops(var S: JsonToken; var A: JsonToken; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '{"rf":1}');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_InStrS_Callee(var Src: array[3] of JsonToken; A: array[3] of JsonToken; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_InStrS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_InStrS(): Text
    var
        G: array[3] of JsonToken;
        Root: JsonObject;
    begin
        G[2].ReadFrom('{"k":"b"}');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_InStrS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_BadD_Ops(var S: JsonToken; var A: JsonToken; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.AsObject().Add('x', 1);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_BadD(): Text
    var
        G: array[3] of JsonToken;
        L: array[3] of JsonToken;
        Root: JsonObject;
    begin
        G[2].ReadFrom('{"k":"b"}');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_BadD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_BadD_Ops(var S: JsonToken; var A: JsonToken; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.AsObject().Add('x', 1);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_BadD_Callee(var Src: array[3] of JsonToken; A: array[3] of JsonToken; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_BadD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_BadD(): Text
    var
        G: array[3] of JsonToken;
        Root: JsonObject;
    begin
        G[2].ReadFrom('{"k":"b"}');
        
        exit(ByValArr_Init_BadD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_BadD_Ops(var S: JsonToken; var A: JsonToken; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.AsObject().Add('x', 1);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_BadD(): Text
    var
        G: array[3] of JsonToken;
        L: array[3] of JsonToken;
        Root: JsonObject;
    begin
        G[2].ReadFrom('{"k":"b"}');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_BadD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_BadD_Ops(var S: JsonToken; var A: JsonToken; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.AsObject().Add('x', 1);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_BadD_Callee(var Src: array[3] of JsonToken; A: array[3] of JsonToken; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_BadD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_BadD(): Text
    var
        G: array[3] of JsonToken;
        Root: JsonObject;
    begin
        G[2].ReadFrom('{"k":"b"}');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_BadD_Callee(G, G, Root));
    end;
}

codeunit 66820 "JQ JT Write Tests"
{
    Subtype = Test;

    var
        C: Codeunit "JQ JT Write Cells";
        Assert: Codeunit Assert;

    [Test]
    procedure CopyArr_Init_InStrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {}', C.CopyArr_Init_InStrD(), 'CopyArr_Init_InStrD');
    end;

    [Test]
    procedure ByValArr_Init_InStrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {}', C.ByValArr_Init_InStrD(), 'ByValArr_Init_InStrD');
    end;

    [Test]
    procedure CopyArr_Att_InStrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {"g":{"k":"b"}}', C.CopyArr_Att_InStrD(), 'CopyArr_Att_InStrD');
    end;

    [Test]
    procedure ByValArr_Att_InStrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {"g":{"k":"b"}}', C.ByValArr_Att_InStrD(), 'ByValArr_Att_InStrD');
    end;

    [Test]
    procedure CopyArr_Init_InStrS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {}', C.CopyArr_Init_InStrS(), 'CopyArr_Init_InStrS');
    end;

    [Test]
    procedure ByValArr_Init_InStrS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {}', C.ByValArr_Init_InStrS(), 'ByValArr_Init_InStrS');
    end;

    [Test]
    procedure CopyArr_Att_InStrS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {"g":{"k":"b"}}', C.CopyArr_Att_InStrS(), 'CopyArr_Att_InStrS');
    end;

    [Test]
    procedure ByValArr_Att_InStrS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {"g":{"k":"b"}}', C.ByValArr_Att_InStrS(), 'ByValArr_Att_InStrS');
    end;

    [Test]
    procedure CopyArr_Init_BadD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {}', C.CopyArr_Init_BadD(), 'CopyArr_Init_BadD');
    end;

    [Test]
    procedure ByValArr_Init_BadD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {}', C.ByValArr_Init_BadD(), 'ByValArr_Init_BadD');
    end;

    [Test]
    procedure CopyArr_Att_BadD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}}', C.CopyArr_Att_BadD(), 'CopyArr_Att_BadD');
    end;

    [Test]
    procedure ByValArr_Att_BadD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}}', C.ByValArr_Att_BadD(), 'ByValArr_Att_BadD');
    end;

}

codeunit 66821 "JQ JV Write Cells"
{
    var
        Rec: Record "ALT Blob";

    local procedure Stream(var IStr: InStream; T: Text)
    var
        OStr: OutStream;
    begin
        Rec.DeleteAll();
        Rec.Code := 'JQWRITES';
        Rec.Data.CreateOutStream(OStr);
        OStr.WriteText(T);
        Rec.Insert();
        Rec.CalcFields(Data);
        Rec.Data.CreateInStream(IStr);
    end;

    local procedure Txt(var X: JsonValue): Text
    var
        S: Text;
    begin
        if not X.WriteTo(S) then
            exit('<wf>');
        exit(S);
    end;

    local procedure CopyArr_Init_InStrD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '"mod"');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_InStrD(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_InStrD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_InStrD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '"mod"');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_InStrD_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_InStrD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_InStrD(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        exit(ByValArr_Init_InStrD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_InStrD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '"mod"');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_InStrD(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_InStrD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_InStrD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '"mod"');
        A.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_InStrD_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_InStrD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_InStrD(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_InStrD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_InStrS_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '"mod"');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_InStrS(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_InStrS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_InStrS_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '"mod"');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_InStrS_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_InStrS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_InStrS(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        exit(ByValArr_Init_InStrS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_InStrS_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '"mod"');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_InStrS(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_InStrS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_InStrS_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        Stream(IStr, '"mod"');
        S.ReadFrom(IStr);
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_InStrS_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_InStrS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_InStrS(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_InStrS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_NullD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        A.SetValueToNull();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_NullD(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_NullD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_NullD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        A.SetValueToNull();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_NullD_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_NullD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_NullD(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        exit(ByValArr_Init_NullD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_NullD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        A.SetValueToNull();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_NullD(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_NullD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_NullD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        A.SetValueToNull();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_NullD_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_NullD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_NullD(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_NullD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_NullS_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        S.SetValueToNull();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_NullS(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_NullS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_NullS_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        S.SetValueToNull();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_NullS_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_NullS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_NullS(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        exit(ByValArr_Init_NullS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_NullS_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        S.SetValueToNull();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_NullS(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_NullS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_NullS_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        S.SetValueToNull();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_NullS_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_NullS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_NullS(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_NullS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_UndefD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        A.SetValueToUndefined();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_UndefD(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_UndefD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_UndefD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        A.SetValueToUndefined();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_UndefD_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_UndefD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_UndefD(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        exit(ByValArr_Init_UndefD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_UndefD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        A.SetValueToUndefined();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_UndefD(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_UndefD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_UndefD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        A.SetValueToUndefined();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_UndefD_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_UndefD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_UndefD(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_UndefD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_UndefS_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        S.SetValueToUndefined();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_UndefS(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_UndefS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_UndefS_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        S.SetValueToUndefined();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_UndefS_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_UndefS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_UndefS(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        exit(ByValArr_Init_UndefS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_UndefS_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        S.SetValueToUndefined();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_UndefS(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_UndefS_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_UndefS_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        S.SetValueToUndefined();
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_UndefS_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_UndefS_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_UndefS(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_UndefS_Callee(G, G, Root));
    end;

    local procedure CopyArr_Init_BadD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.SetValue('mut');
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Init_BadD(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        CopyArray(L, G, 1);
        exit(CopyArr_Init_BadD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Init_BadD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.SetValue('mut');
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Init_BadD_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Init_BadD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Init_BadD(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        
        exit(ByValArr_Init_BadD_Callee(G, G, Root));
    end;

    local procedure CopyArr_Att_BadD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.SetValue('mut');
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    procedure CopyArr_Att_BadD(): Text
    var
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        CopyArray(L, G, 1);
        exit(CopyArr_Att_BadD_Ops(G[2], L[2], Root));
    end;

    local procedure ByValArr_Att_BadD_Ops(var S: JsonValue; var A: JsonValue; var Root: JsonObject): Text
    var
        IStr: InStream;
        R: Text;
    begin
        if A.ReadFrom('{') then;
        A.SetValue('mut');
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(A) + ' | ' + R);
    end;

    local procedure ByValArr_Att_BadD_Callee(var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
    begin
        exit(ByValArr_Att_BadD_Ops(Src[2], A[2], Root));
    end;

    procedure ByValArr_Att_BadD(): Text
    var
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        G[2].SetValue('b');
        Root.Add('g', G[2]);
        exit(ByValArr_Att_BadD_Callee(G, G, Root));
    end;
}

codeunit 66822 "JQ JV Write Tests"
{
    Subtype = Test;

    var
        C: Codeunit "JQ JV Write Cells";
        Assert: Codeunit Assert;

    [Test]
    procedure CopyArr_Init_InStrD()
    begin
        Assert.AreEqual('"b" | "mod" | {}', C.CopyArr_Init_InStrD(), 'CopyArr_Init_InStrD');
    end;

    [Test]
    procedure ByValArr_Init_InStrD()
    begin
        Assert.AreEqual('"b" | "mod" | {}', C.ByValArr_Init_InStrD(), 'ByValArr_Init_InStrD');
    end;

    [Test]
    procedure CopyArr_Att_InStrD()
    begin
        Assert.AreEqual('"b" | "mod" | {"g":"b"}', C.CopyArr_Att_InStrD(), 'CopyArr_Att_InStrD');
    end;

    [Test]
    procedure ByValArr_Att_InStrD()
    begin
        Assert.AreEqual('"b" | "mod" | {"g":"b"}', C.ByValArr_Att_InStrD(), 'ByValArr_Att_InStrD');
    end;

    [Test]
    procedure CopyArr_Init_InStrS()
    begin
        Assert.AreEqual('"mod" | "b" | {}', C.CopyArr_Init_InStrS(), 'CopyArr_Init_InStrS');
    end;

    [Test]
    procedure ByValArr_Init_InStrS()
    begin
        Assert.AreEqual('"mod" | "b" | {}', C.ByValArr_Init_InStrS(), 'ByValArr_Init_InStrS');
    end;

    [Test]
    procedure CopyArr_Att_InStrS()
    begin
        Assert.AreEqual('"mod" | "b" | {"g":"b"}', C.CopyArr_Att_InStrS(), 'CopyArr_Att_InStrS');
    end;

    [Test]
    procedure ByValArr_Att_InStrS()
    begin
        Assert.AreEqual('"mod" | "b" | {"g":"b"}', C.ByValArr_Att_InStrS(), 'ByValArr_Att_InStrS');
    end;

    [Test]
    procedure CopyArr_Init_NullD()
    begin
        Assert.AreEqual('"b" | null | {}', C.CopyArr_Init_NullD(), 'CopyArr_Init_NullD');
    end;

    [Test]
    procedure ByValArr_Init_NullD()
    begin
        Assert.AreEqual('"b" | null | {}', C.ByValArr_Init_NullD(), 'ByValArr_Init_NullD');
    end;

    [Test]
    procedure CopyArr_Att_NullD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"}', C.CopyArr_Att_NullD(), 'CopyArr_Att_NullD');
    end;

    [Test]
    procedure ByValArr_Att_NullD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"}', C.ByValArr_Att_NullD(), 'ByValArr_Att_NullD');
    end;

    [Test]
    procedure CopyArr_Init_NullS()
    begin
        Assert.AreEqual('null | "b" | {}', C.CopyArr_Init_NullS(), 'CopyArr_Init_NullS');
    end;

    [Test]
    procedure ByValArr_Init_NullS()
    begin
        Assert.AreEqual('null | "b" | {}', C.ByValArr_Init_NullS(), 'ByValArr_Init_NullS');
    end;

    [Test]
    procedure CopyArr_Att_NullS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"}', C.CopyArr_Att_NullS(), 'CopyArr_Att_NullS');
    end;

    [Test]
    procedure ByValArr_Att_NullS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"}', C.ByValArr_Att_NullS(), 'ByValArr_Att_NullS');
    end;

    [Test]
    procedure CopyArr_Init_UndefD()
    begin
        Assert.AreEqual('"b" | undefined | {}', C.CopyArr_Init_UndefD(), 'CopyArr_Init_UndefD');
    end;

    [Test]
    procedure ByValArr_Init_UndefD()
    begin
        Assert.AreEqual('"b" | undefined | {}', C.ByValArr_Init_UndefD(), 'ByValArr_Init_UndefD');
    end;

    [Test]
    procedure CopyArr_Att_UndefD()
    begin
        Assert.AreEqual('"b" | undefined | {"g":"b"}', C.CopyArr_Att_UndefD(), 'CopyArr_Att_UndefD');
    end;

    [Test]
    procedure ByValArr_Att_UndefD()
    begin
        Assert.AreEqual('"b" | undefined | {"g":"b"}', C.ByValArr_Att_UndefD(), 'ByValArr_Att_UndefD');
    end;

    [Test]
    procedure CopyArr_Init_UndefS()
    begin
        Assert.AreEqual('undefined | "b" | {}', C.CopyArr_Init_UndefS(), 'CopyArr_Init_UndefS');
    end;

    [Test]
    procedure ByValArr_Init_UndefS()
    begin
        Assert.AreEqual('undefined | "b" | {}', C.ByValArr_Init_UndefS(), 'ByValArr_Init_UndefS');
    end;

    [Test]
    procedure CopyArr_Att_UndefS()
    begin
        Assert.AreEqual('undefined | "b" | {"g":"b"}', C.CopyArr_Att_UndefS(), 'CopyArr_Att_UndefS');
    end;

    [Test]
    procedure ByValArr_Att_UndefS()
    begin
        Assert.AreEqual('undefined | "b" | {"g":"b"}', C.ByValArr_Att_UndefS(), 'ByValArr_Att_UndefS');
    end;

    [Test]
    procedure CopyArr_Init_BadD()
    begin
        Assert.AreEqual('"b" | "mut" | {}', C.CopyArr_Init_BadD(), 'CopyArr_Init_BadD');
    end;

    [Test]
    procedure ByValArr_Init_BadD()
    begin
        Assert.AreEqual('"b" | "mut" | {}', C.ByValArr_Init_BadD(), 'ByValArr_Init_BadD');
    end;

    [Test]
    procedure CopyArr_Att_BadD()
    begin
        Assert.AreEqual('"b" | "mut" | {"g":"b"}', C.CopyArr_Att_BadD(), 'CopyArr_Att_BadD');
    end;

    [Test]
    procedure ByValArr_Att_BadD()
    begin
        Assert.AreEqual('"b" | "mut" | {"g":"b"}', C.ByValArr_Att_BadD(), 'ByValArr_Att_BadD');
    end;

}
