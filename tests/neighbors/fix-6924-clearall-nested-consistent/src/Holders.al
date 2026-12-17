// Neighbors of the holder count of a nested codeunit (round 3 of the review): where the holders are, inside the store's
// tree or outside it. Corpus PR 2345 measures a nested codeunit held once inside the store (and, for a bound Manual one,
// once outside as well). A nested codeunit held twice inside the store, and one that implements an interface, are no cell.
codeunit 88790 "NB H Store ManTwice"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        M1: Codeunit "NB K Man Leaf";
        M2: Codeunit "NB K Man Leaf";

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        M1.Fill();
        M2 := M1;
        BindSubscription(M1);
    end;

    procedure ResetSelf()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Format(TempA.Count()) + '/' + M1.State());
    end;
}

codeunit 88791 "NB H Owner ManTwice"
{
    var
        Store: Codeunit "NB H Store ManTwice";

    procedure Prepare()
    begin
        Store.Prepare();
    end;

    procedure Reset()
    begin
        ClearAll();
    end;

    procedure ResetStore()
    begin
        Store.ResetSelf();
    end;

    procedure State(): Text
    begin
        exit(Store.State());
    end;
}

// ClearAll in the store itself, over a depth-2 codeunit that holds temporary rows: held twice (a diamond) or once.
codeunit 88799 "NB H Mid Diamond"
{
    var
        Tmp: Record "NB Other" temporary;
        D1: Codeunit "NB K Plain Leaf";
        D2: Codeunit "NB K Plain Leaf";

    procedure Fill()
    begin
        Tmp.Init();
        Tmp.Id := 1;
        Tmp.Insert();
        D1.Fill();
        D2 := D1;
    end;

    procedure State(): Text
    begin
        exit(Format(Tmp.Count()) + ':' + D1.State() + '|' + D2.State());
    end;
}

codeunit 88800 "NB H Mid Single"
{
    var
        Tmp: Record "NB Other" temporary;
        D1: Codeunit "NB K Plain Leaf";

    procedure Fill()
    begin
        Tmp.Init();
        Tmp.Id := 1;
        Tmp.Insert();
        D1.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(Tmp.Count()) + ':' + D1.State());
    end;
}

codeunit 88792 "NB H Store DiamondIn"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Mid: Codeunit "NB H Mid Diamond";

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        Mid.Fill();
    end;

    procedure ResetSelf()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Format(TempA.Count()) + '/' + Mid.State());
    end;
}

codeunit 88793 "NB H Store ChainIn"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Mid: Codeunit "NB H Mid Single";

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        Mid.Fill();
    end;

    procedure ResetSelf()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Format(TempA.Count()) + '/' + Mid.State());
    end;
}

codeunit 88794 "NB H Owner In"
{
    var
        Diamond: Codeunit "NB H Store DiamondIn";
        Chain: Codeunit "NB H Store ChainIn";

    procedure PrepareDiamond()
    begin
        Diamond.Prepare();
    end;

    procedure PrepareChain()
    begin
        Chain.Prepare();
    end;

    procedure ResetDiamond()
    begin
        Diamond.ResetSelf();
    end;

    procedure ResetChain()
    begin
        Chain.ResetSelf();
    end;

    procedure StateDiamond(): Text
    begin
        exit(Diamond.State());
    end;

    procedure StateChain(): Text
    begin
        exit(Chain.State());
    end;
}

// A nested codeunit that implements an interface.
codeunit 88795 "NB H Iface Leaf" implements "NB Iface"
{
    var
        Tmp: Record "NB Other" temporary;
        N: Integer;

    procedure Fill()
    begin
        N := 5;
        Tmp.Init();
        Tmp.Id := 1;
        Tmp.Insert();
    end;

    procedure Ping(): Integer
    begin
        exit(N);
    end;

    procedure State(): Text
    begin
        exit(Format(N) + '/' + Format(Tmp.Count()));
    end;
}

codeunit 88796 "NB H Store Iface"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Leaf: Codeunit "NB H Iface Leaf";

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempA.Count()) + '/' + Leaf.State());
    end;
}

codeunit 88797 "NB H Owner Iface"
{
    var
        Store: Codeunit "NB H Store Iface";

    procedure Prepare()
    begin
        Store.Prepare();
    end;

    procedure Reset()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Store.State());
    end;
}

codeunit 88798 "NB H Tests"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] actual [%2]', Expected, Actual);
    end;

    [Test]
    procedure Holders_ManualLeafTwiceInStore_OwnerClearAll()
    var
        O: Codeunit "NB H Owner ManTwice";
    begin
        O.Prepare();
        O.Reset();
        Expect(O.State(), '1/0/1');
    end;

    [Test]
    procedure Holders_ManualLeafTwiceInStore_ClearAllInStore()
    var
        O: Codeunit "NB H Owner ManTwice";
    begin
        O.Prepare();
        O.ResetStore();
        Expect(O.State(), '1/0/1');
    end;

    [Test]
    procedure Holders_DiamondAtDepthTwo_ClearAllInStore()
    var
        O: Codeunit "NB H Owner In";
    begin
        O.PrepareDiamond();
        O.ResetDiamond();
        Expect(O.StateDiamond(), '1/1:0/1|0/1');
    end;

    [Test]
    procedure Holders_SingleAtDepthTwo_ClearAllInStore()
    var
        O: Codeunit "NB H Owner In";
    begin
        O.PrepareChain();
        O.ResetChain();
        Expect(O.StateChain(), '1/1:0/1');
    end;

    [Test]
    procedure Holders_NestedInterfaceLeaf_OwnerClearAll()
    var
        O: Codeunit "NB H Owner Iface";
    begin
        O.Prepare();
        O.Reset();
        Expect(O.State(), '1/0/1');
    end;
}
