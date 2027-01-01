// An unset interface used in what a [TryFunction] is called on, and in the argument of a search in a List of interfaces.
// An outcome is `<result>|<body ran>|<trace>|<text>|<code>` when the call returned, and `raised|<trace>|<text>|<code>` when the
// error left the statement.
codeunit 77318 "TAE Receiver Tests"
{
    Subtype = Test;

    var
        Ran: Boolean;
        Ended: Boolean;
        Trace: Text;
        Outcome: Text;

    // ---- the receiver of the call
    [Test]
    procedure Receiver_CallOnUnset()
    var
        Maker: Interface "TAE Maker";
    begin
        Start();
        asserterror Finish(Maker.GetWorker().TryDo(Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Receiver_CallOnAssigned()
    var
        WorkerMaker: Codeunit "TAE Worker Maker";
        Maker: Interface "TAE Maker";
    begin
        Start();
        Maker := WorkerMaker;
        asserterror Finish(Maker.GetWorker().TryDo(Ran));
        Check('Yes|Yes|||');
    end;

    [Test]
    procedure Receiver_IndexFromUnset()
    var
        Workers: array[2] of Codeunit "TAE Worker";
        Maker: Interface "TAE Maker";
    begin
        Start();
        asserterror Finish(Workers[Maker.Index()].TryDo(Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Receiver_IndexFromAssigned()
    var
        Workers: array[2] of Codeunit "TAE Worker";
        WorkerMaker: Codeunit "TAE Worker Maker";
        Maker: Interface "TAE Maker";
    begin
        Start();
        Maker := WorkerMaker;
        asserterror Finish(Workers[Maker.Index()].TryDo(Ran));
        Check('Yes|Yes|||');
    end;

    [Test]
    procedure Receiver_RecordIndexFromUnset()
    var
        Rows: array[2] of Record "TAE Try Table";
        Maker: Interface "TAE Maker";
    begin
        Start();
        asserterror Finish(Rows[Maker.Index()].TryDo(Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Receiver_ProcedureTakesUnset()
    var
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror Finish(WorkerFor(Side).TryDo(Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Receiver_ProcedureRaises()
    begin
        Start();
        asserterror Finish(RaisingWorker().TryDo(Ran));
        Check('No|No|r;|The receiver raises|Dialog');
    end;

    [Test]
    procedure Receiver_ProcedureResultUnset()
    begin
        Start();
        asserterror Finish(NoMaker().GetWorker().TryDo(Ran));
        Check('No|No|n;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Receiver_ArrayIndexOutOfBounds()
    var
        Workers: array[2] of Codeunit "TAE Worker";
    begin
        Start();
        asserterror Finish(Workers[Traced(5)].TryDo(Ran));
        Check('No|No|5;|Index out of bounds.|IndexOutOfBounds');
    end;

    [Test]
    procedure Receiver_AndArgumentUnset()
    var
        Maker: Interface "TAE Maker";
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror Finish(Maker.GetWorker().TryTake(Side, Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Receiver_AssignedArgumentUnset()
    var
        WorkerMaker: Codeunit "TAE Worker Maker";
        Maker: Interface "TAE Maker";
        Side: Interface "TAE Side";
    begin
        Start();
        Maker := WorkerMaker;
        asserterror Finish(Maker.GetWorker().TryTake(Side, Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Receiver_UnsetBeforeArgumentCalls()
    var
        Maker: Interface "TAE Maker";
    begin
        Start();
        asserterror Finish(Maker.GetWorker().TryCount(Traced(1), Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Receiver_Statement()
    var
        Maker: Interface "TAE Maker";
    begin
        Start();
        asserterror
        begin
            Maker.GetWorker().TryDo(Ran);
            Finish(true);
        end;
        Check('raised||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Receiver_IndexStatement()
    var
        Workers: array[2] of Codeunit "TAE Worker";
        Maker: Interface "TAE Maker";
    begin
        Start();
        asserterror
        begin
            Workers[Maker.Index()].TryDo(Ran);
            Finish(true);
        end;
        Check('raised||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Receiver_InIfNot()
    var
        Maker: Interface "TAE Maker";
    begin
        Start();
        asserterror
        begin
            if not Maker.GetWorker().TryDo(Ran) then
                Trace += 'i;';
            Finish(true);
        end;
        Check('Yes|No|i;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Receiver_IntoVariable()
    var
        Maker: Interface "TAE Maker";
        Ok: Boolean;
    begin
        Start();
        asserterror
        begin
            Ok := Maker.GetWorker().TryDo(Ran);
            Trace += 'a;';
            Finish(Ok);
        end;
        Check('No|No|a;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Receiver_PlainProcedure()
    var
        Maker: Interface "TAE Maker";
    begin
        Start();
        asserterror Finish(Maker.GetWorker().PlainDo(Ran));
        Check('raised||Interface not initialized|InvalidOperation');
    end;

    // ---- a search in a List of interfaces as the argument
    [Test]
    procedure Search_Contains()
    begin
        Searches('Contains', 'No|No||The function is not supported on lists of type ''Microsoft.Dynamics.Nav.Runtime.NavInterfaceHandle''.|NotSupportedOperation');
    end;

    [Test]
    procedure Search_IndexOf()
    begin
        Searches('IndexOf', 'No|No||The function is not supported on lists of type ''Microsoft.Dynamics.Nav.Runtime.NavInterfaceHandle''.|NotSupportedOperation');
    end;

    [Test]
    procedure Search_LastIndexOf()
    begin
        Searches('LastIndexOf', 'No|No||The function is not supported on lists of type ''Microsoft.Dynamics.Nav.Runtime.NavInterfaceHandle''.|NotSupportedOperation');
    end;

    [Test]
    procedure Search_Remove()
    begin
        Searches('Remove', 'No|No||The function is not supported on lists of type ''Microsoft.Dynamics.Nav.Runtime.NavInterfaceHandle''.|NotSupportedOperation');
    end;

    [Test]
    procedure Search_ContainsStatement()
    begin
        Searches('ContainsStatement', 'raised||The function is not supported on lists of type ''Microsoft.Dynamics.Nav.Runtime.NavInterfaceHandle''.|NotSupportedOperation');
    end;

    [Test]
    procedure Search_IndexOfStatement()
    begin
        Searches('IndexOfStatement', 'raised||The function is not supported on lists of type ''Microsoft.Dynamics.Nav.Runtime.NavInterfaceHandle''.|NotSupportedOperation');
    end;

    [Test]
    procedure Search_LastIndexOfStatement()
    begin
        Searches('LastIndexOfStatement', 'raised||The function is not supported on lists of type ''Microsoft.Dynamics.Nav.Runtime.NavInterfaceHandle''.|NotSupportedOperation');
    end;

    [Test]
    procedure Search_RemoveStatement()
    begin
        Searches('RemoveStatement', 'raised||The function is not supported on lists of type ''Microsoft.Dynamics.Nav.Runtime.NavInterfaceHandle''.|NotSupportedOperation');
    end;

    [Test]
    procedure Search_InUnset()
    var
        Side: Interface "TAE Side";
        Other: Interface "TAE Side";
    begin
        Start();
        Other := NewSide();
        asserterror Finish(TryBoolean(Side in [Other]));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    // ---- helpers

    /// The four states of a search: value unset or assigned, list empty or with an assigned element. All give `Expected`.
    local procedure Searches(How: Text; Expected: Text)
    var
        Unset: Interface "TAE Side";
        Side: Interface "TAE Side";
        Nothing: List of [Interface "TAE Side"];
        Filled: List of [Interface "TAE Side"];
        All: Text;
    begin
        Side := NewSide();
        Filled.Add(Side);
        All := State(How, Nothing, Unset, Expected, 'unset in empty');
        All += State(How, Filled, Unset, Expected, 'unset in filled');
        All += State(How, Nothing, Side, Expected, 'assigned in empty');
        All += State(How, Filled, Side, Expected, 'assigned in filled');
        if All <> '' then
            Error('%1', All);
    end;

    local procedure State(How: Text; Sides: List of [Interface "TAE Side"]; var Side: Interface "TAE Side"; Expected: Text; Name: Text): Text
    begin
        Start();
        asserterror Search(How, Sides, Side);
        if not Ended then
            Outcome := 'raised|' + Trace + '|' + GetLastErrorText() + '|' + GetLastErrorCode();
        if Outcome <> Expected then
            exit(Name + ': ' + Outcome + '; ');
    end;

    local procedure Search(How: Text; Sides: List of [Interface "TAE Side"]; var Side: Interface "TAE Side")
    begin
        case How of
            'Contains':
                Finish(TryBoolean(Sides.Contains(Side)));
            'IndexOf':
                Finish(TryNumber(Sides.IndexOf(Side)));
            'LastIndexOf':
                Finish(TryNumber(Sides.LastIndexOf(Side)));
            'Remove':
                Finish(TryBoolean(Sides.Remove(Side)));
            'ContainsStatement':
                TryBoolean(Sides.Contains(Side));
            'IndexOfStatement':
                TryNumber(Sides.IndexOf(Side));
            'LastIndexOfStatement':
                TryNumber(Sides.LastIndexOf(Side));
            'RemoveStatement':
                TryBoolean(Sides.Remove(Side));
        end;
        Finish(true);
    end;

    [TryFunction]
    local procedure TryBoolean(B: Boolean)
    begin
        Ran := true;
    end;

    [TryFunction]
    local procedure TryNumber(N: Integer)
    begin
        Ran := true;
    end;

    local procedure NewSide(): Interface "TAE Side"
    var
        Worker: Codeunit "TAE Worker";
    begin
        exit(Worker);
    end;

    local procedure WorkerFor(Side: Interface "TAE Side"): Codeunit "TAE Worker"
    var
        Worker: Codeunit "TAE Worker";
    begin
        Trace += 'w;';
        exit(Worker);
    end;

    local procedure RaisingWorker(): Codeunit "TAE Worker"
    begin
        Trace += 'r;';
        Error('The receiver raises');
    end;

    local procedure NoMaker(): Interface "TAE Maker"
    begin
        Trace += 'n;';
    end;

    local procedure Traced(N: Integer): Integer
    begin
        Trace += Format(N) + ';';
        exit(N);
    end;

    local procedure YesNo(B: Boolean): Text
    begin
        if B then
            exit('Yes');
        exit('No');
    end;

    local procedure Start()
    begin
        ClearLastError();
        Ran := false;
        Ended := false;
        Trace := '';
        Outcome := '';
    end;

    local procedure Finish(Ok: Boolean)
    begin
        Ended := true;
        Outcome := YesNo(Ok) + '|' + YesNo(Ran) + '|' + Trace + '|' + GetLastErrorText() + '|' + GetLastErrorCode();
        Error('end');
    end;

    local procedure Check(Expected: Text)
    begin
        if not Ended then
            Outcome := 'raised|' + Trace + '|' + GetLastErrorText() + '|' + GetLastErrorCode();
        if Outcome <> Expected then
            Error('%1', Outcome);
    end;
}
