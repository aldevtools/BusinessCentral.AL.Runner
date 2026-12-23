// Review round 1: the same read at the boundaries BC 28.5 was asked about (app.json of the probe in the assumption).
table 78620 "MI Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 78622 "MI Writes"
{
    procedure Add(C: Code[20])
    var
        R: Record "MI Row";
    begin
        R."Code" := C;
        R.Insert();
    end;

    procedure Has(C: Code[20]): Boolean
    var
        R: Record "MI Row";
    begin
        exit(R.Get(C));
    end;

    procedure FailedRead()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo('{0D6F1E2A-0000-4000-8000-0000000000AB}', Info) then;
        if Info.Name() = '' then;
    end;
}

codeunit 78623 "MI Session"
{
    trigger OnRun()
    var
        W: Codeunit "MI Writes";
    begin
        W.Add('SES-KEPT');
        Commit();
        W.Add('SES-GONE');
        W.FailedRead();
        W.Add('SES-AFTER');
    end;
}

codeunit 78624 "MI Session Tests"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Session_EndsAsWithAnError()
    var
        W: Codeunit "MI Writes";
        Id: Integer;
    begin
        ClearLastError();
        if not StartSession(Id, Codeunit::"MI Session") then
            Error('not started');
        if GetLastErrorText() <> '' then
            Error('last error %1', GetLastErrorText());
        if not W.Has('SES-KEPT') then
            Error('the committed row is gone');
        if W.Has('SES-GONE') or W.Has('SES-AFTER') then
            Error('an uncommitted row stayed');
    end;
}

codeunit 78625 "MI Worker"
{
    trigger OnRun()
    var
        W: Codeunit "MI Writes";
    begin
        W.FailedRead();
    end;
}

page 78620 "MI Card"
{
    PageType = Card;
    SourceTable = "MI Row";

    layout { area(Content) { field(C; Rec."Code") { ApplicationArea = All; } } }

    var
        TaskId: Integer;
        Enqueue: Boolean;

    trigger OnOpenPage()
    begin
        Enqueue := Rec.Get('BG');
    end;

    trigger OnAfterGetCurrRecord()
    var
        P: Dictionary of [Text, Text];
    begin
        if Enqueue then
            CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"MI Worker", P);
    end;

    trigger OnPageBackgroundTaskError(T: Integer; ErrorCode: Text; ErrorText: Text; ErrorCallStack: Text; var IsHandled: Boolean)
    begin
        IsHandled := true;
    end;
}

codeunit 78626 "MI Publisher"
{
    procedure Raise()
    begin
        OnIso();
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnIso()
    begin
    end;
}

codeunit 78627 "MI Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MI Publisher", 'OnIso', '', false, false)]
    local procedure H()
    var
        W: Codeunit "MI Writes";
    begin
        W.FailedRead();
    end;
}

codeunit 78628 "MI Holder"
{
    SingleInstance = true;

    var
        Info: ModuleInfo;

    trigger OnRun()
    begin
        NavApp.GetModuleInfo('{0D6F1E2A-0000-4000-8000-0000000000AB}', Info);
    end;

    procedure Read()
    begin
        if Info.Name() = '' then;
    end;
}

codeunit 78629 "MI Boundary Tests"
{
    Subtype = Test;

    [Test]
    procedure Read_PageBackgroundTaskRun()
    var
        Card: TestPage "MI Card";
        P: Dictionary of [Text, Text];
    begin
        Card.OpenView();
        if TryRun(Card, P) then;
    end;

    [TryFunction]
    local procedure TryRun(var Card: TestPage "MI Card"; P: Dictionary of [Text, Text])
    var
        R: Dictionary of [Text, Text];
    begin
        R := Card.RunPageBackgroundTask(Codeunit::"MI Worker", P, true);
    end;

    [Test]
    procedure Read_PageBackgroundTaskEnqueued()
    var
        W: Codeunit "MI Writes";
        Card: TestPage "MI Card";
    begin
        W.Add('BG');
        Card.OpenView();
    end;

    [Test]
    procedure Read_IsolatedSubscriber()
    var
        P: Codeunit "MI Publisher";
    begin
        Commit();
        P.Raise();
    end;

    [Test]
    procedure Read_StatementFormUnderCodeunitRun()
    var
        H: Codeunit "MI Holder";
    begin
        if Codeunit.Run(Codeunit::"MI Holder") then;
        H.Read();
    end;
}
