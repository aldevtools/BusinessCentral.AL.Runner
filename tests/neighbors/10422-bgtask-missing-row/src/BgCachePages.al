// BC Documentation:
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpagetestpage-runpagebackgroundtask-method
// Scope: in-scope
// Fixtures used: BgCache Row (50215), BgCache Worker (50217)
//
// Pages and holder of the round-2 cells of corpus PR 2017: other page types than the Card of BgCacheFixtures.al for the same
// worker. RunList and RunNoType run the task with TestPage.RunPageBackgroundTask; EqCard, EqList and EqPart (a CardPart that a
// host Card shows as a FactBox) enqueue it with CurrPage.EnqueueBackgroundTask in OnAfterGetCurrRecord.

page 50253 "BgCache RunList"
{
    PageType = List;
    SourceTable = "BgCache Row";
    UsageCategory = None;
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } } } }
}

page 50254 "BgCache RunNoType"
{
    SourceTable = "BgCache Row";
    UsageCategory = None;
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } } }
}

codeunit 50259 "BgCache Params"
{
    SingleInstance = true;

    var
        KeyValue: Text;
        Mode: Text;
        Value: Text;

    procedure Start(NewKey: Text; NewMode: Text)
    begin
        KeyValue := NewKey;
        Mode := NewMode;
        Value := 'no task result';
    end;

    procedure Params() Result: Dictionary of [Text, Text]
    begin
        Result.Add('Key', KeyValue);
        Result.Add('Mode', Mode);
    end;

    procedure Complete(Results: Dictionary of [Text, Text])
    begin
        Results.Get('Read', Value);
    end;

    procedure Result(): Text
    begin
        exit(Value);
    end;
}

page 50255 "BgCache EqCard"
{
    PageType = Card;
    SourceTable = "BgCache Row";
    UsageCategory = None;
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } } }

    trigger OnAfterGetCurrRecord()
    var
        Holder: Codeunit "BgCache Params";
        Params: Dictionary of [Text, Text];
        TaskId: Integer;
    begin
        Params := Holder.Params();
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"BgCache Worker", Params, 10000);
    end;

    trigger OnPageBackgroundTaskCompleted(TaskId: Integer; Results: Dictionary of [Text, Text])
    var
        Holder: Codeunit "BgCache Params";
    begin
        Holder.Complete(Results);
    end;
}

page 50256 "BgCache EqList"
{
    PageType = List;
    SourceTable = "BgCache Row";
    UsageCategory = None;
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } } } }

    trigger OnAfterGetCurrRecord()
    var
        Holder: Codeunit "BgCache Params";
        Params: Dictionary of [Text, Text];
        TaskId: Integer;
    begin
        Params := Holder.Params();
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"BgCache Worker", Params, 10000);
    end;

    trigger OnPageBackgroundTaskCompleted(TaskId: Integer; Results: Dictionary of [Text, Text])
    var
        Holder: Codeunit "BgCache Params";
    begin
        Holder.Complete(Results);
    end;
}

page 50257 "BgCache EqPart"
{
    PageType = CardPart;
    SourceTable = "BgCache Row";
    UsageCategory = None;
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } } }

    trigger OnAfterGetCurrRecord()
    var
        Holder: Codeunit "BgCache Params";
        Params: Dictionary of [Text, Text];
        TaskId: Integer;
    begin
        Params := Holder.Params();
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"BgCache Worker", Params, 10000);
    end;

    trigger OnPageBackgroundTaskCompleted(TaskId: Integer; Results: Dictionary of [Text, Text])
    var
        Holder: Codeunit "BgCache Params";
    begin
        Holder.Complete(Results);
    end;
}

page 50258 "BgCache EqHost"
{
    PageType = Card;
    SourceTable = "BgCache Row";
    UsageCategory = None;
    ApplicationArea = All;
    layout
    {
        area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } }
        area(FactBoxes) { part(Facts; "BgCache EqPart") { ApplicationArea = All; SubPageLink = "Code" = field("Code"); } }
    }
}
