codeunit 50101 "RT Idx"
{
    Subtype = Test;

    [Test]
    procedure I_Text_P0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue('b');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Text_P1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue('b');
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Text_P2()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue('b');
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Text_P1num()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue('b');
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Text_Eq0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue('b');
        A.Add('b');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Text_Eq1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue('b');
        A.Add('f1');
        A.Add('b');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Text_EqAfter()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue('b');
        A.Add(X);
        A.Add('b');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Text_Twice()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue('b');
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Text_Ins0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue('b');
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Text_Set0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue('b');
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Text_Get0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue('b');
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Text_Get1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue('b');
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Int_P0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(7);
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Int_P1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(7);
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Int_P2()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(7);
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Int_P1num()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(7);
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Int_Eq0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(7);
        A.Add(7);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Int_Eq1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(7);
        A.Add('f1');
        A.Add(7);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Int_EqAfter()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(7);
        A.Add(X);
        A.Add(7);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Int_Twice()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(7);
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Int_Ins0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(7);
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Int_Set0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(7);
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Int_Get0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(7);
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Int_Get1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(7);
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Dec_P0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1.5);
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Dec_P1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1.5);
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Dec_P2()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1.5);
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Dec_P1num()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1.5);
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Dec_Eq0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1.5);
        A.Add(1.5);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Dec_Eq1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1.5);
        A.Add('f1');
        A.Add(1.5);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Dec_EqAfter()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1.5);
        A.Add(X);
        A.Add(1.5);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Dec_Twice()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1.5);
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Dec_Ins0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1.5);
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Dec_Set0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1.5);
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Dec_Get0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1.5);
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Dec_Get1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(1.5);
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Bool_P0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(true);
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Bool_P1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(true);
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Bool_P2()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(true);
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Bool_P1num()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(true);
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Bool_Eq0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(true);
        A.Add(true);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Bool_Eq1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(true);
        A.Add('f1');
        A.Add(true);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Bool_EqAfter()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(true);
        A.Add(X);
        A.Add(true);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Bool_Twice()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(true);
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Bool_Ins0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(true);
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Bool_Set0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(true);
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Bool_Get0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(true);
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Bool_Get1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(true);
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Date_P0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(20240102D);
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Date_P1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(20240102D);
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Date_P2()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(20240102D);
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Date_P1num()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(20240102D);
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Date_Eq0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(20240102D);
        A.Add(20240102D);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Date_Eq1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(20240102D);
        A.Add('f1');
        A.Add(20240102D);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Date_EqAfter()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(20240102D);
        A.Add(X);
        A.Add(20240102D);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Date_Twice()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(20240102D);
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Date_Ins0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(20240102D);
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Date_Set0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(20240102D);
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Date_Get0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(20240102D);
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Date_Get1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValue(20240102D);
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Null_P0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Null_P1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Null_P2()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Null_P1num()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Null_Eq0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        Lit.SetValueToNull(); A.Add(Lit);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Null_Eq1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        A.Add('f1');
        Lit.SetValueToNull(); A.Add(Lit);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Null_EqAfter()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        A.Add(X);
        Lit.SetValueToNull(); A.Add(Lit);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Null_Twice()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Null_Ins0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Null_Set0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Null_Get0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Null_Get1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToNull();
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Undef_P0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Undef_P1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Undef_P2()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Undef_P1num()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Undef_Eq0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        Lit.SetValueToUndefined(); A.Add(Lit);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Undef_Eq1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        A.Add('f1');
        Lit.SetValueToUndefined(); A.Add(Lit);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Undef_EqAfter()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        A.Add(X);
        Lit.SetValueToUndefined(); A.Add(Lit);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Undef_Twice()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Undef_Ins0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Undef_Set0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Undef_Get0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Undef_Get1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.SetValueToUndefined();
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshV_P0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshV_P1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshV_P2()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshV_P1num()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshV_Eq0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        Lit.SetValueToNull(); A.Add(Lit);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshV_Eq1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        Lit.SetValueToNull(); A.Add(Lit);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshV_EqAfter()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(X);
        Lit.SetValueToNull(); A.Add(Lit);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshV_Twice()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshV_Ins0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshV_Set0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshV_Get0()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshV_Get1()
    var
        X: JsonValue;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshT_P0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshT_P1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshT_P2()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshT_P1num()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshT_Eq0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        Lit.SetValueToNull(); A.Add(Lit);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshT_Eq1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        Lit.SetValueToNull(); A.Add(Lit);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshT_EqAfter()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(X);
        Lit.SetValueToNull(); A.Add(Lit);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshT_Twice()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshT_Ins0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshT_Set0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshT_Get0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_FreshT_Get1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokText_P0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('"b"');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokText_P1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('"b"');
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokText_P2()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('"b"');
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokText_P1num()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('"b"');
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokText_Eq0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('"b"');
        A.Add('b');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokText_Eq1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('"b"');
        A.Add('f1');
        A.Add('b');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokText_EqAfter()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('"b"');
        A.Add(X);
        A.Add('b');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokText_Twice()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('"b"');
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokText_Ins0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('"b"');
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokText_Set0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('"b"');
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokText_Get0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('"b"');
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokText_Get1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('"b"');
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokInt_P0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('7');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokInt_P1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('7');
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokInt_P2()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('7');
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokInt_P1num()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('7');
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokInt_Eq0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('7');
        A.Add(7);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokInt_Eq1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('7');
        A.Add('f1');
        A.Add(7);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokInt_EqAfter()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('7');
        A.Add(X);
        A.Add(7);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokInt_Twice()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('7');
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokInt_Ins0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('7');
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokInt_Set0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('7');
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokInt_Get0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('7');
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokInt_Get1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('7');
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokBool_P0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('true');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokBool_P1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('true');
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokBool_P2()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('true');
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokBool_P1num()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('true');
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokBool_Eq0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('true');
        A.Add(true);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokBool_Eq1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('true');
        A.Add('f1');
        A.Add(true);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokBool_EqAfter()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('true');
        A.Add(X);
        A.Add(true);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokBool_Twice()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('true');
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokBool_Ins0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('true');
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokBool_Set0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('true');
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokBool_Get0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('true');
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokBool_Get1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('true');
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokNull_P0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokNull_P1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokNull_P2()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokNull_P1num()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokNull_Eq0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        Lit.SetValueToNull(); A.Add(Lit);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokNull_Eq1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add('f1');
        Lit.SetValueToNull(); A.Add(Lit);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokNull_EqAfter()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add(X);
        Lit.SetValueToNull(); A.Add(Lit);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokNull_Twice()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokNull_Ins0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokNull_Set0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokNull_Get0()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_TokNull_Get1()
    var
        X: JsonToken;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.ReadFrom('null');
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;
}
