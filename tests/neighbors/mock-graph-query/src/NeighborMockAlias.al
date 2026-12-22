// Scope: in-scope, OnPrem app (DotNet)
// Neighbors of "a by-reference MockGraphQuery parameter and the caller's global are one variable while the call runs", and
// of one variable handed to two MockGraphQuery parameters (own objects, no Microsoft code).
codeunit 88420 "NG Alias Lib"
{
    procedure Make(var V: DotNet NgMock; Tag: Text)
    var
        U: DotNet NgUser;
    begin
        V := V.MockGraphQuery();
        U := U.UserInfo();
        U.ObjectId := Tag;
        V.AddUser(U);
    end;

    // 'null', or 'mock[' and the tags of the users the mock holds.
    procedure Desc(V: DotNet NgMock): Text
    var
        R: Text;
        Tag: Text;
    begin
        if IsNull(V) then
            exit('null');
        R := 'mock[';
        foreach Tag in Tags() do
            if Has(V, Tag) then
                R += Tag;
        exit(R + ']');
    end;

    local procedure Tags() L: List of [Text]
    begin
        L.Add('A');
        L.Add('B');
        L.Add('C');
    end;

    [TryFunction]
    local procedure Has(V: DotNet NgMock; Tag: Text)
    var
        U: DotNet NgUser;
    begin
        U := V.GetUserByObjectId(Tag);
    end;
}

// The callee in another codeunit: it reaches the caller's global only through the caller.
codeunit 88421 "NG Alias Other"
{
    procedure AssignThenAskCaller(Target: DotNet NgMock; var Caller: Codeunit "NG Alias Host"): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        Lib.Make(Target, 'B');
        exit(Caller.DescGlobal());
    end;

    procedure AskCallerIsNull(Target: DotNet NgMock; var Caller: Codeunit "NG Alias Host"): Boolean
    begin
        exit(IsNull(Target) and Caller.GlobalIsNull());
    end;

    procedure Assign(Target: DotNet NgMock)
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        Lib.Make(Target, 'B');
    end;
}

interface "NG Alias Iface"
{
    procedure Fill(Target: DotNet NgMock);
}

codeunit 88422 "NG Alias Impl" implements "NG Alias Iface"
{
    procedure Fill(Target: DotNet NgMock)
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        Lib.Make(Target, 'B');
    end;
}

codeunit 88423 "NG Alias Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnLook(Target: DotNet NgMock)
    begin
    end;

    procedure Raise(Target: DotNet NgMock)
    begin
        OnLook(Target);
    end;

    [IntegrationEvent(false, false)]
    procedure OnFill(Target: DotNet NgMock)
    begin
    end;

    procedure RaiseFill(Target: DotNet NgMock)
    begin
        OnFill(Target);
    end;
}

codeunit 88436 "NG Alias Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NG Alias Publisher", 'OnFill', '', false, false)]
    local procedure OnFill(Target: DotNet NgMock)
    begin
        Target := Target.MockGraphQuery();
    end;
}

