// The object that holds the [TryFunction], and an argument that is the result of a method called through an interface.
// An outcome is `<result>|<body ran>|<trace>|<text>|<code>` when the call returned, and `raised|<trace>|<text>|<code>` when the
// error left the statement.
codeunit 77319 "TAE Object Kind Tests"
{
    Subtype = Test;

    var
        Ran: Boolean;
        Ended: Boolean;
        Trace: Text;
        Outcome: Text;

    // ---- the object that holds the TryFunction, called from here and from its own code
    [Test]
    procedure Table_Called()
    var
        Row: Record "TAE Try Table";
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror Finish(Row.TryTake(Side, Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Table_Own()
    var
        Row: Record "TAE Try Table";
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror Finish(Row.Own(Side, Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Page_Called()
    var
        TryPage: Page "TAE Try Page";
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror Finish(TryPage.TryTake(Side, Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Page_Own()
    var
        TryPage: Page "TAE Try Page";
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror Finish(TryPage.Own(Side, Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Page_Assigned()
    var
        TryPage: Page "TAE Try Page";
        Side: Interface "TAE Side";
    begin
        Start();
        Side := NewSide();
        asserterror Finish(TryPage.TryTake(Side, Ran));
        Check('Yes|Yes|||');
    end;

    [Test]
    procedure Page_Statement()
    var
        TryPage: Page "TAE Try Page";
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror
        begin
            TryPage.TryTake(Side, Ran);
            Finish(true);
        end;
        Check('raised||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Report_Called()
    var
        TryReport: Report "TAE Try Report";
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror Finish(TryReport.TryTake(Side, Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Report_Own()
    var
        TryReport: Report "TAE Try Report";
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror Finish(TryReport.Own(Side, Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Report_Assigned()
    var
        TryReport: Report "TAE Try Report";
        Side: Interface "TAE Side";
    begin
        Start();
        Side := NewSide();
        asserterror Finish(TryReport.TryTake(Side, Ran));
        Check('Yes|Yes|||');
    end;

    [Test]
    procedure Report_Statement()
    var
        TryReport: Report "TAE Try Report";
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror
        begin
            TryReport.TryTake(Side, Ran);
            Finish(true);
        end;
        Check('raised||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Query_Called()
    var
        TryQuery: Query "TAE Try Query";
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror Finish(TryQuery.TryTake(Side, Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Query_Own()
    var
        TryQuery: Query "TAE Try Query";
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror Finish(TryQuery.Own(Side, Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure XmlPort_Called()
    var
        TryXmlPort: XmlPort "TAE Try XmlPort";
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror Finish(TryXmlPort.TryTake(Side, Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure XmlPort_Own()
    var
        TryXmlPort: XmlPort "TAE Try XmlPort";
        Side: Interface "TAE Side";
    begin
        Start();
        asserterror Finish(TryXmlPort.Own(Side, Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    // ---- the result of a method called through an interface as the argument
    [Test]
    procedure Method_ResultUnset()
    var
        WorkerMaker: Codeunit "TAE Worker Maker";
        Maker: Interface "TAE Maker";
    begin
        Start();
        Maker := WorkerMaker;
        asserterror Finish(TrySide(Maker.MakeUnset()));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Method_OnUnset()
    var
        Maker: Interface "TAE Maker";
    begin
        Start();
        asserterror Finish(TrySide(Maker.Make()));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Method_ResultUnsetLater()
    var
        WorkerMaker: Codeunit "TAE Worker Maker";
        Maker: Interface "TAE Maker";
    begin
        Start();
        Maker := WorkerMaker;
        asserterror Finish(TrySideNumber(Maker.MakeUnset(), Traced(2)));
        Check('No|No|2;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Method_OnUnsetLater()
    var
        Maker: Interface "TAE Maker";
    begin
        Start();
        asserterror Finish(TrySideNumber(Maker.Make(), Traced(2)));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Method_ResultUnsetLaterRaises()
    var
        WorkerMaker: Codeunit "TAE Worker Maker";
        Maker: Interface "TAE Maker";
    begin
        Start();
        Maker := WorkerMaker;
        asserterror Finish(TrySideNumber(Maker.MakeUnset(), Raises()));
        Check('No|No|r;|The argument raises|Dialog');
    end;

    [Test]
    procedure Method_ResultAssignedLater()
    var
        WorkerMaker: Codeunit "TAE Worker Maker";
        Maker: Interface "TAE Maker";
    begin
        Start();
        Maker := WorkerMaker;
        asserterror Finish(TrySideNumber(Maker.Make(), Traced(2)));
        Check('Yes|Yes|2;||');
    end;

    [Test]
    procedure Method_PlainLater()
    var
        WorkerMaker: Codeunit "TAE Worker Maker";
        Maker: Interface "TAE Maker";
    begin
        Start();
        Maker := WorkerMaker;
        asserterror Finish(PlainSideNumber(Maker.MakeUnset(), Traced(2)));
        Check('raised|2;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Method_PlainLaterRaises()
    var
        WorkerMaker: Codeunit "TAE Worker Maker";
        Maker: Interface "TAE Maker";
    begin
        Start();
        Maker := WorkerMaker;
        asserterror Finish(PlainSideNumber(Maker.MakeUnset(), Raises()));
        Check('raised|r;|The argument raises|Dialog');
    end;

    // ---- helpers
    [TryFunction]
    local procedure TrySide(Side: Interface "TAE Side")
    begin
        Ran := true;
    end;

    [TryFunction]
    local procedure TrySideNumber(Side: Interface "TAE Side"; N: Integer)
    begin
        Ran := true;
    end;

    local procedure PlainSideNumber(Side: Interface "TAE Side"; N: Integer): Boolean
    begin
        Ran := true;
        exit(true);
    end;

    local procedure NewSide(): Interface "TAE Side"
    var
        Worker: Codeunit "TAE Worker";
    begin
        exit(Worker);
    end;

    local procedure Raises(): Integer
    begin
        Trace += 'r;';
        Error('The argument raises');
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
