// One SingleInstance codeunit per kind of container global, held by a plain codeunit that a store with a TableNo holds; a codeunit
// with a TableNo runs ClearAll(). The store holds a temporary record with a row. Every state read after ClearAll must be the one before it.
table 88900 "CT Doc"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 88901 "CT Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 88902 "CT SI Seq"
{
    SingleInstance = true;

    var
        Checked: List of [Integer];
        Pending: Dictionary of [Integer, Integer];
        BufFrom: Dictionary of [Integer, Integer];
        BufTo: Dictionary of [Integer, Integer];

    procedure Fill()
    begin
        Checked.Add(1);
        Pending.Add(1, 2);
        BufFrom.Add(1, 2);
        BufTo.Add(1, 2);
    end;

    procedure State(): Text
    begin
        exit(Format(Checked.Count()) + '|' + Format(Pending.Count()) + '|' + Format(BufFrom.Count()) + '|' + Format(BufTo.Count()));
    end;
}

codeunit 88903 "CT Mid Seq"
{
    var
        Leaf: Codeunit "CT SI Seq";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88904 "CT Store Seq"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid Seq";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88905 "CT Owner Seq"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store Seq";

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

codeunit 88906 "CT SI ListInt"
{
    SingleInstance = true;

    var
        L: List of [Integer];

    procedure Fill()
    begin
        L.Add(1);
    end;

    procedure State(): Text
    begin
        exit(Format(L.Count()));
    end;
}

codeunit 88907 "CT Mid ListInt"
{
    var
        Leaf: Codeunit "CT SI ListInt";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88908 "CT Store ListInt"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid ListInt";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88909 "CT Owner ListInt"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store ListInt";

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

codeunit 88910 "CT SI ListText"
{
    SingleInstance = true;

    var
        L: List of [Text];

    procedure Fill()
    begin
        L.Add('a');
    end;

    procedure State(): Text
    begin
        exit(Format(L.Count()));
    end;
}

codeunit 88911 "CT Mid ListText"
{
    var
        Leaf: Codeunit "CT SI ListText";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88912 "CT Store ListText"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid ListText";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88913 "CT Owner ListText"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store ListText";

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

codeunit 88914 "CT SI DictIntInt"
{
    SingleInstance = true;

    var
        D: Dictionary of [Integer, Integer];

    procedure Fill()
    begin
        D.Add(1, 2);
    end;

    procedure State(): Text
    begin
        exit(Format(D.Count()));
    end;
}

codeunit 88915 "CT Mid DictIntInt"
{
    var
        Leaf: Codeunit "CT SI DictIntInt";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88916 "CT Store DictIntInt"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid DictIntInt";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88917 "CT Owner DictIntInt"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store DictIntInt";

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

codeunit 88918 "CT SI DictIntText"
{
    SingleInstance = true;

    var
        D: Dictionary of [Integer, Text];

    procedure Fill()
    begin
        D.Add(1, 'a');
    end;

    procedure State(): Text
    begin
        exit(Format(D.Count()));
    end;
}

codeunit 88919 "CT Mid DictIntText"
{
    var
        Leaf: Codeunit "CT SI DictIntText";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88920 "CT Store DictIntText"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid DictIntText";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88921 "CT Owner DictIntText"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store DictIntText";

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

codeunit 88922 "CT SI DictTextInt"
{
    SingleInstance = true;

    var
        D: Dictionary of [Text, Integer];

    procedure Fill()
    begin
        D.Add('a', 1);
    end;

    procedure State(): Text
    begin
        exit(Format(D.Count()));
    end;
}

codeunit 88923 "CT Mid DictTextInt"
{
    var
        Leaf: Codeunit "CT SI DictTextInt";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88924 "CT Store DictTextInt"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid DictTextInt";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88925 "CT Owner DictTextInt"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store DictTextInt";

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

codeunit 88926 "CT SI DictTextDec"
{
    SingleInstance = true;

    var
        D: Dictionary of [Text, Decimal];

    procedure Fill()
    begin
        D.Add('a', 1.5);
    end;

    procedure State(): Text
    begin
        exit(Format(D.Count()));
    end;
}

codeunit 88927 "CT Mid DictTextDec"
{
    var
        Leaf: Codeunit "CT SI DictTextDec";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88928 "CT Store DictTextDec"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid DictTextDec";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88929 "CT Owner DictTextDec"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store DictTextDec";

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

codeunit 88930 "CT SI DictTextText"
{
    SingleInstance = true;

    var
        D: Dictionary of [Text, Text];

    procedure Fill()
    begin
        D.Add('a', 'b');
    end;

    procedure State(): Text
    begin
        exit(Format(D.Count()));
    end;
}

codeunit 88931 "CT Mid DictTextText"
{
    var
        Leaf: Codeunit "CT SI DictTextText";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88932 "CT Store DictTextText"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid DictTextText";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88933 "CT Owner DictTextText"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store DictTextText";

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

codeunit 88934 "CT SI DictTextGuid"
{
    SingleInstance = true;

    var
        D: Dictionary of [Text, Guid];

    procedure Fill()
    begin
        D.Add('a', CreateGuid());
    end;

    procedure State(): Text
    begin
        exit(Format(D.Count()));
    end;
}

codeunit 88935 "CT Mid DictTextGuid"
{
    var
        Leaf: Codeunit "CT SI DictTextGuid";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88936 "CT Store DictTextGuid"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid DictTextGuid";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88937 "CT Owner DictTextGuid"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store DictTextGuid";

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

codeunit 88938 "CT SI DictTextBool"
{
    SingleInstance = true;

    var
        D: Dictionary of [Text, Boolean];

    procedure Fill()
    begin
        D.Add('a', true);
    end;

    procedure State(): Text
    begin
        exit(Format(D.Count()));
    end;
}

codeunit 88939 "CT Mid DictTextBool"
{
    var
        Leaf: Codeunit "CT SI DictTextBool";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88940 "CT Store DictTextBool"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid DictTextBool";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88941 "CT Owner DictTextBool"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store DictTextBool";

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

codeunit 88942 "CT SI ListDec"
{
    SingleInstance = true;

    var
        L: List of [Decimal];

    procedure Fill()
    begin
        L.Add(1.5);
    end;

    procedure State(): Text
    begin
        exit(Format(L.Count()));
    end;
}

codeunit 88943 "CT Mid ListDec"
{
    var
        Leaf: Codeunit "CT SI ListDec";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88944 "CT Store ListDec"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid ListDec";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88945 "CT Owner ListDec"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store ListDec";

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

codeunit 88946 "CT SI ListDate"
{
    SingleInstance = true;

    var
        L: List of [Date];

    procedure Fill()
    begin
        L.Add(Today());
    end;

    procedure State(): Text
    begin
        exit(Format(L.Count()));
    end;
}

codeunit 88947 "CT Mid ListDate"
{
    var
        Leaf: Codeunit "CT SI ListDate";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88948 "CT Store ListDate"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid ListDate";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88949 "CT Owner ListDate"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store ListDate";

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

codeunit 88950 "CT SI DictGuidInt"
{
    SingleInstance = true;

    var
        D: Dictionary of [Guid, Integer];

    procedure Fill()
    begin
        D.Add(CreateGuid(), 1);
    end;

    procedure State(): Text
    begin
        exit(Format(D.Count()));
    end;
}

codeunit 88951 "CT Mid DictGuidInt"
{
    var
        Leaf: Codeunit "CT SI DictGuidInt";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88952 "CT Store DictGuidInt"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid DictGuidInt";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88953 "CT Owner DictGuidInt"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store DictGuidInt";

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

codeunit 88954 "CT SI DictNested"
{
    SingleInstance = true;

    var
        D: Dictionary of [Integer, Dictionary of [Text, Text]];
        Inner: Dictionary of [Text, Text];

    procedure Fill()
    begin
        Inner.Add('a', 'b'); D.Add(1, Inner);
    end;

    procedure State(): Text
    begin
        exit(Format(D.Count()));
    end;
}

codeunit 88955 "CT Mid DictNested"
{
    var
        Leaf: Codeunit "CT SI DictNested";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88956 "CT Store DictNested"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid DictNested";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88957 "CT Owner DictNested"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store DictNested";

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

codeunit 88958 "CT SI ListOfList"
{
    SingleInstance = true;

    var
        L: List of [List of [Integer]];
        Inner: List of [Integer];

    procedure Fill()
    begin
        Inner.Add(1); L.Add(Inner);
    end;

    procedure State(): Text
    begin
        exit(Format(L.Count()));
    end;
}

codeunit 88959 "CT Mid ListOfList"
{
    var
        Leaf: Codeunit "CT SI ListOfList";

    procedure Fill()
    begin
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit(Leaf.State());
    end;
}

codeunit 88960 "CT Store ListOfList"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid ListOfList";

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Mid.Fill();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Mid.State());
    end;
}

codeunit 88961 "CT Owner ListOfList"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store ListOfList";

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

// Shared containers (corpus PR 2401, open, head 9a3e70ef7, ClearAllShared*.al): the SingleInstance codeunit hands its List and
// Dictionaries to a global of the store and to globals of a plain codeunit the store holds. ClearAll() gives the reset
// globals a fresh empty container and the SingleInstance codeunit keeps its own, then the two are no longer the same object.
codeunit 88962 "CT SI Shared"
{
    SingleInstance = true;

    var
        L: List of [Integer];
        DI: Dictionary of [Integer, Integer];
        DT: Dictionary of [Text, Text];

    procedure Fill()
    begin
        // The codeunit lives for the session: every test starts from fresh containers.
        Clear(L);
        Clear(DI);
        Clear(DT);
        L.Add(10);
        DI.Add(1, 10);
        DT.Add('k', 'v');
    end;

    procedure GetList(var Result: List of [Integer])
    begin
        Result := L;
    end;

    procedure GetDI(var Result: Dictionary of [Integer, Integer])
    begin
        Result := DI;
    end;

    procedure GetDT(var Result: Dictionary of [Text, Text])
    begin
        Result := DT;
    end;

    procedure State(): Text
    begin
        exit(Format(L.Count()) + '/' + Format(DI.Count()) + '/' + Format(DT.Count()));
    end;
}

codeunit 88963 "CT Mid Shared"
{
    var
        MidDI: Dictionary of [Integer, Integer];
        MidDT: Dictionary of [Text, Text];

    procedure Share(var A: Dictionary of [Integer, Integer]; var B: Dictionary of [Text, Text])
    begin
        MidDI := A;
        MidDT := B;
    end;

    procedure AddDI()
    begin
        MidDI.Add(2, 20);
    end;

    procedure State(): Text
    begin
        exit(Format(MidDI.Count()) + '/' + Format(MidDT.Count()));
    end;
}

codeunit 88964 "CT Store Shared"
{
    TableNo = "CT Doc";

    var
        TempRow: Record "CT Row" temporary;
        Mid: Codeunit "CT Mid Shared";
        Sess: Codeunit "CT SI Shared";
        StoreL: List of [Integer];
        StoreDI: Dictionary of [Integer, Integer];
        StoreDT: Dictionary of [Text, Text];

    procedure Prepare()
    begin
        TempRow.Id := 1;
        TempRow.Insert();
        Sess.Fill();
        Sess.GetList(StoreL);
        Sess.GetDI(StoreDI);
        Sess.GetDT(StoreDT);
        Mid.Share(StoreDI, StoreDT);
    end;

    procedure AddStore()
    begin
        StoreL.Add(11);
        StoreDI.Add(3, 30);
    end;

    procedure AddMid()
    begin
        Mid.AddDI();
    end;

    procedure State(): Text
    begin
        exit(Format(TempRow.Count()) + '/' + Format(StoreL.Count()) + '/' + Format(StoreDI.Count()) + '/' + Format(StoreDT.Count()) + '/' + Mid.State());
    end;
}

codeunit 88965 "CT Owner Shared"
{
    TableNo = "CT Doc";

    var
        Store: Codeunit "CT Store Shared";
        Sess: Codeunit "CT SI Shared";

    procedure Prepare()
    begin
        Store.Prepare();
    end;

    procedure Reset()
    begin
        ClearAll();
    end;

    procedure AddStore()
    begin
        Store.AddStore();
    end;

    procedure AddMid()
    begin
        Store.AddMid();
    end;

    procedure State(): Text
    begin
        exit(Store.State() + '|' + Sess.State());
    end;
}

codeunit 88999 "CT Tests"
{
    Subtype = Test;

    [Test]
    procedure SiKeeps_Seq()
    var
        O: Codeunit "CT Owner Seq";
    begin
        O.Prepare();
        if O.State() <> '1/1|1|1|1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1|1|1|1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_ListInt()
    var
        O: Codeunit "CT Owner ListInt";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_ListText()
    var
        O: Codeunit "CT Owner ListText";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_DictIntInt()
    var
        O: Codeunit "CT Owner DictIntInt";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_DictIntText()
    var
        O: Codeunit "CT Owner DictIntText";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_DictTextInt()
    var
        O: Codeunit "CT Owner DictTextInt";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_DictTextDec()
    var
        O: Codeunit "CT Owner DictTextDec";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_DictTextText()
    var
        O: Codeunit "CT Owner DictTextText";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_DictTextGuid()
    var
        O: Codeunit "CT Owner DictTextGuid";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_DictTextBool()
    var
        O: Codeunit "CT Owner DictTextBool";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_ListDec()
    var
        O: Codeunit "CT Owner ListDec";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_ListDate()
    var
        O: Codeunit "CT Owner ListDate";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_DictGuidInt()
    var
        O: Codeunit "CT Owner DictGuidInt";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_DictNested()
    var
        O: Codeunit "CT Owner DictNested";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure SiKeeps_ListOfList()
    var
        O: Codeunit "CT Owner ListOfList";
    begin
        O.Prepare();
        if O.State() <> '1/1' then
            Error('before: %1', O.State());
        O.Reset();
        if O.State() <> '1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure Shared_ClearAll_ResetGlobalsAreFresh_SiKeeps()
    var
        O: Codeunit "CT Owner Shared";
    begin
        O.Prepare();
        if O.State() <> '1/1/1/1/1/1|1/1/1' then
            Error('before: %1', O.State());
        // List 1 entry and DI 1, DT 1 on both sides; reset globals are empty, the SingleInstance codeunit keeps its entries.
        O.Reset();
        if O.State() <> '1/0/0/0/0/0|1/1/1' then
            Error('after: %1', O.State());
    end;

    [Test]
    procedure Shared_ClearAll_NoLongerTheSameObject()
    var
        O: Codeunit "CT Owner Shared";
    begin
        O.Prepare();
        O.Reset();
        O.AddStore();
        // L and DI of the store got one entry each; the SingleInstance codeunit did not see them.
        if O.State() <> '1/1/1/0/0/0|1/1/1' then
            Error('after store add: %1', O.State());
        O.AddMid();
        if O.State() <> '1/1/1/0/1/0|1/1/1' then
            Error('after mid add: %1', O.State());
    end;

    [Test]
    procedure Shared_NoClearAll_SameObject()
    var
        O: Codeunit "CT Owner Shared";
    begin
        O.Prepare();
        O.AddStore();
        // Before ClearAll the store global and the SingleInstance codeunit hold one list.
        if O.State() <> '1/2/2/1/2/1|2/2/1' then
            Error('shared: %1', O.State());
    end;
}
