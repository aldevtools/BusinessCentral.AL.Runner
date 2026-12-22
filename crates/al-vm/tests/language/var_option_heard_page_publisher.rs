//! A page that raises its own event publisher with a `var` Option parameter and hands it an Option variable of another member
//! list, which a subscriber hears (al-runner issue 9838, assumption `var-option-heard-page-publisher`): BC answers as for a
//! codeunit publisher raised from a codeunit (OptionVarMemberlessHeard.al), from the page's OnOpenPage, OnAfterGetRecord, an
//! action's OnAction, a local procedure and a global procedure called on a page variable. Measured on a local BC of the newest supported major by the
//! corpus probe tests/al-language/types/enum-option/OptionVarMemberlessHeardPage.al (OVHP, corpus PR 1779). Base
//! Application's shape: page 99000887 "Work Center Load" OnOpenPage hands its memberless PeriodTypeInt to OnBeforeOpenPage.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
table 69890 "OVHP Row"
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
page 69891 "OVHP Card"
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

codeunit 69892 "OVHP Subscribers"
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


// Kept refused: a page publisher raised from an event subscriber of the page and a subscriber that takes the Option with
// another member list (no cell measures either on a page).
codeunit 69896 "OVHP Manual Subscribers"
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

page 69893 "OVHP Other Card"
{
    PageType = Card;
    SourceTable = "OVHP Row";

    procedure FromOtherList(): Text
    var
        M: Option;
        Seen: Text;
    begin
        M := 1;
        OnOtherList(M, Seen);
        exit(Seen + '>' + Format(M));
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOtherList(var Value: Option P,Q,R; var Seen: Text)
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnWithSender(var Value: Option P,Q,R; var Seen: Text)
    begin
    end;

    procedure FromGlobal(): Text
    var
        Seen: Text;
    begin
        GlobalM := 1;
        OnOtherGlobal(GlobalM, Seen);
        exit(Seen + '>' + Format(GlobalM));
    end;

    var
        GlobalM: Option;

    [IntegrationEvent(false, false)]
    local procedure OnOtherGlobal(var Value: Option P,Q,R; var Seen: Text)
    begin
    end;

    procedure FromByValueParameter(M: Option): Text
    var
        Seen: Text;
    begin
        OnOtherGlobal(M, Seen);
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
}

codeunit 69894 "OVHP Other Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"OVHP Other Card", 'OnOtherList', '', false, false)]
    local procedure OtherList(var Value: Option A,B,C,D; var Seen: Text)
    begin
        Seen := Format(Value);
    end;

    [EventSubscriber(ObjectType::Page, Page::"OVHP Other Card", 'OnOtherGlobal', '', false, false)]
    local procedure OtherGlobal(var Value: Option P,Q,R; var Seen: Text)
    begin
        Seen := Format(Value);
    end;

    [EventSubscriber(ObjectType::Page, Page::"OVHP Other Card", 'OnWithSender', '', false, false)]
    local procedure WithSender(var Value: Option P,Q,R; var Seen: Text)
    begin
        Seen := Format(Value);
    end;
}

codeunit 69895 C
{
    local procedure Initialize()
    var
        Row: Record "OVHP Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
    end;

    procedure Triggers(): Text
    var
        Card: TestPage "OVHP Card";
        Result: Text;
    begin
        Initialize();
        Card.OpenView();
        Result := Card.OpenLog.Value() + '#' + Card.GetRecordLog.Value() + '#' + Card.LocalProcLog.Value();
        Card.Close();
        exit(Result);
    end;

    procedure Manual(Bound: Boolean): Text
    var
        Subscribers: Codeunit "OVHP Manual Subscribers";
        Card: TestPage "OVHP Card";
        Result: Text;
    begin
        Initialize();
        if Bound then
            BindSubscription(Subscribers);
        Card.OpenView();
        Result := Card.ManualLog.Value();
        Card.Close();
        exit(Result);
    end;

    procedure ManualBound(): Text
    begin
        exit(Manual(true));
    end;

    procedure ManualNotBound(): Text
    begin
        exit(Manual(false));
    end;

    procedure Action(): Text
    var
        Card: TestPage "OVHP Card";
        Result: Text;
    begin
        Initialize();
        Card.OpenView();
        Card.Raise.Invoke();
        Result := Card.ActionLog.Value();
        Card.Close();
        exit(Result);
    end;

    procedure GlobalProcedure(): Text
    var
        CardPage: Page "OVHP Card";
    begin
        exit(CardPage.RaiseAll());
    end;

    procedure OtherList(): Text
    var
        Other: Page "OVHP Other Card";
    begin
        exit(Other.FromOtherList());
    end;

    procedure PageGlobal(): Text
    var
        Other: Page "OVHP Other Card";
    begin
        exit(Other.FromGlobal());
    end;

    procedure ByValueParameter(): Text
    var
        Other: Page "OVHP Other Card";
        M: Option;
    begin
        M := 1;
        exit(Other.FromByValueParameter(M));
    end;

    procedure WithSender(): Text
    var
        Other: Page "OVHP Other Card";
    begin
        exit(Other.FromWithSender());
    end;
}
"#;

