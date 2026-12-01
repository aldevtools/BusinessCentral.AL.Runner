// The page publisher cells of corpus PR 1779 (tests/al-language/types/enum-option/OptionVarMemberlessHeardPage.al) without
// its page-global cell, which PageGlobal_Refused keeps refused, and the neighbors of the page places (al-runner issue 9838).
table 79040 "OVHP Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// Raises its own publishers from its triggers and procedures, and shows what each caller saw.
page 79041 "OVHP Card"
{
    PageType = Card;
    SourceTable = "OVHP Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(OpenLog; OpenLog) { ApplicationArea = All; Editable = false; }
            field(GetRecordLog; GetRecordLog) { ApplicationArea = All; Editable = false; }
            field(ActionLog; ActionLog) { ApplicationArea = All; Editable = false; }
            field(LocalProcLog; LocalProcLog) { ApplicationArea = All; Editable = false; }
            field(GlobalsLog; GlobalsLog) { ApplicationArea = All; Editable = false; }
            field(ManualLog; ManualLog) { ApplicationArea = All; Editable = false; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Raise)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    M1: Option;
                    M2: Option;
                    M3: Option;
                    W1: Option First,Second,Third;
                    W2: Option First,Second,Third;
                    W3: Option First,Second,Third;
                    Ran: Boolean;
                    Seen: Text;
                begin
                    ActionLog := '';
                    M1 := 1;
                    OnHeardIgnored(M1, Ran);
                    ActionLog += 'M ignored ' + Format(Ran) + ':' + Format(M1) + '|' + Format(M1, 0, 2) + ';';
                    M2 := 1;
                    OnHeardRead(M2, Seen);
                    ActionLog += 'M read:' + Seen + '>' + Format(M2) + '|' + Format(M2, 0, 2) + ';';
                    M3 := 1;
                    OnHeardWritten(M3, Seen);
                    ActionLog += 'M written:' + Seen + '>' + Format(M3) + '|' + Format(M3, 0, 2) + ';';
                    W1 := W1::Second;
                    OnHeardIgnored(W1, Ran);
                    ActionLog += 'W ignored:' + Format(W1) + '|' + Format(W1, 0, 2) + ';';
                    W2 := W2::Second;
                    OnHeardRead(W2, Seen);
                    ActionLog += 'W read:' + Seen + '>' + Format(W2) + '|' + Format(W2, 0, 2) + ';';
                    W3 := W3::Second;
                    OnHeardWritten(W3, Seen);
                    ActionLog += 'W written:' + Seen + '>' + Format(W3) + '|' + Format(W3, 0, 2);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        M1: Option;
        M2: Option;
        M3: Option;
        M7: Option;
        W1: Option First,Second,Third;
        W2: Option First,Second,Third;
        W3: Option First,Second,Third;
        Ran: Boolean;
        Seen: Text;
    begin
        M1 := 1;
        OnHeardIgnored(M1, Ran);
        OpenLog := 'M ignored ' + Format(Ran) + ':' + Format(M1) + '|' + Format(M1, 0, 2) + ';';
        M2 := 1;
        OnHeardRead(M2, Seen);
        OpenLog += 'M read:' + Seen + '>' + Format(M2) + '|' + Format(M2, 0, 2) + ';';
        M3 := 1;
        OnHeardWritten(M3, Seen);
        OpenLog += 'M written:' + Seen + '>' + Format(M3) + '|' + Format(M3, 0, 2) + ';';
        M7 := 7;
        OnHeardRead(M7, Seen);
        OpenLog += 'M7 read:' + Seen + '>' + Format(M7) + '|' + Format(M7, 0, 2) + ';';
        W1 := W1::Second;
        OnHeardIgnored(W1, Ran);
        OpenLog += 'W ignored:' + Format(W1) + '|' + Format(W1, 0, 2) + ';';
        W2 := W2::Second;
        OnHeardRead(W2, Seen);
        OpenLog += 'W read:' + Seen + '>' + Format(W2) + '|' + Format(W2, 0, 2) + ';';
        W3 := W3::Second;
        OnHeardWritten(W3, Seen);
        OpenLog += 'W written:' + Seen + '>' + Format(W3) + '|' + Format(W3, 0, 2);


        RaiseFromLocalProcedure();

        // Heard only by a manual subscriber, bound or not.
        Ran := false;
        M1 := 1;
        OnManualIgnored(M1, Ran);
        ManualLog := 'M ignored ' + Format(Ran) + ':' + Format(M1) + '|' + Format(M1, 0, 2) + ';';
        Seen := '';
        M3 := 1;
        OnManualWritten(M3, Seen);
        ManualLog += 'M written:' + Seen + '>' + Format(M3) + '|' + Format(M3, 0, 2) + ';';
        Seen := '';
        W3 := W3::Second;
        OnManualWritten(W3, Seen);
        ManualLog += 'W written:' + Seen + '>' + Format(W3) + '|' + Format(W3, 0, 2);
    end;

    trigger OnAfterGetRecord()
    var
        M1: Option;
        M2: Option;
        M3: Option;
        W1: Option First,Second,Third;
        W2: Option First,Second,Third;
        W3: Option First,Second,Third;
        Ran: Boolean;
        Seen: Text;
    begin
        M1 := 1;
        OnHeardIgnored(M1, Ran);
        GetRecordLog := 'M ignored ' + Format(Ran) + ':' + Format(M1) + '|' + Format(M1, 0, 2) + ';';
        M2 := 1;
        OnHeardRead(M2, Seen);
        GetRecordLog += 'M read:' + Seen + '>' + Format(M2) + '|' + Format(M2, 0, 2) + ';';
        M3 := 1;
        OnHeardWritten(M3, Seen);
        GetRecordLog += 'M written:' + Seen + '>' + Format(M3) + '|' + Format(M3, 0, 2) + ';';
        W1 := W1::Second;
        OnHeardIgnored(W1, Ran);
        GetRecordLog += 'W ignored:' + Format(W1) + '|' + Format(W1, 0, 2) + ';';
        W2 := W2::Second;
        OnHeardRead(W2, Seen);
        GetRecordLog += 'W read:' + Seen + '>' + Format(W2) + '|' + Format(W2, 0, 2) + ';';
        W3 := W3::Second;
        OnHeardWritten(W3, Seen);
        GetRecordLog += 'W written:' + Seen + '>' + Format(W3) + '|' + Format(W3, 0, 2);
    end;

    var
        OpenLog: Text;
        GetRecordLog: Text;
        ActionLog: Text;
        LocalProcLog: Text;
        GlobalsLog: Text;
        ManualLog: Text;
        GlobalM: Option;
        GlobalW: Option First,Second,Third;

    local procedure RaiseFromLocalProcedure()
    begin
        LocalProcLog := RaiseAll();
    end;

    // Called on a page variable that is not open, and by RaiseFromLocalProcedure.
    procedure RaiseAll() Log: Text
    var
        M1: Option;
        M2: Option;
        M3: Option;
        W1: Option First,Second,Third;
        W2: Option First,Second,Third;
        W3: Option First,Second,Third;
        Ran: Boolean;
        Seen: Text;
    begin
        M1 := 1;
        OnHeardIgnored(M1, Ran);
        Log := 'M ignored ' + Format(Ran) + ':' + Format(M1) + '|' + Format(M1, 0, 2) + ';';
        M2 := 1;
        OnHeardRead(M2, Seen);
        Log += 'M read:' + Seen + '>' + Format(M2) + '|' + Format(M2, 0, 2) + ';';
        M3 := 1;
        OnHeardWritten(M3, Seen);
        Log += 'M written:' + Seen + '>' + Format(M3) + '|' + Format(M3, 0, 2) + ';';
        W1 := W1::Second;
        OnHeardIgnored(W1, Ran);
        Log += 'W ignored:' + Format(W1) + '|' + Format(W1, 0, 2) + ';';
        W2 := W2::Second;
        OnHeardRead(W2, Seen);
        Log += 'W read:' + Seen + '>' + Format(W2) + '|' + Format(W2, 0, 2) + ';';
        W3 := W3::Second;
        OnHeardWritten(W3, Seen);
        Log += 'W written:' + Seen + '>' + Format(W3) + '|' + Format(W3, 0, 2);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnManualIgnored(var Value: Option P,Q,R; var Ran: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnManualWritten(var Value: Option P,Q,R; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnHeardIgnored(var Value: Option P,Q,R; var Ran: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnHeardRead(var Value: Option P,Q,R; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnHeardWritten(var Value: Option P,Q,R; var Seen: Text)
    begin
    end;
}

codeunit 79042 "OVHP Subscribers"
{
    // Takes only the Boolean, as a subscriber of Work Center Load's OnBeforeOpenPage may take only AmountType.
    [EventSubscriber(ObjectType::Page, Page::"OVHP Card", 'OnHeardIgnored', '', false, false)]
    local procedure HandleIgnored(var Ran: Boolean)
    begin
        Ran := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"OVHP Card", 'OnHeardRead', '', false, false)]
    local procedure HandleRead(var Value: Option P,Q,R; var Seen: Text)
    begin
        Seen := Format(Value) + '|' + Format(Value, 0, 2);
    end;

    [EventSubscriber(ObjectType::Page, Page::"OVHP Card", 'OnHeardWritten', '', false, false)]
    local procedure HandleWritten(var Value: Option P,Q,R; var Seen: Text)
    begin
        Seen := Format(Value) + '|' + Format(Value, 0, 2);
        Value := Value::R;
        Seen += '~' + Format(Value) + '|' + Format(Value, 0, 2);
    end;
}

// The manual subscribers: the test binds them with BindSubscription (the shape of a partner app whose manual subscriber
// of Work Center Load's OnBeforeOpenPage takes only AmountType).
codeunit 79044 "OVHP Manual Subscribers"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Page, Page::"OVHP Card", 'OnManualIgnored', '', false, false)]
    local procedure HandleIgnored(var Ran: Boolean)
    begin
        Ran := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"OVHP Card", 'OnManualWritten', '', false, false)]
    local procedure HandleWritten(var Value: Option P,Q,R; var Seen: Text)
    begin
        Seen := Format(Value) + '|' + Format(Value, 0, 2);
        Value := Value::R;
        Seen += '~' + Format(Value) + '|' + Format(Value, 0, 2);
    end;
}

