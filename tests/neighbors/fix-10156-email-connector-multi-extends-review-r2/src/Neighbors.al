// Review round 2 of al-runner pull request 10163: the cast of an enum that lists a base interface and an interface that
// extends it, next to System Application's "Email Connector" (an unrelated interface with its own DefaultImplementation),
// and the "Unable to cast" error of corpus pull request 1886 (IxEnumOtherInterface.al, IxEnumCrossApp.al). One test per
// shape; the shapes where main's lowering gives the rule's result have no row.
interface "N11 Conn"
{
    procedure First(): Text;
}

interface "N11 Conn V2" extends "N11 Conn"
{
    procedure Second(): Text;
}

interface "N11 Rate"
{
    procedure Limit(): Integer;
}

interface "N11 X1"
{
    procedure P1();
}

interface "N11 X2"
{
    procedure P2();
}

interface "N11 X3"
{
    procedure P3();
}

codeunit 50100 "N11 Impl" implements "N11 Conn V2"
{
    procedure First(): Text
    begin
        exit('impl.first');
    end;

    procedure Second(): Text
    begin
        exit('impl.second');
    end;
}

codeunit 50101 "N11 Base" implements "N11 Conn"
{
    procedure First(): Text
    begin
        exit('base.first');
    end;
}

codeunit 50102 "N11 Rate Impl" implements "N11 Rate"
{
    procedure Limit(): Integer
    begin
        exit(10);
    end;
}

codeunit 50103 "N11 Xs" implements "N11 X1", "N11 X2", "N11 X3"
{
    procedure P1()
    begin
    end;

    procedure P2()
    begin
    end;

    procedure P3()
    begin
    end;
}

// C1: System Application's shape (IxEnumOtherInterface.al:56).
enum 50110 "N11 Email Like" implements "N11 Conn", "N11 Conn V2", "N11 Rate"
{
    Extensible = true;
    DefaultImplementation = "N11 Rate" = "N11 Rate Impl", "N11 Conn V2" = "N11 Impl";
}

// C3 values: C1 with a value that names the base and the derived interface (IxEnumOtherInterface.al:76).
enum 50111 "N11 Email Like Valued" implements "N11 Conn", "N11 Conn V2", "N11 Rate"
{
    Extensible = true;
    DefaultImplementation = "N11 Conn V2" = "N11 Impl", "N11 Rate" = "N11 Rate Impl";

    value(1; Named)
    {
        Implementation = "N11 Conn" = "N11 Base", "N11 Conn V2" = "N11 Impl";
    }
}

// C4d: a DefaultImplementation of the base, an UnknownValueImplementation of the derived interface (IxEnumOtherInterface.al:104).
enum 50112 "N11 Def Base Unknown Der" implements "N11 Conn", "N11 Conn V2"
{
    Extensible = true;
    DefaultImplementation = "N11 Conn" = "N11 Base";
    UnknownValueImplementation = "N11 Conn V2" = "N11 Impl";
}

// UnkBase: an UnknownValueImplementation of the base only (IxEnumCrossApp.al, enum UnkBase).
enum 50113 "N11 Unknown Base" implements "N11 Conn", "N11 Conn V2"
{
    Extensible = true;
    UnknownValueImplementation = "N11 Conn" = "N11 Base";
}

// The base at list position 3 (not measured): main refused the first, ran the second.
enum 50114 "N11 Far Unknown Der" implements "N11 X1", "N11 X2", "N11 X3", "N11 Conn", "N11 Conn V2"
{
    Extensible = true;
    UnknownValueImplementation = "N11 Conn V2" = "N11 Impl";
}

enum 50115 "N11 Far Def Base" implements "N11 X1", "N11 X2", "N11 X3", "N11 Conn", "N11 Conn V2"
{
    Extensible = true;
    DefaultImplementation = "N11 Conn" = "N11 Base";
    UnknownValueImplementation = "N11 Conn V2" = "N11 Impl";
}

