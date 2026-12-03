// al-runner issue 10156: an enum that lists the base and the derived interface, with no value and a DefaultImplementation
// of the derived interface only (corpus pull request 1886, `LT IXB Empty`), assigned to the base. One test per shape next
// to it. Enums that do not list the base keep main's gate (header of IxMultiExtends.al).
interface "N10 Conn"
{
    procedure First(): Text;
}

interface "N10 Conn V2" extends "N10 Conn"
{
    procedure Second(): Text;
}

codeunit 50000 "N10 Impl"
    implements "N10 Conn V2"
{
    procedure First(): Text
    begin
        exit('first');
    end;

    procedure Second(): Text
    begin
        exit('second');
    end;
}

// The shape of the issue: lists the base and the derived interface, no values, a default of the derived interface only.
enum 50010 "N10 Lists Both" implements "N10 Conn", "N10 Conn V2"
{
    Extensible = true;
    DefaultImplementation = "N10 Conn V2" = "N10 Impl";
}

// Lists the base and the derived interface, a value with an implementation of both.
enum 50011 "N10 Lists Both Valued" implements "N10 Conn", "N10 Conn V2"
{
    Extensible = true;

    value(0; Plain)
    {
        Implementation = "N10 Conn" = "N10 Impl", "N10 Conn V2" = "N10 Impl";
    }
}

// The pinned shape: lists only the derived interface.
enum 50012 "N10 Lists Derived" implements "N10 Conn V2"
{
    Extensible = true;

    value(0; Plain)
    {
        Implementation = "N10 Conn V2" = "N10 Impl";
    }
}

codeunit 50050 "N10 Tests"
{
    Subtype = Test;

    // The loop of System Application's GetAllAccounts: no ordinal, so no assignment runs.
    [Test]
    procedure ListsBoth_NoValues_AssignedToBaseInEmptyLoop()
    var
        K: Enum "N10 Lists Both";
        F: Interface "N10 Conn";
        O: Integer;
        N: Integer;
    begin
        foreach O in Enum::"N10 Lists Both".Ordinals() do begin
            K := Enum::"N10 Lists Both".FromInteger(O);
            F := K;
            N += 1;
        end;
        if N <> 0 then
            Error('ordinals %1', N);
    end;

}

// The other shapes, in a codeunit of their own (a refused test flags the tests after it in its codeunit).
codeunit 50052 "N10 Other Tests"
{
    Subtype = Test;

    [Test]
    procedure ListsBoth_NoValues_AssignedToDerivedInEmptyLoop()
    var
        K: Enum "N10 Lists Both";
        F: Interface "N10 Conn V2";
        O: Integer;
        N: Integer;
    begin
        foreach O in Enum::"N10 Lists Both".Ordinals() do begin
            K := Enum::"N10 Lists Both".FromInteger(O);
            F := K;
            N += 1;
        end;
        if N <> 0 then
            Error('ordinals %1', N);
    end;

    [Test]
    procedure ListsBothValued_AssignedToBase()
    var
        K: Enum "N10 Lists Both Valued";
        F: Interface "N10 Conn";
    begin
        K := K::Plain;
        F := K;
        if F.First() <> 'first' then
            Error('first');
    end;

    [Test]
    procedure ListsDerived_AssignedToDerived()
    var
        K: Enum "N10 Lists Derived";
        F: Interface "N10 Conn V2";
    begin
        K := K::Plain;
        F := K;
        if F.Second() <> 'second' then
            Error('second');
    end;
}

// The pinned refusal, in a codeunit of its own: a refused test flags the tests after it in its codeunit.
codeunit 50051 "N10 Pinned Tests"
{
    Subtype = Test;

    [Test]
    procedure ListsDerived_AssignedToBase()
    var
        K: Enum "N10 Lists Derived";
        F: Interface "N10 Conn";
    begin
        K := K::Plain;
        F := K;
        if F.First() <> 'first' then
            Error('first');
    end;
}

// Review round 1 (H1): the cast of a lists-both enum with no implementation of the base runs. Corpus pull request 1886
// (IxEnumBaseAndDerived.al:682, :719) measures "Enum does not contain value N." (ArgumentOutOfRange).
codeunit 50053 "N10 Cast Runs Tests"
{
    Subtype = Test;

    [Test]
    procedure ListsBoth_NoValues_AssignedToBaseRuns()
    var
        K: Enum "N10 Lists Both";
        F: Interface "N10 Conn";
    begin
        asserterror F := K;
        if GetLastErrorText() <> 'Enum does not contain value 0.' then
            Error('text %1', GetLastErrorText());
        if GetLastErrorCode() <> 'ArgumentOutOfRange' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure ListsBoth_NoValues_FromIntegerToBase()
    var
        K: Enum "N10 Lists Both";
        F: Interface "N10 Conn";
    begin
        K := Enum::"N10 Lists Both".FromInteger(5);
        asserterror F := K;
        if GetLastErrorText() <> 'Enum does not contain value 5.' then
            Error('text %1', GetLastErrorText());
    end;
}

