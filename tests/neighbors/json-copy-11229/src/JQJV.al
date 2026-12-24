// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/jsonvalue/jsonvalue-data-type
// Scope: in-scope (Cloud-compatible)
// Fixtures used: none
//
// JsonValue: which variables share a value after CopyArray, an array passed by value, `:=`, a parameter, a return
// value, a codeunit global, a Variant, a List, a Dictionary, Clone and AsToken (runner issue 11229).
// Clear of an array element leaves it as it is, also in an array that was never copied (the NeverCopied tests).
// A JsonValue has no child token, so there are no child path cells. MutD changes the copy with SetValueToUndefined.
// BC versions: 27, 28, 29 (values read on 28.5; 27.5 and 29.0 by corpus CI)
// local object: the holder codeunit is the codeunit global under test; the cells codeunit declares the variables
//   and procedures the copies are made between.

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
        X.SetValueToUndefined();
    end;

    procedure Repl(var X: JsonValue)
    begin
        X.SetValue('mod');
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
        R: Text;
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
        end;
        Root.WriteTo(R);
        exit(Txt(S) + ' | ' + Txt(D) + ' | ' + R + ' | ' + S.Path() + ' | ' + D.Path());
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

    procedure NeverCopied(PreNo: Integer): Text
    var
        G: array[3] of JsonValue;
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

    // Each value: source | copy | root | path of the source | path of the copy
    // NeverCopied: the cleared element | root | path of the element

    [Test]
    procedure CopyArr_Init_MutD()
    begin
        Assert.AreEqual('"b" | undefined | {} |  | ', C.CopyArr(1, 1), 'MutD');
    end;

    [Test]
    procedure CopyArr_Init_ReplD()
    begin
        Assert.AreEqual('"b" | "mod" | {} |  | ', C.CopyArr(1, 2), 'ReplD');
    end;

    [Test]
    procedure CopyArr_Init_ReplS()
    begin
        Assert.AreEqual('"mod" | "b" | {} |  | ', C.CopyArr(1, 3), 'ReplS');
    end;

    [Test]
    procedure CopyArr_Init_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.CopyArr(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure CopyArr_Init_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.CopyArr(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure CopyArr_Init_ReplDMutS()
    begin
        Assert.AreEqual('undefined | "mod" | {} |  | ', C.CopyArr(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure CopyArr_Init_ReplSMutD()
    begin
        Assert.AreEqual('"mod" | undefined | {} |  | ', C.CopyArr(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure CopyArr_Init_Read()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.CopyArr(1, 8), 'Read');
    end;

    [Test]
    procedure CopyArr_Init_ClrD()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.CopyArr(1, 10), 'ClrD');
    end;

    [Test]
    procedure CopyArr_Init_ClrS()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.CopyArr(1, 11), 'ClrS');
    end;

    [Test]
    procedure CopyArr_Fresh_MutD()
    begin
        Assert.AreEqual('null | undefined | {} |  | ', C.CopyArr(2, 1), 'MutD');
    end;

    [Test]
    procedure CopyArr_Fresh_ReplD()
    begin
        Assert.AreEqual('null | "mod" | {} |  | ', C.CopyArr(2, 2), 'ReplD');
    end;

    [Test]
    procedure CopyArr_Fresh_ReplS()
    begin
        Assert.AreEqual('"mod" | null | {} |  | ', C.CopyArr(2, 3), 'ReplS');
    end;

    [Test]
    procedure CopyArr_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.CopyArr(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure CopyArr_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.CopyArr(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure CopyArr_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('undefined | "mod" | {} |  | ', C.CopyArr(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure CopyArr_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('"mod" | undefined | {} |  | ', C.CopyArr(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure CopyArr_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.CopyArr(2, 8), 'Read');
    end;

    [Test]
    procedure CopyArr_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.CopyArr(2, 10), 'ClrD');
    end;

    [Test]
    procedure CopyArr_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.CopyArr(2, 11), 'ClrS');
    end;

    [Test]
    procedure CopyArr_Att_MutD()
    begin
        Assert.AreEqual('"b" | undefined | {"g":"b"} | g | ', C.CopyArr(3, 1), 'MutD');
    end;

    [Test]
    procedure CopyArr_Att_ReplD()
    begin
        Assert.AreEqual('"b" | "mod" | {"g":"b"} | g | ', C.CopyArr(3, 2), 'ReplD');
    end;

    [Test]
    procedure CopyArr_Att_ReplS()
    begin
        Assert.AreEqual('"mod" | "b" | {"g":"b"} |  | g', C.CopyArr(3, 3), 'ReplS');
    end;

    [Test]
    procedure CopyArr_Att_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.CopyArr(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure CopyArr_Att_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.CopyArr(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure CopyArr_Att_ReplDMutS()
    begin
        Assert.AreEqual('undefined | "mod" | {"g":"b"} |  | ', C.CopyArr(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure CopyArr_Att_ReplSMutD()
    begin
        Assert.AreEqual('"mod" | undefined | {"g":"b"} |  | ', C.CopyArr(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure CopyArr_Att_Read()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.CopyArr(3, 8), 'Read');
    end;

    [Test]
    procedure CopyArr_Att_ClrD()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.CopyArr(3, 10), 'ClrD');
    end;

    [Test]
    procedure CopyArr_Att_ClrS()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.CopyArr(3, 11), 'ClrS');
    end;

    [Test]
    procedure ByValArr_Init_MutD()
    begin
        Assert.AreEqual('"b" | undefined | {} |  | ', C.ByValArr(1, 1), 'MutD');
    end;

    [Test]
    procedure ByValArr_Init_ReplD()
    begin
        Assert.AreEqual('"b" | "mod" | {} |  | ', C.ByValArr(1, 2), 'ReplD');
    end;

    [Test]
    procedure ByValArr_Init_ReplS()
    begin
        Assert.AreEqual('"mod" | "b" | {} |  | ', C.ByValArr(1, 3), 'ReplS');
    end;

    [Test]
    procedure ByValArr_Init_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.ByValArr(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure ByValArr_Init_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.ByValArr(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure ByValArr_Init_ReplDMutS()
    begin
        Assert.AreEqual('undefined | "mod" | {} |  | ', C.ByValArr(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure ByValArr_Init_ReplSMutD()
    begin
        Assert.AreEqual('"mod" | undefined | {} |  | ', C.ByValArr(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByValArr_Init_Read()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.ByValArr(1, 8), 'Read');
    end;

    [Test]
    procedure ByValArr_Init_ClrD()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.ByValArr(1, 10), 'ClrD');
    end;

    [Test]
    procedure ByValArr_Init_ClrS()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.ByValArr(1, 11), 'ClrS');
    end;

    [Test]
    procedure ByValArr_Fresh_MutD()
    begin
        Assert.AreEqual('null | undefined | {} |  | ', C.ByValArr(2, 1), 'MutD');
    end;

    [Test]
    procedure ByValArr_Fresh_ReplD()
    begin
        Assert.AreEqual('null | "mod" | {} |  | ', C.ByValArr(2, 2), 'ReplD');
    end;

    [Test]
    procedure ByValArr_Fresh_ReplS()
    begin
        Assert.AreEqual('"mod" | null | {} |  | ', C.ByValArr(2, 3), 'ReplS');
    end;

    [Test]
    procedure ByValArr_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.ByValArr(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure ByValArr_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.ByValArr(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure ByValArr_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('undefined | "mod" | {} |  | ', C.ByValArr(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure ByValArr_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('"mod" | undefined | {} |  | ', C.ByValArr(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByValArr_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.ByValArr(2, 8), 'Read');
    end;

    [Test]
    procedure ByValArr_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.ByValArr(2, 10), 'ClrD');
    end;

    [Test]
    procedure ByValArr_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.ByValArr(2, 11), 'ClrS');
    end;

    [Test]
    procedure ByValArr_Att_MutD()
    begin
        Assert.AreEqual('"b" | undefined | {"g":"b"} | g | ', C.ByValArr(3, 1), 'MutD');
    end;

    [Test]
    procedure ByValArr_Att_ReplD()
    begin
        Assert.AreEqual('"b" | "mod" | {"g":"b"} | g | ', C.ByValArr(3, 2), 'ReplD');
    end;

    [Test]
    procedure ByValArr_Att_ReplS()
    begin
        Assert.AreEqual('"mod" | "b" | {"g":"b"} |  | g', C.ByValArr(3, 3), 'ReplS');
    end;

    [Test]
    procedure ByValArr_Att_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.ByValArr(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure ByValArr_Att_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.ByValArr(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure ByValArr_Att_ReplDMutS()
    begin
        Assert.AreEqual('undefined | "mod" | {"g":"b"} |  | ', C.ByValArr(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure ByValArr_Att_ReplSMutD()
    begin
        Assert.AreEqual('"mod" | undefined | {"g":"b"} |  | ', C.ByValArr(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByValArr_Att_Read()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.ByValArr(3, 8), 'Read');
    end;

    [Test]
    procedure ByValArr_Att_ClrD()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.ByValArr(3, 10), 'ClrD');
    end;

    [Test]
    procedure ByValArr_Att_ClrS()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.ByValArr(3, 11), 'ClrS');
    end;

    [Test]
    procedure ByVal_Init_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.ByVal(1, 1), 'MutD');
    end;

    [Test]
    procedure ByVal_Init_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.ByVal(1, 2), 'ReplD');
    end;

    [Test]
    procedure ByVal_Init_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.ByVal(1, 3), 'ReplS');
    end;

    [Test]
    procedure ByVal_Init_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.ByVal(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure ByVal_Init_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.ByVal(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure ByVal_Init_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.ByVal(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure ByVal_Init_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.ByVal(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByVal_Init_Read()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.ByVal(1, 8), 'Read');
    end;

    [Test]
    procedure ByVal_Init_ClrD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.ByVal(1, 10), 'ClrD');
    end;

    [Test]
    procedure ByVal_Init_ClrS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.ByVal(1, 11), 'ClrS');
    end;

    [Test]
    procedure ByVal_Fresh_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.ByVal(2, 1), 'MutD');
    end;

    [Test]
    procedure ByVal_Fresh_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.ByVal(2, 2), 'ReplD');
    end;

    [Test]
    procedure ByVal_Fresh_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.ByVal(2, 3), 'ReplS');
    end;

    [Test]
    procedure ByVal_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.ByVal(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure ByVal_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.ByVal(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure ByVal_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.ByVal(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure ByVal_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.ByVal(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByVal_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.ByVal(2, 8), 'Read');
    end;

    [Test]
    procedure ByVal_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.ByVal(2, 10), 'ClrD');
    end;

    [Test]
    procedure ByVal_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.ByVal(2, 11), 'ClrS');
    end;

    [Test]
    procedure ByVal_Att_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.ByVal(3, 1), 'MutD');
    end;

    [Test]
    procedure ByVal_Att_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.ByVal(3, 2), 'ReplD');
    end;

    [Test]
    procedure ByVal_Att_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.ByVal(3, 3), 'ReplS');
    end;

    [Test]
    procedure ByVal_Att_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.ByVal(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure ByVal_Att_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.ByVal(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure ByVal_Att_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.ByVal(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure ByVal_Att_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.ByVal(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure ByVal_Att_Read()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.ByVal(3, 8), 'Read');
    end;

    [Test]
    procedure ByVal_Att_ClrD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.ByVal(3, 10), 'ClrD');
    end;

    [Test]
    procedure ByVal_Att_ClrS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.ByVal(3, 11), 'ClrS');
    end;

    [Test]
    procedure Assign_Init_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Assign(1, 1), 'MutD');
    end;

    [Test]
    procedure Assign_Init_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Assign(1, 2), 'ReplD');
    end;

    [Test]
    procedure Assign_Init_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Assign(1, 3), 'ReplS');
    end;

    [Test]
    procedure Assign_Init_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.Assign(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure Assign_Init_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.Assign(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure Assign_Init_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Assign(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Assign_Init_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Assign(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Assign_Init_Read()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.Assign(1, 8), 'Read');
    end;

    [Test]
    procedure Assign_Init_ClrD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.Assign(1, 10), 'ClrD');
    end;

    [Test]
    procedure Assign_Init_ClrS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.Assign(1, 11), 'ClrS');
    end;

    [Test]
    procedure Assign_Fresh_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Assign(2, 1), 'MutD');
    end;

    [Test]
    procedure Assign_Fresh_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Assign(2, 2), 'ReplD');
    end;

    [Test]
    procedure Assign_Fresh_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Assign(2, 3), 'ReplS');
    end;

    [Test]
    procedure Assign_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Assign(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure Assign_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Assign(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure Assign_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Assign(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Assign_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Assign(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Assign_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Assign(2, 8), 'Read');
    end;

    [Test]
    procedure Assign_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Assign(2, 10), 'ClrD');
    end;

    [Test]
    procedure Assign_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Assign(2, 11), 'ClrS');
    end;

    [Test]
    procedure Assign_Att_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Assign(3, 1), 'MutD');
    end;

    [Test]
    procedure Assign_Att_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.Assign(3, 2), 'ReplD');
    end;

    [Test]
    procedure Assign_Att_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.Assign(3, 3), 'ReplS');
    end;

    [Test]
    procedure Assign_Att_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.Assign(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure Assign_Att_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.Assign(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure Assign_Att_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Assign(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Assign_Att_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Assign(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Assign_Att_Read()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.Assign(3, 8), 'Read');
    end;

    [Test]
    procedure Assign_Att_ClrD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.Assign(3, 10), 'ClrD');
    end;

    [Test]
    procedure Assign_Att_ClrS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.Assign(3, 11), 'ClrS');
    end;

    [Test]
    procedure AsgElem_Init_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.AsgElem(1, 1), 'MutD');
    end;

    [Test]
    procedure AsgElem_Init_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.AsgElem(1, 2), 'ReplD');
    end;

    [Test]
    procedure AsgElem_Init_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.AsgElem(1, 3), 'ReplS');
    end;

    [Test]
    procedure AsgElem_Init_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.AsgElem(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure AsgElem_Init_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.AsgElem(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure AsgElem_Init_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.AsgElem(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure AsgElem_Init_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.AsgElem(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsgElem_Init_Read()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.AsgElem(1, 8), 'Read');
    end;

    [Test]
    procedure AsgElem_Init_ClrD()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.AsgElem(1, 10), 'ClrD');
    end;

    [Test]
    procedure AsgElem_Init_ClrS()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.AsgElem(1, 11), 'ClrS');
    end;

    [Test]
    procedure AsgElem_Fresh_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.AsgElem(2, 1), 'MutD');
    end;

    [Test]
    procedure AsgElem_Fresh_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.AsgElem(2, 2), 'ReplD');
    end;

    [Test]
    procedure AsgElem_Fresh_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.AsgElem(2, 3), 'ReplS');
    end;

    [Test]
    procedure AsgElem_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.AsgElem(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure AsgElem_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.AsgElem(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure AsgElem_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.AsgElem(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure AsgElem_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.AsgElem(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsgElem_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.AsgElem(2, 8), 'Read');
    end;

    [Test]
    procedure AsgElem_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.AsgElem(2, 10), 'ClrD');
    end;

    [Test]
    procedure AsgElem_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.AsgElem(2, 11), 'ClrS');
    end;

    [Test]
    procedure AsgElem_Att_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.AsgElem(3, 1), 'MutD');
    end;

    [Test]
    procedure AsgElem_Att_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.AsgElem(3, 2), 'ReplD');
    end;

    [Test]
    procedure AsgElem_Att_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.AsgElem(3, 3), 'ReplS');
    end;

    [Test]
    procedure AsgElem_Att_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.AsgElem(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure AsgElem_Att_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.AsgElem(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure AsgElem_Att_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.AsgElem(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure AsgElem_Att_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.AsgElem(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsgElem_Att_Read()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.AsgElem(3, 8), 'Read');
    end;

    [Test]
    procedure AsgElem_Att_ClrD()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.AsgElem(3, 10), 'ClrD');
    end;

    [Test]
    procedure AsgElem_Att_ClrS()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.AsgElem(3, 11), 'ClrS');
    end;

    [Test]
    procedure Return_Init_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Return(1, 1), 'MutD');
    end;

    [Test]
    procedure Return_Init_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Return(1, 2), 'ReplD');
    end;

    [Test]
    procedure Return_Init_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Return(1, 3), 'ReplS');
    end;

    [Test]
    procedure Return_Init_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.Return(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure Return_Init_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.Return(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure Return_Init_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Return(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Return_Init_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Return(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Return_Init_Read()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.Return(1, 8), 'Read');
    end;

    [Test]
    procedure Return_Init_ClrD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.Return(1, 10), 'ClrD');
    end;

    [Test]
    procedure Return_Init_ClrS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.Return(1, 11), 'ClrS');
    end;

    [Test]
    procedure Return_Fresh_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Return(2, 1), 'MutD');
    end;

    [Test]
    procedure Return_Fresh_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Return(2, 2), 'ReplD');
    end;

    [Test]
    procedure Return_Fresh_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Return(2, 3), 'ReplS');
    end;

    [Test]
    procedure Return_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Return(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure Return_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Return(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure Return_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Return(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Return_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Return(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Return_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Return(2, 8), 'Read');
    end;

    [Test]
    procedure Return_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Return(2, 10), 'ClrD');
    end;

    [Test]
    procedure Return_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Return(2, 11), 'ClrS');
    end;

    [Test]
    procedure Return_Att_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Return(3, 1), 'MutD');
    end;

    [Test]
    procedure Return_Att_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.Return(3, 2), 'ReplD');
    end;

    [Test]
    procedure Return_Att_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.Return(3, 3), 'ReplS');
    end;

    [Test]
    procedure Return_Att_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.Return(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure Return_Att_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.Return(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure Return_Att_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Return(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Return_Att_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Return(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Return_Att_Read()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.Return(3, 8), 'Read');
    end;

    [Test]
    procedure Return_Att_ClrD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.Return(3, 10), 'ClrD');
    end;

    [Test]
    procedure Return_Att_ClrS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.Return(3, 11), 'ClrS');
    end;

    [Test]
    procedure Holder_Init_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Holder(1, 1), 'MutD');
    end;

    [Test]
    procedure Holder_Init_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Holder(1, 2), 'ReplD');
    end;

    [Test]
    procedure Holder_Init_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Holder(1, 3), 'ReplS');
    end;

    [Test]
    procedure Holder_Init_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.Holder(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure Holder_Init_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.Holder(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure Holder_Init_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Holder(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Holder_Init_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Holder(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Holder_Init_Read()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.Holder(1, 8), 'Read');
    end;

    [Test]
    procedure Holder_Init_ClrD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.Holder(1, 10), 'ClrD');
    end;

    [Test]
    procedure Holder_Init_ClrS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.Holder(1, 11), 'ClrS');
    end;

    [Test]
    procedure Holder_Fresh_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Holder(2, 1), 'MutD');
    end;

    [Test]
    procedure Holder_Fresh_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Holder(2, 2), 'ReplD');
    end;

    [Test]
    procedure Holder_Fresh_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Holder(2, 3), 'ReplS');
    end;

    [Test]
    procedure Holder_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Holder(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure Holder_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Holder(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure Holder_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Holder(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Holder_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Holder(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Holder_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Holder(2, 8), 'Read');
    end;

    [Test]
    procedure Holder_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Holder(2, 10), 'ClrD');
    end;

    [Test]
    procedure Holder_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Holder(2, 11), 'ClrS');
    end;

    [Test]
    procedure Holder_Att_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Holder(3, 1), 'MutD');
    end;

    [Test]
    procedure Holder_Att_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.Holder(3, 2), 'ReplD');
    end;

    [Test]
    procedure Holder_Att_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.Holder(3, 3), 'ReplS');
    end;

    [Test]
    procedure Holder_Att_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.Holder(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure Holder_Att_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.Holder(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure Holder_Att_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Holder(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Holder_Att_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Holder(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Holder_Att_Read()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.Holder(3, 8), 'Read');
    end;

    [Test]
    procedure Holder_Att_ClrD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.Holder(3, 10), 'ClrD');
    end;

    [Test]
    procedure Holder_Att_ClrS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.Holder(3, 11), 'ClrS');
    end;

    [Test]
    procedure Variant_Init_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Variant(1, 1), 'MutD');
    end;

    [Test]
    procedure Variant_Init_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Variant(1, 2), 'ReplD');
    end;

    [Test]
    procedure Variant_Init_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Variant(1, 3), 'ReplS');
    end;

    [Test]
    procedure Variant_Init_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.Variant(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure Variant_Init_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.Variant(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure Variant_Init_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Variant(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Variant_Init_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Variant(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Variant_Init_Read()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.Variant(1, 8), 'Read');
    end;

    [Test]
    procedure Variant_Init_ClrD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.Variant(1, 10), 'ClrD');
    end;

    [Test]
    procedure Variant_Init_ClrS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.Variant(1, 11), 'ClrS');
    end;

    [Test]
    procedure Variant_Fresh_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Variant(2, 1), 'MutD');
    end;

    [Test]
    procedure Variant_Fresh_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Variant(2, 2), 'ReplD');
    end;

    [Test]
    procedure Variant_Fresh_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Variant(2, 3), 'ReplS');
    end;

    [Test]
    procedure Variant_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Variant(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure Variant_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Variant(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure Variant_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Variant(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Variant_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Variant(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Variant_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Variant(2, 8), 'Read');
    end;

    [Test]
    procedure Variant_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Variant(2, 10), 'ClrD');
    end;

    [Test]
    procedure Variant_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Variant(2, 11), 'ClrS');
    end;

    [Test]
    procedure Variant_Att_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Variant(3, 1), 'MutD');
    end;

    [Test]
    procedure Variant_Att_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.Variant(3, 2), 'ReplD');
    end;

    [Test]
    procedure Variant_Att_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.Variant(3, 3), 'ReplS');
    end;

    [Test]
    procedure Variant_Att_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.Variant(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure Variant_Att_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.Variant(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure Variant_Att_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Variant(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Variant_Att_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Variant(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Variant_Att_Read()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.Variant(3, 8), 'Read');
    end;

    [Test]
    procedure Variant_Att_ClrD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.Variant(3, 10), 'ClrD');
    end;

    [Test]
    procedure Variant_Att_ClrS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.Variant(3, 11), 'ClrS');
    end;

    [Test]
    procedure Clone_Init_MutD()
    begin
        Assert.AreEqual('"b" | undefined | {} |  | ', C.Clone(1, 1), 'MutD');
    end;

    [Test]
    procedure Clone_Init_ReplD()
    begin
        Assert.AreEqual('"b" | "mod" | {} |  | ', C.Clone(1, 2), 'ReplD');
    end;

    [Test]
    procedure Clone_Init_ReplS()
    begin
        Assert.AreEqual('"mod" | "b" | {} |  | ', C.Clone(1, 3), 'ReplS');
    end;

    [Test]
    procedure Clone_Init_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.Clone(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure Clone_Init_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.Clone(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure Clone_Init_ReplDMutS()
    begin
        Assert.AreEqual('undefined | "mod" | {} |  | ', C.Clone(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Clone_Init_ReplSMutD()
    begin
        Assert.AreEqual('"mod" | undefined | {} |  | ', C.Clone(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Clone_Init_Read()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.Clone(1, 8), 'Read');
    end;

    [Test]
    procedure Clone_Init_ClrD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.Clone(1, 10), 'ClrD');
    end;

    [Test]
    procedure Clone_Init_ClrS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.Clone(1, 11), 'ClrS');
    end;

    [Test]
    procedure Clone_Fresh_MutD()
    begin
        Assert.AreEqual('null | undefined | {} |  | ', C.Clone(2, 1), 'MutD');
    end;

    [Test]
    procedure Clone_Fresh_ReplD()
    begin
        Assert.AreEqual('null | "mod" | {} |  | ', C.Clone(2, 2), 'ReplD');
    end;

    [Test]
    procedure Clone_Fresh_ReplS()
    begin
        Assert.AreEqual('"mod" | null | {} |  | ', C.Clone(2, 3), 'ReplS');
    end;

    [Test]
    procedure Clone_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Clone(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure Clone_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Clone(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure Clone_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('undefined | "mod" | {} |  | ', C.Clone(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Clone_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('"mod" | undefined | {} |  | ', C.Clone(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Clone_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Clone(2, 8), 'Read');
    end;

    [Test]
    procedure Clone_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Clone(2, 10), 'ClrD');
    end;

    [Test]
    procedure Clone_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Clone(2, 11), 'ClrS');
    end;

    [Test]
    procedure Clone_Att_MutD()
    begin
        Assert.AreEqual('"b" | undefined | {"g":"b"} | g | ', C.Clone(3, 1), 'MutD');
    end;

    [Test]
    procedure Clone_Att_ReplD()
    begin
        Assert.AreEqual('"b" | "mod" | {"g":"b"} | g | ', C.Clone(3, 2), 'ReplD');
    end;

    [Test]
    procedure Clone_Att_ReplS()
    begin
        Assert.AreEqual('"mod" | "b" | {"g":"b"} |  | ', C.Clone(3, 3), 'ReplS');
    end;

    [Test]
    procedure Clone_Att_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.Clone(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure Clone_Att_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | ', C.Clone(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure Clone_Att_ReplDMutS()
    begin
        Assert.AreEqual('undefined | "mod" | {"g":"b"} |  | ', C.Clone(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Clone_Att_ReplSMutD()
    begin
        Assert.AreEqual('"mod" | undefined | {"g":"b"} |  | ', C.Clone(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Clone_Att_Read()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | ', C.Clone(3, 8), 'Read');
    end;

    [Test]
    procedure Clone_Att_ClrD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.Clone(3, 10), 'ClrD');
    end;

    [Test]
    procedure Clone_Att_ClrS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | ', C.Clone(3, 11), 'ClrS');
    end;

    [Test]
    procedure AsRound_Init_MutD()
    begin
        Assert.AreEqual('"b" | undefined | {} |  | ', C.AsRound(1, 1), 'MutD');
    end;

    [Test]
    procedure AsRound_Init_ReplD()
    begin
        Assert.AreEqual('"b" | "mod" | {} |  | ', C.AsRound(1, 2), 'ReplD');
    end;

    [Test]
    procedure AsRound_Init_ReplS()
    begin
        Assert.AreEqual('"mod" | "b" | {} |  | ', C.AsRound(1, 3), 'ReplS');
    end;

    [Test]
    procedure AsRound_Init_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.AsRound(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure AsRound_Init_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.AsRound(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure AsRound_Init_ReplDMutS()
    begin
        Assert.AreEqual('undefined | "mod" | {} |  | ', C.AsRound(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure AsRound_Init_ReplSMutD()
    begin
        Assert.AreEqual('"mod" | undefined | {} |  | ', C.AsRound(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsRound_Init_Read()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.AsRound(1, 8), 'Read');
    end;

    [Test]
    procedure AsRound_Init_ClrD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.AsRound(1, 10), 'ClrD');
    end;

    [Test]
    procedure AsRound_Init_ClrS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.AsRound(1, 11), 'ClrS');
    end;

    [Test]
    procedure AsRound_Fresh_MutD()
    begin
        Assert.AreEqual('null | undefined | {} |  | ', C.AsRound(2, 1), 'MutD');
    end;

    [Test]
    procedure AsRound_Fresh_ReplD()
    begin
        Assert.AreEqual('null | "mod" | {} |  | ', C.AsRound(2, 2), 'ReplD');
    end;

    [Test]
    procedure AsRound_Fresh_ReplS()
    begin
        Assert.AreEqual('"mod" | null | {} |  | ', C.AsRound(2, 3), 'ReplS');
    end;

    [Test]
    procedure AsRound_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.AsRound(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure AsRound_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.AsRound(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure AsRound_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('undefined | "mod" | {} |  | ', C.AsRound(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure AsRound_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('"mod" | undefined | {} |  | ', C.AsRound(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsRound_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.AsRound(2, 8), 'Read');
    end;

    [Test]
    procedure AsRound_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.AsRound(2, 10), 'ClrD');
    end;

    [Test]
    procedure AsRound_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.AsRound(2, 11), 'ClrS');
    end;

    [Test]
    procedure AsRound_Att_MutD()
    begin
        Assert.AreEqual('"b" | undefined | {"g":"b"} | g | ', C.AsRound(3, 1), 'MutD');
    end;

    [Test]
    procedure AsRound_Att_ReplD()
    begin
        Assert.AreEqual('"b" | "mod" | {"g":"b"} | g | ', C.AsRound(3, 2), 'ReplD');
    end;

    [Test]
    procedure AsRound_Att_ReplS()
    begin
        Assert.AreEqual('"mod" | "b" | {"g":"b"} |  | g', C.AsRound(3, 3), 'ReplS');
    end;

    [Test]
    procedure AsRound_Att_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.AsRound(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure AsRound_Att_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.AsRound(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure AsRound_Att_ReplDMutS()
    begin
        Assert.AreEqual('undefined | "mod" | {"g":"b"} |  | ', C.AsRound(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure AsRound_Att_ReplSMutD()
    begin
        Assert.AreEqual('"mod" | undefined | {"g":"b"} |  | ', C.AsRound(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure AsRound_Att_Read()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.AsRound(3, 8), 'Read');
    end;

    [Test]
    procedure AsRound_Att_ClrD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.AsRound(3, 10), 'ClrD');
    end;

    [Test]
    procedure AsRound_Att_ClrS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.AsRound(3, 11), 'ClrS');
    end;

    [Test]
    procedure List_Init_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.List(1, 1), 'MutD');
    end;

    [Test]
    procedure List_Init_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.List(1, 2), 'ReplD');
    end;

    [Test]
    procedure List_Init_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.List(1, 3), 'ReplS');
    end;

    [Test]
    procedure List_Init_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.List(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure List_Init_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.List(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure List_Init_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.List(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure List_Init_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.List(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure List_Init_Read()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.List(1, 8), 'Read');
    end;

    [Test]
    procedure List_Init_ClrD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.List(1, 10), 'ClrD');
    end;

    [Test]
    procedure List_Init_ClrS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.List(1, 11), 'ClrS');
    end;

    [Test]
    procedure List_Fresh_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.List(2, 1), 'MutD');
    end;

    [Test]
    procedure List_Fresh_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.List(2, 2), 'ReplD');
    end;

    [Test]
    procedure List_Fresh_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.List(2, 3), 'ReplS');
    end;

    [Test]
    procedure List_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.List(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure List_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.List(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure List_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.List(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure List_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.List(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure List_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.List(2, 8), 'Read');
    end;

    [Test]
    procedure List_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.List(2, 10), 'ClrD');
    end;

    [Test]
    procedure List_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.List(2, 11), 'ClrS');
    end;

    [Test]
    procedure List_Att_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.List(3, 1), 'MutD');
    end;

    [Test]
    procedure List_Att_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.List(3, 2), 'ReplD');
    end;

    [Test]
    procedure List_Att_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.List(3, 3), 'ReplS');
    end;

    [Test]
    procedure List_Att_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.List(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure List_Att_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.List(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure List_Att_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.List(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure List_Att_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.List(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure List_Att_Read()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.List(3, 8), 'Read');
    end;

    [Test]
    procedure List_Att_ClrD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.List(3, 10), 'ClrD');
    end;

    [Test]
    procedure List_Att_ClrS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.List(3, 11), 'ClrS');
    end;

    [Test]
    procedure Dict_Init_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Dict(1, 1), 'MutD');
    end;

    [Test]
    procedure Dict_Init_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Dict(1, 2), 'ReplD');
    end;

    [Test]
    procedure Dict_Init_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Dict(1, 3), 'ReplS');
    end;

    [Test]
    procedure Dict_Init_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.Dict(1, 4), 'ClrVarD');
    end;

    [Test]
    procedure Dict_Init_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.Dict(1, 5), 'ClrVarS');
    end;

    [Test]
    procedure Dict_Init_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Dict(1, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Dict_Init_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Dict(1, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Dict_Init_Read()
    begin
        Assert.AreEqual('"b" | "b" | {} |  | ', C.Dict(1, 8), 'Read');
    end;

    [Test]
    procedure Dict_Init_ClrD()
    begin
        Assert.AreEqual('"b" | null | {} |  | ', C.Dict(1, 10), 'ClrD');
    end;

    [Test]
    procedure Dict_Init_ClrS()
    begin
        Assert.AreEqual('null | "b" | {} |  | ', C.Dict(1, 11), 'ClrS');
    end;

    [Test]
    procedure Dict_Fresh_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Dict(2, 1), 'MutD');
    end;

    [Test]
    procedure Dict_Fresh_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Dict(2, 2), 'ReplD');
    end;

    [Test]
    procedure Dict_Fresh_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {} |  | ', C.Dict(2, 3), 'ReplS');
    end;

    [Test]
    procedure Dict_Fresh_ClrVarD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Dict(2, 4), 'ClrVarD');
    end;

    [Test]
    procedure Dict_Fresh_ClrVarS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Dict(2, 5), 'ClrVarS');
    end;

    [Test]
    procedure Dict_Fresh_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Dict(2, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Dict_Fresh_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {} |  | ', C.Dict(2, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Dict_Fresh_Read()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Dict(2, 8), 'Read');
    end;

    [Test]
    procedure Dict_Fresh_ClrD()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Dict(2, 10), 'ClrD');
    end;

    [Test]
    procedure Dict_Fresh_ClrS()
    begin
        Assert.AreEqual('null | null | {} |  | ', C.Dict(2, 11), 'ClrS');
    end;

    [Test]
    procedure Dict_Att_MutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Dict(3, 1), 'MutD');
    end;

    [Test]
    procedure Dict_Att_ReplD()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.Dict(3, 2), 'ReplD');
    end;

    [Test]
    procedure Dict_Att_ReplS()
    begin
        Assert.AreEqual('"mod" | "mod" | {"g":"b"} |  | ', C.Dict(3, 3), 'ReplS');
    end;

    [Test]
    procedure Dict_Att_ClrVarD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.Dict(3, 4), 'ClrVarD');
    end;

    [Test]
    procedure Dict_Att_ClrVarS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.Dict(3, 5), 'ClrVarS');
    end;

    [Test]
    procedure Dict_Att_ReplDMutS()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Dict(3, 6), 'ReplDMutS');
    end;

    [Test]
    procedure Dict_Att_ReplSMutD()
    begin
        Assert.AreEqual('undefined | undefined | {"g":"b"} |  | ', C.Dict(3, 7), 'ReplSMutD');
    end;

    [Test]
    procedure Dict_Att_Read()
    begin
        Assert.AreEqual('"b" | "b" | {"g":"b"} | g | g', C.Dict(3, 8), 'Read');
    end;

    [Test]
    procedure Dict_Att_ClrD()
    begin
        Assert.AreEqual('"b" | null | {"g":"b"} | g | ', C.Dict(3, 10), 'ClrD');
    end;

    [Test]
    procedure Dict_Att_ClrS()
    begin
        Assert.AreEqual('null | "b" | {"g":"b"} |  | g', C.Dict(3, 11), 'ClrS');
    end;

    [Test]
    procedure NeverCopied_Init_ClrElement()
    begin
        Assert.AreEqual('"b" | {} | ', C.NeverCopied(1), 'ClrElement');
    end;

    [Test]
    procedure NeverCopied_Att_ClrElement()
    begin
        Assert.AreEqual('"b" | {"g":"b"} | g', C.NeverCopied(3), 'ClrElement');
    end;

}
