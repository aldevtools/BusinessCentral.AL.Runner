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
}
