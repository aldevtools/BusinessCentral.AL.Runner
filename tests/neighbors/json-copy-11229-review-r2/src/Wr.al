codeunit 50102 "RT Wr"
{
    Subtype = Test;

    var
        GTok: JsonToken;
        GVal: JsonValue;
        GObj: JsonObject;

    local procedure GetTok(): JsonToken
    begin
        exit(GTok);
    end;

    local procedure GetVal(): JsonValue
    begin
        exit(GVal);
    end;

    local procedure GetObj(): JsonObject
    begin
        exit(GObj);
    end;

    local procedure TT(X: JsonToken): Text
    var
        R: Text;
    begin
        X.WriteTo(R);
        exit(R + '@' + X.Path());
    end;

    local procedure TV(X: JsonValue): Text
    var
        R: Text;
    begin
        X.WriteTo(R);
        exit(R + '@' + X.Path());
    end;

    local procedure TOb(X: JsonObject): Text
    var
        R: Text;
    begin
        X.WriteTo(R);
        exit(R + '@' + X.Path());
    end;

    [Test]
    procedure W_Tok_MemGet_Rf()
    var
        R: JsonObject;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.Add('k', 'b');
        R.Get('k', GTok);
        GetTok().ReadFrom('"m"');
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_MemGet_RfUsed()
    var
        R: JsonObject;
        B: Boolean;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.Add('k', 'b');
        R.Get('k', GTok);
        B := GetTok().ReadFrom('"m"');
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_MemGet_RfBad()
    var
        R: JsonObject;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.Add('k', 'b');
        R.Get('k', GTok);
        if GetTok().ReadFrom('{') then;
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G="b"@k ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_Root_Rf()
    var
        R: JsonObject;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GTok.ReadFrom('"b"');
        GetTok().ReadFrom('"m"');
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_Root_RfUsed()
    var
        R: JsonObject;
        B: Boolean;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GTok.ReadFrom('"b"');
        B := GetTok().ReadFrom('"m"');
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_Root_RfBad()
    var
        R: JsonObject;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GTok.ReadFrom('"b"');
        if GetTok().ReadFrom('{') then;
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G="b"@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_Added_Rf()
    var
        R: JsonObject;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GTok.ReadFrom('"b"');
        R.Add('k', GTok);
        GetTok().ReadFrom('"m"');
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_Added_RfUsed()
    var
        R: JsonObject;
        B: Boolean;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GTok.ReadFrom('"b"');
        R.Add('k', GTok);
        B := GetTok().ReadFrom('"m"');
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_Added_RfBad()
    var
        R: JsonObject;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GTok.ReadFrom('"b"');
        R.Add('k', GTok);
        if GetTok().ReadFrom('{') then;
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G="b"@k ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_MemObj_Rf()
    var
        R: JsonObject;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.ReadFrom('{"k":{"a":1}}');
        R.Get('k', GTok);
        GetTok().ReadFrom('"m"');
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={"k":{"a":1}}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_MemObj_RfUsed()
    var
        R: JsonObject;
        B: Boolean;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.ReadFrom('{"k":{"a":1}}');
        R.Get('k', GTok);
        B := GetTok().ReadFrom('"m"');
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={"k":{"a":1}}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_MemObj_RfBad()
    var
        R: JsonObject;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.ReadFrom('{"k":{"a":1}}');
        R.Get('k', GTok);
        if GetTok().ReadFrom('{') then;
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G={"a":1}@k ; R={"k":{"a":1}}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_Fresh_Rf()
    var
        R: JsonObject;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GetTok().ReadFrom('"m"');
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_Fresh_RfUsed()
    var
        R: JsonObject;
        B: Boolean;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        B := GetTok().ReadFrom('"m"');
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Tok_Fresh_RfBad()
    var
        R: JsonObject;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        if GetTok().ReadFrom('{') then;
        Out := 'G=' + TT(GTok) + ' ; R=' + TOb(R);
        if Out <> 'G=null@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Val_MemGet_Rf()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.Add('k', 'b');
        R.Get('k', T);
        GVal := T.AsValue();
        GetVal().ReadFrom('"m"');
        Out := 'G=' + TV(GVal) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Val_MemGet_SetV()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.Add('k', 'b');
        R.Get('k', T);
        GVal := T.AsValue();
        GetVal().SetValue('m');
        Out := 'G=' + TV(GVal) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Val_MemGet_SetN()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.Add('k', 'b');
        R.Get('k', T);
        GVal := T.AsValue();
        GetVal().SetValueToNull();
        Out := 'G=' + TV(GVal) + ' ; R=' + TOb(R);
        if Out <> 'G=null@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Val_Root_Rf()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GVal.SetValue('b');
        GetVal().ReadFrom('"m"');
        Out := 'G=' + TV(GVal) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Val_Root_SetV()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GVal.SetValue('b');
        GetVal().SetValue('m');
        Out := 'G=' + TV(GVal) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Val_Root_SetN()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GVal.SetValue('b');
        GetVal().SetValueToNull();
        Out := 'G=' + TV(GVal) + ' ; R=' + TOb(R);
        if Out <> 'G=null@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Val_Added_Rf()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GVal.SetValue('b');
        R.Add('k', GVal);
        GetVal().ReadFrom('"m"');
        Out := 'G=' + TV(GVal) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Val_Added_SetV()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GVal.SetValue('b');
        R.Add('k', GVal);
        GetVal().SetValue('m');
        Out := 'G=' + TV(GVal) + ' ; R=' + TOb(R);
        if Out <> 'G="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Val_Added_SetN()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GVal.SetValue('b');
        R.Add('k', GVal);
        GetVal().SetValueToNull();
        Out := 'G=' + TV(GVal) + ' ; R=' + TOb(R);
        if Out <> 'G=null@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Obj_MemGet_Add()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.ReadFrom('{"k":{"a":1}}');
        R.Get('k', T);
        GObj := T.AsObject();
        GetObj().Add('m', 1);
        Out := 'G=' + TOb(GObj) + ' ; R=' + TOb(R);
        if Out <> 'G={"a":1,"m":1}@k ; R={"k":{"a":1,"m":1}}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Obj_MemGet_Rf()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.ReadFrom('{"k":{"a":1}}');
        R.Get('k', T);
        GObj := T.AsObject();
        GetObj().ReadFrom('{"m":1}');
        Out := 'G=' + TOb(GObj) + ' ; R=' + TOb(R);
        if Out <> 'G={"m":1}@ ; R={"k":{"a":1}}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Obj_Root_Add()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GObj.Add('a', 1);
        GetObj().Add('m', 1);
        Out := 'G=' + TOb(GObj) + ' ; R=' + TOb(R);
        if Out <> 'G={"a":1,"m":1}@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Obj_Root_Rf()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GObj.Add('a', 1);
        GetObj().ReadFrom('{"m":1}');
        Out := 'G=' + TOb(GObj) + ' ; R=' + TOb(R);
        if Out <> 'G={"m":1}@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Obj_Added_Add()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GObj.Add('a', 1);
        R.Add('k', GObj);
        GetObj().Add('m', 1);
        Out := 'G=' + TOb(GObj) + ' ; R=' + TOb(R);
        if Out <> 'G={"a":1,"m":1}@k ; R={"k":{"a":1,"m":1}}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Obj_Added_Rf()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GObj.Add('a', 1);
        R.Add('k', GObj);
        GetObj().ReadFrom('{"m":1}');
        Out := 'G=' + TOb(GObj) + ' ; R=' + TOb(R);
        if Out <> 'G={"m":1}@ ; R={"k":{"a":1}}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Obj_Fresh_Add()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GetObj().Add('m', 1);
        Out := 'G=' + TOb(GObj) + ' ; R=' + TOb(R);
        if Out <> 'G={"m":1}@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Obj_Fresh_Rf()
    var
        R: JsonObject;
        T: JsonToken;
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        GetObj().ReadFrom('{"m":1}');
        Out := 'G=' + TOb(GObj) + ' ; R=' + TOb(R);
        if Out <> 'G={"m":1}@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_List_MemGet_Rf()
    var
        R: JsonObject;
        S: JsonToken;
        N: JsonToken;
        L: List of [JsonToken];
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.Add('k', 'b');
        R.Get('k', S);
        L.Add(S);
        L.Get(1).ReadFrom('"m"');
        Out := 'S=' + TT(S) + ' ; C=' + TT(L.Get(1)) + ' ; R=' + TOb(R);
        if Out <> 'S="m"@ ; C="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_List_Root_Rf()
    var
        R: JsonObject;
        S: JsonToken;
        N: JsonToken;
        L: List of [JsonToken];
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        S.ReadFrom('"b"');
        L.Add(S);
        L.Get(1).ReadFrom('"m"');
        Out := 'S=' + TT(S) + ' ; C=' + TT(L.Get(1)) + ' ; R=' + TOb(R);
        if Out <> 'S="m"@ ; C="m"@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_List_Added_Rf()
    var
        R: JsonObject;
        S: JsonToken;
        N: JsonToken;
        L: List of [JsonToken];
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        S.ReadFrom('"b"');
        R.Add('k', S);
        L.Add(S);
        L.Get(1).ReadFrom('"m"');
        Out := 'S=' + TT(S) + ' ; C=' + TT(L.Get(1)) + ' ; R=' + TOb(R);
        if Out <> 'S="m"@ ; C="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_List_MemOnlyColl_Rf()
    var
        R: JsonObject;
        S: JsonToken;
        N: JsonToken;
        L: List of [JsonToken];
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.Add('k', 'b');
        R.Get('k', N);
        L.Add(N);
        L.Get(1).ReadFrom('"m"');
        Out := 'C=' + TT(L.Get(1)) + ' ; R=' + TOb(R);
        if Out <> 'C="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Dict_MemGet_Rf()
    var
        R: JsonObject;
        S: JsonToken;
        N: JsonToken;
        D: Dictionary of [Text, JsonToken];
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.Add('k', 'b');
        R.Get('k', S);
        D.Add('a', S);
        D.Get('a').ReadFrom('"m"');
        Out := 'S=' + TT(S) + ' ; C=' + TT(D.Get('a')) + ' ; R=' + TOb(R);
        if Out <> 'S="m"@ ; C="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Dict_Root_Rf()
    var
        R: JsonObject;
        S: JsonToken;
        N: JsonToken;
        D: Dictionary of [Text, JsonToken];
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        S.ReadFrom('"b"');
        D.Add('a', S);
        D.Get('a').ReadFrom('"m"');
        Out := 'S=' + TT(S) + ' ; C=' + TT(D.Get('a')) + ' ; R=' + TOb(R);
        if Out <> 'S="m"@ ; C="m"@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Dict_Added_Rf()
    var
        R: JsonObject;
        S: JsonToken;
        N: JsonToken;
        D: Dictionary of [Text, JsonToken];
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        S.ReadFrom('"b"');
        R.Add('k', S);
        D.Add('a', S);
        D.Get('a').ReadFrom('"m"');
        Out := 'S=' + TT(S) + ' ; C=' + TT(D.Get('a')) + ' ; R=' + TOb(R);
        if Out <> 'S="m"@ ; C="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_Dict_MemOnlyColl_Rf()
    var
        R: JsonObject;
        S: JsonToken;
        N: JsonToken;
        D: Dictionary of [Text, JsonToken];
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        R.Add('k', 'b');
        R.Get('k', N);
        D.Add('a', N);
        D.Get('a').ReadFrom('"m"');
        Out := 'C=' + TT(D.Get('a')) + ' ; R=' + TOb(R);
        if Out <> 'C="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_LstV_Root_SetV()
    var
        R: JsonObject;
        S: JsonValue;
        L: List of [JsonValue];
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        S.SetValue('b');
        L.Add(S);
        L.Get(1).SetValue('m');
        Out := 'S=' + TV(S) + ' ; C=' + TV(L.Get(1)) + ' ; R=' + TOb(R);
        if Out <> 'S="m"@ ; C="m"@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_LstV_Added_SetV()
    var
        R: JsonObject;
        S: JsonValue;
        L: List of [JsonValue];
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        S.SetValue('b');
        R.Add('k', S);
        L.Add(S);
        L.Get(1).SetValue('m');
        Out := 'S=' + TV(S) + ' ; C=' + TV(L.Get(1)) + ' ; R=' + TOb(R);
        if Out <> 'S="m"@ ; C="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_DicV_Root_SetV()
    var
        R: JsonObject;
        S: JsonValue;
        D: Dictionary of [Text, JsonValue];
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        S.SetValue('b');
        D.Add('a', S);
        D.Get('a').SetValue('m');
        Out := 'S=' + TV(S) + ' ; C=' + TV(D.Get('a')) + ' ; R=' + TOb(R);
        if Out <> 'S="m"@ ; C="m"@ ; R={}@' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure W_DicV_Added_SetV()
    var
        R: JsonObject;
        S: JsonValue;
        D: Dictionary of [Text, JsonValue];
        Out: Text;
    begin
        Clear(GTok);
        Clear(GVal);
        Clear(GObj);
        S.SetValue('b');
        R.Add('k', S);
        D.Add('a', S);
        D.Get('a').SetValue('m');
        Out := 'S=' + TV(S) + ' ; C=' + TV(D.Get('a')) + ' ; R=' + TOb(R);
        if Out <> 'S="m"@ ; C="m"@ ; R={"k":"b"}@' then
            Error('not the BC value, got <%1>', Out);
    end;

}
