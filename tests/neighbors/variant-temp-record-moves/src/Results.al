// Record results at a by-value Variant parameter, a named return value used directly, and Get/Find('=') after V := Rec.
// Every test ends with Error: the text is the observation.
table 50103 "P Res Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }

    procedure MoveRec(var V: Variant)
    begin
        V := Rec;
    end;

    procedure Held(): Record "P Res Row" temporary
    var
        T: Record "P Res Row" temporary;
    begin
        T.Id := 1;
        T.Insert();
        exit(T);
    end;
}

interface "P Res Source"
{
    procedure Buffer(): Record "P Res Row" temporary;
}

interface "P Res Taker"
{
    procedure Take(V: Variant);
}

codeunit 50108 "P Res Impl" implements "P Res Source", "P Res Taker"
{
    var
        G: Record "P Res Row" temporary;

    procedure Buffer(): Record "P Res Row" temporary
    begin
        exit(G);
    end;

    procedure Put(Id: Integer)
    begin
        G.Id := Id;
        G.Insert();
    end;

    procedure Cnt(): Integer
    begin
        exit(G.Count());
    end;

    procedure Take(V: Variant)
    var
        R: RecordRef;
    begin
        R.GetTable(V);
        Error('rows=%1', R.Count());
    end;
}

codeunit 50109 "P Res Tests"
{
    Subtype = Test;

    var
        GV: Variant;
        GTmp: Record "P Res Row" temporary;
        GA: Record "P Res Row" temporary;
        GB: Record "P Res Row" temporary;

    local procedure N(var V: Variant): Integer
    var
        R: RecordRef;
    begin
        R.GetTable(V);
        exit(R.Count());
    end;

    local procedure Ins(var V: Variant; Id: Integer)
    var
        R: RecordRef;
        F: FieldRef;
    begin
        R.GetTable(V);
        F := R.Field(1);
        F.Value := Id;
        R.Insert();
    end;

    local procedure Put(var T: Record "P Res Row" temporary; Id: Integer)
    begin
        T.Id := Id;
        T.Insert();
    end;

    local procedure InParam(V: Variant; var Impl: Codeunit "P Res Impl")
    var
        a: Integer;
        b: Integer;
    begin
        a := N(V);
        Ins(V, 2);
        b := Impl.Cnt();
        Impl.Put(3);
        Error('%1,%2,%3', a, b, N(V));
    end;

    local procedure InParamGA(V: Variant)
    var
        a: Integer;
        b: Integer;
    begin
        a := N(V);
        Ins(V, 2);
        b := GA.Count();
        Put(GA, 3);
        Error('%1,%2,%3', a, b, N(V));
    end;

    local procedure CountIn(V: Variant)
    var
        a: Integer;
    begin
        a := N(V);
        Ins(V, 2);
        Error('param=%1,%2', a, N(V));
    end;

    local procedure FA(): Record "P Res Row" temporary
    begin
        exit(GA);
    end;

    local procedure FB(): Record "P Res Row" temporary
    begin
        exit(GB);
    end;

    local procedure IfaceParam(Before: Boolean)
    var
        Impl: Codeunit "P Res Impl";
        I: Interface "P Res Source";
    begin
        if Before then
            Impl.Put(1);
        I := Impl;
        InParam(I.Buffer(), Impl);
    end;

    [Test]
    procedure IfaceParam_Empty()
    begin
        IfaceParam(false);
    end;

    [Test]
    procedure IfaceParam_Filled()
    begin
        IfaceParam(true);
    end;

    [Test]
    procedure TernaryResults_Param_Filled()
    var
        Pick: Boolean;
    begin
        GA.DeleteAll();
        Put(GA, 1);
        Pick := true;
        InParamGA(Pick ? FA() : FB());
    end;

    [Test]
    procedure TernaryRecords_Param_Filled()
    var
        Pick: Boolean;
    begin
        GA.DeleteAll();
        Put(GA, 1);
        Pick := true;
        InParamGA(Pick ? GA : GB);
    end;

    [Test]
    procedure CodeunitResult_Param_Filled()
    var
        Impl: Codeunit "P Res Impl";
    begin
        Impl.Put(1);
        InParam(Impl.Buffer(), Impl);
    end;

    [Test]
    procedure CodeunitCallee_ProcResult_Filled()
    var
        Impl: Codeunit "P Res Impl";
    begin
        GA.DeleteAll();
        Put(GA, 1);
        Impl.Take(FA());
    end;

    // Not measured: an interface method as callee.
    [Test]
    procedure InterfaceCallee_ProcResult_Filled()
    var
        Impl: Codeunit "P Res Impl";
        I: Interface "P Res Taker";
    begin
        GA.DeleteAll();
        Put(GA, 1);
        I := Impl;
        I.Take(FA());
    end;

    // Not measured: a table method's result.
    [Test]
    procedure TableMethodResult_Param_Filled()
    var
        T: Record "P Res Row" temporary;
    begin
        CountIn(T.Held());
    end;

    // Not measured: a ternary of a record result and a record variable.
    [Test]
    procedure TernaryMixed_Param_Filled()
    var
        Pick: Boolean;
    begin
        GA.DeleteAll();
        Put(GA, 1);
        Put(GB, 1);
        InParamGA(Pick ? GB : FA());
    end;

    local procedure NamedVar(UseExit: Boolean) Ret: Variant
    begin
        GTmp.DeleteAll();
        Ret := GTmp;
        Ins(Ret, 5);
        if UseExit then
            exit(Ret);
    end;

    local procedure NamedVarDirect(UseExit: Boolean)
    var
        R: RecordRef;
        F: FieldRef;
        a: Integer;
    begin
        R.GetTable(NamedVar(UseExit));
        a := R.Count();
        F := R.Field(1);
        F.Value := 2;
        R.Insert();
        Error('GetTable=%1,%2 G=%3', a, R.Count(), GTmp.Count());
    end;

    [Test]
    procedure NamedVar_GetTable_NoExit_Filled()
    begin
        NamedVarDirect(false);
    end;

    [Test]
    procedure NamedVar_GetTable_Exit_Filled()
    begin
        NamedVarDirect(true);
    end;

    [Test]
    procedure NamedVar_ByValueParam_NoExit_Filled()
    begin
        CountIn(NamedVar(false));
    end;

    local procedure NamedFromVariant() Ret: Variant
    begin
        GTmp.DeleteAll();
        GV := GTmp;
        Ret := GV;
        Ins(Ret, 5);
    end;

    [Test]
    procedure NamedFromVariant_GetTable_Filled()
    var
        R: RecordRef;
    begin
        R.GetTable(NamedFromVariant());
        Error('GetTable=%1 G=%2', R.Count(), N(GV));
    end;

    local procedure Hit(var V: Variant; Id: Integer): Text
    var
        K: Record "P Res Row" temporary;
        R: RecordRef;
        F: FieldRef;
        g: Boolean;
        f1: Boolean;
    begin
        K.Id := Id;
        R.GetTable(V);
        g := R.Get(K.RecordId());
        F := R.Field(1);
        F.Value := Id;
        f1 := R.Find('=');
        exit(StrSubstNo('%1/%2', g, f1));
    end;

    local procedure HitT(var T: Record "P Res Row" temporary; Id: Integer): Text
    var
        g: Boolean;
    begin
        g := T.Get(Id);
        T.Id := Id;
        exit(StrSubstNo('%1/%2', g, T.Find('=')));
    end;

    local procedure GetFind(var V: Variant; var T: Record "P Res Row" temporary)
    var
        x: Text;
    begin
        Ins(V, 2);
        Put(T, 3);
        x := 'rec sees V row ' + HitT(T, 2);
        x += ' rec miss ' + HitT(T, 9);
        x += ' V sees rec row ' + Hit(V, 3);
        x += ' V miss ' + Hit(V, 9);
        Error(x);
    end;

    [Test]
    procedure GetFind_OwnRec()
    var
        T: Record "P Res Row" temporary;
        V: Variant;
    begin
        T.MoveRec(V);
        GetFind(V, T);
    end;

    [Test]
    procedure GetFind_Variable()
    var
        T: Record "P Res Row" temporary;
        V: Variant;
    begin
        V := T;
        GetFind(V, T);
    end;
}