codeunit 79043 "OVHP N Probe Cells"
{
    Subtype = Test;

    local procedure Initialize()
    var
        Row: Record "OVHP Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
    end;

    [Test]
    procedure PagePublisher_FromOnOpenPage_Heard()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "OVHP Card";
    begin
        Initialize();
        Card.OpenView();
        Got.Set('OnOpenPage', Card.OpenLog.Value());
        Card.Close();
        Check(Got, 'OnOpenPage', 'M ignored Yes:1|1;M read:Q|1>1|1;M written:Q|1~R|2>2|2;M7 read:7|7>7|7;W ignored:Second|1;W read:Q|1>Second|1;W written:Q|1~R|2>Third|2');
    end;

    [Test]
    procedure PagePublisher_FromOnAfterGetRecord_Heard()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "OVHP Card";
    begin
        Initialize();
        Card.OpenView();
        Got.Set('OnAfterGetRecord', Card.GetRecordLog.Value());
        Card.Close();
        Check(Got, 'OnAfterGetRecord', 'M ignored Yes:1|1;M read:Q|1>1|1;M written:Q|1~R|2>2|2;W ignored:Second|1;W read:Q|1>Second|1;W written:Q|1~R|2>Third|2');
    end;

    [Test]
    procedure PagePublisher_FromOnAction_Heard()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "OVHP Card";
    begin
        Initialize();
        Card.OpenView();
        Card.Raise.Invoke();
        Got.Set('OnAction', Card.ActionLog.Value());
        Card.Close();
        Check(Got, 'OnAction', 'M ignored Yes:1|1;M read:Q|1>1|1;M written:Q|1~R|2>2|2;W ignored:Second|1;W read:Q|1>Second|1;W written:Q|1~R|2>Third|2');
    end;

    [Test]
    procedure PagePublisher_FromLocalProcedureOfOnOpenPage_Heard()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "OVHP Card";
    begin
        Initialize();
        Card.OpenView();
        Got.Set('local procedure', Card.LocalProcLog.Value());
        Card.Close();
        Check(Got, 'local procedure', 'M ignored Yes:1|1;M read:Q|1>1|1;M written:Q|1~R|2>2|2;W ignored:Second|1;W read:Q|1>Second|1;W written:Q|1~R|2>Third|2');
    end;

    [Test]
    procedure PagePublisher_FromGlobalProcedureOnPageVariable_Heard()
    var
        Got: Dictionary of [Text, Text];
        CardPage: Page "OVHP Card";
    begin
        Initialize();
        Got.Set('global procedure', CardPage.RaiseAll());
        Check(Got, 'global procedure', 'M ignored Yes:1|1;M read:Q|1>1|1;M written:Q|1~R|2>2|2;W ignored:Second|1;W read:Q|1>Second|1;W written:Q|1~R|2>Third|2');
    end;

    [Test]
    procedure PagePublisher_FromOnOpenPage_HeardByBoundManualSubscriber()
    var
        Got: Dictionary of [Text, Text];
        Manual: Codeunit "OVHP Manual Subscribers";
        Card: TestPage "OVHP Card";
    begin
        Initialize();
        BindSubscription(Manual);
        Card.OpenView();
        Got.Set('bound', Card.ManualLog.Value());
        Card.Close();
        UnbindSubscription(Manual);
        Check(Got, 'bound', 'M ignored Yes:1|1;M written:Q|1~R|2>2|2;W written:Q|1~R|2>Third|2');
    end;

    [Test]
    procedure PagePublisher_FromOnOpenPage_ManualSubscriberNotBound()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "OVHP Card";
    begin
        Initialize();
        Card.OpenView();
        Got.Set('not bound', Card.ManualLog.Value());
        Card.Close();
        Check(Got, 'not bound', 'M ignored No:1|1;M written:>1|1;W written:>Second|1');
    end;

    local procedure Check(Got: Dictionary of [Text, Text]; Name: Text; Expected: Text)
    begin
        if Got.Get(Name) <> Expected then
            Error('%1: expected %2, got %3', Name, Expected, Got.Get(Name));
    end;
}

