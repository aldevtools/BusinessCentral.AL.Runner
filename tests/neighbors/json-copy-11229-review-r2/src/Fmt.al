codeunit 50100 "RT Fmt"
{
    Subtype = Test;

    local procedure ShwT(X: JsonToken): Text
    begin
        exit('9=' + FT(X, 9) + ' 0=' + FT(X, 0) + ' 1=' + FT(X, 1) + ' 2=' + FT(X, 2));
    end;

    local procedure FT(X: JsonToken; N: Integer): Text
    var
        R: Text;
    begin
        if TryT(X, N, R) then
            exit('<' + R + '>');
        exit('E<' + GetLastErrorText() + '>');
    end;

    [TryFunction]
    local procedure TryT(X: JsonToken; N: Integer; var R: Text)
    begin
        R := Format(X, 0, N);
    end;

    local procedure ShwV(X: JsonValue): Text
    begin
        exit('9=' + FV(X, 9) + ' 0=' + FV(X, 0) + ' 1=' + FV(X, 1) + ' 2=' + FV(X, 2));
    end;

    local procedure FV(X: JsonValue; N: Integer): Text
    var
        R: Text;
    begin
        if TryV(X, N, R) then
            exit('<' + R + '>');
        exit('E<' + GetLastErrorText() + '>');
    end;

    [TryFunction]
    local procedure TryV(X: JsonValue; N: Integer; var R: Text)
    begin
        R := Format(X, 0, N);
    end;

    [Test]
    procedure T_Never_Var()
    var
        X: JsonToken;
        Out: Text;
    begin
        Out := ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Never_Asg()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        Y := X;
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Never_Clone()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        Y := X.Clone();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Never_AsValue()
    var
        X: JsonToken;
        Y: JsonValue;
        Out: Text;
    begin
        Y := X.AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Never_Get()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Never_Sel()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Never_Each()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Never_ArrGet()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Read_Var()
    var
        X: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        Out := ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Read_Asg()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        Y := X;
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Read_Clone()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        Y := X.Clone();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Read_AsValue()
    var
        X: JsonToken;
        Y: JsonValue;
        Out: Text;
    begin
        if X.IsValue() then;
        Y := X.AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Read_Get()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Read_Sel()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Read_Each()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Read_ArrGet()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadPath_Var()
    var
        X: JsonToken;
        Out: Text;
    begin
        if X.Path() = '' then;
        Out := ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadPath_Asg()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        if X.Path() = '' then;
        Y := X;
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadPath_Clone()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        if X.Path() = '' then;
        Y := X.Clone();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadPath_AsValue()
    var
        X: JsonToken;
        Y: JsonValue;
        Out: Text;
    begin
        if X.Path() = '' then;
        Y := X.AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadPath_Get()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.Path() = '' then;
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadPath_Sel()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.Path() = '' then;
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadPath_Each()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.Path() = '' then;
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadPath_ArrGet()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.Path() = '' then;
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfFirst_Var()
    var
        X: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        Out := ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfFirst_Asg()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        Y := X;
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfFirst_Clone()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        Y := X.Clone();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfFirst_AsValue()
    var
        X: JsonToken;
        Y: JsonValue;
        Out: Text;
    begin
        X.ReadFrom('null');
        Y := X.AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfFirst_Get()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfFirst_Sel()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfFirst_Each()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfFirst_ArrGet()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Rf1Null_Var()
    var
        X: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        Out := ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Rf1Null_Asg()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        Y := X;
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Rf1Null_Clone()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        Y := X.Clone();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Rf1Null_AsValue()
    var
        X: JsonToken;
        Y: JsonValue;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        Y := X.AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Rf1Null_Get()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Rf1Null_Sel()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Rf1Null_Each()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_Rf1Null_ArrGet()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadRfNull_Var()
    var
        X: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        X.ReadFrom('null');
        Out := ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadRfNull_Asg()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        X.ReadFrom('null');
        Y := X;
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadRfNull_Clone()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        X.ReadFrom('null');
        Y := X.Clone();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadRfNull_AsValue()
    var
        X: JsonToken;
        Y: JsonValue;
        Out: Text;
    begin
        if X.IsValue() then;
        X.ReadFrom('null');
        Y := X.AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadRfNull_Get()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        X.ReadFrom('null');
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadRfNull_Sel()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        X.ReadFrom('null');
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadRfNull_Each()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        X.ReadFrom('null');
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_ReadRfNull_ArrGet()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsValue() then;
        X.ReadFrom('null');
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfNullRead_Var()
    var
        X: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsValue() then;
        Out := ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfNullRead_Asg()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsValue() then;
        Y := X;
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfNullRead_Clone()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsValue() then;
        Y := X.Clone();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfNullRead_AsValue()
    var
        X: JsonToken;
        Y: JsonValue;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsValue() then;
        Y := X.AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfNullRead_Get()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsValue() then;
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfNullRead_Sel()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsValue() then;
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfNullRead_Each()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsValue() then;
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfNullRead_ArrGet()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsValue() then;
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfBad_Var()
    var
        X: JsonToken;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        Out := ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfBad_Asg()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        Y := X;
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfBad_Clone()
    var
        X: JsonToken;
        Y: JsonToken;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        Y := X.Clone();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfBad_AsValue()
    var
        X: JsonToken;
        Y: JsonValue;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        Y := X.AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfBad_Get()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwT(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfBad_Sel()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfBad_Each()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure T_RfBad_ArrGet()
    var
        X: JsonToken;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Never_Var()
    var
        X: JsonValue;
        Out: Text;
    begin
        Out := ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Never_Asg()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        Y := X;
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Never_Clone()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        Y := X.Clone().AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Never_AsToken()
    var
        X: JsonValue;
        Y: JsonToken;
        Out: Text;
    begin
        Y := X.AsToken();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Never_Get()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Never_Sel()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Never_Each()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Never_ArrGet()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Read_Var()
    var
        X: JsonValue;
        Out: Text;
    begin
        if X.IsUndefined() then;
        Out := ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Read_Asg()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        if X.IsUndefined() then;
        Y := X;
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Read_Clone()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        if X.IsUndefined() then;
        Y := X.Clone().AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Read_AsToken()
    var
        X: JsonValue;
        Y: JsonToken;
        Out: Text;
    begin
        if X.IsUndefined() then;
        Y := X.AsToken();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Read_Get()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsUndefined() then;
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Read_Sel()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsUndefined() then;
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Read_Each()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsUndefined() then;
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Read_ArrGet()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsUndefined() then;
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadPath_Var()
    var
        X: JsonValue;
        Out: Text;
    begin
        if X.Path() = '' then;
        Out := ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadPath_Asg()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        if X.Path() = '' then;
        Y := X;
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadPath_Clone()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        if X.Path() = '' then;
        Y := X.Clone().AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadPath_AsToken()
    var
        X: JsonValue;
        Y: JsonToken;
        Out: Text;
    begin
        if X.Path() = '' then;
        Y := X.AsToken();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadPath_Get()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.Path() = '' then;
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadPath_Sel()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.Path() = '' then;
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadPath_Each()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.Path() = '' then;
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadPath_ArrGet()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.Path() = '' then;
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfFirst_Var()
    var
        X: JsonValue;
        Out: Text;
    begin
        X.ReadFrom('null');
        Out := ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfFirst_Asg()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.ReadFrom('null');
        Y := X;
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfFirst_Clone()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.ReadFrom('null');
        Y := X.Clone().AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfFirst_AsToken()
    var
        X: JsonValue;
        Y: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        Y := X.AsToken();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfFirst_Get()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfFirst_Sel()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfFirst_Each()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfFirst_ArrGet()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Rf1Null_Var()
    var
        X: JsonValue;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        Out := ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Rf1Null_Asg()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        Y := X;
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Rf1Null_Clone()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        Y := X.Clone().AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Rf1Null_AsToken()
    var
        X: JsonValue;
        Y: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        Y := X.AsToken();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Rf1Null_Get()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Rf1Null_Sel()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Rf1Null_Each()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Rf1Null_ArrGet()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('1');
        X.ReadFrom('null');
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadRfNull_Var()
    var
        X: JsonValue;
        Out: Text;
    begin
        if X.IsUndefined() then;
        X.ReadFrom('null');
        Out := ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadRfNull_Asg()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        if X.IsUndefined() then;
        X.ReadFrom('null');
        Y := X;
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadRfNull_Clone()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        if X.IsUndefined() then;
        X.ReadFrom('null');
        Y := X.Clone().AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadRfNull_AsToken()
    var
        X: JsonValue;
        Y: JsonToken;
        Out: Text;
    begin
        if X.IsUndefined() then;
        X.ReadFrom('null');
        Y := X.AsToken();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadRfNull_Get()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsUndefined() then;
        X.ReadFrom('null');
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadRfNull_Sel()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsUndefined() then;
        X.ReadFrom('null');
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadRfNull_Each()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsUndefined() then;
        X.ReadFrom('null');
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_ReadRfNull_ArrGet()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.IsUndefined() then;
        X.ReadFrom('null');
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfNullRead_Var()
    var
        X: JsonValue;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsUndefined() then;
        Out := ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfNullRead_Asg()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsUndefined() then;
        Y := X;
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfNullRead_Clone()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsUndefined() then;
        Y := X.Clone().AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfNullRead_AsToken()
    var
        X: JsonValue;
        Y: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsUndefined() then;
        Y := X.AsToken();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfNullRead_Get()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsUndefined() then;
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfNullRead_Sel()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsUndefined() then;
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfNullRead_Each()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsUndefined() then;
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfNullRead_ArrGet()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        if X.IsUndefined() then;
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfBad_Var()
    var
        X: JsonValue;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        Out := ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfBad_Asg()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        Y := X;
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfBad_Clone()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        Y := X.Clone().AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfBad_AsToken()
    var
        X: JsonValue;
        Y: JsonToken;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        Y := X.AsToken();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfBad_Get()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfBad_Sel()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfBad_Each()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_RfBad_ArrGet()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        if X.ReadFrom('{') then;
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNull_Var()
    var
        X: JsonValue;
        Out: Text;
    begin
        X.SetValueToNull();
        Out := ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNull_Asg()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.SetValueToNull();
        Y := X;
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNull_Clone()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.SetValueToNull();
        Y := X.Clone().AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNull_AsToken()
    var
        X: JsonValue;
        Y: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        Y := X.AsToken();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNull_Get()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNull_Sel()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNull_Each()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNull_ArrGet()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetUndef_Var()
    var
        X: JsonValue;
        Out: Text;
    begin
        X.SetValueToUndefined();
        Out := ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<undefined> 1=<undefined> 2=<undefined>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetUndef_Asg()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.SetValueToUndefined();
        Y := X;
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<undefined> 1=<undefined> 2=<undefined>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetUndef_Clone()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.SetValueToUndefined();
        Y := X.Clone().AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<undefined> 1=<undefined> 2=<undefined>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetUndef_AsToken()
    var
        X: JsonValue;
        Y: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        Y := X.AsToken();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<undefined> 1=<undefined> 2=<undefined>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetUndef_Get()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<undefined> 1=<undefined> 2=<undefined> src 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<undefined> 1=<undefined> 2=<undefined>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetUndef_Sel()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<undefined> 1=<undefined> 2=<undefined>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetUndef_Each()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<undefined> 1=<undefined> 2=<undefined>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetUndef_ArrGet()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<undefined> 1=<undefined> 2=<undefined> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<undefined> 1=<undefined> 2=<undefined> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<undefined> 1=<undefined> 2=<undefined>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNullRf_Var()
    var
        X: JsonValue;
        Out: Text;
    begin
        X.SetValueToNull();
        X.ReadFrom('null');
        Out := ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNullRf_Asg()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.SetValueToNull();
        X.ReadFrom('null');
        Y := X;
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNullRf_Clone()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.SetValueToNull();
        X.ReadFrom('null');
        Y := X.Clone().AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNullRf_AsToken()
    var
        X: JsonValue;
        Y: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        X.ReadFrom('null');
        Y := X.AsToken();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNullRf_Get()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        X.ReadFrom('null');
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNullRf_Sel()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        X.ReadFrom('null');
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNullRf_Each()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        X.ReadFrom('null');
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_SetNullRf_ArrGet()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        X.ReadFrom('null');
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Set1RfNull_Var()
    var
        X: JsonValue;
        Out: Text;
    begin
        X.SetValue(1);
        X.ReadFrom('null');
        Out := ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Set1RfNull_Asg()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.SetValue(1);
        X.ReadFrom('null');
        Y := X;
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Set1RfNull_Clone()
    var
        X: JsonValue;
        Y: JsonValue;
        Out: Text;
    begin
        X.SetValue(1);
        X.ReadFrom('null');
        Y := X.Clone().AsValue();
        Out := ShwV(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Set1RfNull_AsToken()
    var
        X: JsonValue;
        Y: JsonToken;
        Out: Text;
    begin
        X.SetValue(1);
        X.ReadFrom('null');
        Y := X.AsToken();
        Out := ShwT(Y);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Set1RfNull_Get()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1);
        X.ReadFrom('null');
        O.Add('k', X);
        O.Get('k', M);
        Out := ShwT(M) + ' src ' + ShwV(X);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> src 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Set1RfNull_Sel()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1);
        X.ReadFrom('null');
        O.Add('k', X);
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Set1RfNull_Each()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1);
        X.ReadFrom('null');
        A.Add(X);
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure V_Set1RfNull_ArrGet()
    var
        X: JsonValue;
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1);
        X.ReadFrom('null');
        A.Add(X);
        A.Get(0, M);
        Out := ShwT(M);
        Out += ' val ' + ShwV(M.AsValue());
        Out += ' clone ' + ShwT(M.Clone());
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null> val 9=E<Standard format number 9 does not exist for the type ''JsonValue''.> 0=<null> 1=<null> 2=<null> clone 9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure P_Parsed_Get()
    var
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        O.ReadFrom('{"k":null}');
        O.Get('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure P_Parsed_Sel()
    var
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        O.ReadFrom('{"k":null}');
        O.SelectToken('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure P_Parsed_Each()
    var
        O: JsonObject;
        A: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.ReadFrom('[null]');
        foreach M in A do
            Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure P_AddText_Get()
    var
        O: JsonObject;
        M: JsonToken;
        V: JsonValue;
        Out: Text;
    begin
        V.SetValueToNull();
        O.Add('k', V);
        O.Get('k', M);
        Out := ShwT(M);
        if Out <> '9=E<Standard format number 9 does not exist for the type ''JsonToken''.> 0=<null> 1=<null> 2=<null>' then
            Error('not the BC value, got <%1>', Out);
    end;

}