// Two unrelated interfaces only, an UnknownValueImplementation of one: not an enum of the rule, main's conversion.
enum 50116 "N11 Unrelated Unknown" implements "N11 Rate", "N11 X1"
{
    Extensible = true;
    UnknownValueImplementation = "N11 X1" = "N11 Xs";
}

// Review round 3: an UnknownValueImplementation of the derived interface only and a value that implements both
// (1886 `LT XE Unk` ValA): the cast of the value is main's clean conversion.
enum 50117 "N11 Unknown Der Valued" implements "N11 Conn", "N11 Conn V2"
{
    Extensible = true;
    UnknownValueImplementation = "N11 Conn V2" = "N11 Impl";

    value(1; One)
    {
        Implementation = "N11 Conn" = "N11 Base", "N11 Conn V2" = "N11 Impl";
    }
}

// Review round 3: the base and a grandchild interface, the interface between them not listed (no 1886 cell): main's result.
interface "N11 Mid" extends "N11 Conn"
{
    procedure Mid(): Text;
}

interface "N11 Grand" extends "N11 Mid"
{
    procedure Grand(): Text;
}

codeunit 50104 "N11 Grand Impl" implements "N11 Grand"
{
    procedure First(): Text
    begin
        exit('grand.first');
    end;

    procedure Mid(): Text
    begin
        exit('grand.mid');
    end;

    procedure Grand(): Text
    begin
        exit('grand.grand');
    end;
}

enum 50118 "N11 Grand Default" implements "N11 Conn", "N11 Grand"
{
    Extensible = true;
    DefaultImplementation = "N11 Grand" = "N11 Grand Impl";
}

enum 50119 "N11 Grand Unknown" implements "N11 Conn", "N11 Grand"
{
    Extensible = true;
    DefaultImplementation = "N11 Conn" = "N11 Base";
    UnknownValueImplementation = "N11 Grand" = "N11 Grand Impl";
}

codeunit 50160 "N11 Round 3 Tests"
{
    Subtype = Test;

    [Test]
    procedure UnknownDerValued_ValueToBase()
    var
        K: Enum "N11 Unknown Der Valued";
        B: Interface "N11 Conn";
    begin
        K := K::One;
        B := K;
        if B.First() <> 'base.first' then
            Error('got %1', B.First());
    end;

    [Test]
    procedure UnknownDerValued_ValueToDerived()
    var
        K: Enum "N11 Unknown Der Valued";
        D: Interface "N11 Conn V2";
    begin
        K := K::One;
        D := K;
        if D.Second() <> 'impl.second' then
            Error('got %1', D.Second());
    end;

    [Test]
    procedure GrandDefault_CastToBase()
    var
        K: Enum "N11 Grand Default";
        B: Interface "N11 Conn";
    begin
        asserterror B := K;
    end;

    [Test]
    procedure GrandUnknown_CastToBaseAt7()
    var
        K: Enum "N11 Grand Unknown";
        B: Interface "N11 Conn";
    begin
        K := Enum::"N11 Grand Unknown".FromInteger(7);
        asserterror B := K;
    end;
}

codeunit 50150 "N11 Email Like Tests"
{
    Subtype = Test;

    [Test]
    procedure EmailLike_EmptyLoopToBase()
    var
        K: Enum "N11 Email Like";
        F: Interface "N11 Conn";
        O: Integer;
        N: Integer;
    begin
        foreach O in Enum::"N11 Email Like".Ordinals() do begin
            K := Enum::"N11 Email Like".FromInteger(O);
            F := K;
            N += 1;
        end;
        if N <> 0 then
            Error('ordinals %1', N);
    end;

    [Test]
    procedure EmailLike_CastToBaseAt7()
    var
        K: Enum "N11 Email Like";
        F: Interface "N11 Conn";
    begin
        K := Enum::"N11 Email Like".FromInteger(7);
        asserterror F := K;
        if GetLastErrorText() <> 'Enum does not contain value 7.' then
            Error('text %1', GetLastErrorText());
        if GetLastErrorCode() <> 'ArgumentOutOfRange' then
            Error('code %1', GetLastErrorCode());
    end;
}