// Neighbors of the page places: what corpus PR 1779 does not measure keeps main's refusal.
page 79047 "OVHP N Other Card"
{
    PageType = Card;
    SourceTable = "OVHP Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        M: Option;
        Seen: Text;
    begin
        M := 1;
        OnHeardRead(M, Seen);
    end;

    var
        GlobalM: Option;

    // The run's subscribers alias a caller's global, as for a codeunit global.
    procedure FromPageGlobal(): Text
    var
        Seen: Text;
    begin
        GlobalM := 1;
        OnHeardRead(GlobalM, Seen);
        exit(Seen + '>' + Format(GlobalM));
    end;

    procedure FromOtherList(): Text
    var
        M: Option;
        Seen: Text;
    begin
        M := 1;
        OnOtherList(M, Seen);
        exit(Seen + '>' + Format(M));
    end;

    procedure FromWithSender(): Text
    var
        M: Option;
        Seen: Text;
    begin
        M := 1;
        OnWithSender(M, Seen);
        exit(Seen + '>' + Format(M));
    end;

    procedure FromByValueParameter(M: Option): Text
    var
        Seen: Text;
    begin
        OnHeardRead(M, Seen);
        exit(Seen + '>' + Format(M));
    end;

    procedure FromVarParameter(var M: Option First,Second,Third): Text
    var
        Seen: Text;
    begin
        OnHeardRead(M, Seen);
        exit(Seen + '>' + Format(M));
    end;

    [IntegrationEvent(false, false)]
    local procedure OnHeardRead(var Value: Option P,Q,R; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOtherList(var Value: Option P,Q,R; var Seen: Text)
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnWithSender(var Value: Option P,Q,R; var Seen: Text)
    begin
    end;
}

codeunit 79045 "OVHP N Other Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"OVHP N Other Card", 'OnHeardRead', '', false, false)]
    local procedure Read(var Value: Option P,Q,R; var Seen: Text)
    begin
        Seen := Format(Value);
    end;

    [EventSubscriber(ObjectType::Page, Page::"OVHP N Other Card", 'OnOtherList', '', false, false)]
    local procedure OtherList(var Value: Option A,B,C,D; var Seen: Text)
    begin
        Seen := Format(Value);
    end;

    [EventSubscriber(ObjectType::Page, Page::"OVHP N Other Card", 'OnWithSender', '', false, false)]
    local procedure WithSender(var Value: Option P,Q,R; var Seen: Text)
    begin
        Seen := Format(Value);
    end;
}