// `G` is the global every shape passes. Each procedure answers what the callee saw while it ran and what `G` holds after.
codeunit 88424 "NG Alias Host"
{
    var
        G: DotNet NgMock;
        Lib: Codeunit "NG Alias Lib";
        Inside: Text;

    procedure DescGlobal(): Text
    begin
        exit(Lib.Desc(G));
    end;

    local procedure Start(Held: Boolean)
    begin
        Inside := '';
        if Held then
            Lib.Make(G, 'A');
    end;

    local procedure Answer(): Text
    begin
        exit('inside: ' + Inside + ' after=' + Lib.Desc(G));
    end;

    local procedure Look(Target: DotNet NgMock)
    begin
        Inside := 'param=' + Lib.Desc(Target) + ' global=' + Lib.Desc(G);
    end;

    local procedure SetGlobal(Tag: Text)
    begin
        Lib.Make(G, Tag);
    end;

    // The parameter is assigned, then the global is changed by its name in a procedure the callee calls.
    procedure ParamThenGlobal(Held: Boolean): Text
    begin
        Start(Held);
        PParamThenGlobal(G);
        exit(Answer());
    end;

    local procedure PParamThenGlobal(Target: DotNet NgMock)
    begin
        Lib.Make(Target, 'B');
        SetGlobal('C');
        Look(Target);
    end;

    // The same, the global assigned in the callee's own body.
    procedure ParamThenGlobalDirect(Held: Boolean): Text
    begin
        Start(Held);
        PParamThenGlobalDirect(G);
        exit(Answer());
    end;

    local procedure PParamThenGlobalDirect(Target: DotNet NgMock)
    var
        Src: DotNet NgMock;
    begin
        Lib.Make(Target, 'B');
        Lib.Make(Src, 'C');
        G := Src;
        Inside := 'param=' + Lib.Desc(Target) + ' global=' + Lib.Desc(G);
    end;

    // The global is changed by its name, then the parameter is assigned.
    procedure GlobalThenParam(Held: Boolean): Text
    begin
        Start(Held);
        PGlobalThenParam(G);
        exit(Answer());
    end;

    local procedure PGlobalThenParam(Target: DotNet NgMock)
    begin
        SetGlobal('C');
        Lib.Make(Target, 'B');
        Look(Target);
    end;

    // `Old := T`, the global changed by its name, `T := Old`: the parameter holds the object it was bound with again.
    procedure OldGlobalOld(): Text
    begin
        Start(true);
        POldGlobalOld(G);
        exit(Answer());
    end;

    local procedure POldGlobalOld(Target: DotNet NgMock)
    var
        Old: DotNet NgMock;
    begin
        Old := Target;
        SetGlobal('C');
        Target := Old;
        Look(Target);
    end;

    // The parameter is assigned, then the global is put back by its name to what it held at the call.
    procedure ParamThenGlobalRestored(Held: Boolean): Text
    begin
        Start(Held);
        PParamThenGlobalRestored(G);
        exit(Answer());
    end;

    local procedure PParamThenGlobalRestored(Target: DotNet NgMock)
    var
        Old: DotNet NgMock;
    begin
        Old := Target;
        Lib.Make(Target, 'B');
        G := Old;
        Look(Target);
    end;

    // The parameter of the caller stands for the global: the callee gets the global by its name and by that parameter.
    procedure GlobalAndItsParameter(): Text
    begin
        Start(false);
        PHandsGlobalAndParameter(G);
        exit(Answer());
    end;

    local procedure PHandsGlobalAndParameter(Target: DotNet NgMock)
    begin
        PSecondThenFirst(G, Target);
    end;

    // Two elements of one array, or two values that are no variable.
    procedure Elements(Shape: Integer): Text
    var
        Arr: array[2] of DotNet NgMock;
        I: Integer;
    begin
        I := 1;
        case Shape of
            1:
                PSecondThenFirst(Arr[1], Arr[I]);
            2:
                PSecondThenFirst(Arr[1], Arr[2]);
            3:
                PSecondThenFirst(NewMock(), NewMock());
        end;
        exit('1=' + Lib.Desc(Arr[1]) + ' 2=' + Lib.Desc(Arr[2]));
    end;

    local procedure NewMock(): DotNet NgMock
    var
        M: DotNet NgMock;
    begin
        Lib.Make(M, 'C');
        exit(M);
    end;

    // The parameter is only read after the global changed.
    procedure GlobalOnly(Held: Boolean): Text
    begin
        Start(Held);
        PGlobalOnly(G);
        exit(Answer());
    end;

    local procedure PGlobalOnly(Target: DotNet NgMock)
    begin
        SetGlobal('C');
        Look(Target);
    end;

    // The parameter written with var.
    procedure VarParamThenGlobal(Held: Boolean): Text
    begin
        Start(Held);
        VParamThenGlobal(G);
        exit(Answer());
    end;

    local procedure VParamThenGlobal(var Target: DotNet NgMock)
    begin
        Lib.Make(Target, 'B');
        SetGlobal('C');
        Look(Target);
    end;

    // The callee hands its parameter on to a procedure that assigns it, then the global is changed by its name.
    procedure HandedOnThenGlobal(Held: Boolean): Text
    begin
        Start(Held);
        PHandOn(G);
        exit(Answer());
    end;

    local procedure PHandOn(Target: DotNet NgMock)
    begin
        PAssign(Target);
        Inside := 'first=' + Lib.Desc(G) + ' ';
        SetGlobal('C');
        Inside += 'param=' + Lib.Desc(Target) + ' global=' + Lib.Desc(G);
    end;

    local procedure PAssign(Target: DotNet NgMock)
    begin
        Lib.Make(Target, 'B');
    end;

    // The parameter is assigned, the global is changed by its name, then the callee fails.
    procedure ParamThenGlobalThenError(Held: Boolean): Text
    begin
        Start(Held);
        asserterror PParamThenGlobalThenError(G);
        exit('after=' + Lib.Desc(G));
    end;

    local procedure PParamThenGlobalThenError(Target: DotNet NgMock)
    begin
        Lib.Make(Target, 'B');
        SetGlobal('C');
        Error('boom');
    end;

    // The callee is a procedure of another codeunit and asks the caller for its global.
    procedure OtherCodeunitAsksCaller(var Self: Codeunit "NG Alias Host"): Text
    var
        Other: Codeunit "NG Alias Other";
    begin
        exit(Other.AssignThenAskCaller(G, Self));
    end;

    procedure OtherCodeunitAssigns(): Text
    var
        Other: Codeunit "NG Alias Other";
    begin
        Other.Assign(G);
        exit(Lib.Desc(G));
    end;

    // One variable, two parameters.
    procedure LocalTwice(Shape: Integer): Text
    var
        Seen: DotNet NgMock;
    begin
        case Shape of
            1:
                PSecondThenFirst(Seen, Seen);
            2:
                PFirstThenSecond(Seen, Seen);
            3:
                PFirstThenReadSecond(Seen, Seen);
            4:
                VFirstThenSecond(Seen, Seen);
            5:
                PHandsFirstOn(Seen, Seen);
            6:
                PHandsFirstToInterface(Seen, Seen);
            7:
                PHandsFirstToEvent(Seen, Seen);
            9:
                PHandsFirstToFillEvent(Seen, Seen);
            8:
                begin
                    Lib.Make(Seen, 'A');
                    PReadBoth(Seen, Seen);
                    exit(Inside);
                end;
        end;
        exit(Inside + ' after=' + Lib.Desc(Seen));
    end;

    procedure GlobalTwice(Assign: Boolean): Text
    begin
        Start(true);
        if Assign then
            PFirstThenSecond(G, G)
        else
            PGlobalThenReadBoth(G, G);
        exit(Answer());
    end;

    local procedure PSecondThenFirst(First: DotNet NgMock; Second: DotNet NgMock)
    var
        A: DotNet NgMock;
    begin
        Lib.Make(A, 'A');
        Second := Second.MockGraphQuery();
        First := A;
    end;

    local procedure PFirstThenSecond(First: DotNet NgMock; Second: DotNet NgMock)
    var
        A: DotNet NgMock;
    begin
        Lib.Make(A, 'A');
        First := A;
        Second := Second.MockGraphQuery();
    end;

    local procedure PFirstThenReadSecond(First: DotNet NgMock; Second: DotNet NgMock)
    begin
        Lib.Make(First, 'A');
        Inside := 'second=' + Lib.Desc(Second);
    end;

    local procedure VFirstThenSecond(var First: DotNet NgMock; var Second: DotNet NgMock)
    var
        A: DotNet NgMock;
    begin
        Lib.Make(A, 'A');
        First := A;
        Second := Second.MockGraphQuery();
    end;

    local procedure PHandsFirstOn(First: DotNet NgMock; Second: DotNet NgMock)
    begin
        PAssign(First);
        Inside := 'second=' + Lib.Desc(Second);
    end;

    local procedure PHandsFirstToInterface(First: DotNet NgMock; Second: DotNet NgMock)
    var
        Impl: Codeunit "NG Alias Impl";
        Face: Interface "NG Alias Iface";
    begin
        Face := Impl;
        Face.Fill(First);
        Inside := 'second=' + Lib.Desc(Second);
    end;

    local procedure PHandsFirstToEvent(First: DotNet NgMock; Second: DotNet NgMock)
    var
        Publisher: Codeunit "NG Alias Publisher";
    begin
        Publisher.Raise(First);
        Inside := 'second=' + Lib.Desc(Second);
    end;

    local procedure PHandsFirstToFillEvent(First: DotNet NgMock; Second: DotNet NgMock)
    var
        Publisher: Codeunit "NG Alias Publisher";
    begin
        Publisher.RaiseFill(First);
        Inside := 'second=' + Lib.Desc(Second);
    end;

    // No mock is built: the empty global goes to a procedure of another codeunit, which asks the caller for it.
    procedure EmptyToOtherCodeunitAsksCaller(var Self: Codeunit "NG Alias Host"): Boolean
    var
        Other: Codeunit "NG Alias Other";
    begin
        exit(Other.AskCallerIsNull(G, Self));
    end;

    procedure GlobalIsNull(): Boolean
    begin
        exit(IsNull(G));
    end;

    local procedure PReadBoth(First: DotNet NgMock; Second: DotNet NgMock)
    begin
        Inside := 'first=' + Lib.Desc(First) + ' second=' + Lib.Desc(Second);
    end;

    local procedure PGlobalThenReadBoth(First: DotNet NgMock; Second: DotNet NgMock)
    begin
        SetGlobal('C');
        Inside := 'first=' + Lib.Desc(First) + ' second=' + Lib.Desc(Second);
    end;
}

