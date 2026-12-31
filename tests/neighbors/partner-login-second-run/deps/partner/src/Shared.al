// Holders of values that are shared by reference, and holders whose value lies some member codeunits deep. The second app
// (Shared.al there) gives a holder an equal value that it keeps itself, or only reads.
interface "PL IValue"
{
    procedure Value(): Text;
}

codeunit 60950 "PL Value" implements "PL IValue"
{
    var
        V: Text;

    procedure Set(NewV: Text)
    begin
        V := NewV;
    end;

    procedure Value(): Text
    begin
        exit(V);
    end;
}

codeunit 60951 "PL Shared List"
{
    SingleInstance = true;

    var
        L: List of [Text];

    procedure Keep(P: List of [Text])
    begin
        L := P;
    end;

    procedure Get(): Text
    begin
        exit(L.Get(1));
    end;
}

codeunit 60952 "PL Equal List"
{
    SingleInstance = true;

    var
        L: List of [Text];

    procedure Keep(P: List of [Text])
    begin
        L := P;
    end;

    procedure Get(): Text
    begin
        exit(L.Get(1));
    end;
}

// Its own app keeps its list too: the other app only reads it.
codeunit 60953 "PL Own Shared List"
{
    SingleInstance = true;

    var
        L: List of [Text];

    procedure Keep(P: List of [Text])
    begin
        L := P;
    end;

    procedure Get(): Text
    begin
        exit(L.Get(1));
    end;
}

// Its own app keeps its list too, and the other app gives it another one that it keeps itself.
codeunit 60954 "PL Exchanged List"
{
    SingleInstance = true;

    var
        L: List of [Text];

    procedure Keep(P: List of [Text])
    begin
        L := P;
    end;

    procedure Get(): Text
    begin
        exit(L.Get(1));
    end;
}

codeunit 60955 "PL List Keeper"
{
    SingleInstance = true;

    var
        L: array[2] of List of [Text];

    procedure Keep(I: Integer; P: List of [Text])
    begin
        L[I] := P;
    end;
}

codeunit 60956 "PL Shared Dictionary"
{
    SingleInstance = true;

    var
        D: Dictionary of [Text, Text];

    procedure Keep(P: Dictionary of [Text, Text])
    begin
        D := P;
    end;

    procedure Get(): Text
    begin
        exit(D.Get('K'));
    end;
}

codeunit 60957 "PL Shared Json"
{
    SingleInstance = true;

    var
        O: JsonObject;

    procedure Keep(P: JsonObject)
    begin
        O := P;
    end;

    procedure Get() Result: Text
    begin
        O.WriteTo(Result);
    end;
}

codeunit 60958 "PL Shared Instance"
{
    SingleInstance = true;

    var
        C: Codeunit "PL Value";

    procedure Keep(var P: Codeunit "PL Value")
    begin
        C := P;
    end;

    procedure Get(): Text
    begin
        exit(C.Value());
    end;
}

codeunit 60959 "PL Shared Interface"
{
    SingleInstance = true;

    var
        I: Interface "PL IValue";

    procedure Keep(P: Interface "PL IValue")
    begin
        I := P;
    end;

    procedure Get(): Text
    begin
        exit(I.Value());
    end;
}

codeunit 60960 "PL Shared Temp Table"
{
    SingleInstance = true;

    var
        T: Record "PL Keyed" temporary;

    procedure Keep(var P: Record "PL Keyed" temporary)
    begin
        T.Copy(P, true);
    end;

    procedure Get(): Text
    begin
        exit(T.No);
    end;
}

codeunit 60961 "PL Link"
{
    var
        V: Text;
        N: Integer;
        Next: Codeunit "PL Link";

    procedure Add(Deeper: Integer)
    begin
        if Deeper = 0 then
            N += 1
        else
            Next.Add(Deeper - 1);
    end;

    procedure Count(Deeper: Integer): Integer
    begin
        if Deeper = 0 then
            exit(N);
        exit(Next.Count(Deeper - 1));
    end;

    procedure Set(Deeper: Integer; NewV: Text)
    begin
        if Deeper = 0 then
            V := NewV
        else
            Next.Set(Deeper - 1, NewV);
    end;

    procedure Get(Deeper: Integer): Text
    begin
        if Deeper = 0 then
            exit(V);
        exit(Next.Get(Deeper - 1));
    end;
}

codeunit 60968 "PL Seven Deep Read"
{
    SingleInstance = true;

    var
        First: Codeunit "PL Link";

    procedure Set(NewV: Text)
    begin
        First.Set(6, NewV);
    end;

    procedure Get(): Text
    begin
        exit(First.Get(6));
    end;
}

// Nine deep, and the setup asks that only BC makes change it: it stays refused.
codeunit 60916 "PL Deep Counter"
{
    SingleInstance = true;

    var
        First: Codeunit "PL Link";
        Marker: Dictionary of [Text, Text];

    procedure Open()
    begin
        Marker.Add('K', 'A');
    end;

    procedure Bump()
    begin
        First.Add(8);
    end;

    procedure Get(): Integer
    begin
        exit(First.Count(8));
    end;
}

