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

    [Test]
    procedure CopyArr_Init_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.CopyArr(1, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.CopyArr(1, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.CopyArr(1, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.CopyArr(1, 8), 'Read');
    end;

    [Test]
    procedure CopyArr_Init_Replace()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {} |  |  |  | ', C.CopyArr(1, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {} |  |  |  | ', C.CopyArr(1, 3), 'ReplS');
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {} |  |  |  | ', C.CopyArr(1, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  |  | ', C.CopyArr(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure CopyArr_Init_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  | x | x', C.CopyArr(1, 9), 'Child');
    end;

    [Test]
    procedure CopyArr_Init_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.CopyArr(1, 10), 'ClrD');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.CopyArr(1, 11), 'ClrS');
    end;

    [Test]
    procedure CopyArr_Fresh_Share()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.CopyArr(2, 1), 'MutD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.CopyArr(2, 4), 'ClrVarD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.CopyArr(2, 5), 'ClrVarS');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.CopyArr(2, 8), 'Read');
    end;

    [Test]
    procedure CopyArr_Fresh_Replace()
    begin
        Assert.AreEqual('null | {"rf":1} | {} |  |  |  | ', C.CopyArr(2, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | null | {} |  |  |  | ', C.CopyArr(2, 3), 'ReplS');
        Assert.AreEqual('null | {"rf":1} | {} |  |  |  | ', C.CopyArr(2, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1} | null | {} |  |  |  | ', C.CopyArr(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure CopyArr_Fresh_ChildPath()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.CopyArr(2, 9), 'Child');
    end;

    [Test]
    procedure CopyArr_Fresh_ClearElement()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.CopyArr(2, 10), 'ClrD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.CopyArr(2, 11), 'ClrS');
    end;

    [Test]
    procedure CopyArr_Att_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.CopyArr(3, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.CopyArr(3, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.CopyArr(3, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.CopyArr(3, 8), 'Read');
    end;

    [Test]
    procedure CopyArr_Att_Replace()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {"g":{"k":"b"}} | g |  |  | ', C.CopyArr(3, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.CopyArr(3, 3), 'ReplS');
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {"g":{"k":"b","x":1}} | g |  |  | ', C.CopyArr(3, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} |  | g |  | ', C.CopyArr(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure CopyArr_Att_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} |  | g | g.x | g.x', C.CopyArr(3, 9), 'Child');
    end;

    [Test]
    procedure CopyArr_Att_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.CopyArr(3, 10), 'ClrD');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.CopyArr(3, 11), 'ClrS');
    end;

    [Test]
    procedure ByValArr_Init_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.ByValArr(1, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.ByValArr(1, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.ByValArr(1, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.ByValArr(1, 8), 'Read');
    end;

    [Test]
    procedure ByValArr_Init_Replace()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {} |  |  |  | ', C.ByValArr(1, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {} |  |  |  | ', C.ByValArr(1, 3), 'ReplS');
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {} |  |  |  | ', C.ByValArr(1, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  |  | ', C.ByValArr(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByValArr_Init_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  | x | x', C.ByValArr(1, 9), 'Child');
    end;

    [Test]
    procedure ByValArr_Init_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.ByValArr(1, 10), 'ClrD');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.ByValArr(1, 11), 'ClrS');
    end;

    [Test]
    procedure ByValArr_Fresh_Share()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByValArr(2, 1), 'MutD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByValArr(2, 4), 'ClrVarD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByValArr(2, 5), 'ClrVarS');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByValArr(2, 8), 'Read');
    end;

    [Test]
    procedure ByValArr_Fresh_Replace()
    begin
        Assert.AreEqual('null | {"rf":1} | {} |  |  |  | ', C.ByValArr(2, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | null | {} |  |  |  | ', C.ByValArr(2, 3), 'ReplS');
        Assert.AreEqual('null | {"rf":1} | {} |  |  |  | ', C.ByValArr(2, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1} | null | {} |  |  |  | ', C.ByValArr(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByValArr_Fresh_ChildPath()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.ByValArr(2, 9), 'Child');
    end;

    [Test]
    procedure ByValArr_Fresh_ClearElement()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByValArr(2, 10), 'ClrD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByValArr(2, 11), 'ClrS');
    end;

    [Test]
    procedure ByValArr_Att_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.ByValArr(3, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.ByValArr(3, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.ByValArr(3, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.ByValArr(3, 8), 'Read');
    end;

    [Test]
    procedure ByValArr_Att_Replace()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {"g":{"k":"b"}} | g |  |  | ', C.ByValArr(3, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.ByValArr(3, 3), 'ReplS');
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {"g":{"k":"b","x":1}} | g |  |  | ', C.ByValArr(3, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} |  | g |  | ', C.ByValArr(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByValArr_Att_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} |  | g | g.x | g.x', C.ByValArr(3, 9), 'Child');
    end;

    [Test]
    procedure ByValArr_Att_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.ByValArr(3, 10), 'ClrD');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.ByValArr(3, 11), 'ClrS');
    end;

    [Test]
    procedure ByVal_Init_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.ByVal(1, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.ByVal(1, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.ByVal(1, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.ByVal(1, 8), 'Read');
    end;

    [Test]
    procedure ByVal_Init_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.ByVal(1, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.ByVal(1, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.ByVal(1, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.ByVal(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByVal_Init_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.ByVal(1, 9), 'Child');
    end;

    [Test]
    procedure ByVal_Init_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.ByVal(1, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.ByVal(1, 11), 'ClrS');
    end;

    [Test]
    procedure ByVal_Fresh_Share()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByVal(2, 1), 'MutD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByVal(2, 4), 'ClrVarD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByVal(2, 5), 'ClrVarS');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByVal(2, 8), 'Read');
    end;

    [Test]
    procedure ByVal_Fresh_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.ByVal(2, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.ByVal(2, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.ByVal(2, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.ByVal(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByVal_Fresh_ChildPath()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.ByVal(2, 9), 'Child');
    end;

    [Test]
    procedure ByVal_Fresh_ClearElement()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByVal(2, 10), 'ClrD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.ByVal(2, 11), 'ClrS');
    end;

    [Test]
    procedure ByVal_Att_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.ByVal(3, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.ByVal(3, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.ByVal(3, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.ByVal(3, 8), 'Read');
    end;

    [Test]
    procedure ByVal_Att_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.ByVal(3, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.ByVal(3, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.ByVal(3, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.ByVal(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByVal_Att_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.ByVal(3, 9), 'Child');
    end;

    [Test]
    procedure ByVal_Att_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.ByVal(3, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.ByVal(3, 11), 'ClrS');
    end;

    [Test]
    procedure Assign_Init_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.Assign(1, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Assign(1, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Assign(1, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.Assign(1, 8), 'Read');
    end;

    [Test]
    procedure Assign_Init_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Assign(1, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Assign(1, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Assign(1, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Assign(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Assign_Init_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.Assign(1, 9), 'Child');
    end;

    [Test]
    procedure Assign_Init_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Assign(1, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Assign(1, 11), 'ClrS');
    end;

    [Test]
    procedure Assign_Fresh_Share()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Assign(2, 1), 'MutD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Assign(2, 4), 'ClrVarD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Assign(2, 5), 'ClrVarS');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Assign(2, 8), 'Read');
    end;

    [Test]
    procedure Assign_Fresh_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Assign(2, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Assign(2, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Assign(2, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Assign(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Assign_Fresh_ChildPath()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.Assign(2, 9), 'Child');
    end;

    [Test]
    procedure Assign_Fresh_ClearElement()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Assign(2, 10), 'ClrD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Assign(2, 11), 'ClrS');
    end;

    [Test]
    procedure Assign_Att_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.Assign(3, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Assign(3, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Assign(3, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.Assign(3, 8), 'Read');
    end;

    [Test]
    procedure Assign_Att_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Assign(3, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Assign(3, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Assign(3, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Assign(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Assign_Att_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.Assign(3, 9), 'Child');
    end;

    [Test]
    procedure Assign_Att_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Assign(3, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Assign(3, 11), 'ClrS');
    end;

    [Test]
    procedure AsgElem_Init_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.AsgElem(1, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.AsgElem(1, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.AsgElem(1, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.AsgElem(1, 8), 'Read');
    end;

    [Test]
    procedure AsgElem_Init_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.AsgElem(1, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.AsgElem(1, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.AsgElem(1, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.AsgElem(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsgElem_Init_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.AsgElem(1, 9), 'Child');
    end;

    [Test]
    procedure AsgElem_Init_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.AsgElem(1, 10), 'ClrD');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.AsgElem(1, 11), 'ClrS');
    end;

    [Test]
    procedure AsgElem_Fresh_Share()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsgElem(2, 1), 'MutD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsgElem(2, 4), 'ClrVarD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsgElem(2, 5), 'ClrVarS');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsgElem(2, 8), 'Read');
    end;

    [Test]
    procedure AsgElem_Fresh_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.AsgElem(2, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.AsgElem(2, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.AsgElem(2, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.AsgElem(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsgElem_Fresh_ChildPath()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.AsgElem(2, 9), 'Child');
    end;

    [Test]
    procedure AsgElem_Fresh_ClearElement()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsgElem(2, 10), 'ClrD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsgElem(2, 11), 'ClrS');
    end;

    [Test]
    procedure AsgElem_Att_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.AsgElem(3, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.AsgElem(3, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.AsgElem(3, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.AsgElem(3, 8), 'Read');
    end;

    [Test]
    procedure AsgElem_Att_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.AsgElem(3, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.AsgElem(3, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.AsgElem(3, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.AsgElem(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsgElem_Att_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.AsgElem(3, 9), 'Child');
    end;

    [Test]
    procedure AsgElem_Att_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.AsgElem(3, 10), 'ClrD');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.AsgElem(3, 11), 'ClrS');
    end;

    [Test]
    procedure Return_Init_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.Return(1, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Return(1, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Return(1, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.Return(1, 8), 'Read');
    end;

    [Test]
    procedure Return_Init_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Return(1, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Return(1, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Return(1, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Return(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Return_Init_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.Return(1, 9), 'Child');
    end;

    [Test]
    procedure Return_Init_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Return(1, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Return(1, 11), 'ClrS');
    end;

    [Test]
    procedure Return_Fresh_Share()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Return(2, 1), 'MutD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Return(2, 4), 'ClrVarD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Return(2, 5), 'ClrVarS');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Return(2, 8), 'Read');
    end;

    [Test]
    procedure Return_Fresh_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Return(2, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Return(2, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Return(2, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Return(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Return_Fresh_ChildPath()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.Return(2, 9), 'Child');
    end;

    [Test]
    procedure Return_Fresh_ClearElement()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Return(2, 10), 'ClrD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Return(2, 11), 'ClrS');
    end;

    [Test]
    procedure Return_Att_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.Return(3, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Return(3, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Return(3, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.Return(3, 8), 'Read');
    end;

    [Test]
    procedure Return_Att_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Return(3, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Return(3, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Return(3, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Return(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Return_Att_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.Return(3, 9), 'Child');
    end;

    [Test]
    procedure Return_Att_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Return(3, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Return(3, 11), 'ClrS');
    end;

    [Test]
    procedure Holder_Init_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.Holder(1, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Holder(1, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Holder(1, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.Holder(1, 8), 'Read');
    end;

    [Test]
    procedure Holder_Init_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Holder(1, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Holder(1, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Holder(1, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Holder(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Holder_Init_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.Holder(1, 9), 'Child');
    end;

    [Test]
    procedure Holder_Init_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Holder(1, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Holder(1, 11), 'ClrS');
    end;

    [Test]
    procedure Holder_Fresh_Share()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Holder(2, 1), 'MutD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Holder(2, 4), 'ClrVarD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Holder(2, 5), 'ClrVarS');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Holder(2, 8), 'Read');
    end;

    [Test]
    procedure Holder_Fresh_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Holder(2, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Holder(2, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Holder(2, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Holder(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Holder_Fresh_ChildPath()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.Holder(2, 9), 'Child');
    end;

    [Test]
    procedure Holder_Fresh_ClearElement()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Holder(2, 10), 'ClrD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Holder(2, 11), 'ClrS');
    end;

    [Test]
    procedure Holder_Att_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.Holder(3, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Holder(3, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Holder(3, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.Holder(3, 8), 'Read');
    end;

    [Test]
    procedure Holder_Att_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Holder(3, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Holder(3, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Holder(3, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Holder(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Holder_Att_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.Holder(3, 9), 'Child');
    end;

    [Test]
    procedure Holder_Att_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Holder(3, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Holder(3, 11), 'ClrS');
    end;

    [Test]
    procedure Variant_Init_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.Variant(1, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Variant(1, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Variant(1, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.Variant(1, 8), 'Read');
    end;

    [Test]
    procedure Variant_Init_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Variant(1, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Variant(1, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Variant(1, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Variant(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Variant_Init_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.Variant(1, 9), 'Child');
    end;

    [Test]
    procedure Variant_Init_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Variant(1, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Variant(1, 11), 'ClrS');
    end;

    [Test]
    procedure Variant_Fresh_Share()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Variant(2, 1), 'MutD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Variant(2, 4), 'ClrVarD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Variant(2, 5), 'ClrVarS');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Variant(2, 8), 'Read');
    end;

    [Test]
    procedure Variant_Fresh_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Variant(2, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Variant(2, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Variant(2, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Variant(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Variant_Fresh_ChildPath()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.Variant(2, 9), 'Child');
    end;

    [Test]
    procedure Variant_Fresh_ClearElement()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Variant(2, 10), 'ClrD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Variant(2, 11), 'ClrS');
    end;

    [Test]
    procedure Variant_Att_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.Variant(3, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Variant(3, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Variant(3, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.Variant(3, 8), 'Read');
    end;

    [Test]
    procedure Variant_Att_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Variant(3, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Variant(3, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Variant(3, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Variant(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Variant_Att_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.Variant(3, 9), 'Child');
    end;

    [Test]
    procedure Variant_Att_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Variant(3, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Variant(3, 11), 'ClrS');
    end;

    [Test]
    procedure Clone_Init_Share()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b","x":1} | {} |  |  |  | ', C.Clone(1, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Clone(1, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Clone(1, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.Clone(1, 8), 'Read');
    end;

    [Test]
    procedure Clone_Init_Replace()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {} |  |  |  | ', C.Clone(1, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {} |  |  |  | ', C.Clone(1, 3), 'ReplS');
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {} |  |  |  | ', C.Clone(1, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  |  | ', C.Clone(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Clone_Init_ChildPath()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b","x":1} | {} |  |  | <none> | ', C.Clone(1, 9), 'Child');
    end;

    [Test]
    procedure Clone_Init_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Clone(1, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Clone(1, 11), 'ClrS');
    end;

    [Test]
    procedure Clone_Fresh_Share()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Clone(2, 1), 'MutD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Clone(2, 4), 'ClrVarD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Clone(2, 5), 'ClrVarS');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Clone(2, 8), 'Read');
    end;

    [Test]
    procedure Clone_Fresh_Replace()
    begin
        Assert.AreEqual('null | {"rf":1} | {} |  |  |  | ', C.Clone(2, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | null | {} |  |  |  | ', C.Clone(2, 3), 'ReplS');
        Assert.AreEqual('null | {"rf":1} | {} |  |  |  | ', C.Clone(2, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1} | null | {} |  |  |  | ', C.Clone(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Clone_Fresh_ChildPath()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.Clone(2, 9), 'Child');
    end;

    [Test]
    procedure Clone_Fresh_ClearElement()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Clone(2, 10), 'ClrD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Clone(2, 11), 'ClrS');
    end;

    [Test]
    procedure Clone_Att_Share()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b","x":1} | {"g":{"k":"b"}} | g |  |  | ', C.Clone(3, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Clone(3, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  |  |  | ', C.Clone(3, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g |  |  | ', C.Clone(3, 8), 'Read');
    end;

    [Test]
    procedure Clone_Att_Replace()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {"g":{"k":"b"}} | g |  |  | ', C.Clone(3, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {"g":{"k":"b"}} |  |  |  | ', C.Clone(3, 3), 'ReplS');
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {"g":{"k":"b","x":1}} | g |  |  | ', C.Clone(3, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Clone(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Clone_Att_ChildPath()
    begin
        Assert.AreEqual('{"k":"b"} | {"k":"b","x":1} | {"g":{"k":"b"}} | g |  | <none> | ', C.Clone(3, 9), 'Child');
    end;

    [Test]
    procedure Clone_Att_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Clone(3, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  |  |  | ', C.Clone(3, 11), 'ClrS');
    end;

    [Test]
    procedure AsRound_Init_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.AsRound(1, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.AsRound(1, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.AsRound(1, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.AsRound(1, 8), 'Read');
    end;

    [Test]
    procedure AsRound_Init_Replace()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {} |  |  |  | ', C.AsRound(1, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {} |  |  |  | ', C.AsRound(1, 3), 'ReplS');
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {} |  |  |  | ', C.AsRound(1, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  |  | ', C.AsRound(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsRound_Init_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {} |  |  | x | x', C.AsRound(1, 9), 'Child');
    end;

    [Test]
    procedure AsRound_Init_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.AsRound(1, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.AsRound(1, 11), 'ClrS');
    end;

    [Test]
    procedure AsRound_Fresh_Share()
    begin
        asserterror C.AsRound(2, 1);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'MutD');
        asserterror C.AsRound(2, 4);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ClrVarD');
        asserterror C.AsRound(2, 5);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ClrVarS');
        asserterror C.AsRound(2, 8);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'Read');
    end;

    [Test]
    procedure AsRound_Fresh_Replace()
    begin
        asserterror C.AsRound(2, 2);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ReplD');
        asserterror C.AsRound(2, 3);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ReplS');
        asserterror C.AsRound(2, 6);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ReplDMutS');
        asserterror C.AsRound(2, 7);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ReplSMutD');
    end;

    [Test]
    procedure AsRound_Fresh_ChildPath()
    begin
        asserterror C.AsRound(2, 9);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'Child');
    end;

    [Test]
    procedure AsRound_Fresh_ClearElement()
    begin
        asserterror C.AsRound(2, 10);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ClrD');
        asserterror C.AsRound(2, 11);
        Assert.AreEqual('Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonToken to Microsoft.Dynamics.Nav.Runtime.NavJsonObject.', GetLastErrorText(), 'ClrS');
    end;

    [Test]
    procedure AsRound_Att_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.AsRound(3, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.AsRound(3, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.AsRound(3, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.AsRound(3, 8), 'Read');
    end;

    [Test]
    procedure AsRound_Att_Replace()
    begin
        Assert.AreEqual('{"k":"b"} | {"rf":1} | {"g":{"k":"b"}} | g |  |  | ', C.AsRound(3, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.AsRound(3, 3), 'ReplS');
        Assert.AreEqual('{"k":"b","x":1} | {"rf":1} | {"g":{"k":"b","x":1}} | g |  |  | ', C.AsRound(3, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} |  | g |  | ', C.AsRound(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsRound_Att_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} |  | g | g.x | g.x', C.AsRound(3, 9), 'Child');
    end;

    [Test]
    procedure AsRound_Att_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.AsRound(3, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.AsRound(3, 11), 'ClrS');
    end;

    [Test]
    procedure List_Init_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.List(1, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.List(1, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.List(1, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.List(1, 8), 'Read');
    end;

    [Test]
    procedure List_Init_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.List(1, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.List(1, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.List(1, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.List(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure List_Init_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.List(1, 9), 'Child');
    end;

    [Test]
    procedure List_Init_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.List(1, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.List(1, 11), 'ClrS');
    end;

    [Test]
    procedure List_Fresh_Share()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.List(2, 1), 'MutD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.List(2, 4), 'ClrVarD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.List(2, 5), 'ClrVarS');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.List(2, 8), 'Read');
    end;

    [Test]
    procedure List_Fresh_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.List(2, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.List(2, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.List(2, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.List(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure List_Fresh_ChildPath()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.List(2, 9), 'Child');
    end;

    [Test]
    procedure List_Fresh_ClearElement()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.List(2, 10), 'ClrD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.List(2, 11), 'ClrS');
    end;

    [Test]
    procedure List_Att_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.List(3, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.List(3, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.List(3, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.List(3, 8), 'Read');
    end;

    [Test]
    procedure List_Att_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.List(3, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.List(3, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.List(3, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.List(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure List_Att_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.List(3, 9), 'Child');
    end;

    [Test]
    procedure List_Att_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.List(3, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.List(3, 11), 'ClrS');
    end;

    [Test]
    procedure Dict_Init_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {} |  |  |  | ', C.Dict(1, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Dict(1, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Dict(1, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {} |  |  |  | ', C.Dict(1, 8), 'Read');
    end;

    [Test]
    procedure Dict_Init_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Dict(1, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Dict(1, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Dict(1, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Dict(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Dict_Init_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  | x | x', C.Dict(1, 9), 'Child');
    end;

    [Test]
    procedure Dict_Init_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {} |  |  |  | ', C.Dict(1, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {} |  |  |  | ', C.Dict(1, 11), 'ClrS');
    end;

    [Test]
    procedure Dict_Fresh_Share()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Dict(2, 1), 'MutD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Dict(2, 4), 'ClrVarD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Dict(2, 5), 'ClrVarS');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Dict(2, 8), 'Read');
    end;

    [Test]
    procedure Dict_Fresh_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Dict(2, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {} |  |  |  | ', C.Dict(2, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Dict(2, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {} |  |  |  | ', C.Dict(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Dict_Fresh_ChildPath()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.Dict(2, 9), 'Child');
    end;

    [Test]
    procedure Dict_Fresh_ClearElement()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Dict(2, 10), 'ClrD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.Dict(2, 11), 'ClrS');
    end;

    [Test]
    procedure Dict_Att_Share()
    begin
        Assert.AreEqual('{"k":"b","x":1} | {"k":"b","x":1} | {"g":{"k":"b","x":1}} | g | g |  | ', C.Dict(3, 1), 'MutD');
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Dict(3, 4), 'ClrVarD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Dict(3, 5), 'ClrVarS');
        Assert.AreEqual('{"k":"b"} | {"k":"b"} | {"g":{"k":"b"}} | g | g |  | ', C.Dict(3, 8), 'Read');
    end;

    [Test]
    procedure Dict_Att_Replace()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Dict(3, 2), 'ReplD');
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b"}} |  |  |  | ', C.Dict(3, 3), 'ReplS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Dict(3, 6), 'ReplDMutS');
        Assert.AreEqual('{"rf":1,"x":1} | {"rf":1,"x":1} | {"g":{"k":"b"}} |  |  |  | ', C.Dict(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Dict_Att_ChildPath()
    begin
        Assert.AreEqual('{"rf":1} | {"rf":1} | {"g":{"k":"b","x":1}} |  |  | g.x | g.x', C.Dict(3, 9), 'Child');
    end;

    [Test]
    procedure Dict_Att_ClearElement()
    begin
        Assert.AreEqual('{"k":"b"} | null | {"g":{"k":"b"}} | g |  |  | ', C.Dict(3, 10), 'ClrD');
        Assert.AreEqual('null | {"k":"b"} | {"g":{"k":"b"}} |  | g |  | ', C.Dict(3, 11), 'ClrS');
    end;

}
