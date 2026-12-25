// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/jsontoken/jsontoken-data-type
// Scope: in-scope (Cloud-compatible)
// Fixtures used: none
//
// JsonToken: which variables share a value after CopyArray, an array passed by value, `:=`, a parameter, a return
// value, a codeunit global, a Variant, a List, a Dictionary, Clone and AsToken (runner issue 11229).
// Clear of an array element leaves it as it is, also in an array that was never copied (the NeverCopied tests).
// Mut adds a property only to an object token. On a never-used token (state Fresh) it changes nothing, so there
// MutD gives what Read gives, and ReplDMutS / ReplSMutD give what ReplD / ReplS give.
// BC versions: 27, 28, 29 (values read on 28.5; 27.5 and 29.0 by corpus CI)
// local object: the holder codeunit is the codeunit global under test; the cells codeunit declares the variables
//   and procedures the copies are made between.

codeunit 66811 "JQ JT Holder"
{
    var
        H: JsonToken;

    procedure SetH(X: JsonToken)
    begin
        H := X;
    end;

    procedure GetH(): JsonToken
    begin
        exit(H);
    end;

}

codeunit 66812 "JQ JT Cells"
{
    procedure Init(var X: JsonToken; Tag: Text)
    begin
        X.ReadFrom('{"k":"' + Tag + '"}');
    end;

    procedure Mut(var X: JsonToken)
    begin
        if X.IsObject() then X.AsObject().Add('x', 1);
    end;

    procedure Repl(var X: JsonToken)
    begin
        X.ReadFrom('{"rf":1}');
    end;

    procedure Child(var X: JsonToken; var Tok: JsonToken): Boolean
    begin
        exit(X.SelectToken('x', Tok));
    end;

    procedure Ret(var X: JsonToken): JsonToken
    begin
        exit(X);
    end;

    procedure Txt(var X: JsonToken): Text
    var
        S: Text;
    begin
        if not X.WriteTo(S) then
            exit('<wf>');
        exit(S);
    end;

    procedure Pre(PreNo: Integer; var X: JsonToken; var Root: JsonObject)
    begin
        if PreNo = 2 then
            exit;
        Init(X, 'b');
        if PreNo = 3 then
            Root.Add('g', X);
    end;

    procedure Ops(Op: Integer; var S: JsonToken; var D: JsonToken; var Root: JsonObject): Text
    var
        Tok: JsonToken;
        R: Text;
        C1: Text;
        C2: Text;
    begin
        case Op of
            1:
                Mut(D);
            2:
                Repl(D);
            3:
                Repl(S);
            4:
                Clear(D);
            5:
                Clear(S);
            6:
                begin
                    Repl(D);
                    Mut(S);
                end;
            7:
                begin
                    Repl(S);
                    Mut(D);
                end;
            9:
                begin
                    Mut(D);
                    if Child(S, Tok) then begin
                        C1 := Tok.Path();
                        Repl(S);
                        C2 := Tok.Path();
                    end else
                        C1 := '<none>';
                end;
        end;
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(D) + ' | ' + R + ' | ' + S.Path() + ' | ' + D.Path() + ' | ' + C1 + ' | ' + C2);
    end;

    procedure CalleeArr(Op: Integer; var Src: array[3] of JsonToken; A: array[3] of JsonToken; var Root: JsonObject): Text
    begin
        if Op = 10 then begin
            Clear(A[2]);
            Op := 8;
        end;
        if Op = 11 then begin
            Clear(Src[2]);
            Op := 8;
        end;
        exit(Ops(Op, Src[2], A[2], Root));
    end;

    procedure CalleeOne(Op: Integer; var Src: JsonToken; A: JsonToken; var Root: JsonObject): Text
    begin
        if Op = 10 then begin
            Clear(A);
            Op := 8;
        end;
        if Op = 11 then begin
            Clear(Src);
            Op := 8;
        end;
        exit(Ops(Op, Src, A, Root));
    end;

    procedure NeverCopied(PreNo: Integer): Text
    var
        G: array[3] of JsonToken;
        Root: JsonObject;
        R: Text;
    begin
        Pre(PreNo, G[2], Root);
        Clear(G[2]);
        Root.WriteTo(R);
        exit(Txt(G[2]) + ' | ' + R + ' | ' + G[2].Path());
    end;

    procedure CopyArr(PreNo: Integer; Op: Integer): Text
    var
        G: array[3] of JsonToken;
        L: array[3] of JsonToken;
        Root: JsonObject;
    begin
        Pre(PreNo, G[2], Root);
        CopyArray(L, G, 1);
        if Op = 10 then begin
            Clear(L[2]);
            Op := 8;
        end;
        if Op = 11 then begin
            Clear(G[2]);
            Op := 8;
        end;
        exit(Ops(Op, G[2], L[2], Root));
    end;

    procedure ByValArr(PreNo: Integer; Op: Integer): Text
    var
        G: array[3] of JsonToken;
        Root: JsonObject;
    begin
        Pre(PreNo, G[2], Root);
        exit(CalleeArr(Op, G, G, Root));
    end;

    procedure ByVal(PreNo: Integer; Op: Integer): Text
    var
        S: JsonToken;
        Root: JsonObject;
    begin
        Pre(PreNo, S, Root);
        exit(CalleeOne(Op, S, S, Root));
    end;

    procedure Assign(PreNo: Integer; Op: Integer): Text
    var
        S: JsonToken;
        D: JsonToken;
        Root: JsonObject;
    begin
        Pre(PreNo, S, Root);
        D := S;
        if Op = 10 then begin
            Clear(D);
            Op := 8;
        end;
        if Op = 11 then begin
            Clear(S);
            Op := 8;
        end;
        exit(Ops(Op, S, D, Root));
    end;

    procedure AsgElem(PreNo: Integer; Op: Integer): Text
    var
        G: array[3] of JsonToken;
        L: array[3] of JsonToken;
        Root: JsonObject;
    begin
        Pre(PreNo, G[2], Root);
        L[2] := G[2];
        if Op = 10 then begin
            Clear(L[2]);
            Op := 8;
        end;
        if Op = 11 then begin
            Clear(G[2]);
            Op := 8;
        end;
        exit(Ops(Op, G[2], L[2], Root));
    end;

    procedure Return(PreNo: Integer; Op: Integer): Text
    var
        S: JsonToken;
        D: JsonToken;
        Root: JsonObject;
    begin
        Pre(PreNo, S, Root);
        D := Ret(S);
        if Op = 10 then begin
            Clear(D);
            Op := 8;
        end;
        if Op = 11 then begin
            Clear(S);
            Op := 8;
        end;
        exit(Ops(Op, S, D, Root));
    end;

    procedure Holder(PreNo: Integer; Op: Integer): Text
    var
        S: JsonToken;
        D: JsonToken;
        H: Codeunit "JQ JT Holder";
        Root: JsonObject;
    begin
        Pre(PreNo, S, Root);
        H.SetH(S); D := H.GetH();
        if Op = 10 then begin
            Clear(D);
            Op := 8;
        end;
        if Op = 11 then begin
            Clear(S);
            Op := 8;
        end;
        exit(Ops(Op, S, D, Root));
    end;

    procedure Variant(PreNo: Integer; Op: Integer): Text
    var
        S: JsonToken;
        D: JsonToken;
        V: Variant;
        Root: JsonObject;
    begin
        Pre(PreNo, S, Root);
        V := S; D := V;
        if Op = 10 then begin
            Clear(D);
            Op := 8;
        end;
        if Op = 11 then begin
            Clear(S);
            Op := 8;
        end;
        exit(Ops(Op, S, D, Root));
    end;

    procedure Clone(PreNo: Integer; Op: Integer): Text
    var
        S: JsonToken;
        D: JsonToken;
        Root: JsonObject;
    begin
        Pre(PreNo, S, Root);
        D := S.Clone();
        if Op = 10 then begin
            Clear(D);
            Op := 8;
        end;
        if Op = 11 then begin
            Clear(S);
            Op := 8;
        end;
        exit(Ops(Op, S, D, Root));
    end;

    procedure AsRound(PreNo: Integer; Op: Integer): Text
    var
        S: JsonToken;
        D: JsonToken;
        Root: JsonObject;
    begin
        Pre(PreNo, S, Root);
        D := S.AsObject().AsToken();
        if Op = 10 then begin
            Clear(D);
            Op := 8;
        end;
        if Op = 11 then begin
            Clear(S);
            Op := 8;
        end;
        exit(Ops(Op, S, D, Root));
    end;

    procedure List(PreNo: Integer; Op: Integer): Text
    var
        S: JsonToken;
        D: JsonToken;
        Lst: List of [JsonToken];
        Root: JsonObject;
    begin
        Pre(PreNo, S, Root);
        Lst.Add(S); D := Lst.Get(1);
        if Op = 10 then begin
            Clear(D);
            Op := 8;
        end;
        if Op = 11 then begin
            Clear(S);
            Op := 8;
        end;
        exit(Ops(Op, S, D, Root));
    end;

    procedure Dict(PreNo: Integer; Op: Integer): Text
    var
        S: JsonToken;
        D: JsonToken;
        Dic: Dictionary of [Text, JsonToken];
        Root: JsonObject;
    begin
        Pre(PreNo, S, Root);
        Dic.Add('a', S); D := Dic.Get('a');
        if Op = 10 then begin
            Clear(D);
            Op := 8;
        end;
        if Op = 11 then begin
            Clear(S);
            Op := 8;
        end;
        exit(Ops(Op, S, D, Root));
    end;

}

