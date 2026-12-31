using NB.Ns;

interface "NB IShape"
{
    procedure Name(): Text;
}

// The short name of an interface of the namespace NB.Dup, which this file does not use.
interface "NB IDup"
{
    procedure Other(): Text;
}

interface "NB IWide" extends "NB IShape"
{
    procedure Width(): Integer;
}

codeunit 78620 "NB Shape" implements "NB IWide"
{
    procedure Name(): Text
    begin
        exit('a');
    end;

    procedure Width(): Integer
    begin
        exit(1);
    end;
}

enum 78620 "NB Kind" implements "NB IShape"
{
    value(0; Plain)
    {
        Implementation = "NB IShape" = "NB Shape";
    }
}

codeunit 78621 "NB Events"
{
    [IntegrationEvent(false, false)]
    procedure OnNobody(S: Interface "NB IShape")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnAnything(V: Variant)
    begin
    end;
}

codeunit 78622 "NB Neighbors"
{
    Subtype = Test;

    [Test]
    procedure Assigned_ByValueAndExitAndListAdd()
    var
        S: Interface "NB IShape";
        L: List of [Interface "NB IShape"];
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        L.Add(Returned(S));
        Check(Named(S) = 'a', 'by value');
        Check(L.Count() = 1, 'count');
    end;

    [Test]
    procedure Assigned_IntoVariant()
    var
        S: Interface "NB IShape";
        Impl: Codeunit "NB Shape";
        V: Variant;
    begin
        S := Impl;
        V := S;
        Check(V.IsCodeunit(), 'variant');
    end;

    [Test]
    procedure Unset_PassedByVar()
    var
        S: Interface "NB IShape";
    begin
        TakeByVar(S);
    end;

    [Test]
    procedure Unset_IsAndAs()
    var
        S: Interface "NB IShape";
    begin
        Check(not (S is "NB IWide"), 'is');
    end;

    [Test]
    procedure Unset_DiscardedResult()
    begin
        NoShape();
    end;

    [Test]
    procedure Unset_PublisherWithoutSubscriber()
    var
        S: Interface "NB IShape";
        Events: Codeunit "NB Events";
    begin
        Events.OnNobody(S);
    end;

    [Test]
    procedure Extended_Assigned_AsBase()
    var
        W: Interface "NB IWide";
        S: Interface "NB IShape";
        Impl: Codeunit "NB Shape";
    begin
        W := Impl;
        S := W;
        Check(Named(W) = 'a', 'wide by value');
        Check(S.Name() = 'a', 'base');
    end;

    [Test]
    procedure Extended_Unset_ByValue()
    var
        W: Interface "NB IWide";
    begin
        asserterror Named(W);
        Check(GetLastErrorText() = 'Interface not initialized', GetLastErrorText());
    end;

    [Test]
    procedure Enum_IntoInterface()
    var
        S: Interface "NB IShape";
    begin
        S := "NB Kind"::Plain;
        Check(Named(S) = 'a', 'enum');
    end;

    [Test]
    procedure AddRange_OfAList()
    var
        S: Interface "NB IShape";
        Source: List of [Interface "NB IShape"];
        Target: List of [Interface "NB IShape"];
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        Source.Add(S);
        Target.AddRange(Source);
        Check(Target.Count() = 1, 'count');
    end;

    [Test]
    procedure RemoveStatement_Unset()
    var
        S: Interface "NB IShape";
        L: List of [Interface "NB IShape"];
    begin
        asserterror L.Remove(S);
        Check(GetLastErrorText() <> '', 'error');
    end;

    [Test]
    procedure RemoveStatement_Assigned()
    var
        S: Interface "NB IShape";
        L: List of [Interface "NB IShape"];
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        L.Add(S);
        asserterror L.Remove(S);
        Check(GetLastErrorText() <> '', 'error');
    end;

    [Test]
    procedure Unset_VariantPublisherWithoutSubscriber()
    var
        S: Interface "NB IShape";
        Events: Codeunit "NB Events";
    begin
        asserterror Events.OnAnything(S);
        Check(GetLastErrorText() = 'Interface not initialized', GetLastErrorText());
    end;

    [Test]
    procedure Unset_ListSearchInParentheses()
    var
        S: Interface "NB IShape";
        L: List of [Interface "NB IShape"];
    begin
        asserterror if L.Contains((S)) then;
        Check(StrPos(GetLastErrorText(), 'not supported on lists') > 0, GetLastErrorText());
    end;

    [Test]
    procedure Assigned_LastIndexOf()
    var
        S: Interface "NB IShape";
        L: List of [Interface "NB IShape"];
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        L.Add(S);
        asserterror if L.LastIndexOf(S) = 0 then;
        Check(StrPos(GetLastErrorText(), 'not supported on lists') > 0, GetLastErrorText());
    end;

    [Test]
    procedure Assigned_InSetOfTwo()
    var
        S: Interface "NB IShape";
        T: Interface "NB IShape";
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        asserterror if S in [S, T] then;
        Check(StrPos(GetLastErrorText(), 'Unable to compare operands') = 1, GetLastErrorText());
    end;

    [Test]
    procedure Assigned_InExtendedElement()
    var
        W: Interface "NB IWide";
        S: Interface "NB IShape";
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        W := Impl;
        asserterror if S in [W] then;
        Check(StrPos(GetLastErrorText(), 'with NavInterfaceHandle.') > 0, GetLastErrorText());
    end;

    [Test]
    procedure Assigned_InOtherCaseOfTheInterface()
    var
        S: Interface "NB IShape";
        T: Interface "nb ishape";
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        T := Impl;
        asserterror if S in [T] then;
        Check(StrPos(GetLastErrorText(), 'with Codeunit78620.') > 0, GetLastErrorText());
    end;

    [Test]
    procedure Assigned_InQualifiedInterface()
    var
        S: Interface "NB INs";
        T: Interface NB.Ns."NB INs";
        Impl: Codeunit "NB Ns Shape";
    begin
        S := Impl;
        T := Impl;
        asserterror if S in [T] then;
        Check(StrPos(GetLastErrorText(), 'with Codeunit78628.') > 0, GetLastErrorText());
    end;

    [Test]
    procedure Assigned_InFunctionResultOfOtherCase()
    var
        S: Interface "NB IShape";
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        asserterror if S in [OtherCase()] then;
        Check(StrPos(GetLastErrorText(), 'with Codeunit78620.') > 0, GetLastErrorText());
    end;

    [Test]
    procedure Assigned_InExtendedFunctionResult()
    var
        S: Interface "NB IShape";
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        asserterror if S in [Wide()] then;
        Check(StrPos(GetLastErrorText(), 'with NavInterfaceHandle.') > 0, GetLastErrorText());
    end;

    [Test]
    procedure Assigned_FormatString()
    var
        S: Interface "NB IShape";
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        Check(Format(S, 0, '<Standard Format,0>') = '78620', 'format string');
    end;

    [Test]
    procedure Assigned_FormatStringInLength()
    var
        S: Interface "NB IShape";
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        Check(Format(S, 8, '<Standard Format,0>') = '78620   ', 'padded');
        Check(Format(S, 2, '<Standard Format,9>') = '78', 'cut');
    end;

    [Test]
    procedure Assigned_FormatStringWithoutCodes()
    var
        S: Interface "NB IShape";
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        Check(Format(S, 0, 'abc') = 'abc', 'literal');
        Check(Format(S, 0, '') = '', 'empty');
        Check(Format(S, 8, '') = '        ', 'empty in a length');
    end;

    [Test]
    procedure Assigned_FormatStringWithTextAroundTheCode()
    var
        S: Interface "NB IShape";
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        Check(Format(S, 0, 'x<Standard Format,0>y') = 'x78620y', 'around');
        Check(Format(S, 0, 'x<Standard Format,0>') = 'x78620', 'before');
        Check(Format(S, 0, '<Standard Format,0>y') = '78620y', 'after');
        Check(Format(S, 8, 'x<Standard Format,0>y') = 'x78620y ', 'around in a length');
    end;

    [Test]
    procedure Assigned_InResultOfAnotherFile()
    var
        S: Interface NB.Dup."NB IDup";
        Impl: Codeunit NB.Dup."NB Dup Shape";
        Maker: Codeunit NB.Dup."NB Dup Maker";
    begin
        S := Impl;
        asserterror if S in [Maker.Make()] then;
        Check(StrPos(GetLastErrorText(), 'with Codeunit78629.') > 0, GetLastErrorText());
    end;

    [Test]
    procedure Assigned_FormatStringLiteralInALength()
    var
        S: Interface "NB IShape";
        Impl: Codeunit "NB Shape";
    begin
        S := Impl;
        Error('[%1]', Format(S, 8, 'abc'));
    end;

    [Test]
    procedure Unset_FormatStringWithoutCodes()
    var
        S: Interface "NB IShape";
        T: Text;
    begin
        asserterror T := Format(S, 0, 'abc');
        Check(GetLastErrorText() = 'Interface not initialized', GetLastErrorText());
    end;

    local procedure OtherCase(): Interface "NB ISHAPE"
    var
        Impl: Codeunit "NB Shape";
    begin
        exit(Impl);
    end;

    local procedure Wide(): Interface "NB IWide"
    var
        Impl: Codeunit "NB Shape";
    begin
        exit(Impl);
    end;

    local procedure NoShape(): Interface "NB IShape"
    begin
    end;

    local procedure Returned(S: Interface "NB IShape"): Interface "NB IShape"
    begin
        exit(S);
    end;

    local procedure Named(S: Interface "NB IShape"): Text
    begin
        exit(S.Name());
    end;

    local procedure TakeByVar(var S: Interface "NB IShape")
    begin
    end;

    local procedure Check(Ok: Boolean; What: Text)
    begin
        if not Ok then
            Error(What);
    end;
}

codeunit 78623 "NB Other Types"
{
    Subtype = Test;

    [Test]
    procedure CodeunitList_Search()
    var
        L: List of [Codeunit "NB Shape"];
        Impl: Codeunit "NB Shape";
    begin
        L.Add(Impl);
        asserterror if L.Contains(Impl) then;
        Check(GetLastErrorText() <> '', 'error');
    end;

    [Test]
    procedure In_OtherTypes()
    var
        I: Integer;
    begin
        I := 2;
        Check(I in [1, 2], 'in');
    end;

    local procedure Check(Ok: Boolean; What: Text)
    begin
        if not Ok then
            Error(What);
    end;
}
