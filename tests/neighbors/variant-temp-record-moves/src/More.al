codeunit 50107 "P More"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        B: Codeunit "P Builder";
        O: Codeunit "P Obs";
        G: Variant;
        G2: Variant;

    local procedure IntoByValTarget(P: Variant; var W: Variant) T: Text
    begin
        P := W;
        T := O.Two(P, W);
    end;

    local procedure IntoVarTarget(var P: Variant; W: Variant)
    begin
        P := W;
    end;

    local procedure Named(var W: Variant) R: Variant
    begin
        R := W;
    end;

    local procedure NamedSource() R: Variant
    var
        V: Variant;
    begin
        R := B.Build(3);
        V := R;
        O.Ins(V, 31);
        R := V;
    end;

    [Test]
    procedure M01_ByValueParameterAsTarget()
    var
        W: Variant;
        V: Variant;
    begin
        W := B.Build(3);
        V := 1;
        Error(IntoByValTarget(V, W));
    end;

    [Test]
    procedure M02_VarParameterAsTarget()
    var
        W: Variant;
        V: Variant;
    begin
        W := B.Build(3);
        IntoVarTarget(V, W);
        Error(O.Two(V, W));
    end;

    [Test]
    procedure M03_NamedReturnAsTarget()
    var
        W: Variant;
        V: Variant;
    begin
        W := B.Build(3);
        V := Named(W);
        Error(O.Two(V, W));
    end;

    [Test]
    procedure M04_NamedReturnAsSource()
    var
        V: Variant;
    begin
        V := NamedSource();
        Error(O.One(V));
    end;

    [Test]
    procedure M05_GlobalIntoGlobal()
    begin
        G := B.Build(3);
        G2 := G;
        Error(O.Two(G2, G));
    end;

    [Test]
    procedure M06_ElementIntoElement()
    var
        A: array[2] of Variant;
    begin
        A[1] := B.Build(3);
        A[2] := A[1];
        Error(O.Two(A[2], A[1]));
    end;

    [Test]
    procedure M07_OtherStates()
    var
        Tmp: Record "P Row" temporary;
    begin
        Tmp.Id := 1;
        Tmp.Insert();
        Tmp.Id := 2;
        Tmp.Insert();
        Tmp.FilterGroup(3);
        Tmp.SetFilter(Id, '2');
        Tmp.SetLoadFields(Amount);
        Tmp.ReadIsolation := IsolationLevel::ReadUncommitted;
        Tmp.SetCurrentKey(Amount);
        Tmp.SetAscending(Amount, false);
        Error(States(Tmp));
    end;

    local procedure States(P: Variant) T: Text
    var
        V: Variant;
        R: RecordRef;
    begin
        V := P;
        R.GetTable(V);
        T := 'n=' + Format(R.Count()) + ' fg=' + Format(R.FilterGroup()) + ' iso=' + Format(R.ReadIsolation) + ' view=' + R.GetView(false);
        O.Ins(V, 11);
        R.FilterGroup(3);
        R.Field(1).SetRange();
        T += ' ins=' + Format(R.Count()) + ' p=' + O.N(P);
    end;
}
