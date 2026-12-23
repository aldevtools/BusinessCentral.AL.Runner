codeunit 66808 "JQ JV Holder"
{
    var
        H: JsonValue;

    procedure SetH(X: JsonValue)
    begin
        H := X;
    end;

    procedure GetH(): JsonValue
    begin
        exit(H);
    end;

}

codeunit 66809 "JQ JV Cells"
{
    procedure Init(var X: JsonValue; Tag: Text)
    begin
        X.SetValue(Tag);
    end;

    procedure Mut(var X: JsonValue)
    begin
    end;

    procedure Repl(var X: JsonValue)
    begin
        X.SetValue('mod');
    end;

    procedure Child(var X: JsonValue; var Tok: JsonToken): Boolean
    begin
        exit(false);
    end;

    procedure Ret(var X: JsonValue): JsonValue
    begin
        exit(X);
    end;

    procedure Txt(var X: JsonValue): Text
    var
        S: Text;
    begin
        if not X.WriteTo(S) then
            exit('<wf>');
        exit(S);
    end;

    procedure Pre(PreNo: Integer; var X: JsonValue; var Root: JsonObject)
    begin
        if PreNo = 2 then
            exit;
        Init(X, 'b');
        if PreNo = 3 then
            Root.Add('g', X);
    end;

    procedure Ops(Op: Integer; var S: JsonValue; var D: JsonValue; var Root: JsonObject): Text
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

    procedure CalleeArr(Op: Integer; var Src: array[3] of JsonValue; A: array[3] of JsonValue; var Root: JsonObject): Text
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

    procedure CalleeOne(Op: Integer; var Src: JsonValue; A: JsonValue; var Root: JsonObject): Text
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
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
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
        G: array[3] of JsonValue;
        Root: JsonObject;
    begin
        Pre(PreNo, G[2], Root);
        exit(CalleeArr(Op, G, G, Root));
    end;

    procedure ByVal(PreNo: Integer; Op: Integer): Text
    var
        S: JsonValue;
        Root: JsonObject;
    begin
        Pre(PreNo, S, Root);
        exit(CalleeOne(Op, S, S, Root));
    end;

    procedure Assign(PreNo: Integer; Op: Integer): Text
    var
        S: JsonValue;
        D: JsonValue;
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
        G: array[3] of JsonValue;
        L: array[3] of JsonValue;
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
        S: JsonValue;
        D: JsonValue;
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
        S: JsonValue;
        D: JsonValue;
        H: Codeunit "JQ JV Holder";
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
        S: JsonValue;
        D: JsonValue;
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
        S: JsonValue;
        D: JsonValue;
        Root: JsonObject;
    begin
        Pre(PreNo, S, Root);
        D := S.Clone().AsValue();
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
        S: JsonValue;
        D: JsonValue;
        Root: JsonObject;
    begin
        Pre(PreNo, S, Root);
        D := S.AsToken().AsValue();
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
        S: JsonValue;
        D: JsonValue;
        Lst: List of [JsonValue];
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
        S: JsonValue;
        D: JsonValue;
        Dic: Dictionary of [Text, JsonValue];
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

codeunit 66810 "JQ JV Tests"
{
    Subtype = Test;

    var
        C: Codeunit "JQ JV Cells";
        Assert: Codeunit Assert;

    // Each value: source | copy | root | path of the source | path of the copy | path of the child | the same after the source was replaced

    [Test]
    procedure CopyArr_Init_Share()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.CopyArr(1, 1), 'MutD');
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.CopyArr(1, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.CopyArr(1, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.CopyArr(1, 8), 'Read');
    end;

    [Test]
    procedure CopyArr_Init_Replace()
    begin
        Assert.AreEqual('"b" | "mod" | {} |  |  |  | ', C.CopyArr(1, 2), 'ReplD');
        Assert.AreEqual('"mod" | "b" | {} |  |  |  | ', C.CopyArr(1, 3), 'ReplS');
        Assert.AreEqual('"b" | "mod" | {} |  |  |  | ', C.CopyArr(1, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "b" | {} |  |  |  | ', C.CopyArr(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure CopyArr_Init_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  | <none> | ', C.CopyArr(1, 9), 'Child');
    end;

    [Test]
    procedure CopyArr_Init_ClearElement()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.CopyArr(1, 10), 'ClrD');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.CopyArr(1, 11), 'ClrS');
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
        Assert.AreEqual('null | "mod" | {} |  |  |  | ', C.CopyArr(2, 2), 'ReplD');
        Assert.AreEqual('"mod" | null | {} |  |  |  | ', C.CopyArr(2, 3), 'ReplS');
        Assert.AreEqual('null | "mod" | {} |  |  |  | ', C.CopyArr(2, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | null | {} |  |  |  | ', C.CopyArr(2, 7), 'ReplSMutD');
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
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.CopyArr(3, 1), 'MutD');
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.CopyArr(3, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.CopyArr(3, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.CopyArr(3, 8), 'Read');
    end;

    [Test]
    procedure CopyArr_Att_Replace()
    begin
        Assert.AreEqual('"b" | "mod" | {"g":"b"} | g |  |  | ', C.CopyArr(3, 2), 'ReplD');
        Assert.AreEqual('"mod" | "b" | {"g":"b"} |  | g |  | ', C.CopyArr(3, 3), 'ReplS');
        Assert.AreEqual('"b" | "mod" | {"g":"b"} | g |  |  | ', C.CopyArr(3, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "b" | {"g":"b"} |  | g |  | ', C.CopyArr(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure CopyArr_Att_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g | <none> | ', C.CopyArr(3, 9), 'Child');
    end;

    [Test]
    procedure CopyArr_Att_ClearElement()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.CopyArr(3, 10), 'ClrD');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.CopyArr(3, 11), 'ClrS');
    end;

    [Test]
    procedure ByValArr_Init_Share()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.ByValArr(1, 1), 'MutD');
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.ByValArr(1, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.ByValArr(1, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.ByValArr(1, 8), 'Read');
    end;

    [Test]
    procedure ByValArr_Init_Replace()
    begin
        Assert.AreEqual('"b" | "mod" | {} |  |  |  | ', C.ByValArr(1, 2), 'ReplD');
        Assert.AreEqual('"mod" | "b" | {} |  |  |  | ', C.ByValArr(1, 3), 'ReplS');
        Assert.AreEqual('"b" | "mod" | {} |  |  |  | ', C.ByValArr(1, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "b" | {} |  |  |  | ', C.ByValArr(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByValArr_Init_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  | <none> | ', C.ByValArr(1, 9), 'Child');
    end;

    [Test]
    procedure ByValArr_Init_ClearElement()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.ByValArr(1, 10), 'ClrD');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.ByValArr(1, 11), 'ClrS');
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
        Assert.AreEqual('null | "mod" | {} |  |  |  | ', C.ByValArr(2, 2), 'ReplD');
        Assert.AreEqual('"mod" | null | {} |  |  |  | ', C.ByValArr(2, 3), 'ReplS');
        Assert.AreEqual('null | "mod" | {} |  |  |  | ', C.ByValArr(2, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | null | {} |  |  |  | ', C.ByValArr(2, 7), 'ReplSMutD');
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
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.ByValArr(3, 1), 'MutD');
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.ByValArr(3, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.ByValArr(3, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.ByValArr(3, 8), 'Read');
    end;

    [Test]
    procedure ByValArr_Att_Replace()
    begin
        Assert.AreEqual('"b" | "mod" | {"g":"b"} | g |  |  | ', C.ByValArr(3, 2), 'ReplD');
        Assert.AreEqual('"mod" | "b" | {"g":"b"} |  | g |  | ', C.ByValArr(3, 3), 'ReplS');
        Assert.AreEqual('"b" | "mod" | {"g":"b"} | g |  |  | ', C.ByValArr(3, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "b" | {"g":"b"} |  | g |  | ', C.ByValArr(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByValArr_Att_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g | <none> | ', C.ByValArr(3, 9), 'Child');
    end;

    [Test]
    procedure ByValArr_Att_ClearElement()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.ByValArr(3, 10), 'ClrD');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.ByValArr(3, 11), 'ClrS');
    end;

    [Test]
    procedure ByVal_Init_Share()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.ByVal(1, 1), 'MutD');
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.ByVal(1, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.ByVal(1, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.ByVal(1, 8), 'Read');
    end;

    [Test]
    procedure ByVal_Init_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.ByVal(1, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.ByVal(1, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.ByVal(1, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.ByVal(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByVal_Init_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  | <none> | ', C.ByVal(1, 9), 'Child');
    end;

    [Test]
    procedure ByVal_Init_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.ByVal(1, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.ByVal(1, 11), 'ClrS');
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
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.ByVal(2, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.ByVal(2, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.ByVal(2, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.ByVal(2, 7), 'ReplSMutD');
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
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.ByVal(3, 1), 'MutD');
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.ByVal(3, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.ByVal(3, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.ByVal(3, 8), 'Read');
    end;

    [Test]
    procedure ByVal_Att_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.ByVal(3, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.ByVal(3, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.ByVal(3, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.ByVal(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByVal_Att_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g | <none> | ', C.ByVal(3, 9), 'Child');
    end;

    [Test]
    procedure ByVal_Att_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.ByVal(3, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.ByVal(3, 11), 'ClrS');
    end;

    [Test]
    procedure Assign_Init_Share()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.Assign(1, 1), 'MutD');
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.Assign(1, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.Assign(1, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.Assign(1, 8), 'Read');
    end;

    [Test]
    procedure Assign_Init_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Assign(1, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Assign(1, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Assign(1, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Assign(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Assign_Init_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  | <none> | ', C.Assign(1, 9), 'Child');
    end;

    [Test]
    procedure Assign_Init_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.Assign(1, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.Assign(1, 11), 'ClrS');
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
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Assign(2, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Assign(2, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Assign(2, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Assign(2, 7), 'ReplSMutD');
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
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.Assign(3, 1), 'MutD');
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.Assign(3, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.Assign(3, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.Assign(3, 8), 'Read');
    end;

    [Test]
    procedure Assign_Att_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Assign(3, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Assign(3, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Assign(3, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Assign(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Assign_Att_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g | <none> | ', C.Assign(3, 9), 'Child');
    end;

    [Test]
    procedure Assign_Att_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.Assign(3, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.Assign(3, 11), 'ClrS');
    end;

    [Test]
    procedure AsgElem_Init_Share()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.AsgElem(1, 1), 'MutD');
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.AsgElem(1, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.AsgElem(1, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.AsgElem(1, 8), 'Read');
    end;

    [Test]
    procedure AsgElem_Init_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.AsgElem(1, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.AsgElem(1, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.AsgElem(1, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.AsgElem(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsgElem_Init_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  | <none> | ', C.AsgElem(1, 9), 'Child');
    end;

    [Test]
    procedure AsgElem_Init_ClearElement()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.AsgElem(1, 10), 'ClrD');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.AsgElem(1, 11), 'ClrS');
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
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.AsgElem(2, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.AsgElem(2, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.AsgElem(2, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.AsgElem(2, 7), 'ReplSMutD');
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
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.AsgElem(3, 1), 'MutD');
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.AsgElem(3, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.AsgElem(3, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.AsgElem(3, 8), 'Read');
    end;

    [Test]
    procedure AsgElem_Att_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.AsgElem(3, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.AsgElem(3, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.AsgElem(3, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.AsgElem(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsgElem_Att_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g | <none> | ', C.AsgElem(3, 9), 'Child');
    end;

    [Test]
    procedure AsgElem_Att_ClearElement()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.AsgElem(3, 10), 'ClrD');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.AsgElem(3, 11), 'ClrS');
    end;

    [Test]
    procedure Return_Init_Share()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.Return(1, 1), 'MutD');
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.Return(1, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.Return(1, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.Return(1, 8), 'Read');
    end;

    [Test]
    procedure Return_Init_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Return(1, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Return(1, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Return(1, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Return(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Return_Init_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  | <none> | ', C.Return(1, 9), 'Child');
    end;

    [Test]
    procedure Return_Init_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.Return(1, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.Return(1, 11), 'ClrS');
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
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Return(2, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Return(2, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Return(2, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Return(2, 7), 'ReplSMutD');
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
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.Return(3, 1), 'MutD');
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.Return(3, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.Return(3, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.Return(3, 8), 'Read');
    end;

    [Test]
    procedure Return_Att_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Return(3, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Return(3, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Return(3, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Return(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Return_Att_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g | <none> | ', C.Return(3, 9), 'Child');
    end;

    [Test]
    procedure Return_Att_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.Return(3, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.Return(3, 11), 'ClrS');
    end;

    [Test]
    procedure Holder_Init_Share()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.Holder(1, 1), 'MutD');
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.Holder(1, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.Holder(1, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.Holder(1, 8), 'Read');
    end;

    [Test]
    procedure Holder_Init_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Holder(1, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Holder(1, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Holder(1, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Holder(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Holder_Init_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  | <none> | ', C.Holder(1, 9), 'Child');
    end;

    [Test]
    procedure Holder_Init_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.Holder(1, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.Holder(1, 11), 'ClrS');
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
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Holder(2, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Holder(2, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Holder(2, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Holder(2, 7), 'ReplSMutD');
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
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.Holder(3, 1), 'MutD');
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.Holder(3, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.Holder(3, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.Holder(3, 8), 'Read');
    end;

    [Test]
    procedure Holder_Att_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Holder(3, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Holder(3, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Holder(3, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Holder(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Holder_Att_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g | <none> | ', C.Holder(3, 9), 'Child');
    end;

    [Test]
    procedure Holder_Att_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.Holder(3, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.Holder(3, 11), 'ClrS');
    end;

    [Test]
    procedure Variant_Init_Share()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.Variant(1, 1), 'MutD');
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.Variant(1, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.Variant(1, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.Variant(1, 8), 'Read');
    end;

    [Test]
    procedure Variant_Init_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Variant(1, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Variant(1, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Variant(1, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Variant(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Variant_Init_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  | <none> | ', C.Variant(1, 9), 'Child');
    end;

    [Test]
    procedure Variant_Init_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.Variant(1, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.Variant(1, 11), 'ClrS');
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
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Variant(2, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Variant(2, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Variant(2, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Variant(2, 7), 'ReplSMutD');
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
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.Variant(3, 1), 'MutD');
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.Variant(3, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.Variant(3, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.Variant(3, 8), 'Read');
    end;

    [Test]
    procedure Variant_Att_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Variant(3, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Variant(3, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Variant(3, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Variant(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Variant_Att_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g | <none> | ', C.Variant(3, 9), 'Child');
    end;

    [Test]
    procedure Variant_Att_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.Variant(3, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.Variant(3, 11), 'ClrS');
    end;

    [Test]
    procedure Clone_Init_Share()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.Clone(1, 1), 'MutD');
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.Clone(1, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.Clone(1, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.Clone(1, 8), 'Read');
    end;

    [Test]
    procedure Clone_Init_Replace()
    begin
        Assert.AreEqual('"b" | "mod" | {} |  |  |  | ', C.Clone(1, 2), 'ReplD');
        Assert.AreEqual('"mod" | "b" | {} |  |  |  | ', C.Clone(1, 3), 'ReplS');
        Assert.AreEqual('"b" | "mod" | {} |  |  |  | ', C.Clone(1, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "b" | {} |  |  |  | ', C.Clone(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Clone_Init_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  | <none> | ', C.Clone(1, 9), 'Child');
    end;

    [Test]
    procedure Clone_Init_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.Clone(1, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.Clone(1, 11), 'ClrS');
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
        Assert.AreEqual('null | "mod" | {} |  |  |  | ', C.Clone(2, 2), 'ReplD');
        Assert.AreEqual('"mod" | null | {} |  |  |  | ', C.Clone(2, 3), 'ReplS');
        Assert.AreEqual('null | "mod" | {} |  |  |  | ', C.Clone(2, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | null | {} |  |  |  | ', C.Clone(2, 7), 'ReplSMutD');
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
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g |  |  | ', C.Clone(3, 1), 'MutD');
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.Clone(3, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  |  |  | ', C.Clone(3, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g |  |  | ', C.Clone(3, 8), 'Read');
    end;

    [Test]
    procedure Clone_Att_Replace()
    begin
        Assert.AreEqual('"b" | "mod" | {"g":"b"} | g |  |  | ', C.Clone(3, 2), 'ReplD');
        Assert.AreEqual('"mod" | "b" | {"g":"b"} |  |  |  | ', C.Clone(3, 3), 'ReplS');
        Assert.AreEqual('"b" | "mod" | {"g":"b"} | g |  |  | ', C.Clone(3, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "b" | {"g":"b"} |  |  |  | ', C.Clone(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Clone_Att_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g |  | <none> | ', C.Clone(3, 9), 'Child');
    end;

    [Test]
    procedure Clone_Att_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.Clone(3, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  |  |  | ', C.Clone(3, 11), 'ClrS');
    end;

    [Test]
    procedure AsRound_Init_Share()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.AsRound(1, 1), 'MutD');
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.AsRound(1, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.AsRound(1, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.AsRound(1, 8), 'Read');
    end;

    [Test]
    procedure AsRound_Init_Replace()
    begin
        Assert.AreEqual('"b" | "mod" | {} |  |  |  | ', C.AsRound(1, 2), 'ReplD');
        Assert.AreEqual('"mod" | "b" | {} |  |  |  | ', C.AsRound(1, 3), 'ReplS');
        Assert.AreEqual('"b" | "mod" | {} |  |  |  | ', C.AsRound(1, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "b" | {} |  |  |  | ', C.AsRound(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsRound_Init_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  | <none> | ', C.AsRound(1, 9), 'Child');
    end;

    [Test]
    procedure AsRound_Init_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.AsRound(1, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.AsRound(1, 11), 'ClrS');
    end;

    [Test]
    procedure AsRound_Fresh_Share()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsRound(2, 1), 'MutD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsRound(2, 4), 'ClrVarD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsRound(2, 5), 'ClrVarS');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsRound(2, 8), 'Read');
    end;

    [Test]
    procedure AsRound_Fresh_Replace()
    begin
        Assert.AreEqual('null | "mod" | {} |  |  |  | ', C.AsRound(2, 2), 'ReplD');
        Assert.AreEqual('"mod" | null | {} |  |  |  | ', C.AsRound(2, 3), 'ReplS');
        Assert.AreEqual('null | "mod" | {} |  |  |  | ', C.AsRound(2, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | null | {} |  |  |  | ', C.AsRound(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsRound_Fresh_ChildPath()
    begin
        Assert.AreEqual('null | null | {} |  |  | <none> | ', C.AsRound(2, 9), 'Child');
    end;

    [Test]
    procedure AsRound_Fresh_ClearElement()
    begin
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsRound(2, 10), 'ClrD');
        Assert.AreEqual('null | null | {} |  |  |  | ', C.AsRound(2, 11), 'ClrS');
    end;

    [Test]
    procedure AsRound_Att_Share()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.AsRound(3, 1), 'MutD');
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.AsRound(3, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.AsRound(3, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.AsRound(3, 8), 'Read');
    end;

    [Test]
    procedure AsRound_Att_Replace()
    begin
        Assert.AreEqual('"b" | "mod" | {"g":"b"} | g |  |  | ', C.AsRound(3, 2), 'ReplD');
        Assert.AreEqual('"mod" | "b" | {"g":"b"} |  | g |  | ', C.AsRound(3, 3), 'ReplS');
        Assert.AreEqual('"b" | "mod" | {"g":"b"} | g |  |  | ', C.AsRound(3, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "b" | {"g":"b"} |  | g |  | ', C.AsRound(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsRound_Att_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g | <none> | ', C.AsRound(3, 9), 'Child');
    end;

    [Test]
    procedure AsRound_Att_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.AsRound(3, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.AsRound(3, 11), 'ClrS');
    end;

    [Test]
    procedure List_Init_Share()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.List(1, 1), 'MutD');
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.List(1, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.List(1, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.List(1, 8), 'Read');
    end;

    [Test]
    procedure List_Init_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.List(1, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.List(1, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.List(1, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.List(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure List_Init_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  | <none> | ', C.List(1, 9), 'Child');
    end;

    [Test]
    procedure List_Init_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.List(1, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.List(1, 11), 'ClrS');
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
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.List(2, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.List(2, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.List(2, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.List(2, 7), 'ReplSMutD');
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
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.List(3, 1), 'MutD');
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.List(3, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.List(3, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.List(3, 8), 'Read');
    end;

    [Test]
    procedure List_Att_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.List(3, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.List(3, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.List(3, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.List(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure List_Att_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g | <none> | ', C.List(3, 9), 'Child');
    end;

    [Test]
    procedure List_Att_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.List(3, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.List(3, 11), 'ClrS');
    end;

    [Test]
    procedure Dict_Init_Share()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.Dict(1, 1), 'MutD');
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.Dict(1, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.Dict(1, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {} |  |  |  | ', C.Dict(1, 8), 'Read');
    end;

    [Test]
    procedure Dict_Init_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Dict(1, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Dict(1, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Dict(1, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Dict(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Dict_Init_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {} |  |  | <none> | ', C.Dict(1, 9), 'Child');
    end;

    [Test]
    procedure Dict_Init_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {} |  |  |  | ', C.Dict(1, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {} |  |  |  | ', C.Dict(1, 11), 'ClrS');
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
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Dict(2, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Dict(2, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Dict(2, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {} |  |  |  | ', C.Dict(2, 7), 'ReplSMutD');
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
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.Dict(3, 1), 'MutD');
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.Dict(3, 4), 'ClrVarD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.Dict(3, 5), 'ClrVarS');
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g |  | ', C.Dict(3, 8), 'Read');
    end;

    [Test]
    procedure Dict_Att_Replace()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Dict(3, 2), 'ReplD');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Dict(3, 3), 'ReplS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Dict(3, 6), 'ReplDMutS');
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  |  |  | ', C.Dict(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Dict_Att_ChildPath()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g | <none> | ', C.Dict(3, 9), 'Child');
    end;

    [Test]
    procedure Dict_Att_ClearElement()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g |  |  | ', C.Dict(3, 10), 'ClrD');
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g |  | ', C.Dict(3, 11), 'ClrS');
    end;

}
