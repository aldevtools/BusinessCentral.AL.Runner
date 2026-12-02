interface "IML First"
{
    procedure First(): Text;
}

interface "IML Second"
{
    procedure Second(): Text;
}

interface "IML Third"
{
    procedure Third(): Text;
}

interface "IML Over A"
{
    procedure Pick(A: Integer): Text;
}

interface "IML Over B"
{
    procedure Pick(A: Text): Text;
}

interface "IML Two" extends "IML First", "IML Second"
{
}

interface "IML Three" extends "IML First", "IML Second", "IML Third"
{
}

interface "IML Left" extends "IML First"
{
}

interface "IML Right" extends "IML First"
{
}

interface "IML Diamond" extends "IML Left", "IML Right"
{
}

interface "IML Over" extends "IML Over A", "IML Over B"
{
}

interface "IML Mixed" extends "IML Two", "IML Third"
{
}

codeunit 50000 "IML Impl" implements "IML Three", "IML Diamond", "IML Over", "IML Mixed"
{
    procedure First(): Text
    begin
        exit('first');
    end;

    procedure Second(): Text
    begin
        exit('second');
    end;

    procedure Third(): Text
    begin
        exit('third');
    end;

    procedure Pick(A: Integer): Text
    begin
        exit('int');
    end;

    procedure Pick(A: Text): Text
    begin
        exit('text');
    end;
}

codeunit 50001 "IML Neighbor Tests"
{
    Subtype = Test;

    [Test]
    procedure TwoBases_CallsEach()
    var
        Impl: Codeunit "IML Impl";
        Both: Interface "IML Two";
    begin
        Both := Impl;
        if (Both.First() <> 'first') or (Both.Second() <> 'second') then
            Error('two bases');
    end;

    [Test]
    procedure ThreeBases_CallsEach()
    var
        Impl: Codeunit "IML Impl";
        All: Interface "IML Three";
    begin
        All := Impl;
        if (All.First() + All.Second() + All.Third()) <> 'firstsecondthird' then
            Error('three bases');
    end;

    [Test]
    procedure TwoBases_AssignsToEachBase()
    var
        Impl: Codeunit "IML Impl";
        Both: Interface "IML Two";
        First: Interface "IML First";
        Second: Interface "IML Second";
    begin
        Both := Impl;
        First := Both;
        Second := Both;
        if (First.First() <> 'first') or (Second.Second() <> 'second') then
            Error('assign to base');
    end;

    [Test]
    procedure Diamond_CallsTheSharedBase()
    var
        Impl: Codeunit "IML Impl";
        D: Interface "IML Diamond";
        First: Interface "IML First";
    begin
        D := Impl;
        First := D;
        if (D.First() <> 'first') or (First.First() <> 'first') then
            Error('diamond');
    end;

    [Test]
    procedure BaseOfBase_ThroughAListedBase()
    var
        Impl: Codeunit "IML Impl";
        M: Interface "IML Mixed";
        First: Interface "IML First";
    begin
        M := Impl;
        First := M;
        if (M.Third() <> 'third') or (First.First() <> 'first') then
            Error('base of base');
    end;

    [Test]
    procedure SameNameOtherParameterTypes_PicksByArgument()
    var
        Impl: Codeunit "IML Impl";
        O: Interface "IML Over";
    begin
        O := Impl;
        if (O.Pick(1) <> 'int') or (O.Pick('x') <> 'text') then
            Error('overload');
    end;

    [Test]
    procedure IsAndAs_AgainstTheListedBases()
    var
        Impl: Codeunit "IML Impl";
        First: Interface "IML First";
        Both: Interface "IML Two";
    begin
        First := Impl;
        if not (First is "IML Two") then
            Error('is');
        Both := First as "IML Two";
        if Both.Second() <> 'second' then
            Error('as');
    end;
}
