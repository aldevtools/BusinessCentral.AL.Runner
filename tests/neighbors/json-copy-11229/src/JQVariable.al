// Json: what is one variable and what is only one value (runner issue 11229). `:=`, a parameter, a List and an array of
// Variant keep the variable: ReadFrom through one name shows through the other. AsToken, AsObject, Get, SelectToken,
// CopyArray and an array passed by value give a new variable over the same value: Add shows on both, ReadFrom on one only.
// Each line shows every variable as name=json@path.
codeunit 66823 "JQ Json Variable Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    [Test]
    procedure AsTok_JO_MemO_ReplB()
    var
        A: JsonObject;
        R: JsonObject;
        B: JsonToken;
        Out: Text;
    begin
        A.Add('k', 'b');
        R.Add('g', A);
        B := A.AsToken();
        B.ReadFrom('{"rf":1}');
        Out := 'A=' + TxtO(A) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('A={"k":"b"}@g ; B={"rf":1}@ ; R={"g":{"k":"b"}}@', Out, 'AsTok_JO_MemO_ReplB');
    end;

    [Test]
    procedure AsTok_JO_MemO_ReplA()
    var
        A: JsonObject;
        R: JsonObject;
        B: JsonToken;
        Out: Text;
    begin
        A.Add('k', 'b');
        R.Add('g', A);
        B := A.AsToken();
        A.ReadFrom('{"rf":1}');
        Out := 'A=' + TxtO(A) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('A={"rf":1}@ ; B={"k":"b"}@g ; R={"g":{"k":"b"}}@', Out, 'AsTok_JO_MemO_ReplA');
    end;

    [Test]
    procedure AsTok_JO_Fresh_MutB()
    var
        A: JsonObject;
        B: JsonToken;
        Out: Text;
    begin
        B := A.AsToken();
        B.AsObject().Add('x', 1);
        Out := 'A=' + TxtO(A) + ' ; ' + 'B=' + TxtT(B);
        Assert.AreEqual('A={"x":1}@ ; B={"x":1}@', Out, 'AsTok_JO_Fresh_MutB');
    end;

    [Test]
    procedure AsTok_JA_Root_ReplA()
    var
        A: JsonArray;
        B: JsonToken;
        Out: Text;
    begin
        A.Add('b');
        B := A.AsToken();
        A.ReadFrom('[9]');
        Out := 'A=' + TxtA(A) + ' ; ' + 'B=' + TxtT(B);
        Assert.AreEqual('A=[9]@ ; B=["b"]@', Out, 'AsTok_JA_Root_ReplA');
    end;

    [Test]
    procedure AsTok_JV_MemA_ReplB()
    var
        A: JsonValue;
        RA: JsonArray;
        B: JsonToken;
        Out: Text;
    begin
        A.SetValue('b');
        RA.Add(A);
        B := A.AsToken();
        B.ReadFrom('"rf"');
        Out := 'A=' + TxtV(A) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'RA=' + TxtA(RA);
        Assert.AreEqual('A="b"@[0] ; B="rf"@ ; RA=["b"]@', Out, 'AsTok_JV_MemA_ReplB');
    end;

    [Test]
    procedure AsTyp_JT_MemO_ReplB()
    var
        A: JsonToken;
        R: JsonObject;
        B: JsonObject;
        Out: Text;
    begin
        A.ReadFrom('{"k":"b"}');
        R.Add('g', A);
        B := A.AsObject();
        B.ReadFrom('{"rf":1}');
        Out := 'A=' + TxtT(A) + ' ; ' + 'B=' + TxtO(B) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('A={"k":"b"}@g ; B={"rf":1}@ ; R={"g":{"k":"b"}}@', Out, 'AsTyp_JT_MemO_ReplB');
    end;

    [Test]
    procedure AsTyp_JT_Root_MutB()
    var
        A: JsonToken;
        B: JsonObject;
        Out: Text;
    begin
        A.ReadFrom('{"k":"b"}');
        B := A.AsObject();
        B.Add('x', 1);
        Out := 'A=' + TxtT(A) + ' ; ' + 'B=' + TxtO(B);
        Assert.AreEqual('A={"k":"b","x":1}@ ; B={"k":"b","x":1}@', Out, 'AsTyp_JT_Root_MutB');
    end;

    [Test]
    procedure AsTyp_JTv_Fresh_ReplB()
    var
        A: JsonToken;
        B: JsonValue;
        Out: Text;
    begin
        B := A.AsValue();
        B.SetValue('mod');
        Out := 'A=' + TxtT(A) + ' ; ' + 'B=' + TxtV(B);
        Assert.AreEqual('A=null@ ; B="mod"@', Out, 'AsTyp_JTv_Fresh_ReplB');
    end;

    [Test]
    procedure CopyArr_JT_MemA_ReplB()
    var
        G: array[3] of JsonToken;
        RA: JsonArray;
        Ga: array[3] of JsonToken;
        Out: Text;
    begin
        G[2].ReadFrom('{"k":"b"}');
        RA.Add(G[2]);
        CopyArray(Ga, G, 1);
        Ga[2].ReadFrom('{"rf":1}');
        Out := 'A=' + TxtT(G[2]) + ' ; ' + 'B=' + TxtT(Ga[2]) + ' ; ' + 'RA=' + TxtA(RA);
        Assert.AreEqual('A={"k":"b"}@[0] ; B={"rf":1}@ ; RA=[{"k":"b"}]@', Out, 'CopyArr_JT_MemA_ReplB');
    end;

    [Test]
    procedure ByValArr_JA_MemA_ReplA()
    var
        G: array[3] of JsonArray;
        RA: JsonArray;
    begin
        G[2].Add('b');
        RA.Add(G[2]);
        ByValArr_JA_MemA_ReplA_C(G, G, RA);
    end;

    local procedure ByValArr_JA_MemA_ReplA_C(var G: array[3] of JsonArray; Ga: array[3] of JsonArray; var RA: JsonArray)
    var
        Out: Text;
    begin
        G[2].ReadFrom('[9]');
        Out := 'A=' + TxtA(G[2]) + ' ; ' + 'B=' + TxtA(Ga[2]) + ' ; ' + 'RA=' + TxtA(RA);
        Assert.AreEqual('A=[9]@ ; B=["b"]@[0] ; RA=[["b"]]@', Out, 'ByValArr_JA_MemA_ReplA');
    end;

    [Test]
    procedure VarArr_JO_MemO_ReplB()
    var
        A: JsonObject;
        G: array[3] of Variant;
        R: JsonObject;
        B: JsonObject;
        Out: Text;
    begin
        A.Add('k', 'b');
        R.Add('g', A);
        G[2] := A;
        B := G[2];
        B.ReadFrom('{"rf":1}');
        Out := 'A=' + TxtO(A) + ' ; ' + 'B=' + TxtO(B) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('A={"rf":1}@ ; B={"rf":1}@ ; R={"g":{"k":"b"}}@', Out, 'VarArr_JO_MemO_ReplB');
    end;

    [Test]
    procedure VarArrCopy_JO_Root_ReplA()
    var
        A: JsonObject;
        G: array[3] of Variant;
        B: JsonObject;
        Ga: array[3] of Variant;
        Out: Text;
    begin
        A.Add('k', 'b');
        G[2] := A;
        CopyArray(Ga, G, 1);
        B := Ga[2];
        A.ReadFrom('{"rf":1}');
        Out := 'A=' + TxtO(A) + ' ; ' + 'B=' + TxtO(B);
        Assert.AreEqual('A={"rf":1}@ ; B={"rf":1}@', Out, 'VarArrCopy_JO_Root_ReplA');
    end;

    [Test]
    procedure VarArrByVal_JV_Root_ReplB()
    var
        A: JsonValue;
        G: array[3] of Variant;
        B: JsonValue;
    begin
        A.SetValue('b');
        G[2] := A;
        VarArrByVal_JV_Root_ReplB_C(A, G);
    end;

    local procedure VarArrByVal_JV_Root_ReplB_C(var A: JsonValue; Ga: array[3] of Variant)
    var
        G: array[3] of Variant;
        B: JsonValue;
        Out: Text;
    begin
        B := Ga[2];
        B.SetValue('mod');
        Out := 'A=' + TxtV(A) + ' ; ' + 'B=' + TxtV(B);
        Assert.AreEqual('A="mod"@ ; B="mod"@', Out, 'VarArrByVal_JV_Root_ReplB');
    end;

    [Test]
    procedure VarPar_JO_MemO_ReplB()
    var
        A: JsonObject;
        R: JsonObject;
    begin
        A.Add('k', 'b');
        R.Add('g', A);
        VarPar_JO_MemO_ReplB_C(A, A, R);
    end;

    local procedure VarPar_JO_MemO_ReplB_C(var A: JsonObject; var B: JsonObject; var R: JsonObject)
    var
        Out: Text;
    begin
        B.ReadFrom('{"rf":1}');
        Out := 'A=' + TxtO(A) + ' ; ' + 'B=' + TxtO(B) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('A={"rf":1}@ ; B={"rf":1}@ ; R={"g":{"k":"b"}}@', Out, 'VarPar_JO_MemO_ReplB');
    end;

    [Test]
    procedure List_JO_MemA_ReplB()
    var
        A: JsonObject;
        RA: JsonArray;
        B: JsonObject;
        L: List of [JsonObject];
        Out: Text;
    begin
        A.Add('k', 'b');
        RA.Add(A);
        L.Add(A);
        B := L.Get(1);
        B.ReadFrom('{"rf":1}');
        Out := 'A=' + TxtO(A) + ' ; ' + 'B=' + TxtO(B) + ' ; ' + 'RA=' + TxtA(RA);
        Assert.AreEqual('A={"rf":1}@ ; B={"rf":1}@ ; RA=[{"k":"b"}]@', Out, 'List_JO_MemA_ReplB');
    end;

    [Test]
    procedure Asg_JO_MemO_ClearB()
    var
        A: JsonObject;
        R: JsonObject;
        B: JsonObject;
        Out: Text;
    begin
        A.Add('k', 'b');
        R.Add('g', A);
        B := A;
        Clear(B);
        Out := 'A=' + TxtO(A) + ' ; ' + 'B=' + TxtO(B) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('A={"k":"b"}@g ; B={}@ ; R={"g":{"k":"b"}}@', Out, 'Asg_JO_MemO_ClearB');
    end;

    [Test]
    procedure Asg_JA_Root_AsnA()
    var
        A: JsonArray;
        B: JsonArray;
        N: JsonArray;
        NN: JsonArray;
        Out: Text;
    begin
        A.Add('b');
        B := A;
        NN.Add('n');
        N := NN; A := N;
        Out := 'A=' + TxtA(A) + ' ; ' + 'B=' + TxtA(B);
        Assert.AreEqual('A=["n"]@ ; B=["b"]@', Out, 'Asg_JA_Root_AsnA');
    end;

    [Test]
    procedure Asg_JO_MemO_RepB()
    var
        A: JsonObject;
        R: JsonObject;
        B: JsonObject;
        Out: Text;
    begin
        A.Add('k', 'b');
        R.Add('g', A);
        B := A;
        B.Replace('k', 'z');
        Out := 'A=' + TxtO(A) + ' ; ' + 'B=' + TxtO(B) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('A={"k":"z"}@g ; B={"k":"z"}@g ; R={"g":{"k":"z"}}@', Out, 'Asg_JO_MemO_RepB');
    end;

    [Test]
    procedure CopyArr_JO_Root_ClearB()
    var
        G: array[3] of JsonObject;
        Ga: array[3] of JsonObject;
        Out: Text;
    begin
        G[2].Add('k', 'b');
        CopyArray(Ga, G, 1);
        Clear(Ga[2]);
        Out := 'A=' + TxtO(G[2]) + ' ; ' + 'B=' + TxtO(Ga[2]);
        Assert.AreEqual('A={"k":"b"}@ ; B={"k":"b"}@', Out, 'CopyArr_JO_Root_ClearB');
    end;

    [Test]
    procedure AsTok_JV_Root_ClearA()
    var
        A: JsonValue;
        B: JsonToken;
        Out: Text;
    begin
        A.SetValue('b');
        B := A.AsToken();
        Clear(A);
        Out := 'A=' + TxtV(A) + ' ; ' + 'B=' + TxtT(B);
        Assert.AreEqual('A=null@ ; B="b"@', Out, 'AsTok_JV_Root_ClearA');
    end;

    [Test]
    procedure Get2_O_obj_ReplB()
    var
        S: JsonObject;
        R: JsonObject;
        B: JsonToken;
        C: JsonToken;
        Out: Text;
    begin
        S.Add('k', 'c');
        R.Add('c', S);
        R.Get('c', B);
        R.Get('c', C);
        B.ReadFrom('{"rf":1}');
        Out := 'S=' + TxtO(S) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'C=' + TxtT(C) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('S={"k":"c"}@c ; B={"rf":1}@ ; C={"k":"c"}@c ; R={"c":{"k":"c"}}@', Out, 'Get2_O_obj_ReplB');
    end;

    [Test]
    procedure Get2_O_val_ReplC()
    var
        S: JsonValue;
        R: JsonObject;
        B: JsonToken;
        C: JsonToken;
        Out: Text;
    begin
        S.SetValue('c');
        R.Add('c', S);
        R.Get('c', B);
        R.Get('c', C);
        C.ReadFrom('"rf"');
        Out := 'S=' + TxtV(S) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'C=' + TxtT(C) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('S="c"@c ; B="c"@c ; C="rf"@ ; R={"c":"c"}@', Out, 'Get2_O_val_ReplC');
    end;

    [Test]
    procedure GetAsg_O_obj_ReplB()
    var
        S: JsonObject;
        R: JsonObject;
        B: JsonToken;
        C: JsonToken;
        Out: Text;
    begin
        S.Add('k', 'c');
        R.Add('c', S);
        R.Get('c', B);
        C := B;
        B.ReadFrom('{"rf":1}');
        Out := 'S=' + TxtO(S) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'C=' + TxtT(C) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('S={"k":"c"}@c ; B={"rf":1}@ ; C={"rf":1}@ ; R={"c":{"k":"c"}}@', Out, 'GetAsg_O_obj_ReplB');
    end;

    [Test]
    procedure GetSel_A_obj_ReplB()
    var
        S: JsonObject;
        RA: JsonArray;
        B: JsonToken;
        C: JsonToken;
        Out: Text;
    begin
        S.Add('k', 'c');
        RA.Add(S);
        RA.Get(0, B);
        RA.SelectToken('$[0]', C);
        B.ReadFrom('{"rf":1}');
        Out := 'S=' + TxtO(S) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'C=' + TxtT(C) + ' ; ' + 'RA=' + TxtA(RA);
        Assert.AreEqual('S={"k":"c"}@[0] ; B={"rf":1}@ ; C={"k":"c"}@[0] ; RA=[{"k":"c"}]@', Out, 'GetSel_A_obj_ReplB');
    end;

    [Test]
    procedure GetEach_A_val_ReplC()
    var
        S: JsonValue;
        RA: JsonArray;
        B: JsonToken;
        C: JsonToken;
        Out: Text;
    begin
        S.SetValue('c');
        RA.Add(S);
        RA.Get(0, B);
        foreach C in RA do;
        C.ReadFrom('"rf"');
        Out := 'S=' + TxtV(S) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'C=' + TxtT(C) + ' ; ' + 'RA=' + TxtA(RA);
        Assert.AreEqual('S="c"@[0] ; B="c"@[0] ; C="rf"@ ; RA=["c"]@', Out, 'GetEach_A_val_ReplC');
    end;

    [Test]
    procedure Sel2_O_obj_MutB()
    var
        S: JsonObject;
        R: JsonObject;
        B: JsonToken;
        C: JsonToken;
        Out: Text;
    begin
        S.Add('k', 'c');
        R.Add('c', S);
        R.SelectToken('c', B);
        R.SelectToken('c', C);
        B.AsObject().Add('x', 1);
        Out := 'S=' + TxtO(S) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'C=' + TxtT(C) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('S={"k":"c","x":1}@c ; B={"k":"c","x":1}@c ; C={"k":"c","x":1}@c ; R={"c":{"k":"c","x":1}}@', Out, 'Sel2_O_obj_MutB');
    end;

    [Test]
    procedure GetTyp_O_val_ReplC()
    var
        S: JsonValue;
        R: JsonObject;
        B: JsonToken;
        C: JsonValue;
        Out: Text;
    begin
        S.SetValue('c');
        R.Add('c', S);
        R.Get('c', B);
        C := B.AsValue();
        C.SetValue('mod');
        Out := 'S=' + TxtV(S) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'C=' + TxtV(C) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('S="c"@c ; B="c"@c ; C="mod"@ ; R={"c":"c"}@', Out, 'GetTyp_O_val_ReplC');
    end;

    [Test]
    procedure Get2Bef_O_obj_ReplA()
    var
        S: JsonObject;
        R: JsonObject;
        A: JsonToken;
        B: JsonToken;
        G: array[3] of JsonToken;
        H2: array[3] of JsonToken;
        Out: Text;
    begin
        S.Add('k', 'c');
        R.Add('c', S);
        R.Get('c', A);
        R.Get('c', B);
        G[2] := A;
        CopyArray(H2, G, 1);
        A.ReadFrom('{"rf":1}');
        Out := 'S=' + TxtO(S) + ' ; ' + 'A=' + TxtT(A) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'C=' + TxtT(H2[2]) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('S={"k":"c"}@c ; A={"rf":1}@ ; B={"k":"c"}@c ; C={"k":"c"}@c ; R={"c":{"k":"c"}}@', Out, 'Get2Bef_O_obj_ReplA');
    end;

    [Test]
    procedure GetAsgAft_O_val_ReplA()
    var
        S: JsonValue;
        R: JsonObject;
        A: JsonToken;
        B: JsonToken;
        G: array[3] of JsonToken;
        H2: array[3] of JsonToken;
        Out: Text;
    begin
        S.SetValue('c');
        R.Add('c', S);
        R.Get('c', A);
        G[2] := A;
        CopyArray(H2, G, 1);
        B := A;
        A.ReadFrom('"rf"');
        Out := 'S=' + TxtV(S) + ' ; ' + 'A=' + TxtT(A) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'C=' + TxtT(H2[2]) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('S="c"@c ; A="rf"@ ; B="rf"@ ; C="c"@c ; R={"c":"c"}@', Out, 'GetAsgAft_O_val_ReplA');
    end;

    [Test]
    procedure Get2Aft_A_obj_ReplC()
    var
        S: JsonObject;
        RA: JsonArray;
        A: JsonToken;
        B: JsonToken;
        G: array[3] of JsonToken;
        H2: array[3] of JsonToken;
        Out: Text;
    begin
        S.Add('k', 'c');
        RA.Add(S);
        RA.Get(0, A);
        G[2] := A;
        CopyArray(H2, G, 1);
        RA.Get(0, B);
        H2[2].ReadFrom('{"rf":1}');
        Out := 'S=' + TxtO(S) + ' ; ' + 'A=' + TxtT(A) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'C=' + TxtT(H2[2]) + ' ; ' + 'RA=' + TxtA(RA);
        Assert.AreEqual('S={"k":"c"}@[0] ; A={"k":"c"}@[0] ; B={"k":"c"}@[0] ; C={"rf":1}@ ; RA=[{"k":"c"}]@', Out, 'Get2Aft_A_obj_ReplC');
    end;

    [Test]
    procedure AsTokBef_JO_MemO_ReplB()
    var
        G: array[3] of JsonObject;
        H2: array[3] of JsonObject;
        A: JsonObject;
        R: JsonObject;
        B: JsonToken;
        Out: Text;
    begin
        A.Add('k', 'b');
        R.Add('g', A);
        B := A.AsToken();
        G[2] := A;
        CopyArray(H2, G, 1);
        B.ReadFrom('{"rf":1}');
        Out := 'A=' + TxtO(A) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'C=' + TxtO(H2[2]) + ' ; ' + 'G=' + TxtO(G[2]) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('A={"k":"b"}@g ; B={"rf":1}@ ; C={"k":"b"}@g ; G={"k":"b"}@g ; R={"g":{"k":"b"}}@', Out, 'AsTokBef_JO_MemO_ReplB');
    end;

    [Test]
    procedure AsTokAftC_JO_MemO_ReplB()
    var
        G: array[3] of JsonObject;
        H2: array[3] of JsonObject;
        A: JsonObject;
        R: JsonObject;
        B: JsonToken;
        Out: Text;
    begin
        A.Add('k', 'b');
        R.Add('g', A);
        G[2] := A;
        CopyArray(H2, G, 1);
        B := H2[2].AsToken();
        B.ReadFrom('{"rf":1}');
        Out := 'A=' + TxtO(A) + ' ; ' + 'B=' + TxtT(B) + ' ; ' + 'C=' + TxtO(H2[2]) + ' ; ' + 'G=' + TxtO(G[2]) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('A={"k":"b"}@g ; B={"rf":1}@ ; C={"k":"b"}@g ; G={"k":"b"}@g ; R={"g":{"k":"b"}}@', Out, 'AsTokAftC_JO_MemO_ReplB');
    end;

    [Test]
    procedure AsgAftC_JV_MemO_ReplC()
    var
        G: array[3] of JsonValue;
        H2: array[3] of JsonValue;
        A: JsonValue;
        R: JsonObject;
        B: JsonValue;
        Out: Text;
    begin
        A.SetValue('b');
        R.Add('g', A);
        G[2] := A;
        CopyArray(H2, G, 1);
        B := H2[2];
        H2[2].SetValue('mod');
        Out := 'A=' + TxtV(A) + ' ; ' + 'B=' + TxtV(B) + ' ; ' + 'C=' + TxtV(H2[2]) + ' ; ' + 'G=' + TxtV(G[2]) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('A="b"@g ; B="mod"@ ; C="mod"@ ; G="b"@g ; R={"g":"b"}@', Out, 'AsgAftC_JV_MemO_ReplC');
    end;

    [Test]
    procedure TwoAsTok_JO_Root_Repla()
    var
        Ga: array[3] of JsonObject;
        Gb: array[3] of JsonObject;
        Gc: array[3] of JsonToken;
        Gd: array[3] of JsonToken;
        Out: Text;
    begin
        Ga[2].Add('k', 'b');
        CopyArray(Gb, Ga, 1);
        Gc[2] := Gb[2].AsToken();
        CopyArray(Gd, Gc, 1);
        Ga[2].ReadFrom('{"rf":1}');
        Out := 'a=' + TxtO(Ga[2]) + ' ; ' + 'b=' + TxtO(Gb[2]) + ' ; ' + 'c=' + TxtT(Gc[2]) + ' ; ' + 'd=' + TxtT(Gd[2]);
        Assert.AreEqual('a={"rf":1}@ ; b={"k":"b"}@ ; c={"k":"b"}@ ; d={"k":"b"}@', Out, 'TwoAsTok_JO_Root_Repla');
    end;

    [Test]
    procedure TwoAsTok_JO_Root_Muta()
    var
        Ga: array[3] of JsonObject;
        Gb: array[3] of JsonObject;
        Gc: array[3] of JsonToken;
        Gd: array[3] of JsonToken;
        Out: Text;
    begin
        Ga[2].Add('k', 'b');
        CopyArray(Gb, Ga, 1);
        Gc[2] := Gb[2].AsToken();
        CopyArray(Gd, Gc, 1);
        Ga[2].Add('x', 1);
        Out := 'a=' + TxtO(Ga[2]) + ' ; ' + 'b=' + TxtO(Gb[2]) + ' ; ' + 'c=' + TxtT(Gc[2]) + ' ; ' + 'd=' + TxtT(Gd[2]);
        Assert.AreEqual('a={"k":"b","x":1}@ ; b={"k":"b","x":1}@ ; c={"k":"b","x":1}@ ; d={"k":"b","x":1}@', Out, 'TwoAsTok_JO_Root_Muta');
    end;

    [Test]
    procedure TwoPlain_JT_MemO_Replb()
    var
        Ga: array[3] of JsonToken;
        Gb: array[3] of JsonToken;
        R: JsonObject;
        Gc: array[3] of JsonToken;
        Gd: array[3] of JsonToken;
        Out: Text;
    begin
        Ga[2].ReadFrom('{"k":"b"}');
        R.Add('g', Ga[2]);
        CopyArray(Gb, Ga, 1);
        Gc[2] := Gb[2];
        CopyArray(Gd, Gc, 1);
        Gb[2].ReadFrom('{"rf":1}');
        Out := 'a=' + TxtT(Ga[2]) + ' ; ' + 'b=' + TxtT(Gb[2]) + ' ; ' + 'c=' + TxtT(Gc[2]) + ' ; ' + 'd=' + TxtT(Gd[2]) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('a={"k":"b"}@g ; b={"rf":1}@ ; c={"rf":1}@ ; d={"k":"b"}@g ; R={"g":{"k":"b"}}@', Out, 'TwoPlain_JT_MemO_Replb');
    end;

    [Test]
    procedure TwoGet_O_obj_Repld()
    var
        S: JsonObject;
        R: JsonObject;
        Ga: array[3] of JsonToken;
        Gb: array[3] of JsonToken;
        Gc: array[3] of JsonToken;
        Gd: array[3] of JsonToken;
        A: JsonToken;
        C: JsonToken;
        Out: Text;
    begin
        S.Add('k', 'c');
        R.Add('c', S);
        R.Get('c', A);
        Ga[2] := A;
        CopyArray(Gb, Ga, 1);
        R.Get('c', C);
        Gc[2] := C;
        CopyArray(Gd, Gc, 1);
        Gd[2].ReadFrom('{"rf":1}');
        Out := 'S=' + TxtO(S) + ' ; ' + 'a=' + TxtT(A) + ' ; ' + 'b=' + TxtT(Gb[2]) + ' ; ' + 'c=' + TxtT(C) + ' ; ' + 'd=' + TxtT(Gd[2]) + ' ; ' + 'R=' + TxtO(R);
        Assert.AreEqual('S={"k":"c"}@c ; a={"k":"c"}@c ; b={"k":"c"}@c ; c={"k":"c"}@c ; d={"rf":1}@ ; R={"c":{"k":"c"}}@', Out, 'TwoGet_O_obj_Repld');
    end;

    [Test]
    procedure Search_CopyArr_JO_Root_src()
    var
        G: array[3] of JsonObject;
        Ga: array[3] of JsonObject;
        LS: List of [JsonObject];
        Out: Text;
    begin
        G[2].Add('k', 'b');
        CopyArray(Ga, G, 1);
        LS.Add(G[2]);
        Out := 'hasSame=' + Format(LS.Contains(G[2])) + ' hasOther=' + Format(LS.Contains(Ga[2])) + ' idxSame=' + Format(LS.IndexOf(G[2])) + ' idxOther=' + Format(LS.IndexOf(Ga[2])) + ' rmOther=' + Format(LS.Remove(Ga[2])) + ' n=' + Format(LS.Count());
        Assert.AreEqual('hasSame=Yes hasOther=Yes idxSame=1 idxOther=1 rmOther=Yes n=0', Out, 'Search_CopyArr_JO_Root_src');
    end;

    [Test]
    procedure Search_ByValArr_JT_MemO_cpy()
    var
        G: array[3] of JsonToken;
        R: JsonObject;
        LS: List of [JsonToken];
    begin
        G[2].ReadFrom('{"k":"b"}');
        R.Add('g', G[2]);
        Search_ByValArr_JT_MemO_cpy_C(G, G, R);
    end;

    local procedure Search_ByValArr_JT_MemO_cpy_C(var G: array[3] of JsonToken; Ga: array[3] of JsonToken; var R: JsonObject)
    var
        LS: List of [JsonToken];
        Out: Text;
    begin
        LS.Add(Ga[2]);
        Out := 'hasSame=' + Format(LS.Contains(Ga[2])) + ' hasOther=' + Format(LS.Contains(G[2])) + ' idxSame=' + Format(LS.IndexOf(Ga[2])) + ' idxOther=' + Format(LS.IndexOf(G[2])) + ' rmOther=' + Format(LS.Remove(G[2])) + ' n=' + Format(LS.Count());
        Assert.AreEqual('hasSame=Yes hasOther=Yes idxSame=1 idxOther=1 rmOther=Yes n=0', Out, 'Search_ByValArr_JT_MemO_cpy');
    end;

    [Test]
    procedure Fmt_CopyArr_JA_Fresh()
    var
        G: array[3] of JsonArray;
        Ga: array[3] of JsonArray;
        Out: Text;
    begin
        CopyArray(Ga, G, 1);
        Out += 'A f=' + Fmt(G[2]) + ' f9=' + Fmt9(G[2]) + ' w=' + TxtA(G[2]) + ' ; ';
        Out += 'B f=' + Fmt(Ga[2]) + ' f9=' + Fmt9(Ga[2]) + ' w=' + TxtA(Ga[2]) + ' ; ';
        Assert.AreEqual('A f=[] f9=E:Standard format number 9 does not exist for the type ''JsonArray''. w=[]@ ; B f=[] f9=E:Standard format number 9 does not exist for the type ''JsonArray''. w=[]@ ; ', Out, 'Fmt_CopyArr_JA_Fresh');
    end;

    // A scalar added with Add, Insert, Set or Replace: the container holds the variable's own value, so Path and IndexOf
    // answer the member's place. Format(..., 0, 9) of a Json value or token nobody assigned raises.

    [Test]
    procedure Add_Object()
    var
        V: JsonValue;
        R: JsonObject;
        Out: Text;
    begin
        V.SetValue('b');
        R.Add('g', V); Out := P(V) + Format(R);
        Assert.AreEqual('[g]{"g":"b"}', Out, 'Add_Object');
    end;

    [Test]
    procedure Add_Array()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b');
        A.Add('x'); A.Add(V); Out := P(V) + Format(A);
        Assert.AreEqual('[[1]]["x","b"]', Out, 'Add_Array');
    end;

    [Test]
    procedure Insert_Array()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b');
        A.Add('x'); A.Insert(0, V); Out := P(V) + Format(A);
        Assert.AreEqual('[[0]]["b","x"]', Out, 'Insert_Array');
    end;

    [Test]
    procedure Insert_Array_Later()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b');
        A.Add('x'); A.Insert(1, V); A.Insert(0, 'y'); Out := P(V) + Format(A);
        Assert.AreEqual('[[2]]["y","x","b"]', Out, 'Insert_Array_Later');
    end;

    [Test]
    procedure Set_Array()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b');
        A.Add('x'); A.Add('y'); A.Set(1, V); Out := P(V) + Format(A);
        Assert.AreEqual('[[1]]["x","b"]', Out, 'Set_Array');
    end;

    [Test]
    procedure Replace_Object()
    var
        V: JsonValue;
        R: JsonObject;
        Out: Text;
    begin
        V.SetValue('b');
        R.Add('g', 1); R.Replace('g', V); Out := P(V) + Format(R);
        Assert.AreEqual('[g]{"g":"b"}', Out, 'Replace_Object');
    end;

    [Test]
    procedure Add_TwoContainers()
    var
        V: JsonValue;
        R: JsonObject;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b');
        R.Add('g', V); A.Add(V); Out := P(V) + Format(R) + Format(A);
        Assert.AreEqual('[g]{"g":"b"}["b"]', Out, 'Add_TwoContainers');
    end;

    [Test]
    procedure Add_TwoKeys()
    var
        V: JsonValue;
        R: JsonObject;
        Out: Text;
    begin
        V.SetValue('b');
        R.Add('g', V); R.Add('h', V); Out := P(V) + Format(R);
        Assert.AreEqual('[g]{"g":"b","h":"b"}', Out, 'Add_TwoKeys');
    end;

    [Test]
    procedure Add_Remove()
    var
        V: JsonValue;
        R: JsonObject;
        Out: Text;
    begin
        V.SetValue('b');
        R.Add('g', V); R.Remove('g'); Out := P(V) + Format(R);
        Assert.AreEqual('[]{}', Out, 'Add_Remove');
    end;

    [Test]
    procedure Add_Remove_AddOther()
    var
        V: JsonValue;
        R: JsonObject;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b');
        R.Add('g', V); R.Remove('g'); A.Add(V); Out := P(V) + Format(A);
        Assert.AreEqual('[[0]]["b"]', Out, 'Add_Remove_AddOther');
    end;

    [Test]
    procedure Add_ReplacedByOther()
    var
        V: JsonValue;
        R: JsonObject;
        Out: Text;
    begin
        V.SetValue('b');
        R.Add('g', V); R.Replace('g', 2); Out := P(V) + Format(R);
        Assert.AreEqual('[]{"g":2}', Out, 'Add_ReplacedByOther');
    end;

    [Test]
    procedure Set_Over_Added()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b');
        A.Add(V); A.Set(0, 2); Out := P(V) + Format(A);
        Assert.AreEqual('[][2]', Out, 'Set_Over_Added');
    end;

    [Test]
    procedure RemoveAt_Added()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b');
        A.Add(V); A.RemoveAt(0); Out := P(V) + Format(A);
        Assert.AreEqual('[][]', Out, 'RemoveAt_Added');
    end;

    [Test]
    procedure Add_NestedLater()
    var
        V: JsonValue;
        R: JsonObject;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b');
        A.Add(V); R.Add('g', A); Out := P(V) + Format(R);
        Assert.AreEqual('[g[0]]{"g":["b"]}', Out, 'Add_NestedLater');
    end;

    [Test]
    procedure Add_NeverUsed()
    var
        V: JsonValue;
        N: JsonValue;
        R: JsonObject;
        Out: Text;
    begin
        V.SetValue('b');
        R.Add('g', N); Out := P(N) + Format(R);
        Assert.AreEqual('[g]{"g":null}', Out, 'Add_NeverUsed');
    end;

    [Test]
    procedure Add_Null()
    var
        V: JsonValue;
        N: JsonValue;
        R: JsonObject;
        Out: Text;
    begin
        V.SetValue('b');
        N.SetValueToNull(); R.Add('g', N); Out := P(N) + Format(R);
        Assert.AreEqual('[g]{"g":null}', Out, 'Add_Null');
    end;

    [Test]
    procedure Add_ReadToken()
    var
        V: JsonValue;
        T: JsonToken;
        R: JsonObject;
        Out: Text;
    begin
        V.SetValue('b');
        T.ReadFrom('"b"'); R.Add('g', T); Out := '[' + T.Path() + ']' + Format(R);
        Assert.AreEqual('[g]{"g":"b"}', Out, 'Add_ReadToken');
    end;

    [Test]
    procedure Add_TokenOfValue()
    var
        V: JsonValue;
        T: JsonToken;
        R: JsonObject;
        Out: Text;
    begin
        V.SetValue('b');
        T := V.AsToken(); R.Add('g', T); Out := P(V) + '[' + T.Path() + ']' + Format(R);
        Assert.AreEqual('[g][g]{"g":"b"}', Out, 'Add_TokenOfValue');
    end;

    [Test]
    procedure Add_NeverUsedToken()
    var
        V: JsonValue;
        T: JsonToken;
        R: JsonObject;
        Out: Text;
    begin
        V.SetValue('b');
        R.Add('g', T); Out := '[' + T.Path() + ']' + Format(R);
        Assert.AreEqual('[g]{"g":null}', Out, 'Add_NeverUsedToken');
    end;

    [Test]
    procedure Add_Clone()
    var
        V: JsonValue;
        T: JsonToken;
        R: JsonObject;
        Out: Text;
    begin
        V.SetValue('b');
        T := V.Clone(); R.Add('g', T); Out := P(V) + '[' + T.Path() + ']' + Format(R);
        Assert.AreEqual('[][g]{"g":"b"}', Out, 'Add_Clone');
    end;

    [Test]
    procedure Get_OfAdded()
    var
        V: JsonValue;
        T: JsonToken;
        R: JsonObject;
        Out: Text;
    begin
        V.SetValue('b');
        R.Add('g', V); R.Get('g', T); Out := P(V) + '[' + T.Path() + ']';
        Assert.AreEqual('[g][g]', Out, 'Get_OfAdded');
    end;

    [Test]
    procedure Add_SetValue_Add()
    var
        V: JsonValue;
        R: JsonObject;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b');
        R.Add('g', V); V.SetValue('m'); A.Add(V); Out := P(V) + Format(R) + Format(A);
        Assert.AreEqual('[[0]]{"g":"b"}["m"]', Out, 'Add_SetValue_Add');
    end;

    [Test]
    procedure Idx_Added_First()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b'); A.Add(V); Out := Format(A.IndexOf(V));
        Assert.AreEqual('0', Out, 'Idx_Added_First');
    end;

    [Test]
    procedure Idx_Added_AfterText()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b'); A.Add('x'); A.Add(V); Out := Format(A.IndexOf(V));
        Assert.AreEqual('1', Out, 'Idx_Added_AfterText');
    end;

    [Test]
    procedure Idx_Added_AfterEqual()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b'); A.Add('b'); A.Add(V); Out := Format(A.IndexOf(V));
        Assert.AreEqual('1', Out, 'Idx_Added_AfterEqual');
    end;

    [Test]
    procedure Idx_Added_AfterNumber()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b'); A.Add(1); A.Add(V); Out := Format(A.IndexOf(V));
        Assert.AreEqual('1', Out, 'Idx_Added_AfterNumber');
    end;

    [Test]
    procedure Idx_Added_Twice()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b'); A.Add(V); A.Add(V); Out := Format(A.IndexOf(V));
        Assert.AreEqual('0', Out, 'Idx_Added_Twice');
    end;

    [Test]
    procedure Idx_Added_AsToken()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b'); A.Add('x'); A.Add(V); Out := Format(A.IndexOf(V.AsToken()));
        Assert.AreEqual('1', Out, 'Idx_Added_AsToken');
    end;

    [Test]
    procedure Idx_Added_TokenBefore()
    var
        V: JsonValue;
        T: JsonToken;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b'); T := V.AsToken(); A.Add('x'); A.Add(V); Out := Format(A.IndexOf(T));
        Assert.AreEqual('1', Out, 'Idx_Added_TokenBefore');
    end;

    [Test]
    procedure Idx_Added_ThenSet()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b'); A.Add(V); V.SetValue('b'); Out := Format(A.IndexOf(V));
        Assert.AreEqual('-1', Out, 'Idx_Added_ThenSet');
    end;

    [Test]
    procedure Idx_Added_Inserted()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b'); A.Add('x'); A.Insert(0, V); Out := Format(A.IndexOf(V));
        Assert.AreEqual('0', Out, 'Idx_Added_Inserted');
    end;

    [Test]
    procedure Idx_NotAdded_Equal()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b'); A.Add('b'); Out := Format(A.IndexOf(V));
        Assert.AreEqual('-1', Out, 'Idx_NotAdded_Equal');
    end;

    [Test]
    procedure Idx_NotAdded_Other()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b'); A.Add('x'); Out := Format(A.IndexOf(V));
        Assert.AreEqual('-1', Out, 'Idx_NotAdded_Other');
    end;

    [Test]
    procedure Idx_SecondContainer()
    var
        V: JsonValue;
        R: JsonObject;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b'); R.Add('g', V); A.Add('x'); A.Add(V); Out := Format(A.IndexOf(V));
        Assert.AreEqual('-1', Out, 'Idx_SecondContainer');
    end;

    [Test]
    procedure Idx_GetOfAdded()
    var
        V: JsonValue;
        T: JsonToken;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue('b'); A.Add('x'); A.Add(V); A.Get(1, T); Out := Format(A.IndexOf(T));
        Assert.AreEqual('1', Out, 'Idx_GetOfAdded');
    end;

    [Test]
    procedure Idx_GetOfTextAfterText()
    var
        T: JsonToken;
        A: JsonArray;
        Out: Text;
    begin
        A.Add('x'); A.Add('b'); A.Get(1, T); Out := Format(A.IndexOf(T));
        Assert.AreEqual('1', Out, 'Idx_GetOfTextAfterText');
    end;

    [Test]
    procedure Idx_GetOfTextAfterEqual()
    var
        T: JsonToken;
        A: JsonArray;
        Out: Text;
    begin
        A.Add('b'); A.Add('b'); A.Get(1, T); Out := Format(A.IndexOf(T));
        Assert.AreEqual('1', Out, 'Idx_GetOfTextAfterEqual');
    end;

    [Test]
    procedure Idx_Number()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValue(5); A.Add(4); A.Add(V); Out := Format(A.IndexOf(V));
        Assert.AreEqual('1', Out, 'Idx_Number');
    end;

    [Test]
    procedure Idx_Null()
    var
        V: JsonValue;
        A: JsonArray;
        Out: Text;
    begin
        V.SetValueToNull(); A.Add(4); A.Add(V); Out := Format(A.IndexOf(V));
        Assert.AreEqual('1', Out, 'Idx_Null');
    end;

    [Test]
    procedure Fmt0_JV_Fresh()
    var
        V: JsonValue;
        Out: Text;
    begin
         Out := Format(V, 0, 0);
        Assert.AreEqual('null', Out, 'Fmt0_JV_Fresh');
    end;

    [Test]
    procedure Fmt9_JV_Fresh()
    var
        V: JsonValue;
        Out: Text;
    begin
        Out := Fmt9(V);
        Assert.AreEqual('E:Standard format number 9 does not exist for the type ''JsonValue''.', Out, 'Fmt9_JV_Fresh');
    end;

    [Test]
    procedure Fmt0_JT_Fresh()
    var
        T: JsonToken;
        Out: Text;
    begin
         Out := Format(T, 0, 0);
        Assert.AreEqual('null', Out, 'Fmt0_JT_Fresh');
    end;

    [Test]
    procedure Fmt9_JT_Fresh()
    var
        T: JsonToken;
        Out: Text;
    begin
        Out := Fmt9(T);
        Assert.AreEqual('E:Standard format number 9 does not exist for the type ''JsonToken''.', Out, 'Fmt9_JT_Fresh');
    end;

    [Test]
    procedure Fmt0_JT_FreshTouched()
    var
        T: JsonToken;
        Out: Text;
    begin
        if T.IsValue() then; Out := Format(T, 0, 0);
        Assert.AreEqual('null', Out, 'Fmt0_JT_FreshTouched');
    end;

    [Test]
    procedure Fmt9_JT_FreshTouched()
    var
        T: JsonToken;
        Out: Text;
    begin
        if T.IsValue() then; Out := Fmt9(T);
        Assert.AreEqual('E:Standard format number 9 does not exist for the type ''JsonToken''.', Out, 'Fmt9_JT_FreshTouched');
    end;

    [Test]
    procedure Fmt0_JT_ReadNull()
    var
        T: JsonToken;
        Out: Text;
    begin
        T.ReadFrom('null'); Out := Format(T, 0, 0);
        Assert.AreEqual('null', Out, 'Fmt0_JT_ReadNull');
    end;

    [Test]
    procedure Fmt9_JT_ReadNull()
    var
        T: JsonToken;
        Out: Text;
    begin
        T.ReadFrom('null'); Out := Fmt9(T);
        Assert.AreEqual('E:Standard format number 9 does not exist for the type ''JsonToken''.', Out, 'Fmt9_JT_ReadNull');
    end;

    [Test]
    procedure Idx_CopiedFreshToken()
    var
        A: JsonArray;
        T2: array[1] of JsonToken;
        U2: array[1] of JsonToken;
        Out: Text;
    begin
        A.Add('x'); CopyArray(U2, T2, 1); Out := Format(A.IndexOf(U2[1]));
        Assert.AreEqual('-1', Out, 'Idx_CopiedFreshToken');
    end;

    [Test]
    procedure Idx_FreshToken()
    var
        A: JsonArray;
        T2: array[1] of JsonToken;
        Out: Text;
    begin
        A.Add('x'); Out := Format(A.IndexOf(T2[1]));
        Assert.AreEqual('-1', Out, 'Idx_FreshToken');
    end;

    local procedure P(X: JsonValue): Text
    begin
        exit('[' + X.Path() + ']');
    end;

    local procedure TxtO(X: JsonObject): Text
    var
        R: Text;
    begin
        if not X.WriteTo(R) then
            R := '<wf>';
        exit(R + '@' + X.Path());
    end;

    local procedure TxtA(X: JsonArray): Text
    var
        R: Text;
    begin
        if not X.WriteTo(R) then
            R := '<wf>';
        exit(R + '@' + X.Path());
    end;

    local procedure TxtV(X: JsonValue): Text
    var
        R: Text;
    begin
        if not X.WriteTo(R) then
            R := '<wf>';
        exit(R + '@' + X.Path());
    end;

    local procedure TxtT(X: JsonToken): Text
    var
        R: Text;
    begin
        if not X.WriteTo(R) then
            R := '<wf>';
        exit(R + '@' + X.Path());
    end;

    local procedure Fmt(X: Variant): Text
    var
        R: Text;
    begin
        if TryFmt(X, 0, R) then
            exit(R);
        exit('E:' + GetLastErrorText());
    end;

    local procedure Fmt9(X: Variant): Text
    var
        R: Text;
    begin
        if TryFmt(X, 9, R) then
            exit(R);
        exit('E:' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryFmt(X: Variant; No: Integer; var R: Text)
    begin
        R := Format(X, 0, No);
    end;
}