codeunit 79046 "OVHP N Neighbors"
{
    Subtype = Test;

    [Test]
    procedure PageGlobal_Refused()
    var
        Other: Page "OVHP N Other Card";
    begin
        Other.FromPageGlobal();
    end;

    [Test]
    procedure SubscriberWithAnotherList_Refused()
    var
        Other: Page "OVHP N Other Card";
    begin
        Other.FromOtherList();
    end;

    [Test]
    procedure IncludeSender_Refused()
    var
        Other: Page "OVHP N Other Card";
    begin
        Other.FromWithSender();
    end;

    [Test]
    procedure PageProcedureByValueParameter_Refused()
    var
        Other: Page "OVHP N Other Card";
        M: Option;
    begin
        M := 1;
        Other.FromByValueParameter(M);
    end;

    [Test]
    procedure PageProcedureVarParameter_Refused()
    var
        Other: Page "OVHP N Other Card";
        M: Option First,Second,Third;
    begin
        M := M::Second;
        Other.FromVarParameter(M);
    end;

    [Test]
    procedure OnNewRecordTrigger_Refused()
    var
        Row: Record "OVHP Row";
        Card: TestPage "OVHP N Other Card";
    begin
        Row.DeleteAll();
        Card.OpenNew();
        Card.Close();
    end;
}
