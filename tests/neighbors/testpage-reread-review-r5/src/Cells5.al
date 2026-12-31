// Kind 1: Report.RunModal. 2: RunRequestPage. 3: Codeunit.Run of Report.Run. 4: Codeunit.Run of Report.RunModal. 5: Error().
codeunit 50120 "R5 State"
{
    SingleInstance = true;

    var
        Kind: Integer;
        On: Boolean;
        ClearIt: Boolean;
        Modifies: Integer;
        Acted: Integer;
        Steps: Text;

    procedure Arm(K: Integer; Clear: Boolean)
    begin
        Kind := K;
        On := true;
        ClearIt := Clear;
        Modifies := 0;
        Acted := 0;
        Steps := '';
    end;

    procedure Modify()
    begin
        if Kind = 0 then
            exit;
        Modifies += 1;
        if not On then
            exit;
        case Kind of
            1:
                Report.RunModal(Report::"R5 Rep");
            2:
                if Report.RunRequestPage(Report::"R5 Rep") = '' then;
            3:
                Codeunit.Run(Codeunit::"R5 Run");
            4:
                Codeunit.Run(Codeunit::"R5 RunModal");
            5:
                Error('boom');
            6:
                Codeunit.Run(Codeunit::"R5 VarRun");
            7:
                Codeunit.Run(Codeunit::"R5 RunArgs");
            8:
                Codeunit.Run(Codeunit::"R5 VarRunModal");
            9:
                Codeunit.Run(Codeunit::"R5 VarRequestPage");
        end;
    end;

    procedure ModifyBehindCu()
    begin
        if Kind = 0 then
            exit;
        Modifies += 1;
        if not On then
            exit;
        case Kind of
            3:
                Codeunit.Run(Codeunit::"R5 Run");
            4:
                Codeunit.Run(Codeunit::"R5 RunModal");
        end;
    end;

    procedure Act()
    begin
        Acted += 1;
        if ClearIt then
            On := false;
    end;

    procedure Counts(): Text
    begin
        exit(StrSubstNo('modify=%1 acted=%2', Modifies, Acted));
    end;

    procedure Step(S: Text)
    begin
        Steps += S + '; ';
    end;

    procedure AllSteps(): Text
    begin
        exit(Steps);
    end;

    procedure Disarm()
    begin
        Kind := 0;
    end;
}

codeunit 50121 "R5 Run"
{
    trigger OnRun()
    begin
        Report.Run(Report::"R5 Rep");
    end;
}

codeunit 50122 "R5 RunModal"
{
    trigger OnRun()
    begin
        Report.RunModal(Report::"R5 Rep");
    end;
}

codeunit 50124 "R5 VarRun"
{
    trigger OnRun()
    var
        Rep: Report "R5 Rep";
    begin
        Rep.Run();
    end;
}

codeunit 50125 "R5 RunArgs"
{
    trigger OnRun()
    begin
        Report.Run(Report::"R5 Rep", true);
    end;
}

codeunit 50126 "R5 VarRunModal"
{
    trigger OnRun()
    var
        Rep: Report "R5 Rep";
    begin
        Rep.RunModal();
    end;
}

codeunit 50127 "R5 VarRequestPage"
{
    trigger OnRun()
    var
        Rep: Report "R5 Rep";
    begin
        if Rep.RunRequestPage() = '' then;
    end;
}

report 50120 "R5 Rep"
{
    ProcessingOnly = true;
    requestpage { layout { area(Content) { } } }
}

table 50120 "R5 Rec"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
    }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        State: Codeunit "R5 State";
    begin
        State.Modify();
    end;
}

table 50121 "R5 Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

