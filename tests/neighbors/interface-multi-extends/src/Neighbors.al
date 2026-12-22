interface "IME Base"
{
    procedure First(): Text;
}

interface "IME Mid" extends "IME Base"
{
    procedure Second(): Text;
}

interface "IME Top" extends "IME Mid"
{
    procedure First(Suffix: Text): Text;
}

codeunit 50000 "IME Impl" implements "IME Top"
{
    procedure First(): Text
    begin
        exit('first');
    end;

    procedure First(Suffix: Text): Text
    begin
        exit('first' + Suffix);
    end;

    procedure Second(): Text
    begin
        exit('second');
    end;
}

enum 50010 "IME Kind" implements "IME Mid"
{
    Extensible = true;

    value(0; Plain)
    {
        Implementation = "IME Mid" = "IME Impl";
    }
}

interface "IME Sig"
{
    procedure Cloud(): Text;
    procedure Named(A: Integer): Text;
    procedure Ret(): Text;
    procedure Intern(): Text;
}

codeunit 50002 "IME Impl Sig" implements "IME Sig"
{
    [Scope('Cloud')]
    procedure Cloud(): Text
    begin
        exit('cloud');
    end;

    procedure Named(B: Integer): Text
    begin
        exit('named ' + Format(B));
    end;

    procedure Ret() R: Text
    begin
        R := 'ret';
    end;

    internal procedure Intern(): Text
    begin
        exit('intern');
    end;
}

interface "IME Var Base"
{
    procedure Put(var A: Integer): Text;
}

interface "IME Var Derived" extends "IME Var Base"
{
    procedure Put(A: Integer): Text;
}

codeunit 50003 "IME Impl Var" implements "IME Var Derived"
{
    procedure Put(var A: Integer): Text
    begin
        exit('var');
    end;

    procedure Put(A: Integer): Text
    begin
        exit('value');
    end;
}

codeunit 50001 "IME Neighbor Tests"
{
    Subtype = Test;

    [Test]
    procedure SingleExtends_CallsBaseThroughDerived()
    var
        Impl: Codeunit "IME Impl";
        Mid: Interface "IME Mid";
    begin
        Mid := Impl;
        if Mid.First() <> 'first' then
            Error('base call');
        if Mid.Second() <> 'second' then
            Error('own call');
    end;

    [Test]
    procedure BaseOfBase_AssignsDownTheChain()
    var
        Impl: Codeunit "IME Impl";
        Top: Interface "IME Top";
        Base: Interface "IME Base";
    begin
        Top := Impl;
        Base := Top;
        if Base.First() <> 'first' then
            Error('base of base');
    end;

    [Test]
    procedure DerivedOverloadWithOtherParameters_BothCallable()
    var
        Impl: Codeunit "IME Impl";
        Top: Interface "IME Top";
    begin
        Top := Impl;
        if Top.First('!') <> 'first!' then
            Error('overload');
        if Top.First() <> 'first' then
            Error('base');
    end;

    [Test]
    procedure IsAndAs_OnSingleExtends()
    var
        Impl: Codeunit "IME Impl";
        Top: Interface "IME Top";
        Base: Interface "IME Base";
    begin
        Base := Impl;
        if not (Base is "IME Top") then
            Error('is');
        Top := Base as "IME Top";
        if Top.Second() <> 'second' then
            Error('as');
    end;

    [Test]
    procedure EnumOfDerivedInterface_AssignedToItsBase()
    var
        Kind: Enum "IME Kind";
        Base: Interface "IME Base";
    begin
        Base := Kind;
        if Base.First() <> 'first' then
            Error('enum');
    end;

    [Test]
    procedure ImplementationShapes_ScopeCloudInternalOtherNameNamedReturn()
    var
        Impl: Codeunit "IME Impl Sig";
        Sig: Interface "IME Sig";
    begin
        // IxMultiExtendsShapes.al of corpus pull request 1786 lists these as implementing; main runs them too.
        Sig := Impl;
        if Sig.Cloud() <> 'cloud' then
            Error('scope cloud');
        if Sig.Named(3) <> 'named 3' then
            Error('other parameter name');
        if Sig.Ret() <> 'ret' then
            Error('named return');
        if Sig.Intern() <> 'intern' then
            Error('internal');
    end;

    [Test]
    procedure SingleExtends_RedeclaresBaseMemberWithOtherVar()
    var
        Impl: Codeunit "IME Impl Var";
        Der: Interface "IME Var Derived";
        N: Integer;
    begin
        // No case measures a redeclaration with another `var`; main runs it, so the head does not refuse it.
        Der := Impl;
        N := 1;
        if Der.Put(N) <> 'value' then
            Error('value');
    end;
}
