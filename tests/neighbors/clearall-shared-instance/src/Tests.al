codeunit 79910 "CSN Tests"
{
    Subtype = Test;

    local procedure Obs(T: Text)
    begin
        Error('OBS[%1]', T);
    end;

    [Test]
    procedure TableNo_TempOnly_Unshared()
    var
        Owner: Codeunit "CSN Table No Owner";
    begin
        Obs(Owner.FillAndClear(false));
    end;

    [Test]
    procedure TableNo_TempOnly_OuterHolder()
    var
        Owner: Codeunit "CSN Table No Owner";
        Outer: Codeunit "CSN Store";
        S: Text;
    begin
        Owner.Share(Outer);
        S := Owner.FillAndClear(false);
        Obs(S + ' outer=' + Format(Outer.Rows()));
    end;

    [Test]
    procedure TableNo_TempOnly_OnRun()
    var
        Row: Record "CSN Row";
        Owner: Codeunit "CSN Table No Owner";
    begin
        Owner.Run(Row);
        Obs(Format(Row.No));
    end;

    [Test]
    procedure TableNo_Bound_OuterHolder()
    var
        Owner: Codeunit "CSN Table No Owner";
        Outer: Codeunit "CSN Store";
        S: Text;
    begin
        Owner.Share(Outer);
        S := Owner.FillAndClear(true);
        Obs(S);
    end;

    [Test]
    procedure Plain_TempTableSharedByRecord()
    var
        Owner: Codeunit "CSN Owner";
    begin
        Obs(Owner.TempShared());
    end;

    [Test]
    procedure Plain_UnmeasuredGlobalKind_Shared()
    var
        Owner: Codeunit "CSN Owner";
        Outer: Codeunit "CSN Byte Store";
    begin
        Obs(Owner.UnknownKind(Outer));
    end;
}

// A refused test flags the tests after it in the same codeunit: the two that main or the head refuses come last.
codeunit 79911 "CSN Shape Tests"
{
    Subtype = Test;

    local procedure Obs(T: Text)
    begin
        Error('OBS[%1]', T);
    end;

    [Test]
    procedure SelfLink_OnlyOwnInstances()
    var
        P: Page "CSN Self Page";
    begin
        P.Start();
        P.Wipe();
        Obs('ran');
    end;

    [Test]
    procedure Array_SharedChild()
    var
        Owner: Codeunit "CSN Array Owner";
        X: Codeunit "CSN Plain Value";
    begin
        X.Put(5);
        Owner.Keep(X);
        Owner.Wipe();
        Obs(Format(X.Get()));
    end;

    [Test]
    procedure Bound_Child()
    var
        P: Page "CSN Bound Page";
        X: Codeunit "CSN Bound Child";
    begin
        X.Bind();
        P.Set(X);
        P.Wipe();
        Obs('ran');
    end;

    [Test]
    procedure PageExt_CodeunitArray()
    var
        P: Page "CSN Value Page";
        X: Codeunit "CSN Plain Value";
    begin
        X.Put(5);
        P.Set(X);
        P.Wipe();
        Obs(Format(X.Get()));
    end;

    [Test]
    procedure Report_RunningWithDataItem()
    var
        R: Report "CSN Running";
        X: Codeunit "CSN Plain Value";
    begin
        X.Put(5);
        R.Set(X);
        R.Run();
        Obs(Format(X.Get()));
    end;

    [Test]
    procedure TableOtherPart_UnmeasuredKind()
    var
        Row: Record "CSN Holder Row";
        X: Codeunit "CSN Byte Store";
    begin
        X.Bump();
        Row.SetB(X);
        Row.WipeExt();
        Obs(Format(X.Value()));
    end;
}

codeunit 79912 "CSN Extension Tests"
{
    Subtype = Test;

    local procedure Obs(T: Text)
    begin
        Error('OBS[%1]', T);
    end;

    [Test]
    procedure TableExt_ArrayShared()
    var
        Row: Record "CSN Holder Row";
        X: Codeunit "CSN Plain Value";
    begin
        X.Put(5);
        Row.SetArr(X);
        Row.WipeExt();
        Obs(Format(X.Get()));
    end;
}

// A Variant global that holds a bound instance is refused: each test has its own codeunit.
codeunit 79913 "CSN Variant Tests"
{
    Subtype = Test;

    [Test]
    procedure Variant_HoldsBound()
    var
        Owner: Codeunit "CSN Variant Owner";
        X: Codeunit "CSN Bound Value";
    begin
        Owner.Keep(X);
        Owner.Wipe();
        Error('OBS[%1]', Owner.Assigned());
    end;
}

codeunit 79914 "CSN Variant Array Tests"
{
    Subtype = Test;

    [Test]
    procedure VariantElement_HoldsBound()
    var
        Owner: Codeunit "CSN Variant Owner";
        X: Codeunit "CSN Bound Value";
    begin
        Owner.KeepElement(X);
        Owner.Wipe();
        Error('OBS[%1]', Owner.ElementAssigned());
    end;
}

codeunit 79930 "CSN Variant Bound"
{
    EventSubscriberInstance = Manual;

    var
        N: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CSN Publisher", 'OnPing', '', false, false)]
    local procedure OnPing()
    begin
        N += 1;
    end;
}

codeunit 79932 "CSN Bound Value"
{
    var
        Sub: Codeunit "CSN Variant Bound";

    procedure Bind(): Codeunit "CSN Variant Bound"
    begin
        BindSubscription(Sub);
        exit(Sub);
    end;
}

codeunit 79931 "CSN Variant Owner"
{
    var
        V: Variant;
        A: array[2] of Variant;

    procedure Keep(var X: Codeunit "CSN Bound Value")
    begin
        V := X.Bind();
    end;

    procedure KeepElement(var X: Codeunit "CSN Bound Value")
    begin
        A[2] := X.Bind();
    end;

    procedure Wipe()
    begin
        ClearAll();
    end;

    procedure Assigned(): Boolean
    begin
        exit(V.IsCodeunit);
    end;

    procedure ElementAssigned(): Boolean
    begin
        exit(A[2].IsCodeunit);
    end;
}