codeunit 50151 "N11 Unrelated Var Tests"
{
    Subtype = Test;

    // The unrelated interface of the same enum: main's conversion (its own default), same result.
    [Test]
    procedure EmailLike_CastToRateAt0()
    var
        K: Enum "N11 Email Like";
        R: Interface "N11 Rate";
    begin
        asserterror R := K;
        if GetLastErrorText() <> 'Enum does not contain value 0.' then
            Error('text %1', GetLastErrorText());
    end;

    // The derived interface: main's conversion, same result.
    [Test]
    procedure EmailLike_CastToDerivedAt0()
    var
        K: Enum "N11 Email Like";
        D: Interface "N11 Conn V2";
    begin
        asserterror D := K;
        if GetLastErrorText() <> 'Enum does not contain value 0.' then
            Error('text %1', GetLastErrorText());
    end;

    // A value that names the base: main's conversion, same result (IxEnumOtherInterface.al:367).
    [Test]
    procedure EmailLikeValued_NamedValueToBase()
    var
        K: Enum "N11 Email Like Valued";
        F: Interface "N11 Conn";
    begin
        K := Enum::"N11 Email Like Valued"::Named;
        F := K;
        if F.First() <> 'base.first' then
            Error('first %1', F.First());
    end;
}

codeunit 50152 "N11 Def Base Unknown Der Tests"
{
    Subtype = Test;

    // Main raised "Enum does not contain value 0."; BC raises "Unable to cast" at index 0 (IxEnumOtherInterface.al:565).
    [Test]
    procedure DefBaseUnknownDer_CastToBaseAt0()
    var
        K: Enum "N11 Def Base Unknown Der";
        F: Interface "N11 Conn";
    begin
        asserterror F := K;
        if GetLastErrorText() <> 'Unable to cast enum ''N11 Def Base Unknown Der'' with value ''0'' to interface at index 0. Try to recompile dependent extensions.' then
            Error('text %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Argument' then
            Error('code %1', GetLastErrorCode());
    end;

    // The derived interface gets its UnknownValueImplementation: main's conversion, same result.
    [Test]
    procedure DefBaseUnknownDer_CastToDerivedAt7()
    var
        K: Enum "N11 Def Base Unknown Der";
        D: Interface "N11 Conn V2";
    begin
        K := Enum::"N11 Def Base Unknown Der".FromInteger(7);
        D := K;
        if D.Second() <> 'impl.second' then
            Error('second %1', D.Second());
    end;
}

codeunit 50153 "N11 Def Base Unknown Der Run"
{
    // A guarded Codeunit.Run of the cast (IxEnumOtherInterface.al:582).
    trigger OnRun()
    var
        K: Enum "N11 Def Base Unknown Der";
        F: Interface "N11 Conn";
    begin
        F := K;
    end;
}

codeunit 50154 "N11 Guarded Tests"
{
    Subtype = Test;

    [Test]
    procedure DefBaseUnknownDer_GuardedRun()
    begin
        if Codeunit.Run(Codeunit::"N11 Def Base Unknown Der Run") then
            Error('ran');
        if GetLastErrorText() <> 'Unable to cast enum ''N11 Def Base Unknown Der'' with value ''0'' to interface at index 0. Try to recompile dependent extensions.' then
            Error('text %1', GetLastErrorText());
    end;
}

codeunit 50155 "N11 Unknown Base Tests"
{
    Subtype = Test;

    // The base gets its own UnknownValueImplementation: main's conversion, same result.
    [Test]
    procedure UnknownBase_CastToBaseAt7()
    var
        K: Enum "N11 Unknown Base";
        F: Interface "N11 Conn";
    begin
        K := Enum::"N11 Unknown Base".FromInteger(7);
        F := K;
        if F.First() <> 'base.first' then
            Error('first %1', F.First());
    end;

    // The derived interface has none: main raised "Enum does not contain value 7."; BC "Unable to cast" at index 1.
    [Test]
    procedure UnknownBase_CastToDerivedAt7()
    var
        K: Enum "N11 Unknown Base";
        D: Interface "N11 Conn V2";
    begin
        K := Enum::"N11 Unknown Base".FromInteger(7);
        asserterror D := K;
        if GetLastErrorText() <> 'Unable to cast enum ''N11 Unknown Base'' with value ''7'' to interface at index 1. Try to recompile dependent extensions.' then
            Error('text %1', GetLastErrorText());
    end;
}

codeunit 50156 "N11 Far Unknown Der Tests"
{
    Subtype = Test;

    // Main refused it; "Unable to cast" at list position 3 is not measured: still refused.
    [Test]
    procedure FarUnknownDer_CastToBase()
    var
        K: Enum "N11 Far Unknown Der";
        F: Interface "N11 Conn";
    begin
        asserterror F := K;
    end;
}

codeunit 50157 "N11 Far Def Base Tests"
{
    Subtype = Test;

    // Main ran it; position 3 is not measured: main's result stays ("Enum does not contain value 0.").
    [Test]
    procedure FarDefBase_CastToBase()
    var
        K: Enum "N11 Far Def Base";
        F: Interface "N11 Conn";
    begin
        asserterror F := K;
        if GetLastErrorText() <> 'Enum does not contain value 0.' then
            Error('text %1', GetLastErrorText());
    end;
}

codeunit 50158 "N11 Unrelated Unknown Tests"
{
    Subtype = Test;

    // Not an enum of the rule (no interface extends another): main's conversion stays.
    [Test]
    procedure UnrelatedUnknown_CastToRate()
    var
        K: Enum "N11 Unrelated Unknown";
        R: Interface "N11 Rate";
    begin
        asserterror R := K;
        if GetLastErrorText() <> 'Enum does not contain value 0.' then
            Error('text %1', GetLastErrorText());
    end;
}

codeunit 50159 "N11 List Tests"
{
    Subtype = Test;

    // The enum whose cast main refused into a List of the base: refused as on main.
    [Test]
    procedure EmailLike_IntoListOfBase()
    var
        K: Enum "N11 Email Like";
        L: List of [Interface "N11 Conn"];
    begin
        asserterror L.Add(K);
    end;

    // Review round 3: the List.Add of that enum in a foreach over its empty Ordinals(): never runs, a pass on main and head.
    [Test]
    procedure EmailLike_EmptyLoopIntoListOfBase()
    var
        L: List of [Interface "N11 Conn"];
        O: Integer;
    begin
        foreach O in Enum::"N11 Email Like".Ordinals() do
            L.Add(Enum::"N11 Email Like".FromInteger(O));
        if L.Count() <> 0 then
            Error('count %1', L.Count());
    end;

    // Review round 3: the List.Add of that enum in a branch that is not taken: a pass on main and head.
    [Test]
    procedure EmailLike_UntakenIfIntoListOfBase()
    var
        K: Enum "N11 Email Like";
        L: List of [Interface "N11 Conn"];
        N: Integer;
    begin
        N := 1;
        if N = 2 then
            L.Add(K);
        if L.Count() <> 0 then
            Error('count %1', L.Count());
    end;

    // An enum whose cast main ran ("Enum does not contain value 0.") into a List of the base: List.Add refuses the
    // conversion at run time on main and on head (not run on both). BC raises "Unable to cast" (the assertion).
    [Test]
    procedure DefBaseUnknownDer_IntoListOfBase()
    var
        K: Enum "N11 Def Base Unknown Der";
        L: List of [Interface "N11 Conn"];
    begin
        asserterror L.Add(K);
        if GetLastErrorText() <> 'Unable to cast enum ''N11 Def Base Unknown Der'' with value ''0'' to interface at index 0. Try to recompile dependent extensions.' then
            Error('text %1', GetLastErrorText());
    end;
}
