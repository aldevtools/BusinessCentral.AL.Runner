// Report runs in the modify code on the ways no cell has, and handler answers no cell has: each keeps main's answer.
// Kinds: 1 event subscriber, 2 Validate trigger, 3 Insert(true) trigger, 4 Codeunit.Run of Report.Run,
// 5 Codeunit.Run of a report variable, 6 Codeunit.Run of RunRequestPage.
codeunit 50120 "Cut State"
{
    SingleInstance = true;

    var
        Kind: Integer;
        Modifies: Integer;
        Steps: Text;

    procedure Arm(K: Integer)
    begin
        Kind := K;
        Modifies := 0;
        Steps := '';
    end;

    procedure Modify()
    var
        Trig: Record "Cut Trig";
        Events: Codeunit "Cut Events";
    begin
        if Kind = 0 then
            exit;
        Modifies += 1;
        case Kind of
            1:
                Events.Raise();
            2:
                Trig.Validate(Id, 1);
            3:
                begin
                    Trig.Id := 1;
                    Trig.Insert(true);
                    Trig.Delete();
                end;
            4:
                Codeunit.Run(Codeunit::"Cut Run");
            5:
                Codeunit.Run(Codeunit::"Cut VarRun");
            6:
                Codeunit.Run(Codeunit::"Cut RequestPage");
        end;
    end;

    procedure Step(S: Text)
    begin
        Steps += S + '; ';
    end;

    procedure Count(): Integer
    begin
        exit(Modifies);
    end;

    procedure AllSteps(): Text
    begin
        exit(Steps);
    end;
}

codeunit 50129 "Cut Events"
{
    procedure Raise()
    begin
        OnModified();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnModified()
    begin
    end;
}

codeunit 50130 "Cut Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Cut Events", 'OnModified', '', false, false)]
    local procedure Run()
    begin
        Report.Run(Report::"Cut Rep");
    end;
}

codeunit 50121 "Cut Run"
{
    trigger OnRun()
    begin
        Report.Run(Report::"Cut Rep");
    end;
}

codeunit 50124 "Cut VarRun"
{
    trigger OnRun()
    var
        Rep: Report "Cut Rep";
    begin
        Rep.Run();
    end;
}

codeunit 50127 "Cut RequestPage"
{
    trigger OnRun()
    begin
        if Report.RunRequestPage(Report::"Cut Rep") = '' then;
    end;
}

report 50120 "Cut Rep"
{
    ProcessingOnly = true;
    requestpage { layout { area(Content) { } } }
}

table 50120 "Cut Trig"
{
    fields
    {
        field(1; Id; Integer)
        {
            trigger OnValidate()
            begin
                Report.RunModal(Report::"Cut Rep");
            end;
        }
    }
    keys { key(PK; Id) { } }

    trigger OnInsert()
    begin
        Report.Run(Report::"Cut Rep");
    end;
}

table 50122 "Cut Rec"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
    }
    keys { key(PK; Id) { } }

    trigger OnModify()
    var
        State: Codeunit "Cut State";
    begin
        State.Modify();
    end;
}

table 50121 "Cut Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

page 50122 "Cut Card"
{
    PageType = Card;
    SourceTable = "Cut Rec";
    layout { area(Content) { field(IdF; Rec.Id) { ApplicationArea = All; } field(TxtF; Rec.Txt) { ApplicationArea = All; } } }
}

page 50121 "Cut Other Card"
{
    PageType = Card;
    SourceTable = "Cut Other";
    layout { area(Content) { field(IdF; Rec.Id) { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(Ping) { ApplicationArea = All; trigger OnAction() begin end; }
        }
    }
}

codeunit 50128 "Cut Report Tests"
{
    Subtype = Test;

    var
        State: Codeunit "Cut State";

    local procedure Drive(K: Integer)
    var
        Row: Record "Cut Rec";
        P: TestPage "Cut Card";
        O: TestPage "Cut Other Card";
    begin
        State.Arm(0);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Txt := 'a';
        Row.Insert();
        Commit();
        O.OpenEdit();
        P.OpenEdit();
        P.GoToKey(1);
        P.TxtF.SetValue('typed');
        State.Arm(K);
        ClearLastError();
        asserterror
        begin
            O.Ping.Invoke();
            Row.Get(1);
            State.Step(StrSubstNo('act modify=%1 vec=%2 stored=%3', State.Count(), P.ValidationErrorCount(), Row.Txt));
            P.Close();
            Row.Get(1);
            State.Step(StrSubstNo('closed modify=%1 stored=%2', State.Count(), Row.Txt));
            Error('NOERR');
        end;
        Row.Get(1);
        Error('%1err=%2 modify=%3 after=%4', State.AllSteps(), GetLastErrorText(), State.Count(), Row.Txt);
    end;

    [Test]
    [HandlerFunctions('CancelRequest')]
    procedure SubscriberCancel() begin Drive(1); end;
    [Test]
    [HandlerFunctions('CancelRequest')]
    procedure ValidateCancel() begin Drive(2); end;
    [Test]
    [HandlerFunctions('CancelRequest')]
    procedure InsertTriggerCancel() begin Drive(3); end;
    [Test]
    [HandlerFunctions('CancelRequest')]
    procedure RunInCuCancel() begin Drive(4); end;
    [Test]
    [HandlerFunctions('OkRequest')]
    procedure RunInCuOk() begin Drive(4); end;
    [Test]
    [HandlerFunctions('FailRequest')]
    procedure RunInCuHandlerRaises() begin Drive(4); end;
    [Test]
    [HandlerFunctions('CancelRequest')]
    procedure VarRunInCuCancel() begin Drive(5); end;
    [Test]
    [HandlerFunctions('CancelRequest')]
    procedure RequestPageInCuCancel() begin Drive(6); end;

    [RequestPageHandler]
    procedure CancelRequest(var RequestPage: TestRequestPage "Cut Rep")
    begin
        State.Step('request page');
        RequestPage.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure OkRequest(var RequestPage: TestRequestPage "Cut Rep")
    begin
        State.Step('request page');
        RequestPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure FailRequest(var RequestPage: TestRequestPage "Cut Rep")
    begin
        State.Step('request page');
        Error('handler boom');
    end;
}
