codeunit 50103 "RT Idx Plain"
{
    Subtype = Test;

    [Test]
    procedure I_Obj_P0()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add('a', 1);
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Obj_P1()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add('a', 1);
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Obj_P2()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add('a', 1);
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Obj_P1num()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add('a', 1);
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Obj_Eq0()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add('a', 1);
        Lo.Add('a', 1); A.Add(Lo);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Obj_Eq1()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add('a', 1);
        A.Add('f1');
        Lo.Add('a', 1); A.Add(Lo);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Obj_EqAfter()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add('a', 1);
        A.Add(X);
        Lo.Add('a', 1); A.Add(Lo);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Obj_Twice()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add('a', 1);
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Obj_Ins0()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add('a', 1);
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Obj_Set0()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add('a', 1);
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Obj_Get0()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add('a', 1);
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Obj_Get1()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add('a', 1);
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_ObjFresh_P0()
    var
        X: JsonObject;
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
    procedure I_ObjFresh_P1()
    var
        X: JsonObject;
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
    procedure I_ObjFresh_P2()
    var
        X: JsonObject;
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
    procedure I_ObjFresh_P1num()
    var
        X: JsonObject;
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
    procedure I_ObjFresh_Eq0()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(Lo);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_ObjFresh_Eq1()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Add(Lo);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_ObjFresh_EqAfter()
    var
        X: JsonObject;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(X);
        A.Add(Lo);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_ObjFresh_Twice()
    var
        X: JsonObject;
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
    procedure I_ObjFresh_Ins0()
    var
        X: JsonObject;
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
    procedure I_ObjFresh_Set0()
    var
        X: JsonObject;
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
    procedure I_ObjFresh_Get0()
    var
        X: JsonObject;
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
    procedure I_ObjFresh_Get1()
    var
        X: JsonObject;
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
    procedure I_Arr_P0()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add(1);
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Arr_P1()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add(1);
        A.Add('f1');
        A.Add(X);
        A.Add('z');
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Arr_P2()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add(1);
        A.Add('f1');
        A.Add('f2');
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Arr_P1num()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add(1);
        A.Add(100);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Arr_Eq0()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add(1);
        La.Add(1); A.Add(La);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Arr_Eq1()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add(1);
        A.Add('f1');
        La.Add(1); A.Add(La);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Arr_EqAfter()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add(1);
        A.Add(X);
        La.Add(1); A.Add(La);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Arr_Twice()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add(1);
        A.Add('f1');
        A.Add(X);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Arr_Ins0()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add(1);
        A.Add('f1');
        A.Insert(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Arr_Set0()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add(1);
        A.Add('f1');
        A.Set(0, X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Arr_Get0()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add(1);
        A.Add(X);
        A.Get(0, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_Arr_Get1()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        X.Add(1);
        A.Add('f1');
        A.Add(X);
        A.Get(1, M);
        Out := 'i=' + Format(A.IndexOf(M));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_ArrFresh_P0()
    var
        X: JsonArray;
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
    procedure I_ArrFresh_P1()
    var
        X: JsonArray;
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
    procedure I_ArrFresh_P2()
    var
        X: JsonArray;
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
    procedure I_ArrFresh_P1num()
    var
        X: JsonArray;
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
    procedure I_ArrFresh_Eq0()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(La);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=1' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_ArrFresh_Eq1()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add('f1');
        A.Add(La);
        A.Add(X);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=2' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_ArrFresh_EqAfter()
    var
        X: JsonArray;
        A: JsonArray;
        Lit: JsonValue;
        Lo: JsonObject;
        La: JsonArray;
        M: JsonToken;
        Out: Text;
    begin
        A.Add(X);
        A.Add(La);
        Out := 'i=' + Format(A.IndexOf(X));
        if Out <> 'i=0' then
            Error('not the BC value, got <%1>', Out);
    end;

    [Test]
    procedure I_ArrFresh_Twice()
    var
        X: JsonArray;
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
    procedure I_ArrFresh_Ins0()
    var
        X: JsonArray;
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
    procedure I_ArrFresh_Set0()
    var
        X: JsonArray;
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
    procedure I_ArrFresh_Get0()
    var
        X: JsonArray;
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
    procedure I_ArrFresh_Get1()
    var
        X: JsonArray;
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
}
