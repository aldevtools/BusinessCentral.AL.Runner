// SessionSettings.Init in the worker of a page background task, a session without a client. Not measured in BC: main and the
// head answer the language of the running session, in both isolations in which the test itself reads its User Personalization row.
table 50100 "NB SW Row"
{
    fields { field(1; PK; Integer) { } }
    keys { key(PK; PK) { } }
}

page 50100 "NB SW Card"
{
    PageType = Card;
    SourceTable = "NB SW Row";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(PK; Rec.PK) { ApplicationArea = All; }
        }
    }
}

codeunit 50100 "NB SW Worker"
{
    trigger OnRun()
    var
        Results: Dictionary of [Text, Text];
        SS: SessionSettings;
    begin
        SS.Init();
        Results.Add('Language', Format(SS.LanguageId()));
        Page.SetBackgroundTaskResult(Results);
    end;
}

codeunit 50101 "NB SW Steps"
{
    procedure Check()
    var
        Pers: Record "User Personalization";
        Card: TestPage "NB SW Card";
        Params: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
        Old: Integer;
    begin
        if not Pers.Get(UserSecurityId()) then begin
            Pers.Init();
            Pers."User SID" := UserSecurityId();
            Pers.Insert();
        end;
        Pers."Language ID" := 1033;
        Pers.Modify();
        Commit();
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        Card.OpenView();
        Results := Card.RunPageBackgroundTask(Codeunit::"NB SW Worker", Params, false);
        Card.Close();
        GlobalLanguage(Old);
        if Results.Get('Language') <> '1031' then
            Error('got %1', Results.Get('Language'));
    end;
}

// The codeunit under Codeunit isolation comes first: what it writes is undone at its end.
codeunit 50110 "NB SW Codeunit Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Init_In_A_Background_Task()
    var
        Steps: Codeunit "NB SW Steps";
    begin
        Steps.Check();
    end;
}

codeunit 50111 "NB SW Disabled Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Init_In_A_Background_Task()
    var
        Steps: Codeunit "NB SW Steps";
    begin
        Steps.Check();
    end;
}