page 50120 "R5 Card"
{
    PageType = Card;
    SourceTable = "R5 Rec";
    layout { area(Content) { field(IdF; Rec.Id) { ApplicationArea = All; } field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50121 "R5 Other Card"
{
    PageType = Card;
    SourceTable = "R5 Other";
    layout { area(Content) { field(IdF; Rec.Id) { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(Ping)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    State: Codeunit "R5 State";
                begin
                    State.Act();
                end;
            }
        }
    }
}

codeunit 50123 "R5 Tests"
{
    Subtype = Test;

    var
        State: Codeunit "R5 State";

    local procedure Drive(K: Integer; Clear: Boolean; SetAgain: Boolean)
    var
        Row: Record "R5 Rec";
        P: TestPage "R5 Card";
        O: TestPage "R5 Other Card";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Txt := 'a';
        Row.Insert();
        Commit();
        State.Disarm();
        O.OpenEdit();
        P.OpenEdit();
        P.GoToKey(1);
        P.TxtF.SetValue('typed');
        State.Arm(K, Clear);
        ClearLastError();
        asserterror
        begin
            O.Ping.Invoke();
            Row.Get(1);
            State.Step(StrSubstNo('act %1 vec=%2 stored=%3', State.Counts(), P.ValidationErrorCount(), Row.Txt));
            if SetAgain then begin
                P.TxtF.SetValue('again');
                Row.Get(1);
                State.Step(StrSubstNo('set %1 vec=%2 stored=%3 shown=%4', State.Counts(), P.ValidationErrorCount(), Row.Txt, P.TxtF.Value));
            end;
            P.Close();
            Row.Get(1);
            State.Step(StrSubstNo('closed %1 stored=%2', State.Counts(), Row.Txt));
            Error('NOERR');
        end;
        Row.Get(1);
        Error('%1err=%2 end %3 after=%4', State.AllSteps(), GetLastErrorText(), State.Counts(), Row.Txt);
    end;

    [Test]
    procedure SetRunModalAlways() begin Drive(1, false, true); end;
    [Test]
    procedure SetRunModalCleared() begin Drive(1, true, true); end;
    [Test]
    procedure SetRequestPageAlways() begin Drive(2, false, true); end;
    [Test]
    procedure SetRequestPageCleared() begin Drive(2, true, true); end;
    [Test]
    procedure SetErrorAlways() begin Drive(5, false, true); end;
    [Test]
    procedure SetErrorCleared() begin Drive(5, true, true); end;
    [Test]
    procedure RunInCuAlways() begin Drive(3, false, false); end;
    [Test]
    procedure RunInCuCleared() begin Drive(3, true, false); end;
    [Test]
    procedure RunModalInCuAlways() begin Drive(4, false, false); end;
    [Test]
    procedure RunModalInCuCleared() begin Drive(4, true, false); end;
    [Test]
    procedure VarRunInCuCleared() begin Drive(6, true, false); end;
    [Test]
    procedure RunArgsInCuCleared() begin Drive(7, true, false); end;
    [Test]
    procedure VarRunModalInCuCleared() begin Drive(8, true, false); end;
    [Test]
    procedure VarRequestPageInCuCleared() begin Drive(9, true, false); end;

    // Every other cell here fails on main and on the head alike (the report runs behind a Codeunit.Run, so nothing is saved
    // before the action). One passing test lets the comparison tell that from a run that did nothing.
    [Test]
    procedure Control()
    var
        Counter: Integer;
    begin
        Counter += 1;
        if Counter <> 1 then
            Error('control');
    end;
}

// A request page handler or report handler is bound. The modify code of "R5 Rec2" holds no report call of its own.
table 50122 "R5 Rec2"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
    }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        State: Codeunit "R5 State";
    begin
        State.ModifyBehindCu();
    end;
}

page 50122 "R5 Card2"
{
    PageType = Card;
    SourceTable = "R5 Rec2";
    layout { area(Content) { field(IdF; Rec.Id) { ApplicationArea = All; } field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

codeunit 50128 "R5 Handled Tests"
{
    Subtype = Test;

    var
        State: Codeunit "R5 State";

    local procedure Drive(K: Integer)
    var
        Row: Record "R5 Rec2";
        P: TestPage "R5 Card2";
        O: TestPage "R5 Other Card";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Txt := 'a';
        Row.Insert();
        Commit();
        State.Disarm();
        O.OpenEdit();
        P.OpenEdit();
        P.GoToKey(1);
        P.TxtF.SetValue('typed');
        State.Arm(K, true);
        ClearLastError();
        asserterror
        begin
            O.Ping.Invoke();
            Row.Get(1);
            State.Step(StrSubstNo('act %1 vec=%2 stored=%3', State.Counts(), P.ValidationErrorCount(), Row.Txt));
            P.Close();
            Row.Get(1);
            State.Step(StrSubstNo('closed %1 stored=%2', State.Counts(), Row.Txt));
            Error('NOERR');
        end;
        Row.Get(1);
        Error('%1err=%2 end %3 after=%4', State.AllSteps(), GetLastErrorText(), State.Counts(), Row.Txt);
    end;

    [Test]
    [HandlerFunctions('CancelRequest')]
    procedure RunModalInCuRequestHandled() begin Drive(4); end;
    [Test]
    [HandlerFunctions('CancelRequest')]
    procedure RunInCuRequestHandled() begin Drive(3); end;
    [Test]
    [HandlerFunctions('TakeReport')]
    procedure RunModalInCuReportHandled() begin Drive(4); end;
    [Test]
    [HandlerFunctions('TakeReport')]
    procedure RunInCuReportHandled() begin Drive(3); end;

    [RequestPageHandler]
    procedure CancelRequest(var RequestPage: TestRequestPage "R5 Rep")
    begin
        State.Step('request page');
        RequestPage.Cancel().Invoke();
    end;

    [ReportHandler]
    procedure TakeReport(var Rep: Report "R5 Rep")
    begin
        State.Step('report handler');
    end;
}