codeunit 66813 "JQ JT Tests"
{
    Subtype = Test;

    var
        C: Codeunit "JQ JT Cells";
        Assert: Codeunit Assert;

    // Each value: source | copy | root | path of the source | path of the copy | path of the child | the same after the source was replaced
    // NeverCopied: the cleared element | root | path of the element

    [Test]
    procedure CopyArr_Init_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.CopyArr(1, 1), 'MutD');
    end;

    [Test]
    procedure CopyArr_Init_ReplD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {} |  |  |  | ', C.CopyArr(1, 2), 'ReplD');
    end;

    [Test]
    procedure CopyArr_Init_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {} |  |  |  | ', C.CopyArr(1, 3), 'ReplS');
    end;

    [Test]
    procedure CopyArr_Init_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.CopyArr(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure CopyArr_Init_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.CopyArr(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure CopyArr_Init_ReplDMutS()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {} |  |  |  | ', C.CopyArr(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure CopyArr_Init_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  |  | ', C.CopyArr(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure CopyArr_Init_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.CopyArr(1, 8), 'Read');
    end;

    [Test]
    procedure CopyArr_Init_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  | x | x', C.CopyArr(1, 9), 'Child');
    end;

    [Test]
    procedure CopyArr_Init_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.CopyArr(1, 10), 'ClrD');
    end;

    [Test]
    procedure CopyArr_Init_ClrS()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.CopyArr(1, 11), 'ClrS');
    end;

    [Test]
    procedure CopyArr_Fresh_MutD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.CopyArr(2, 1), 'MutD');
    end;

    [Test]
    procedure CopyArr_Fresh_ReplD()
    begin
        Assert.AreEqual('null | {"rf":1} | {} |  |  |  | ', C.CopyArr(2, 2), 'ReplD');
    end;

    [Test]
    procedure CopyArr_Fresh_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | null | {} |  |  |  | ', C.CopyArr(2, 3), 'ReplS');
    end;

    [Test]
    procedure CopyArr_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.CopyArr(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure CopyArr_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.CopyArr(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure CopyArr_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('null | {"rf":1} | {} |  |  |  | ', C.CopyArr(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure CopyArr_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1} | null | {} |  |  |  | ', C.CopyArr(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure CopyArr_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.CopyArr(2, 8), 'Read');
    end;

    [Test]
    procedure CopyArr_Fresh_Child()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.CopyArr(2, 9), 'Child');
    end;

    [Test]
    procedure CopyArr_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.CopyArr(2, 10), 'ClrD');
    end;

    [Test]
    procedure CopyArr_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.CopyArr(2, 11), 'ClrS');
    end;

    [Test]
    procedure CopyArr_Att_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.CopyArr(3, 1), 'MutD');
    end;

    [Test]
    procedure CopyArr_Att_ReplD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {"g":{"k":"b"}} | g |  |  | ', C.CopyArr(3, 2), 'ReplD');
    end;

    [Test]
    procedure CopyArr_Att_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.CopyArr(3, 3), 'ReplS');
    end;

    [Test]
    procedure CopyArr_Att_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.CopyArr(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure CopyArr_Att_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.CopyArr(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure CopyArr_Att_ReplDMutS()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {"g":{"k":"b","x":1}} | g |  |  | ', C.CopyArr(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure CopyArr_Att_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} |  | g |  | ', C.CopyArr(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure CopyArr_Att_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.CopyArr(3, 8), 'Read');
    end;

    [Test]
    procedure CopyArr_Att_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} |  | g | g.x | g.x', C.CopyArr(3, 9), 'Child');
    end;

    [Test]
    procedure CopyArr_Att_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.CopyArr(3, 10), 'ClrD');
    end;

    [Test]
    procedure CopyArr_Att_ClrS()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.CopyArr(3, 11), 'ClrS');
    end;

    [Test]
    procedure ByValArr_Init_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.ByValArr(1, 1), 'MutD');
    end;

    [Test]
    procedure ByValArr_Init_ReplD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {} |  |  |  | ', C.ByValArr(1, 2), 'ReplD');
    end;

    [Test]
    procedure ByValArr_Init_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {} |  |  |  | ', C.ByValArr(1, 3), 'ReplS');
    end;

    [Test]
    procedure ByValArr_Init_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.ByValArr(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure ByValArr_Init_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.ByValArr(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure ByValArr_Init_ReplDMutS()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {} |  |  |  | ', C.ByValArr(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure ByValArr_Init_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  |  | ', C.ByValArr(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByValArr_Init_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.ByValArr(1, 8), 'Read');
    end;

    [Test]
    procedure ByValArr_Init_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  | x | x', C.ByValArr(1, 9), 'Child');
    end;

    [Test]
    procedure ByValArr_Init_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.ByValArr(1, 10), 'ClrD');
    end;

    [Test]
    procedure ByValArr_Init_ClrS()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.ByValArr(1, 11), 'ClrS');
    end;

    [Test]
    procedure ByValArr_Fresh_MutD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByValArr(2, 1), 'MutD');
    end;

    [Test]
    procedure ByValArr_Fresh_ReplD()
    begin
        Assert.AreEqual('null | {"rf":1} | {} |  |  |  | ', C.ByValArr(2, 2), 'ReplD');
    end;

    [Test]
    procedure ByValArr_Fresh_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | null | {} |  |  |  | ', C.ByValArr(2, 3), 'ReplS');
    end;

    [Test]
    procedure ByValArr_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByValArr(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure ByValArr_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByValArr(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure ByValArr_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('null | {"rf":1} | {} |  |  |  | ', C.ByValArr(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure ByValArr_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1} | null | {} |  |  |  | ', C.ByValArr(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByValArr_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByValArr(2, 8), 'Read');
    end;

    [Test]
    procedure ByValArr_Fresh_Child()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.ByValArr(2, 9), 'Child');
    end;

    [Test]
    procedure ByValArr_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByValArr(2, 10), 'ClrD');
    end;

    [Test]
    procedure ByValArr_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByValArr(2, 11), 'ClrS');
    end;

    [Test]
    procedure ByValArr_Att_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.ByValArr(3, 1), 'MutD');
    end;

    [Test]
    procedure ByValArr_Att_ReplD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {"g":{"k":"b"}} | g |  |  | ', C.ByValArr(3, 2), 'ReplD');
    end;

    [Test]
    procedure ByValArr_Att_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.ByValArr(3, 3), 'ReplS');
    end;

    [Test]
    procedure ByValArr_Att_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.ByValArr(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure ByValArr_Att_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.ByValArr(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure ByValArr_Att_ReplDMutS()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {"g":{"k":"b","x":1}} | g |  |  | ', C.ByValArr(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure ByValArr_Att_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} |  | g |  | ', C.ByValArr(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByValArr_Att_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.ByValArr(3, 8), 'Read');
    end;

    [Test]
    procedure ByValArr_Att_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} |  | g | g.x | g.x', C.ByValArr(3, 9), 'Child');
    end;

    [Test]
    procedure ByValArr_Att_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.ByValArr(3, 10), 'ClrD');
    end;

    [Test]
    procedure ByValArr_Att_ClrS()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.ByValArr(3, 11), 'ClrS');
    end;

    [Test]
    procedure ByVal_Init_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.ByVal(1, 1), 'MutD');
    end;

    [Test]
    procedure ByVal_Init_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.ByVal(1, 2), 'ReplD');
    end;

    [Test]
    procedure ByVal_Init_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.ByVal(1, 3), 'ReplS');
    end;

    [Test]
    procedure ByVal_Init_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.ByVal(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure ByVal_Init_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.ByVal(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure ByVal_Init_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.ByVal(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure ByVal_Init_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.ByVal(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByVal_Init_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.ByVal(1, 8), 'Read');
    end;

    [Test]
    procedure ByVal_Init_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.ByVal(1, 9), 'Child');
    end;

    [Test]
    procedure ByVal_Init_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.ByVal(1, 10), 'ClrD');
    end;

    [Test]
    procedure ByVal_Init_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.ByVal(1, 11), 'ClrS');
    end;

    [Test]
    procedure ByVal_Fresh_MutD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByVal(2, 1), 'MutD');
    end;

    [Test]
    procedure ByVal_Fresh_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.ByVal(2, 2), 'ReplD');
    end;

    [Test]
    procedure ByVal_Fresh_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.ByVal(2, 3), 'ReplS');
    end;

    [Test]
    procedure ByVal_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByVal(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure ByVal_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByVal(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure ByVal_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.ByVal(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure ByVal_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.ByVal(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByVal_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByVal(2, 8), 'Read');
    end;

    [Test]
    procedure ByVal_Fresh_Child()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.ByVal(2, 9), 'Child');
    end;

    [Test]
    procedure ByVal_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByVal(2, 10), 'ClrD');
    end;

    [Test]
    procedure ByVal_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByVal(2, 11), 'ClrS');
    end;

    [Test]
    procedure ByVal_Att_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.ByVal(3, 1), 'MutD');
    end;

    [Test]
    procedure ByVal_Att_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.ByVal(3, 2), 'ReplD');
    end;

    [Test]
    procedure ByVal_Att_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.ByVal(3, 3), 'ReplS');
    end;

    [Test]
    procedure ByVal_Att_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.ByVal(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure ByVal_Att_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.ByVal(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure ByVal_Att_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.ByVal(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure ByVal_Att_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.ByVal(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByVal_Att_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.ByVal(3, 8), 'Read');
    end;

    [Test]
    procedure ByVal_Att_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.ByVal(3, 9), 'Child');
    end;

    [Test]
    procedure ByVal_Att_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.ByVal(3, 10), 'ClrD');
    end;

    [Test]
    procedure ByVal_Att_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.ByVal(3, 11), 'ClrS');
    end;

    [Test]
    procedure Assign_Init_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.Assign(1, 1), 'MutD');
    end;

    [Test]
    procedure Assign_Init_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Assign(1, 2), 'ReplD');
    end;

    [Test]
    procedure Assign_Init_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Assign(1, 3), 'ReplS');
    end;

    [Test]
    procedure Assign_Init_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Assign(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure Assign_Init_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Assign(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure Assign_Init_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Assign(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Assign_Init_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Assign(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Assign_Init_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.Assign(1, 8), 'Read');
    end;

    [Test]
    procedure Assign_Init_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.Assign(1, 9), 'Child');
    end;

    [Test]
    procedure Assign_Init_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Assign(1, 10), 'ClrD');
    end;

    [Test]
    procedure Assign_Init_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Assign(1, 11), 'ClrS');
    end;

    [Test]
    procedure Assign_Fresh_MutD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Assign(2, 1), 'MutD');
    end;

    [Test]
    procedure Assign_Fresh_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Assign(2, 2), 'ReplD');
    end;

    [Test]
    procedure Assign_Fresh_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Assign(2, 3), 'ReplS');
    end;

    [Test]
    procedure Assign_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Assign(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure Assign_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Assign(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure Assign_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Assign(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Assign_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Assign(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Assign_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Assign(2, 8), 'Read');
    end;

    [Test]
    procedure Assign_Fresh_Child()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.Assign(2, 9), 'Child');
    end;

    [Test]
    procedure Assign_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Assign(2, 10), 'ClrD');
    end;

    [Test]
    procedure Assign_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Assign(2, 11), 'ClrS');
    end;

    [Test]
    procedure Assign_Att_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.Assign(3, 1), 'MutD');
    end;

    [Test]
    procedure Assign_Att_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Assign(3, 2), 'ReplD');
    end;

    [Test]
    procedure Assign_Att_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Assign(3, 3), 'ReplS');
    end;

    [Test]
    procedure Assign_Att_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Assign(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure Assign_Att_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Assign(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure Assign_Att_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Assign(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Assign_Att_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Assign(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Assign_Att_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.Assign(3, 8), 'Read');
    end;

    [Test]
    procedure Assign_Att_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.Assign(3, 9), 'Child');
    end;

    [Test]
    procedure Assign_Att_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Assign(3, 10), 'ClrD');
    end;

    [Test]
    procedure Assign_Att_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Assign(3, 11), 'ClrS');
    end;

    [Test]
    procedure AsgElem_Init_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.AsgElem(1, 1), 'MutD');
    end;

    [Test]
    procedure AsgElem_Init_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.AsgElem(1, 2), 'ReplD');
    end;

    [Test]
    procedure AsgElem_Init_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.AsgElem(1, 3), 'ReplS');
    end;

    [Test]
    procedure AsgElem_Init_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.AsgElem(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure AsgElem_Init_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.AsgElem(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure AsgElem_Init_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.AsgElem(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure AsgElem_Init_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.AsgElem(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsgElem_Init_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.AsgElem(1, 8), 'Read');
    end;

    [Test]
    procedure AsgElem_Init_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.AsgElem(1, 9), 'Child');
    end;

    [Test]
    procedure AsgElem_Init_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.AsgElem(1, 10), 'ClrD');
    end;

    [Test]
    procedure AsgElem_Init_ClrS()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.AsgElem(1, 11), 'ClrS');
    end;

    [Test]
    procedure AsgElem_Fresh_MutD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsgElem(2, 1), 'MutD');
    end;

    [Test]
    procedure AsgElem_Fresh_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.AsgElem(2, 2), 'ReplD');
    end;

    [Test]
    procedure AsgElem_Fresh_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.AsgElem(2, 3), 'ReplS');
    end;

    [Test]
    procedure AsgElem_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsgElem(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure AsgElem_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsgElem(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure AsgElem_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.AsgElem(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure AsgElem_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.AsgElem(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsgElem_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsgElem(2, 8), 'Read');
    end;

    [Test]
    procedure AsgElem_Fresh_Child()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.AsgElem(2, 9), 'Child');
    end;

    [Test]
    procedure AsgElem_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsgElem(2, 10), 'ClrD');
    end;

    [Test]
    procedure AsgElem_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsgElem(2, 11), 'ClrS');
    end;

    [Test]
    procedure AsgElem_Att_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.AsgElem(3, 1), 'MutD');
    end;

    [Test]
    procedure AsgElem_Att_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.AsgElem(3, 2), 'ReplD');
    end;

    [Test]
    procedure AsgElem_Att_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.AsgElem(3, 3), 'ReplS');
    end;

    [Test]
    procedure AsgElem_Att_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.AsgElem(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure AsgElem_Att_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.AsgElem(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure AsgElem_Att_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.AsgElem(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure AsgElem_Att_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.AsgElem(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsgElem_Att_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.AsgElem(3, 8), 'Read');
    end;

    [Test]
    procedure AsgElem_Att_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.AsgElem(3, 9), 'Child');
    end;

    [Test]
    procedure AsgElem_Att_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.AsgElem(3, 10), 'ClrD');
    end;

    [Test]
    procedure AsgElem_Att_ClrS()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.AsgElem(3, 11), 'ClrS');
    end;

    [Test]
    procedure Return_Init_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.Return(1, 1), 'MutD');
    end;

    [Test]
    procedure Return_Init_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Return(1, 2), 'ReplD');
    end;

    [Test]
    procedure Return_Init_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Return(1, 3), 'ReplS');
    end;

    [Test]
    procedure Return_Init_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Return(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure Return_Init_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Return(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure Return_Init_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Return(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Return_Init_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Return(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Return_Init_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.Return(1, 8), 'Read');
    end;

    [Test]
    procedure Return_Init_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.Return(1, 9), 'Child');
    end;

    [Test]
    procedure Return_Init_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Return(1, 10), 'ClrD');
    end;

    [Test]
    procedure Return_Init_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Return(1, 11), 'ClrS');
    end;

    [Test]
    procedure Return_Fresh_MutD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Return(2, 1), 'MutD');
    end;

    [Test]
    procedure Return_Fresh_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Return(2, 2), 'ReplD');
    end;

    [Test]
    procedure Return_Fresh_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Return(2, 3), 'ReplS');
    end;

    [Test]
    procedure Return_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Return(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure Return_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Return(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure Return_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Return(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Return_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Return(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Return_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Return(2, 8), 'Read');
    end;

    [Test]
    procedure Return_Fresh_Child()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.Return(2, 9), 'Child');
    end;

    [Test]
    procedure Return_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Return(2, 10), 'ClrD');
    end;

    [Test]
    procedure Return_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Return(2, 11), 'ClrS');
    end;

    [Test]
    procedure Return_Att_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.Return(3, 1), 'MutD');
    end;

    [Test]
    procedure Return_Att_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Return(3, 2), 'ReplD');
    end;

    [Test]
    procedure Return_Att_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Return(3, 3), 'ReplS');
    end;

    [Test]
    procedure Return_Att_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Return(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure Return_Att_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Return(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure Return_Att_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Return(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Return_Att_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Return(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Return_Att_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.Return(3, 8), 'Read');
    end;

    [Test]
    procedure Return_Att_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.Return(3, 9), 'Child');
    end;

    [Test]
    procedure Return_Att_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Return(3, 10), 'ClrD');
    end;

    [Test]
    procedure Return_Att_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Return(3, 11), 'ClrS');
    end;

    [Test]
    procedure Holder_Init_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.Holder(1, 1), 'MutD');
    end;

    [Test]
    procedure Holder_Init_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Holder(1, 2), 'ReplD');
    end;

    [Test]
    procedure Holder_Init_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Holder(1, 3), 'ReplS');
    end;

    [Test]
    procedure Holder_Init_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Holder(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure Holder_Init_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Holder(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure Holder_Init_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Holder(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Holder_Init_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Holder(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Holder_Init_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.Holder(1, 8), 'Read');
    end;

    [Test]
    procedure Holder_Init_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.Holder(1, 9), 'Child');
    end;

    [Test]
    procedure Holder_Init_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Holder(1, 10), 'ClrD');
    end;

    [Test]
    procedure Holder_Init_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Holder(1, 11), 'ClrS');
    end;

    [Test]
    procedure Holder_Fresh_MutD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Holder(2, 1), 'MutD');
    end;

    [Test]
    procedure Holder_Fresh_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Holder(2, 2), 'ReplD');
    end;

    [Test]
    procedure Holder_Fresh_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Holder(2, 3), 'ReplS');
    end;

    [Test]
    procedure Holder_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Holder(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure Holder_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Holder(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure Holder_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Holder(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Holder_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Holder(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Holder_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Holder(2, 8), 'Read');
    end;

    [Test]
    procedure Holder_Fresh_Child()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.Holder(2, 9), 'Child');
    end;

    [Test]
    procedure Holder_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Holder(2, 10), 'ClrD');
    end;

    [Test]
    procedure Holder_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Holder(2, 11), 'ClrS');
    end;

    [Test]
    procedure Holder_Att_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.Holder(3, 1), 'MutD');
    end;

    [Test]
    procedure Holder_Att_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Holder(3, 2), 'ReplD');
    end;

    [Test]
    procedure Holder_Att_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Holder(3, 3), 'ReplS');
    end;

    [Test]
    procedure Holder_Att_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Holder(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure Holder_Att_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Holder(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure Holder_Att_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Holder(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Holder_Att_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Holder(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Holder_Att_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.Holder(3, 8), 'Read');
    end;

    [Test]
    procedure Holder_Att_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.Holder(3, 9), 'Child');
    end;

    [Test]
    procedure Holder_Att_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Holder(3, 10), 'ClrD');
    end;

    [Test]
    procedure Holder_Att_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Holder(3, 11), 'ClrS');
    end;

    [Test]
    procedure Variant_Init_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.Variant(1, 1), 'MutD');
    end;

    [Test]
    procedure Variant_Init_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Variant(1, 2), 'ReplD');
    end;

    [Test]
    procedure Variant_Init_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Variant(1, 3), 'ReplS');
    end;

    [Test]
    procedure Variant_Init_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Variant(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure Variant_Init_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Variant(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure Variant_Init_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Variant(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Variant_Init_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Variant(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Variant_Init_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.Variant(1, 8), 'Read');
    end;

    [Test]
    procedure Variant_Init_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.Variant(1, 9), 'Child');
    end;

    [Test]
    procedure Variant_Init_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Variant(1, 10), 'ClrD');
    end;

    [Test]
    procedure Variant_Init_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Variant(1, 11), 'ClrS');
    end;

    [Test]
    procedure Variant_Fresh_MutD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Variant(2, 1), 'MutD');
    end;

    [Test]
    procedure Variant_Fresh_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Variant(2, 2), 'ReplD');
    end;

    [Test]
    procedure Variant_Fresh_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Variant(2, 3), 'ReplS');
    end;

    [Test]
    procedure Variant_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Variant(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure Variant_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Variant(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure Variant_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Variant(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Variant_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Variant(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Variant_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Variant(2, 8), 'Read');
    end;

    [Test]
    procedure Variant_Fresh_Child()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.Variant(2, 9), 'Child');
    end;

    [Test]
    procedure Variant_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Variant(2, 10), 'ClrD');
    end;

    [Test]
    procedure Variant_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Variant(2, 11), 'ClrS');
    end;

    [Test]
    procedure Variant_Att_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.Variant(3, 1), 'MutD');
    end;

    [Test]
    procedure Variant_Att_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Variant(3, 2), 'ReplD');
    end;

    [Test]
    procedure Variant_Att_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Variant(3, 3), 'ReplS');
    end;

    [Test]
    procedure Variant_Att_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Variant(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure Variant_Att_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Variant(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure Variant_Att_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Variant(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Variant_Att_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Variant(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Variant_Att_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.Variant(3, 8), 'Read');
    end;

    [Test]
    procedure Variant_Att_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.Variant(3, 9), 'Child');
    end;

    [Test]
    procedure Variant_Att_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Variant(3, 10), 'ClrD');
    end;

    [Test]
    procedure Variant_Att_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Variant(3, 11), 'ClrS');
    end;

    [Test]
    procedure Clone_Init_MutD()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b","x":1} | {} |  |  |  | ', C.Clone(1, 1), 'MutD');
    end;

    [Test]
    procedure Clone_Init_ReplD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {} |  |  |  | ', C.Clone(1, 2), 'ReplD');
    end;

    [Test]
    procedure Clone_Init_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {} |  |  |  | ', C.Clone(1, 3), 'ReplS');
    end;

    [Test]
    procedure Clone_Init_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Clone(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure Clone_Init_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Clone(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure Clone_Init_ReplDMutS()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {} |  |  |  | ', C.Clone(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Clone_Init_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  |  | ', C.Clone(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Clone_Init_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.Clone(1, 8), 'Read');
    end;

    [Test]
    procedure Clone_Init_Child()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b","x":1} | {} |  |  | <none> | ', C.Clone(1, 9), 'Child');
    end;

    [Test]
    procedure Clone_Init_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Clone(1, 10), 'ClrD');
    end;

    [Test]
    procedure Clone_Init_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Clone(1, 11), 'ClrS');
    end;

    [Test]
    procedure Clone_Fresh_MutD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Clone(2, 1), 'MutD');
    end;

    [Test]
    procedure Clone_Fresh_ReplD()
    begin
        Assert.AreEqual('null | {"rf":1} | {} |  |  |  | ', C.Clone(2, 2), 'ReplD');
    end;

    [Test]
    procedure Clone_Fresh_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | null | {} |  |  |  | ', C.Clone(2, 3), 'ReplS');
    end;

    [Test]
    procedure Clone_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Clone(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure Clone_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Clone(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure Clone_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('null | {"rf":1} | {} |  |  |  | ', C.Clone(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Clone_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1} | null | {} |  |  |  | ', C.Clone(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Clone_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Clone(2, 8), 'Read');
    end;

    [Test]
    procedure Clone_Fresh_Child()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.Clone(2, 9), 'Child');
    end;

    [Test]
    procedure Clone_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Clone(2, 10), 'ClrD');
    end;

    [Test]
    procedure Clone_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Clone(2, 11), 'ClrS');
    end;

    [Test]
    procedure Clone_Att_MutD()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b","x":1} | {"g":{"k":"b"}} | g |  |  | ', C.Clone(3, 1), 'MutD');
    end;

    [Test]
    procedure Clone_Att_ReplD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {"g":{"k":"b"}} | g |  |  | ', C.Clone(3, 2), 'ReplD');
    end;

    [Test]
    procedure Clone_Att_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {"g":{"k":"b"}} |  |  |  | ', C.Clone(3, 3), 'ReplS');
    end;

    [Test]
    procedure Clone_Att_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Clone(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure Clone_Att_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  |  |  | ', C.Clone(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure Clone_Att_ReplDMutS()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {"g":{"k":"b","x":1}} | g |  |  | ', C.Clone(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Clone_Att_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Clone(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Clone_Att_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g |  |  | ', C.Clone(3, 8), 'Read');
    end;

    [Test]
    procedure Clone_Att_Child()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b","x":1} | {"g":{"k":"b"}} | g |  | <none> | ', C.Clone(3, 9), 'Child');
    end;

    [Test]
    procedure Clone_Att_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Clone(3, 10), 'ClrD');
    end;

    [Test]
    procedure Clone_Att_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  |  |  | ', C.Clone(3, 11), 'ClrS');
    end;

    [Test]
    procedure AsRound_Init_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.AsRound(1, 1), 'MutD');
    end;

    [Test]
    procedure AsRound_Init_ReplD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {} |  |  |  | ', C.AsRound(1, 2), 'ReplD');
    end;

    [Test]
    procedure AsRound_Init_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {} |  |  |  | ', C.AsRound(1, 3), 'ReplS');
    end;

    [Test]
    procedure AsRound_Init_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.AsRound(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure AsRound_Init_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.AsRound(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure AsRound_Init_ReplDMutS()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {} |  |  |  | ', C.AsRound(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure AsRound_Init_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  |  | ', C.AsRound(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsRound_Init_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.AsRound(1, 8), 'Read');
    end;

    [Test]
    procedure AsRound_Init_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  | x | x', C.AsRound(1, 9), 'Child');
    end;

    [Test]
    procedure AsRound_Init_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.AsRound(1, 10), 'ClrD');
    end;

    [Test]
    procedure AsRound_Init_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.AsRound(1, 11), 'ClrS');
    end;

    [Test]
    procedure AsRound_Fresh_MutD()
    begin
        asserterror C.AsRound(2, 1);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'MutD');
    end;

    [Test]
    procedure AsRound_Fresh_ReplD()
    begin
        asserterror C.AsRound(2, 2);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ReplD');
    end;

    [Test]
    procedure AsRound_Fresh_ReplS()
    begin
        asserterror C.AsRound(2, 3);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ReplS');
    end;

    [Test]
    procedure AsRound_Fresh_ClrVarD()
    begin
        asserterror C.AsRound(2, 4);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ClrVarD');
    end;

    [Test]
    procedure AsRound_Fresh_ClrVarS()
    begin
        asserterror C.AsRound(2, 5);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ClrVarS');
    end;

    [Test]
    procedure AsRound_Fresh_ReplDMutS()
    begin
        asserterror C.AsRound(2, 6);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ReplDMutS');
    end;

    [Test]
    procedure AsRound_Fresh_ReplSMutD()
    begin
        asserterror C.AsRound(2, 7);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ReplSMutD');
    end;

    [Test]
    procedure AsRound_Fresh_Read()
    begin
        asserterror C.AsRound(2, 8);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'Read');
    end;

    [Test]
    procedure AsRound_Fresh_Child()
    begin
        asserterror C.AsRound(2, 9);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'Child');
    end;

    [Test]
    procedure AsRound_Fresh_ClrD()
    begin
        asserterror C.AsRound(2, 10);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ClrD');
    end;

    [Test]
    procedure AsRound_Fresh_ClrS()
    begin
        asserterror C.AsRound(2, 11);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ClrS');
    end;

    [Test]
    procedure AsRound_Att_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.AsRound(3, 1), 'MutD');
    end;

    [Test]
    procedure AsRound_Att_ReplD()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {"g":{"k":"b"}} | g |  |  | ', C.AsRound(3, 2), 'ReplD');
    end;

    [Test]
    procedure AsRound_Att_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.AsRound(3, 3), 'ReplS');
    end;

    [Test]
    procedure AsRound_Att_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.AsRound(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure AsRound_Att_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.AsRound(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure AsRound_Att_ReplDMutS()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {"g":{"k":"b","x":1}} | g |  |  | ', C.AsRound(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure AsRound_Att_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} |  | g |  | ', C.AsRound(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsRound_Att_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.AsRound(3, 8), 'Read');
    end;

    [Test]
    procedure AsRound_Att_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} |  | g | g.x | g.x', C.AsRound(3, 9), 'Child');
    end;

    [Test]
    procedure AsRound_Att_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.AsRound(3, 10), 'ClrD');
    end;

    [Test]
    procedure AsRound_Att_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.AsRound(3, 11), 'ClrS');
    end;

    [Test]
    procedure List_Init_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.List(1, 1), 'MutD');
    end;

    [Test]
    procedure List_Init_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.List(1, 2), 'ReplD');
    end;

    [Test]
    procedure List_Init_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.List(1, 3), 'ReplS');
    end;

    [Test]
    procedure List_Init_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.List(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure List_Init_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.List(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure List_Init_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.List(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure List_Init_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.List(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure List_Init_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.List(1, 8), 'Read');
    end;

    [Test]
    procedure List_Init_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.List(1, 9), 'Child');
    end;

    [Test]
    procedure List_Init_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.List(1, 10), 'ClrD');
    end;

    [Test]
    procedure List_Init_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.List(1, 11), 'ClrS');
    end;

    [Test]
    procedure List_Fresh_MutD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.List(2, 1), 'MutD');
    end;

    [Test]
    procedure List_Fresh_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.List(2, 2), 'ReplD');
    end;

    [Test]
    procedure List_Fresh_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.List(2, 3), 'ReplS');
    end;

    [Test]
    procedure List_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.List(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure List_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.List(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure List_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.List(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure List_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.List(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure List_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.List(2, 8), 'Read');
    end;

    [Test]
    procedure List_Fresh_Child()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.List(2, 9), 'Child');
    end;

    [Test]
    procedure List_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.List(2, 10), 'ClrD');
    end;

    [Test]
    procedure List_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.List(2, 11), 'ClrS');
    end;

    [Test]
    procedure List_Att_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.List(3, 1), 'MutD');
    end;

    [Test]
    procedure List_Att_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.List(3, 2), 'ReplD');
    end;

    [Test]
    procedure List_Att_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.List(3, 3), 'ReplS');
    end;

    [Test]
    procedure List_Att_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.List(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure List_Att_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.List(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure List_Att_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.List(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure List_Att_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.List(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure List_Att_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.List(3, 8), 'Read');
    end;

    [Test]
    procedure List_Att_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.List(3, 9), 'Child');
    end;

    [Test]
    procedure List_Att_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.List(3, 10), 'ClrD');
    end;

    [Test]
    procedure List_Att_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.List(3, 11), 'ClrS');
    end;

    [Test]
    procedure Dict_Init_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.Dict(1, 1), 'MutD');
    end;

    [Test]
    procedure Dict_Init_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Dict(1, 2), 'ReplD');
    end;

    [Test]
    procedure Dict_Init_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Dict(1, 3), 'ReplS');
    end;

    [Test]
    procedure Dict_Init_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Dict(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure Dict_Init_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Dict(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure Dict_Init_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Dict(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Dict_Init_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Dict(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Dict_Init_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.Dict(1, 8), 'Read');
    end;

    [Test]
    procedure Dict_Init_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.Dict(1, 9), 'Child');
    end;

    [Test]
    procedure Dict_Init_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Dict(1, 10), 'ClrD');
    end;

    [Test]
    procedure Dict_Init_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Dict(1, 11), 'ClrS');
    end;

    [Test]
    procedure Dict_Fresh_MutD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Dict(2, 1), 'MutD');
    end;

    [Test]
    procedure Dict_Fresh_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Dict(2, 2), 'ReplD');
    end;

    [Test]
    procedure Dict_Fresh_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Dict(2, 3), 'ReplS');
    end;

    [Test]
    procedure Dict_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Dict(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure Dict_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Dict(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure Dict_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Dict(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Dict_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Dict(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Dict_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Dict(2, 8), 'Read');
    end;

    [Test]
    procedure Dict_Fresh_Child()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.Dict(2, 9), 'Child');
    end;

    [Test]
    procedure Dict_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Dict(2, 10), 'ClrD');
    end;

    [Test]
    procedure Dict_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Dict(2, 11), 'ClrS');
    end;

    [Test]
    procedure Dict_Att_MutD()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.Dict(3, 1), 'MutD');
    end;

    [Test]
    procedure Dict_Att_ReplD()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Dict(3, 2), 'ReplD');
    end;

    [Test]
    procedure Dict_Att_ReplS()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Dict(3, 3), 'ReplS');
    end;

    [Test]
    procedure Dict_Att_ClrVarD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Dict(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure Dict_Att_ClrVarS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Dict(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure Dict_Att_ReplDMutS()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Dict(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Dict_Att_ReplSMutD()
    begin
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Dict(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Dict_Att_Read()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.Dict(3, 8), 'Read');
    end;

    [Test]
    procedure Dict_Att_Child()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.Dict(3, 9), 'Child');
    end;

    [Test]
    procedure Dict_Att_ClrD()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Dict(3, 10), 'ClrD');
    end;

    [Test]
    procedure Dict_Att_ClrS()
    begin
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Dict(3, 11), 'ClrS');
    end;

    [Test]
    procedure NeverCopied_Init_ClrElement()
    begin
        Assert.AreEqual('{"k":"b"} | {} | ', C.NeverCopied(1), 'ClrElement');
    end;

    [Test]
    procedure NeverCopied_Att_ClrElement()
    begin
        Assert.AreEqual('{"k":"b"} | {"g":{"k":"b"}} | g', C.NeverCopied(3), 'ClrElement');
    end;

}