// No mock is built in these: main runs them, and so does the head.
codeunit 88437 "NG Alias No Mock Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure EmptyGlobalToAnotherCodeunit_ReadByNameDuringTheCall_NoMockBuilt_AsMain()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if not Host.EmptyToOtherCodeunitAsksCaller(Host) then
            Error('the empty global is not empty');
    end;

    [Test]
    procedure EmptyLocalTwice_HandedToAnEventWithoutSubscriber_NoMockBuilt_AsMain()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.LocalTwice(7) <> 'second=null after=null' then
            Error('the variable is not empty');
    end;
}

codeunit 88425 "NG Alias Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    [Test]
    procedure EmptyGlobal_ParamAssignedThenGlobalByName_AllHoldTheGlobalsMock()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: param=mock[C] global=mock[C] after=mock[C]', Host.ParamThenGlobal(false));
    end;

    [Test]
    procedure HeldGlobal_ParamAssignedThenGlobalByName_AllHoldTheGlobalsMock()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: param=mock[C] global=mock[C] after=mock[C]', Host.ParamThenGlobal(true));
    end;

    [Test]
    procedure EmptyGlobal_ParamAssignedThenGlobalAssignedInTheCallee_AllHoldTheGlobalsMock()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: param=mock[C] global=mock[C] after=mock[C]', Host.ParamThenGlobalDirect(false));
    end;

    [Test]
    procedure HeldGlobal_ParamAssignedThenGlobalAssignedInTheCallee_AllHoldTheGlobalsMock()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: param=mock[C] global=mock[C] after=mock[C]', Host.ParamThenGlobalDirect(true));
    end;

    [Test]
    procedure EmptyGlobal_GlobalByNameThenParamAssigned_AllHoldTheParametersMock()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: param=mock[B] global=mock[B] after=mock[B]', Host.GlobalThenParam(false));
    end;

    [Test]
    procedure HeldGlobal_GlobalByNameThenParamAssigned_AllHoldTheParametersMock()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: param=mock[B] global=mock[B] after=mock[B]', Host.GlobalThenParam(true));
    end;

    [Test]
    procedure HeldGlobal_OldKept_GlobalByName_ParamAssignedOld_AllHoldTheOldMock()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: param=mock[A] global=mock[A] after=mock[A]', Host.OldGlobalOld());
    end;

    [Test]
    procedure EmptyGlobal_GlobalByNameOnly_ParamReadsTheNewMock()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: param=mock[C] global=mock[C] after=mock[C]', Host.GlobalOnly(false));
    end;

    [Test]
    procedure HeldGlobal_GlobalByNameOnly_ParamReadsTheNewMock()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: param=mock[C] global=mock[C] after=mock[C]', Host.GlobalOnly(true));
    end;

    [Test]
    procedure EmptyGlobal_VarParamAssignedThenGlobalByName_AllHoldTheGlobalsMock()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: param=mock[C] global=mock[C] after=mock[C]', Host.VarParamThenGlobal(false));
    end;

    [Test]
    procedure HeldGlobal_VarParamAssignedThenGlobalByName_AllHoldTheGlobalsMock()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: param=mock[C] global=mock[C] after=mock[C]', Host.VarParamThenGlobal(true));
    end;

    [Test]
    procedure EmptyGlobal_ParamHandedOnAndAssigned_GlobalReadByNameShowsIt_ThenGlobalByName()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: first=mock[B] param=mock[C] global=mock[C] after=mock[C]', Host.HandedOnThenGlobal(false));
    end;

    [Test]
    procedure HeldGlobal_ParamHandedOnAndAssigned_GlobalReadByNameShowsIt_ThenGlobalByName()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: first=mock[B] param=mock[C] global=mock[C] after=mock[C]', Host.HandedOnThenGlobal(true));
    end;

    [Test]
    procedure EmptyGlobal_ParamAssignedThenGlobalByNameThenError_GlobalKeepsItsMock()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('after=mock[C]', Host.ParamThenGlobalThenError(false));
    end;

    [Test]
    procedure GlobalToAnotherCodeunit_CalleeAssigns_ReachesTheGlobal()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('mock[B]', Host.OtherCodeunitAssigns());
    end;

    [Test]
    procedure EmptyGlobal_ParamAssignedThenGlobalPutBackByName_AllEmpty()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: param=null global=null after=null', Host.ParamThenGlobalRestored(false));
    end;

    [Test]
    procedure HeldGlobal_ParamAssignedThenGlobalPutBackByName_AllHoldTheOldMock()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('inside: param=mock[A] global=mock[A] after=mock[A]', Host.ParamThenGlobalRestored(true));
    end;

    [Test]
    procedure TwoValueArguments_BothAssigned_Runs()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('1=null 2=null', Host.Elements(3));
    end;

    [Test]
    procedure HeldLocalTwice_BothOnlyRead_BothShowIt()
    var
        Host: Codeunit "NG Alias Host";
    begin
        Expect('first=mock[A] second=mock[A]', Host.LocalTwice(8));
    end;
}