fn run(routine: &str) -> (Result<String, Signal>, bool) {
    assumptions::clear_hits();
    let out = al_testkit::run_in(SRC, "C", routine).map(|v| text(Ok(v)));
    (
        out,
        assumptions::take_hits().contains(&Assumption::VarOptionHeardPagePublisher),
    )
}

fn assumed(routine: &str) -> String {
    match run(routine) {
        (Ok(out), true) => out,
        other => panic!("{routine}: expected a flagged result, got {other:?}"),
    }
}

fn refused(routine: &str) {
    match run(routine).0 {
        Err(Signal::Unsupported(why)) => assert!(
            why.contains("which a subscriber hears, from a place the probe does not measure"),
            "{routine}: {why}"
        ),
        other => panic!("{routine}: expected a refusal, got {other:?}"),
    }
}

// OVHP PagePublisher_FromOnOpenPage_Heard, _FromOnAfterGetRecord_Heard and _FromLocalProcedureOfOnOpenPage_Heard: the
// subscriber that does not take the Option leaves the caller's value, the reading one sees the publisher's member, R comes
// back as the ordinal with the caller's own members, and 7 reads as the number.
#[test]
fn a_page_s_triggers_and_local_procedure_take_the_subscriber_s_ordinal() {
    assert_eq!(
        assumed("Triggers"),
        "M ignored Yes:1|1;M read:Q|1>1|1;M written:Q|1~R|2>2|2;M7 read:7|7>7|7;W ignored:Second|1;W read:Q|1>Second|1;W written:Q|1~R|2>Third|2#M ignored Yes:1|1;M read:Q|1>1|1;M written:Q|1~R|2>2|2;W ignored:Second|1;W read:Q|1>Second|1;W written:Q|1~R|2>Third|2#M ignored Yes:1|1;M read:Q|1>1|1;M written:Q|1~R|2>2|2;W ignored:Second|1;W read:Q|1>Second|1;W written:Q|1~R|2>Third|2"
    );
}

// OVHP PagePublisher_FromOnOpenPage_HeardByBoundManualSubscriber (:402) and _ManualSubscriberNotBound (:419): a bound
// manual subscriber answers as a static one, and while it is not bound nothing runs. The shape of a partner app whose
// manual subscriber of Work Center Load's OnBeforeOpenPage takes only AmountType.
#[test]
fn a_manual_subscriber_bound_or_not_takes_bc_s_values() {
    assert_eq!(
        assumed("ManualBound"),
        "M ignored Yes:1|1;M written:Q|1~R|2>2|2;W written:Q|1~R|2>Third|2"
    );
    assert_eq!(
        assumed("ManualNotBound"),
        "M ignored No:1|1;M written:>1|1;W written:>Second|1"
    );
}

// OVHP PagePublisher_FromOnAction_Heard.
#[test]
fn an_action_of_the_page_takes_the_subscriber_s_ordinal() {
    assert_eq!(
        assumed("Action"),
        "M ignored Yes:1|1;M read:Q|1>1|1;M written:Q|1~R|2>2|2;W ignored:Second|1;W read:Q|1>Second|1;W written:Q|1~R|2>Third|2"
    );
}

// OVHP PagePublisher_FromGlobalProcedureOnPageVariable_Heard: a global procedure of the page called on a page variable that
// is not open.
#[test]
fn a_global_procedure_of_the_page_takes_the_subscriber_s_ordinal() {
    assert_eq!(
        assumed("GlobalProcedure"),
        "M ignored Yes:1|1;M read:Q|1>1|1;M written:Q|1~R|2>2|2;W ignored:Second|1;W read:Q|1>Second|1;W written:Q|1~R|2>Third|2"
    );
}

// Kept refused: a parameter passed by value of the page's procedure (measured for a codeunit only), and, as for a codeunit
// publisher, a page global (measured, Q|1~R|2>2|2, but subscribers alias a caller's global in
// the run), a subscriber that takes the Option with another member list, and a publisher with IncludeSender.
#[test]
fn unmeasured_page_shapes_refuse() {
    refused("PageGlobal");
    refused("ByValueParameter");
    refused("OtherList");
    refused("WithSender");
}
