// Review probe: the kind of the one other holder of a self-holding store, kinds corpus PR 1672 does not measure.

codeunit 88200 "CSR Variant Holder"
{
    var
        Held: Variant;

    procedure Hold(S: Codeunit "CSH Self Store")
    begin
        Held := S;
    end;
}

codeunit 88201 "CSR Line SI"
{
    SingleInstance = true;

    var
        L: Codeunit "CSH Line";

    procedure Hold(NewL: Codeunit "CSH Line")
    begin
        L := NewL;
    end;

    procedure Drop()
    begin
        Clear(L);
    end;
}

codeunit 88202 "CSR Holder Kinds"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        S: Codeunit "CSH Self Store";

    local procedure Check(Actual: Integer; Expected: Integer)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure ClearAllWith(X: Codeunit "CSH Self Store")
    begin
        ClearAll();
        Check(X.GetValue(), 0);
    end;

    [Test]
    procedure VariantLocal_SelfOnly()
    var
        V: Variant;
    begin
        Clear(S);
        S.Init(S);
        V := S;
        S.SetValue(42);
        ClearAll();
        Check(S.GetValue(), 0);
    end;

    [Test]
    procedure TestLocal_SelfOnly()
    var
        Other: Codeunit "CSH Self Store";
    begin
        Clear(S);
        S.Init(S);
        Other := S;
        S.SetValue(42);
        ClearAll();
        Check(Other.GetValue(), 0);
    end;

    [Test]
    procedure VariantInPlainHolder_SelfOnly()
    var
        H: Codeunit "CSR Variant Holder";
    begin
        Clear(S);
        S.Init(S);
        H.Hold(S);
        S.SetValue(42);
        ClearAll();
        Check(S.GetValue(), 0);
    end;

    [Test]
    procedure ByValueParam_SelfOnly()
    begin
        Clear(S);
        S.Init(S);
        S.SetValue(42);
        ClearAllWith(S);
    end;

    [Test]
    procedure ArrayElement_SelfOnly()
    var
        Arr: array[2] of Codeunit "CSH Self Store";
    begin
        Clear(S);
        S.Init(S);
        Arr[1] := S;
        S.SetValue(42);
        ClearAll();
        Check(Arr[1].GetValue(), 0);
    end;
}

codeunit 88203 "CSR Line Holder Kinds"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        S: Codeunit "CSH Line Store";

    local procedure Check(Actual: Integer; Expected: Integer)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure LineVariantLocal_LineOnly()
    var
        L: Codeunit "CSH Line";
        V: Variant;
    begin
        Clear(S);
        S.Init(S);
        S.GetLine(L);
        V := L;
        Clear(L);
        S.SetValue(42);
        S.SetLineVal(3);
        ClearAll();
        Check(S.GetValue(), 0);
    end;

    [Test]
    procedure LineSIGlobal_LineOnly()
    var
        L: Codeunit "CSH Line";
        LS: Codeunit "CSR Line SI";
    begin
        LS.Drop();
        Clear(S);
        S.Init(S);
        S.GetLine(L);
        LS.Hold(L);
        Clear(L);
        S.SetValue(42);
        S.SetLineVal(3);
        ClearAll();
        Check(S.GetValue(), 0);
        LS.Drop();
    end;
}