// Not measured by corpus pull request 1886, so refused as on main: the enum whose cast main refused, into a List of the
// base. One codeunit of its own.
codeunit 50056 "N10 List Tests"
{
    Subtype = Test;

    [Test]
    procedure ListsBoth_NoValues_IntoListOfBase()
    var
        K: Enum "N10 Lists Both";
        L: List of [Interface "N10 Conn"];
    begin
        asserterror L.Add(K);
    end;
}

// Lists both, a DefaultImplementation of the base too: main's conversion, clean.
enum 50013 "N10 Lists Both Default Base" implements "N10 Conn", "N10 Conn V2"
{
    Extensible = true;
    DefaultImplementation = "N10 Conn" = "N10 Impl", "N10 Conn V2" = "N10 Impl";
}

codeunit 50055 "N10 Default Base Tests"
{
    Subtype = Test;

    [Test]
    procedure ListsBothDefaultBase_NoValues_AssignedToBaseInEmptyLoop()
    var
        K: Enum "N10 Lists Both Default Base";
        F: Interface "N10 Conn";
        O: Integer;
        N: Integer;
    begin
        foreach O in Enum::"N10 Lists Both Default Base".Ordinals() do begin
            K := Enum::"N10 Lists Both Default Base".FromInteger(O);
            F := K;
            N += 1;
        end;
        if N <> 0 then
            Error('ordinals %1', N);
    end;
}

// Lists both, no implementation entry, no value: main's conversion, clean.
enum 50014 "N10 Both Bare" implements "N10 Conn", "N10 Conn V2"
{
    Extensible = true;
}

codeunit 50060 "N10 Both Bare Tests"
{
    Subtype = Test;

    [Test]
    procedure ListsBoth_NoEntry_AssignedToBaseInEmptyLoop()
    var
        K: Enum "N10 Both Bare";
        F: Interface "N10 Conn";
        O: Integer;
        N: Integer;
    begin
        foreach O in Enum::"N10 Both Bare".Ordinals() do begin
            K := Enum::"N10 Both Bare".FromInteger(O);
            F := K;
            N += 1;
        end;
        if N <> 0 then
            Error('ordinals %1', N);
    end;
}

// Lists only the derived interface, no implementation entry, no value: main's conversion, clean.
enum 50015 "N10 Derived Bare" implements "N10 Conn V2"
{
    Extensible = true;
}

codeunit 50061 "N10 Derived Bare Tests"
{
    Subtype = Test;

    [Test]
    procedure ListsDerived_NoEntry_AssignedToBaseInEmptyLoop()
    var
        K: Enum "N10 Derived Bare";
        F: Interface "N10 Conn";
        O: Integer;
        N: Integer;
    begin
        foreach O in Enum::"N10 Derived Bare".Ordinals() do begin
            K := Enum::"N10 Derived Bare".FromInteger(O);
            F := K;
            N += 1;
        end;
        if N <> 0 then
            Error('ordinals %1', N);
    end;
}

// Lists both, an UnknownValueImplementation of the derived interface only: main refused it; served by the rule of
// corpus pull request 1886 (no ordinal, so no assignment runs).
enum 50016 "N10 Both Unknown" implements "N10 Conn", "N10 Conn V2"
{
    Extensible = true;
    UnknownValueImplementation = "N10 Conn V2" = "N10 Impl";
}

codeunit 50062 "N10 Both Unknown Tests"
{
    Subtype = Test;

    [Test]
    procedure ListsBoth_UnknownDerived_AssignedToBaseInEmptyLoop()
    var
        K: Enum "N10 Both Unknown";
        F: Interface "N10 Conn";
        O: Integer;
        N: Integer;
    begin
        foreach O in Enum::"N10 Both Unknown".Ordinals() do begin
            K := Enum::"N10 Both Unknown".FromInteger(O);
            F := K;
            N += 1;
        end;
        if N <> 0 then
            Error('ordinals %1', N);
    end;
}

// Lists both, a DefaultImplementation of the derived interface and a value without Implementation: refused on main and
// head (the value has no implementation of the base).
enum 50017 "N10 Both Plain Value" implements "N10 Conn", "N10 Conn V2"
{
    Extensible = true;
    DefaultImplementation = "N10 Conn V2" = "N10 Impl";

    value(0; Plain) { }
}

codeunit 50063 "N10 Both Plain Value Tests"
{
    Subtype = Test;

    [Test]
    procedure ListsBoth_DefaultDerivedPlainValue_AssignedToBase()
    var
        K: Enum "N10 Both Plain Value";
        F: Interface "N10 Conn";
        O: Integer;
        N: Integer;
    begin
        foreach O in Enum::"N10 Both Plain Value".Ordinals() do begin
            K := Enum::"N10 Both Plain Value".FromInteger(O);
            F := K;
            N += 1;
        end;
        if N <> 0 then
            Error('ordinals %1', N);
    end;
}
