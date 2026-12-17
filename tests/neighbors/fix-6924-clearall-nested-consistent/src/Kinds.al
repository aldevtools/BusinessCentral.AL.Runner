// Neighbors of the cells of corpus PR 2345 (ClearAllTableNoStoreKinds.al): stores with a TableNo that nothing else holds,
// one kind or holder the cells do not measure each. Main refuses every one.
codeunit 88750 "NB K SI Leaf"
{
    SingleInstance = true;

    var
        L: List of [Integer];
        Tmp: Record "NB Other" temporary;

    procedure Fill()
    begin
        L.Add(1);
        Tmp.Init();
        Tmp.Id := 1;
        Tmp.Insert();
    end;

    procedure State(): Text
    begin
        exit(Format(L.Count()) + '/' + Format(Tmp.Count()));
    end;
}

codeunit 88751 "NB K Man Leaf"
{
    EventSubscriberInstance = Manual;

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

    procedure State(): Text
    begin
        exit(Format(N) + '/' + Format(Tmp.Count()));
    end;
}

codeunit 88752 "NB K Plain Leaf"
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

    procedure State(): Text
    begin
        exit(Format(N) + '/' + Format(Tmp.Count()));
    end;
}

// store: an array of Time (not measured; the cells have arrays of Integer, Text, Code, Decimal, Date, Boolean, Enum, Guid, DateTime, Option, BigInteger)
codeunit 88753 "NB K Store ArrTime"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        A: array[2] of Time;

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        A[1] := 120000T;
    end;

    procedure State(): Text
    begin
        exit(Format(TempA.Count()) + '/' + Format(A[1]));
    end;
}

// store: an array of three dimensions (the cells have one, and two of Integer)
codeunit 88754 "NB K Store ThreeDim"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        A: array[2, 2, 2] of Integer;

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        A[1, 1, 1] := 5;
    end;

    procedure State(): Text
    begin
        exit(Format(TempA.Count()) + '/' + Format(A[1, 1, 1]));
    end;
}

// store: a SingleInstance codeunit that holds a List (the cells' one holds an Integer, a Text and a temporary record)
codeunit 88755 "NB K Store SiList"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Leaf: Codeunit "NB K SI Leaf";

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

// store: a Manual subscriber codeunit, with an alias a test holds that is not bound (the cells bind the alias)
codeunit 88756 "NB K Store Man"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Sub: Codeunit "NB K Man Leaf";

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        Sub.Fill();
    end;

    procedure GetSub(var C: Codeunit "NB K Man Leaf")
    begin
        C := Sub;
    end;

    procedure State(): Text
    begin
        exit(Format(TempA.Count()) + '/' + Sub.State());
    end;
}

// store: a plain codeunit, with an alias a test holds (the cells share only a bound Manual subscriber)
codeunit 88757 "NB K Store Plain"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Leaf: Codeunit "NB K Plain Leaf";

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        Leaf.Fill();
    end;

    procedure GetLeaf(var C: Codeunit "NB K Plain Leaf")
    begin
        C := Leaf;
    end;

    procedure ResetSelf()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Format(TempA.Count()) + '/' + Leaf.State());
    end;
}