// The refused shapes, one codeunit each: a refused test flags the tests that run after it.
codeunit 88426 "NG Alias Other Codeunit Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GlobalToAnotherCodeunit_GlobalReadByNameDuringTheCall_Refused()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.OtherCodeunitAsksCaller(Host) <> 'mock[B]' then
            Error('the global does not hold the mock of the parameter');
    end;
}

codeunit 88427 "NG Alias Twice Tests A"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure LocalTwice_SecondAssignedThenFirst_Refused()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.LocalTwice(1) <> ' after=mock[A]' then
            Error('the variable does not hold the mock of the later assignment');
    end;
}

codeunit 88428 "NG Alias Twice Tests B"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure LocalTwice_FirstAssignedThenSecond_Refused()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.LocalTwice(2) <> ' after=mock[]' then
            Error('the variable does not hold the mock of the later assignment');
    end;
}

codeunit 88429 "NG Alias Twice Tests C"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure LocalTwice_FirstAssigned_SecondReadDuringTheCall_Refused()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.LocalTwice(3) <> 'second=mock[A] after=mock[A]' then
            Error('the second parameter does not follow the first');
    end;
}

codeunit 88430 "NG Alias Twice Tests D"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure LocalTwice_VarParameters_FirstAssignedThenSecond_Refused()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.LocalTwice(4) <> ' after=mock[]' then
            Error('the variable does not hold the mock of the later assignment');
    end;
}

