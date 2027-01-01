// The worker of a page background task in a session that StartSession started: main answers the host values there, and so does
// the head. Not measured in BC: each expected value is what main answers on the 29 series. SessionSettings.Init there answers the running session, not the User Personalization row.
table 50100 "NB BW Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; PK; Integer) { }
        field(2; Ask; Text[30]) { }
        field(3; Answer; Text[100]) { }
    }
    keys { key(PK; PK) { } }
}

page 50100 "NB BW Card"
{
    PageType = Card;
    SourceTable = "NB BW Row";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(PK; Rec.PK) { ApplicationArea = All; }
        }
    }
}

codeunit 50100 "NB BW Worker"
{
    trigger OnRun()
    var
        SS: SessionSettings;
        Results: Dictionary of [Text, Text];
        Answer: Text;
    begin
        case Page.GetBackgroundParameters().Get('Ask') of
            'GuiAllowed':
                Answer := Format(GuiAllowed(), 0, 9);
            'ClientType':
                Answer := Format(CurrentClientType());
            'WorkDate':
                Answer := Format(WorkDate(), 0, 9);
            'GlobalLanguage':
                Answer := Format(GlobalLanguage());
            'ApplicationArea':
                Answer := '<' + ApplicationArea() + '>';
            'Init':
                begin
                    SS.Init();
                    Answer := Format(SS.LanguageId());
                end;
        end;
        Results.Add('Answer', Answer);
        Page.SetBackgroundTaskResult(Results);
    end;
}

codeunit 50101 "NB BW Started"
{
    trigger OnRun()
    var
        Row: Record "NB BW Row";
        Card: TestPage "NB BW Card";
        Params: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
    begin
        Row.Get(1);
        Params.Add('Ask', Row.Ask);
        Card.OpenView();
        Results := Card.RunPageBackgroundTask(Codeunit::"NB BW Worker", Params, false);
        Card.Close();
        Row.Answer := CopyStr(Results.Get('Answer'), 1, 100);
        Row.Modify();
    end;
}

codeunit 50110 "NB BW Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure GuiAllowed_In_The_Worker()
    begin
        Check('GuiAllowed', 'false');
    end;

    // Main refuses this one, so there is no value to expect: an answer fails.
    [Test]
    procedure ClientType_In_The_Worker()
    begin
        Check('ClientType', 'refused');
    end;

    [Test]
    procedure WorkDate_In_The_Worker()
    begin
        Check('WorkDate', Format(WorkDate(), 0, 9));
    end;

    [Test]
    procedure GlobalLanguage_In_The_Worker()
    begin
        Check('GlobalLanguage', Format(GlobalLanguage()));
    end;

    [Test]
    procedure ApplicationArea_In_The_Worker()
    begin
        Check('ApplicationArea', '<>');
    end;

    [Test]
    procedure Init_In_The_Worker()
    begin
        Check('Init', Format(GlobalLanguage()));
    end;

    local procedure Check(Ask: Text[30]; Expected: Text)
    var
        Row: Record "NB BW Row";
        Id: Integer;
    begin
        Row.DeleteAll();
        Row.PK := 1;
        Row.Ask := Ask;
        Row.Insert();
        Commit();
        if not StartSession(Id, Codeunit::"NB BW Started") then
            Error('not started');
        Row.Get(1);
        if Row.Answer <> Expected then
            Error('%1: got %2, expected %3', Ask, Row.Answer, Expected);
    end;
}