codeunit 88758 "NB K Owner ArrTime"
{
    var
        Store: Codeunit "NB K Store ArrTime";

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

codeunit 88759 "NB K Owner ThreeDim"
{
    var
        Store: Codeunit "NB K Store ThreeDim";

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

codeunit 88760 "NB K Owner SiList"
{
    var
        Store: Codeunit "NB K Store SiList";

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

codeunit 88761 "NB K Owner Man"
{
    var
        Store: Codeunit "NB K Store Man";

    procedure Prepare()
    begin
        Store.Prepare();
    end;

    procedure GetSub(var C: Codeunit "NB K Man Leaf")
    begin
        Store.GetSub(C);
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

// owner: holds the store and an alias of its Manual subscriber (ClearAllTableNoStoreKinds.al Man_OwnerAlias_*: the owner binds it)
codeunit 88770 "NB K Owner ManAlias"
{
    var
        Store: Codeunit "NB K Store Man";
        Alias: Codeunit "NB K Man Leaf";

    procedure Prepare()
    begin
        Store.Prepare();
        Store.GetSub(Alias);
    end;

    procedure BindAlias()
    begin
        BindSubscription(Alias);
    end;

    procedure GetSub(var C: Codeunit "NB K Man Leaf")
    begin
        C := Alias;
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

// owner: holds the store and an alias of a plain leaf (no cell: only a bound Manual subscriber is shared)
codeunit 88771 "NB K Owner PlainAlias"
{
    var
        Store: Codeunit "NB K Store Plain";
        Alias: Codeunit "NB K Plain Leaf";

    procedure Prepare()
    begin
        Store.Prepare();
        Store.GetLeaf(Alias);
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

// a chain two levels deep, Waldo's "Gen. Jnl.-Check Line" shape: a nested plain codeunit holds a SingleInstance codeunit, an array
// of Code, a Dialog and another plain codeunit that holds an array of Code and a Dialog
codeunit 88772 "NB K Si Plain"
{
    SingleInstance = true;

    var
        N: Integer;
        Tmp: Record "NB Other" temporary;

    procedure Fill()
    begin
        N := 5;
        Tmp.Init();
        Tmp.Id := 1;
        Tmp.Insert();
    end;

    procedure State(): Text
    begin
        exit(Format(N));
    end;
}

codeunit 88773 "NB K Deep"
{
    var
        Win: Dialog;
        Arr: array[3] of Code[20];
        Shared: Codeunit "NB K Si Plain";

    procedure Fill()
    begin
        Arr[1] := 'A';
    end;

    procedure State(): Text
    begin
        exit(Arr[1]);
    end;
}

codeunit 88774 "NB K Mid"
{
    var
        Si: Codeunit "NB K Si Plain";
        Win: Dialog;
        Arr: array[3] of Code[20];
        Deep: Codeunit "NB K Deep";

    procedure Fill()
    begin
        Si.Fill();
        Arr[1] := 'B';
        Deep.Fill();
    end;

    procedure State(): Text
    begin
        exit(Si.State() + '/' + Arr[1] + '/' + Deep.State());
    end;
}

codeunit 88775 "NB K Store Chain"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Mid: Codeunit "NB K Mid";

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempA.Count()) + '/' + Mid.State());
    end;
}

codeunit 88776 "NB K Owner Chain"
{
    var
        Store: Codeunit "NB K Store Chain";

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

// the same chain where one plain codeunit is held by two variables of the store's tree (a diamond: no cell measures it)
codeunit 88777 "NB K Mid Diamond"
{
    var
        D1: Codeunit "NB K Deep";
        D2: Codeunit "NB K Deep";

    procedure Fill()
    begin
        D1.Fill();
        D2 := D1;
    end;

    procedure State(): Text
    begin
        exit(D1.State() + D2.State());
    end;
}

codeunit 88778 "NB K Store Diamond"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Mid: Codeunit "NB K Mid Diamond";

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempA.Count()) + '/' + Mid.State());
    end;
}

codeunit 88779 "NB K Owner Diamond"
{
    var
        Store: Codeunit "NB K Store Diamond";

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

codeunit 88762 "NB K Owner Plain"
{
    var
        Store: Codeunit "NB K Store Plain";

    procedure Prepare()
    begin
        Store.Prepare();
    end;

    procedure GetLeaf(var C: Codeunit "NB K Plain Leaf")
    begin
        Store.GetLeaf(C);
    end;

    procedure GetStore(var S: Codeunit "NB K Store Plain")
    begin
        S := Store;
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

codeunit 88763 "NB K Tests"
{
    Subtype = Test;

    local procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] actual [%2]', Expected, Actual);
    end;

    [Test]
    procedure Kinds_ArrayOfTime()
    var
        O: Codeunit "NB K Owner ArrTime";
    begin
        O.Prepare();
        O.Reset();
        Expect(O.State(), '1/');
    end;

    [Test]
    procedure Kinds_ArrayOfThreeDimensions()
    var
        O: Codeunit "NB K Owner ThreeDim";
    begin
        O.Prepare();
        O.Reset();
        Expect(O.State(), '1/0');
    end;

    [Test]
    procedure Kinds_SingleInstanceWithList()
    var
        O: Codeunit "NB K Owner SiList";
    begin
        O.Prepare();
        O.Reset();
        Expect(O.State(), '1/1/1');
    end;

    [Test]
    procedure Kinds_ManualAliasNotBound()
    var
        O: Codeunit "NB K Owner Man";
        C: Codeunit "NB K Man Leaf";
    begin
        O.Prepare();
        O.GetSub(C);
        O.Reset();
        Expect(O.State(), '1/0/1');
    end;

    [Test]
    procedure Kinds_PlainAlias()
    var
        O: Codeunit "NB K Owner Plain";
        C: Codeunit "NB K Plain Leaf";
    begin
        O.Prepare();
        O.GetLeaf(C);
        O.Reset();
        Expect(O.State(), '1/0/1');
    end;

    [Test]
    procedure InStore_StoreHeldByTwoVariables()
    var
        O: Codeunit "NB K Owner Plain";
        S: Codeunit "NB K Store Plain";
    begin
        O.Prepare();
        O.GetStore(S);
        O.ResetStore();
        Expect(O.State(), '1/0/1');
    end;
    [Test]
    procedure Kinds_OwnerAliasBound()
    var
        O: Codeunit "NB K Owner ManAlias";
    begin
        O.Prepare();
        O.BindAlias();
        O.Reset();
        Expect(O.State(), '1/0/1');
    end;

    [Test]
    procedure Kinds_OwnerAliasNotBound()
    var
        O: Codeunit "NB K Owner ManAlias";
    begin
        O.Prepare();
        O.Reset();
        Expect(O.State(), '1/0/1');
    end;

    [Test]
    procedure Kinds_OwnerAliasBoundAndTestAlias()
    var
        O: Codeunit "NB K Owner ManAlias";
        C: Codeunit "NB K Man Leaf";
    begin
        O.Prepare();
        O.BindAlias();
        O.GetSub(C);
        O.Reset();
        Expect(O.State(), '1/0/1');
    end;

    [Test]
    procedure Kinds_OwnerAliasOfPlainLeaf()
    var
        O: Codeunit "NB K Owner PlainAlias";
    begin
        O.Prepare();
        O.Reset();
        Expect(O.State(), '1/0/1');
    end;
    [Test]
    procedure Kinds_ChainWithSingleInstanceArrayAndDialog()
    var
        O: Codeunit "NB K Owner Chain";
    begin
        O.Prepare();
        O.Reset();
        Expect(O.State(), '1/5//');
    end;

    [Test]
    procedure Kinds_ChainWithPlainCodeunitHeldTwice()
    var
        O: Codeunit "NB K Owner Diamond";
    begin
        O.Prepare();
        O.Reset();
        Expect(O.State(), '1/');
    end;
}
