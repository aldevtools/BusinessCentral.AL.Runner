// Another app gives the first app's holders values equal to what they hold (Shared.al there): most of them it keeps itself,
// so a change through one app is read through the other from then on.
codeunit 60980 "PL Kept Values Two"
{
    SingleInstance = true;

    var
        L: array[2] of List of [Text];
        D: Dictionary of [Text, Text];
        O: JsonObject;
        C: Codeunit "PL Value";
        I: Codeunit "PL Value";
        T: Record "PL Keyed" temporary;

    procedure ShareLists()
    var
        SharedList: Codeunit "PL Shared List";
        ExchangedList: Codeunit "PL Exchanged List";
    begin
        L[1].Add('A');
        SharedList.Keep(L[1]);
        L[2].Add('A');
        ExchangedList.Keep(L[2]);
    end;

    procedure ShareOthers()
    var
        SharedDictionary: Codeunit "PL Shared Dictionary";
        SharedJson: Codeunit "PL Shared Json";
        SharedInstance: Codeunit "PL Shared Instance";
        SharedInterface: Codeunit "PL Shared Interface";
        SharedTemp: Codeunit "PL Shared Temp Table";
    begin
        D.Add('K', 'A');
        SharedDictionary.Keep(D);
        O.Add('K', 'A');
        SharedJson.Keep(O);
        C.Set('A');
        SharedInstance.Keep(C);
        I.Set('A');
        SharedInterface.Keep(I);
        T.No := 'A';
        T.Insert();
        SharedTemp.Keep(T);
    end;
}

codeunit 60981 "PL Shared Two"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"PL Shared Login", 'OnAfterFill', '', false, false)]
    local procedure AfterFill()
    var
        Kept: Codeunit "PL Kept Values Two";
        OwnSharedList: Codeunit "PL Own Shared List";
        EightRead: Codeunit "PL Eight Deep Read";
        EightChanged: Codeunit "PL Eight Deep Changed";
        NineRead: Codeunit "PL Nine Deep Read";
        NineChanged: Codeunit "PL Nine Deep Changed";
        SevenRead: Codeunit "PL Seven Deep Read";
        RingOne: Codeunit "PL Ring One";
    begin
        if SevenRead.Get() = '' then;
        if RingOne.Get() = '' then;
        Kept.ShareLists();
        Kept.ShareOthers();
        GiveAnEqualList();
        if OwnSharedList.Get() = '' then;
        if EightRead.Get() = '' then;
        if NineRead.Get() = '' then;
        EightChanged.Set('B');
        NineChanged.Set('B');
    end;

    // Nobody but the holder has the list once this procedure is left.
    local procedure GiveAnEqualList()
    var
        EqualList: Codeunit "PL Equal List";
        L: List of [Text];
    begin
        L.Add('A');
        EqualList.Keep(L);
    end;
}