codeunit 88431 "NG Alias Twice Tests E"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure LocalTwice_FirstHandedOnAndAssigned_Refused()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.LocalTwice(5) <> 'second=mock[B] after=mock[B]' then
            Error('the second parameter does not follow the first');
    end;
}

codeunit 88432 "NG Alias Twice Tests F"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure LocalTwice_FirstHandedToAnInterfaceAndAssigned_Refused()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.LocalTwice(6) <> 'second=mock[B] after=mock[B]' then
            Error('the second parameter does not follow the first');
    end;
}

codeunit 88433 "NG Alias Twice Tests G"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure LocalTwice_EmptyFirstHandedToAnEvent_SubscriberAssigns_Refused()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.LocalTwice(9) <> 'second=mock[] after=mock[]' then
            Error('the second parameter does not follow the first');
    end;
}

codeunit 88434 "NG Alias Twice Tests H"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GlobalTwice_FirstAssigned_Refused()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.GlobalTwice(true) <> 'inside:  after=mock[]' then
            Error('the global does not hold the mock of the later assignment');
    end;
}

codeunit 88435 "NG Alias Twice Tests I"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GlobalTwice_GlobalChangedByName_BothRead_Refused()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.GlobalTwice(false) <> 'inside: first=mock[C] second=mock[C] after=mock[C]' then
            Error('the parameters do not follow the global');
    end;
}

codeunit 88438 "NG Alias Twice Tests J"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OneArrayElementTwice_ConstantAndVariableIndex_SecondAssignedThenFirst_Refused()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.Elements(1) <> '1=mock[A] 2=null' then
            Error('the element does not hold the mock of the later assignment');
    end;
}

codeunit 88439 "NG Alias Twice Tests K"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GlobalAndTheParameterThatStandsForIt_SecondAssignedThenFirst_Refused()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.GlobalAndItsParameter() <> 'inside:  after=mock[A]' then
            Error('the global does not hold the mock of the later assignment');
    end;
}

codeunit 88440 "NG Alias Twice Tests L"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TwoElementsOfOneArray_ConstantIndexes_BothAssigned_Refused()
    var
        Host: Codeunit "NG Alias Host";
    begin
        if Host.Elements(2) <> '1=mock[A] 2=mock[]' then
            Error('an element does not hold its own mock');
    end;
}