// Two holders that hold each other.
codeunit 60948 "PL Ring One"
{
    SingleInstance = true;

    var
        Other: Codeunit "PL Ring Two";
        Marker: Dictionary of [Text, Text];

    procedure Keep(NewOther: Codeunit "PL Ring Two")
    begin
        Other := NewOther;
        Marker.Add('K', 'A');
    end;

    procedure Get(): Text
    begin
        exit(Other.Value());
    end;
}

codeunit 60949 "PL Ring Two"
{
    SingleInstance = true;

    var
        Other: Codeunit "PL Ring One";

    procedure Keep(NewOther: Codeunit "PL Ring One")
    begin
        Other := NewOther;
    end;

    procedure Value(): Text
    begin
        exit('A');
    end;
}

codeunit 60962 "PL Eight Deep Read"
{
    SingleInstance = true;

    var
        First: Codeunit "PL Link";

    procedure Set(NewV: Text)
    begin
        First.Set(7, NewV);
    end;

    procedure Get(): Text
    begin
        exit(First.Get(7));
    end;
}

codeunit 60963 "PL Eight Deep Changed"
{
    SingleInstance = true;

    var
        First: Codeunit "PL Link";

    procedure Set(NewV: Text)
    begin
        First.Set(7, NewV);
    end;

    procedure Get(): Text
    begin
        exit(First.Get(7));
    end;
}

codeunit 60964 "PL Nine Deep Read"
{
    SingleInstance = true;

    var
        First: Codeunit "PL Link";

    procedure Set(NewV: Text)
    begin
        First.Set(8, NewV);
    end;

    procedure Get(): Text
    begin
        exit(First.Get(8));
    end;
}

codeunit 60965 "PL Nine Deep Changed"
{
    SingleInstance = true;

    var
        First: Codeunit "PL Link";

    procedure Set(NewV: Text)
    begin
        First.Set(8, NewV);
    end;

    procedure Get(): Text
    begin
        exit(First.Get(8));
    end;
}

// Only its own app changes it, and its global is of a type the first run does not serve: a test that reads it runs a
// second time, so what that test reads after it is what the second run serves.
codeunit 60967 "PL Gate"
{
    SingleInstance = true;

    var
        D: Dictionary of [Text, Text];

    procedure Open()
    begin
        D.Add('K', 'A');
    end;

    procedure Get(): Text
    begin
        exit(D.Get('K'));
    end;
}

codeunit 60966 "PL Shared Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        EightRead: Codeunit "PL Eight Deep Read";
        EightChanged: Codeunit "PL Eight Deep Changed";
        NineRead: Codeunit "PL Nine Deep Read";
        NineChanged: Codeunit "PL Nine Deep Changed";
        Gate: Codeunit "PL Gate";
        SevenRead: Codeunit "PL Seven Deep Read";
        RingOne: Codeunit "PL Ring One";
        RingTwo: Codeunit "PL Ring Two";
        DeepCounter: Codeunit "PL Deep Counter";
    begin
        Gate.Open();
        DeepCounter.Open();
        SevenRead.Set('A');
        RingOne.Keep(RingTwo);
        RingTwo.Keep(RingOne);
        FillLists();
        FillOthers();
        EightRead.Set('A');
        EightChanged.Set('A');
        NineRead.Set('A');
        NineChanged.Set('A');
        OnAfterFill();
    end;

    local procedure FillLists()
    var
        SharedList: Codeunit "PL Shared List";
        EqualList: Codeunit "PL Equal List";
        OwnSharedList: Codeunit "PL Own Shared List";
        ExchangedList: Codeunit "PL Exchanged List";
        Keeper: Codeunit "PL List Keeper";
    begin
        SharedList.Keep(NewList());
        EqualList.Keep(NewList());
        Keeper.Keep(1, NewList());
        KeepOwn(Keeper, OwnSharedList);
        KeepExchanged(Keeper, ExchangedList);
    end;

    local procedure KeepOwn(var Keeper: Codeunit "PL List Keeper"; var Holder: Codeunit "PL Own Shared List")
    var
        L: List of [Text];
    begin
        L := NewList();
        Keeper.Keep(1, L);
        Holder.Keep(L);
    end;

    local procedure KeepExchanged(var Keeper: Codeunit "PL List Keeper"; var Holder: Codeunit "PL Exchanged List")
    var
        L: List of [Text];
    begin
        L := NewList();
        Keeper.Keep(2, L);
        Holder.Keep(L);
    end;

    local procedure NewList() L: List of [Text]
    begin
        L.Add('A');
    end;

    local procedure FillOthers()
    var
        SharedDictionary: Codeunit "PL Shared Dictionary";
        SharedJson: Codeunit "PL Shared Json";
        SharedInstance: Codeunit "PL Shared Instance";
        SharedInterface: Codeunit "PL Shared Interface";
        SharedTemp: Codeunit "PL Shared Temp Table";
        Value: Codeunit "PL Value";
        OtherValue: Codeunit "PL Value";
        Row: Record "PL Keyed" temporary;
        D: Dictionary of [Text, Text];
        O: JsonObject;
    begin
        D.Add('K', 'A');
        SharedDictionary.Keep(D);
        O.Add('K', 'A');
        SharedJson.Keep(O);
        Value.Set('A');
        SharedInstance.Keep(Value);
        OtherValue.Set('A');
        SharedInterface.Keep(OtherValue);
        Row.No := 'A';
        Row.Insert();
        SharedTemp.Keep(Row);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterFill()
    begin
    end;
}
