//! An event subscriber's by-value Record parameter (al-runner issues 8295 and 10586). The corpus pins the view of a fresh
//! record for it (record/filters/ByValueRecordView.al:286-308, ByValueEventView.al, ByValueFourParamEventView.al; every
//! fact in al-vm `Session::event_publisher`, `Session::event_args` and `event_view_measured`). A neighbor outside those
//! facts, with a by-value publisher parameter and a filter or another view, refuses a read of the copy's view; a copy with
//! the view of a fresh record, a read that is not of the view, and a copy whose publisher parameter is `var` (also Rec of a
//! platform table event) keep main.

use crate::record_copy_reports::{PASS, VIEW_REFUSED, check, run};


const SUBSCRIBER: &str = r##"
table 50170 "BS Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Status; Option) { OptionMembers = Open,Posted; }
        field(4; "Location Filter"; Code[10]) { FieldClass = FlowFilter; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name) { }
    }

    procedure RaiseOwn(var R: Record "BS Row")
    begin
        OnTableThing(R);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTableThing(R: Record "BS Row")
    begin
    end;

    procedure RaiseOwnVar(var R: Record "BS Row")
    begin
        OnTableVar(R);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTableVar(var R: Record "BS Row")
    begin
    end;
}

codeunit 50171 "BS Log"
{
    SingleInstance = true;

    var
        Log: Text;

    procedure Add(Line: Text)
    begin
        Log += Line + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Log;
        Log := '';
        exit(Result);
    end;
}

codeunit 50172 "BS Publisher"
{
    var
        Shared: Integer;

    procedure Raise(var R: Record "BS Row")
    begin
        OnThing(R);
    end;

    procedure RaiseBusiness(var R: Record "BS Row")
    begin
        OnBusiness(R);
    end;

    procedure RaiseInternal(var R: Record "BS Row")
    begin
        OnInternal(R);
    end;

    procedure RaiseIsolated(var R: Record "BS Row")
    begin
        OnIsolated(R);
    end;

    procedure RaiseGlobal(var R: Record "BS Row")
    begin
        OnGlobal(R);
    end;

    procedure RaiseSender(var R: Record "BS Row")
    begin
        OnSender(R);
    end;

    procedure RaiseVar(var R: Record "BS Row")
    begin
        OnVar(R);
    end;

    procedure RaiseManual(var R: Record "BS Row")
    begin
        OnManual(R);
    end;

    procedure RaiseSingle(var R: Record "BS Row")
    begin
        OnSingle(R);
    end;

    procedure RaiseCommitBehavior(var R: Record "BS Row")
    begin
        OnCommitBehavior(R);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnThing(R: Record "BS Row")
    begin
    end;

    [BusinessEvent(false)]
    local procedure OnBusiness(R: Record "BS Row")
    begin
    end;

    [InternalEvent(false)]
    local procedure OnInternal(R: Record "BS Row")
    begin
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnIsolated(R: Record "BS Row")
    begin
    end;

    [IntegrationEvent(false, true)]
    local procedure OnGlobal(R: Record "BS Row")
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnSender(R: Record "BS Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnVar(var R: Record "BS Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnManual(R: Record "BS Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSingle(R: Record "BS Row")
    begin
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    [IntegrationEvent(false, false)]
    local procedure OnCommitBehavior(R: Record "BS Row")
    begin
    end;
}

codeunit 50177 "BS Single Publisher"
{
    SingleInstance = true;

    procedure Raise(var R: Record "BS Row")
    begin
        OnSinglePublisher(R);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSinglePublisher(R: Record "BS Row")
    begin
    end;
}

codeunit 50173 "BS Subscriber"
{
    local procedure Describe(Tag: Text; R: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        Log.Add(Tag + ' f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BS Publisher", 'OnThing', '', false, false)]
    local procedure HandleThing(R: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        Log.Add('sub f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BS Publisher", 'OnBusiness', '', false, false)]
    local procedure HandleBusiness(R: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        if R.Name = 'fields only' then
            Log.Add('name=' + R.Name)
        else
            Log.Add('business f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BS Publisher", 'OnInternal', '', false, false)]
    local procedure HandleInternal(R: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        Log.Add('internal f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BS Publisher", 'OnIsolated', '', false, false)]
    local procedure HandleIsolated(R: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        Log.Add('isolated f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BS Publisher", 'OnGlobal', '', false, false)]
    local procedure HandleGlobal(R: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        Log.Add('global f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BS Publisher", 'OnSender', '', false, false)]
    local procedure HandleSender(R: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        Log.Add('sender f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BS Publisher", 'OnVar', '', false, false)]
    local procedure HandleVar(R: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        Log.Add('var f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Table, Database::"BS Row", 'OnTableThing', '', false, false)]
    local procedure HandleTableThing(R: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        Log.Add('table f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Table, Database::"BS Row", 'OnTableVar', '', false, false)]
    local procedure HandleTableVar(R: Record "BS Row")
    var
        Other: Record "BS Row";
        Log: Codeunit "BS Log";
    begin
        R.CopyFilter("Location Filter", Other."Location Filter");
        Log.Add('tablevar f=' + R.GetFilter("Location Filter") + ' copied=' + Other.GetFilter("Location Filter") + ' n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BS Publisher", 'OnCommitBehavior', '', false, false)]
    local procedure HandleCommitBehavior(R: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        Log.Add('commit f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BS Single Publisher", 'OnSinglePublisher', '', false, false)]
    local procedure HandleSinglePublisher(R: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        Log.Add('singlepub f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Table, Database::"BS Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure HandleModify(Rec: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        Log.Add('modify f={' + Rec.GetFilters() + '} n=' + Format(Rec.Count()));
    end;
}

codeunit 50174 "BS Manual Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BS Publisher", 'OnManual', '', false, false)]
    local procedure HandleManual(R: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        Log.Add('manual f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;
}

codeunit 50175 "BS Single Subscriber"
{
    SingleInstance = true;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BS Publisher", 'OnSingle', '', false, false)]
    local procedure HandleSingle(R: Record "BS Row")
    var
        Log: Codeunit "BS Log";
    begin
        Log.Add('single f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;
}

codeunit 50176 "BS Test"
{
    Subtype = Test;

    var
        Publisher: Codeunit "BS Publisher";
        Log: Codeunit "BS Log";

    local procedure Seed(var Row: Record "BS Row")
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Name := 'c';
        Row.Status := Row.Status::Open;
        Row.Insert();
        Row.Id := 2;
        Row.Name := 'b';
        Row.Status := Row.Status::Posted;
        Row.Insert();
        Row.Id := 3;
        Row.Name := 'a';
        Row.Status := Row.Status::Open;
        Row.Insert();
        Row.Reset();
        Log.Take();
    end;

    local procedure Expect(Want: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure Integration_Group0Filter_AfterOwnInserts_Served()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.Raise(Row);
        Expect('sub f={} n=3;');
        if Row.GetFilters() <> 'Status: Posted' then
            Error('caller %1', Row.GetFilters());
    end;

    [Test]
    procedure Integration_NoFilter_KeepsMain()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Publisher.Raise(Row);
        Expect('sub f={} n=3;');
    end;

    [Test]
    procedure Integration_Group2Filter_Served()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.FilterGroup(2);
        Row.SetRange(Status, Row.Status::Posted);
        Row.FilterGroup(0);
        Publisher.Raise(Row);
        Expect('sub f={} n=3;');
    end;

    [Test]
    procedure Integration_CallerInGroup2_Refused()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        Row.FilterGroup(2);
        Publisher.Raise(Row);
        Expect('');
    end;

    [Test]
    procedure Integration_SecondaryKey_NoFilter_Served()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetCurrentKey(Name);
        Publisher.Raise(Row);
        Expect('sub f={} n=3;');
    end;

    [Test]
    procedure Integration_Marks_Served()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.Get(2);
        Row.Mark(true);
        Publisher.Raise(Row);
        Expect('sub f={} n=3;');
    end;

    [Test]
    procedure Business_Group0Filter_Refused()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseBusiness(Row);
        Expect('');
    end;

    [Test]
    procedure Business_Group0Filter_FieldRead_Runs()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        Row.Name := 'fields only';
        Publisher.RaiseBusiness(Row);
        Expect('name=fields only;');
    end;

    [Test]
    procedure Business_NoFilter_KeepsMain()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Publisher.RaiseBusiness(Row);
        Expect('business f={} n=3;');
    end;

    [Test]
    procedure Internal_Group0Filter_Refused()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseInternal(Row);
        Expect('');
    end;

    [Test]
    procedure Isolated_Group0Filter_Refused()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseIsolated(Row);
        Expect('');
    end;

    [Test]
    procedure GlobalVarAccess_Group0Filter_Refused()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseGlobal(Row);
        Expect('');
    end;

    [Test]
    procedure IncludeSender_Group0Filter_Refused()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseSender(Row);
        Expect('');
    end;

    [Test]
    procedure VarPublisherParameter_Group0Filter_KeepsMain()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseVar(Row);
        Expect('var f={Status: Posted} n=1;');
    end;

    [Test]
    procedure VarTablePublisher_FlowFilter_KeepsMain()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetFilter("Location Filter", 'BLUE');
        Row.SetRange(Status, Row.Status::Posted);
        Row.RaiseOwnVar(Row);
        Expect('tablevar f=BLUE copied=BLUE n=1;');
    end;

    [Test]
    procedure CommitBehaviorPublisher_Group0Filter_Refused()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseCommitBehavior(Row);
        Expect('');
    end;

    [Test]
    procedure SingleInstancePublisher_Group0Filter_Refused()
    var
        Row: Record "BS Row";
        SinglePublisher: Codeunit "BS Single Publisher";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        SinglePublisher.Raise(Row);
        Expect('');
    end;

    [Test]
    procedure ManualSubscriber_Group0Filter_Refused()
    var
        Row: Record "BS Row";
        Manual: Codeunit "BS Manual Subscriber";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        BindSubscription(Manual);
        Publisher.RaiseManual(Row);
        Expect('');
    end;

    [Test]
    procedure SingleInstanceSubscriber_Group0Filter_Refused()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseSingle(Row);
        Expect('');
    end;

    [Test]
    procedure TablePublisher_Group0Filter_Refused()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        Row.RaiseOwn(Row);
        Expect('');
    end;

    [Test]
    procedure TableEvent_Group0Filter_KeepsMain()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.SetRange(Status, Row.Status::Posted);
        Row.FindFirst();
        Row.Modify();
        Expect('modify f={Status: Posted} n=1;');
    end;

    [Test]
    procedure TableEvent_NoFilter_KeepsMain()
    var
        Row: Record "BS Row";
    begin
        Seed(Row);
        Row.Get(2);
        Row.Modify();
        Expect('modify f={} n=3;');
    end;

    [Test]
    procedure TemporaryVarPublisher_KeepsMain()
    var
        Temp: Record "BS Row" temporary;
    begin
        Temp.Id := 9;
        Temp.Insert();
        Temp.SetRange(Id, 9);
        Publisher.RaiseVar(Temp);
        Expect('var f={Id: 9} n=0;');
    end;

    [Test]
    procedure Temporary_Group0Filter_Refused()
    var
        Temp: Record "BS Row" temporary;
    begin
        Temp.Id := 9;
        Temp.Insert();
        Temp.SetRange(Id, 9);
        Publisher.Raise(Temp);
        Expect('');
    end;
}
"##;

#[test]
fn issue_8295_subscriber_by_value_record_gets_no_filters_in_the_measured_shape_only() {
    let o = run(SUBSCRIBER, "BS Test");
    let want = [
        // The caller's record inserted the rows itself: not a fact of the view.
        ("Integration_Group0Filter_AfterOwnInserts_Served", PASS, false),
        // The copy holds the view of a fresh record already: nothing to drop, as on main.
        ("Integration_NoFilter_KeepsMain", PASS, false),
        // Filter group 2, a secondary key and marks are measured; the caller standing in group 2 is not.
        ("Integration_Group2Filter_Served", PASS, false),
        ("Integration_CallerInGroup2_Refused", VIEW_REFUSED, false),
        ("Integration_SecondaryKey_NoFilter_Served", PASS, false),
        ("Integration_Marks_Served", PASS, false),
        // Publisher kinds and attributes the probe did not measure.
        ("Business_Group0Filter_Refused", VIEW_REFUSED, false),
        ("Business_Group0Filter_FieldRead_Runs", PASS, false),
        ("Business_NoFilter_KeepsMain", PASS, false),
        ("Internal_Group0Filter_Refused", VIEW_REFUSED, false),
        ("Isolated_Group0Filter_Refused", VIEW_REFUSED, false),
        ("GlobalVarAccess_Group0Filter_Refused", VIEW_REFUSED, false),
        ("IncludeSender_Group0Filter_Refused", VIEW_REFUSED, false),
        // Publisher facts the probe did not measure: a SingleInstance publisher codeunit, a CommitBehavior attribute.
        ("CommitBehaviorPublisher_Group0Filter_Refused", VIEW_REFUSED, false),
        ("SingleInstancePublisher_Group0Filter_Refused", VIEW_REFUSED, false),
        // A by-value parameter of a table's own event.
        ("TablePublisher_Group0Filter_Refused", VIEW_REFUSED, false),
        // The publisher's parameter is `var`, or the platform raises the event (Rec of OnAfterModifyEvent is `var`): the
        // probe measured only a by-value publisher parameter, so the subscriber's copy keeps main's view.
        ("VarPublisherParameter_Group0Filter_KeepsMain", PASS, false),
        ("VarTablePublisher_FlowFilter_KeepsMain", PASS, false),
        ("TableEvent_Group0Filter_KeepsMain", PASS, false),
        ("TableEvent_NoFilter_KeepsMain", PASS, false),
        // Subscriber instances the probe did not measure.
        ("ManualSubscriber_Group0Filter_Refused", VIEW_REFUSED, false),
        ("SingleInstanceSubscriber_Group0Filter_Refused", VIEW_REFUSED, false),
        // A temporary record: not measured for a subscriber. Through a `var` publisher parameter it keeps main's view.
        ("Temporary_Group0Filter_Refused", VIEW_REFUSED, false),
        ("TemporaryVarPublisher_KeepsMain", PASS, false),
    ];
    check(&o, &want);
}

/// The cell record/filters/ByValueRecordView.al:286-308, :964-978 and its neighbors, one fact flipped in each (review
/// round 2 of the corpus bump to 8fcde9a6). The neighbors the event cells measure run; the others refuse a read of the view.
const CELL: &str = r##"
table 50180 "BC Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Status; Option) { OptionMembers = Open,Posted; }
        field(4; "Loc Filter"; Code[10]) { FieldClass = FlowFilter; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50181 "BC Log"
{
    SingleInstance = true;
    var
        Log: Text;
        ReadMode: Text;

    procedure Add(Line: Text)
    begin
        Log += Line + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Log;
        Log := '';
        exit(Result);
    end;

    procedure SetMode(Value: Text)
    begin
        ReadMode := Value;
    end;

    procedure Mode(): Text
    begin
        exit(ReadMode);
    end;
}

codeunit 50182 "BC Publisher"
{
    var
        Held: Record "BC Row";

    procedure Raise(var R: Record "BC Row")
    begin
        OnThing(R);
    end;

    procedure RaiseTwo(var R: Record "BC Row")
    begin
        OnTwo(R, 7);
    end;

    procedure RaiseMulti(var R: Record "BC Row")
    begin
        OnMulti(R);
    end;

    procedure RaiseSkip(var R: Record "BC Row")
    begin
        OnSkip(R);
    end;

    procedure RaiseTestSub(var R: Record "BC Row")
    begin
        OnTestSub(R);
    end;

    procedure RaiseRead(var R: Record "BC Row")
    begin
        OnRead(R);
    end;

    // A raising procedure with an attribute is no fact of the event cells: the older one-parameter cell stays for it.
    [NonDebuggable]
    procedure RaiseReadAttributed(var R: Record "BC Row")
    begin
        OnRead(R);
    end;

    procedure RaiseFromGlobal()
    begin
        Held.SetRange(Status, Held.Status::Posted);
        OnArg(Held);
    end;

    procedure RaiseFromLocal()
    var
        Own: Record "BC Row";
    begin
        Own.SetRange(Status, Own.Status::Posted);
        OnArg(Own);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnThing(R: Record "BC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTwo(R: Record "BC Row"; N: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnMulti(R: Record "BC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSkip(R: Record "BC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTestSub(R: Record "BC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRead(R: Record "BC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnArg(R: Record "BC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnPublic(R: Record "BC Row")
    begin
    end;
}

codeunit 50183 "BC Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BC Publisher", 'OnThing', '', false, false)]
    local procedure HandleThing(R: Record "BC Row")
    var
        Log: Codeunit "BC Log";
    begin
        Log.Add('sub f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BC Publisher", 'OnTwo', '', false, false)]
    local procedure HandleTwo(R: Record "BC Row"; N: Integer)
    var
        Log: Codeunit "BC Log";
    begin
        Log.Add('sub f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BC Publisher", 'OnMulti', '', false, false)]
    local procedure HandleMultiA(R: Record "BC Row")
    var
        Log: Codeunit "BC Log";
    begin
        Log.Add('a f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BC Publisher", 'OnMulti', '', false, false)]
    local procedure HandleMultiB(R: Record "BC Row")
    var
        Log: Codeunit "BC Log";
    begin
        Log.Add('b f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BC Publisher", 'OnSkip', '', true, true)]
    local procedure HandleSkip(R: Record "BC Row")
    var
        Log: Codeunit "BC Log";
    begin
        Log.Add('sub f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BC Publisher", 'OnPublic', '', false, false)]
    local procedure HandlePublic(R: Record "BC Row")
    var
        Log: Codeunit "BC Log";
    begin
        Log.Add('sub f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BC Publisher", 'OnArg', '', false, false)]
    local procedure HandleArg(R: Record "BC Row")
    var
        Log: Codeunit "BC Log";
    begin
        Log.Add('sub f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BC Publisher", 'OnRead', '', false, false)]
    local procedure HandleRead(R: Record "BC Row")
    var
        Other: Record "BC Row";
        Log: Codeunit "BC Log";
    begin
        case Log.Mode() of
            'view':
                Log.Add('view=' + R.GetView(false));
            'find':
                Log.Add('find=' + Format(R.FindFirst()));
            'getfilter':
                Log.Add('status=' + R.GetFilter(Status));
            'getfilters':
                Log.Add('filters=' + R.GetFilters());
            'copyfilters':
                begin
                    Other.CopyFilters(R);
                    Log.Add('copied=' + Other.GetFilters());
                end;
            'field':
                Log.Add('id=' + Format(R.Id));
        end;
    end;
}

codeunit 50184 "BC Test"
{
    Subtype = Test;

    var
        Publisher: Codeunit "BC Publisher";
        Log: Codeunit "BC Log";

    local procedure Seed()
    var
        Row: Record "BC Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Status := Row.Status::Open;
        Row.Insert();
        Row.Id := 2;
        Row.Status := Row.Status::Posted;
        Row.Insert();
        Row.Id := 3;
        Row.Status := Row.Status::Posted;
        Row.Insert();
        Log.Take();
    end;

    local procedure Expect(Want: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BC Publisher", 'OnTestSub', '', false, false)]
    local procedure HandleInTest(R: Record "BC Row")
    begin
        Log.Add('sub f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    [Test]
    procedure Cell()
    var
        Row: Record "BC Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.Raise(Row);
        Expect('sub f={} n=3;');
        if Row.GetFilters() <> 'Status: Posted' then
            Error('caller %1', Row.GetFilters());
    end;

    [Test]
    procedure TwoPublisherParameters()
    var
        Row: Record "BC Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseTwo(Row);
        Expect('sub f={} n=3;');
    end;

    [Test]
    procedure PublicPublisherFromTest()
    var
        Row: Record "BC Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.OnPublic(Row);
        Expect('');
    end;

    [Test]
    procedure TwoSubscribers()
    var
        Row: Record "BC Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseMulti(Row);
        Expect('a f={} n=3;b f={} n=3;');
    end;

    [Test]
    procedure SubscriberInTestCodeunit()
    var
        Row: Record "BC Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseTestSub(Row);
        Expect('');
    end;

    [Test]
    procedure SkipFlagsSet()
    var
        Row: Record "BC Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseSkip(Row);
        Expect('');
    end;

    [Test]
    procedure RecordReadARow()
    var
        Row: Record "BC Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.FindFirst();
        Publisher.Raise(Row);
        Expect('sub f={} n=3;');
    end;

    [Test]
    procedure RecordFieldWritten()
    var
        Row: Record "BC Row";
    begin
        Seed();
        Row.Name := 'x';
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.Raise(Row);
        Expect('sub f={} n=3;');
    end;

    [Test]
    procedure TwoFilters()
    var
        Row: Record "BC Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Id, 2, 3);
        Publisher.Raise(Row);
        Expect('sub f={} n=3;');
    end;

    [Test]
    procedure FlowFilterFilter()
    var
        Row: Record "BC Row";
    begin
        Seed();
        Row.SetRange("Loc Filter", 'A');
        Publisher.Raise(Row);
        Expect('');
    end;

    [Test]
    procedure ArgumentIsPublisherGlobal()
    begin
        Seed();
        Publisher.RaiseFromGlobal();
        Expect('');
    end;

    [Test]
    procedure ArgumentIsPublisherLocal()
    begin
        Seed();
        Publisher.RaiseFromLocal();
        Expect('sub f={} n=3;');
    end;

    local procedure RaiseRead(What: Text; Want: Text)
    var
        Row: Record "BC Row";
    begin
        Seed();
        Log.SetMode(What);
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseRead(Row);
        Expect(Want);
    end;

    [Test]
    procedure AttributedRaiserFieldRead()
    begin
        RaiseAttributed('field', 'id=0;');
    end;

    [Test]
    procedure AttributedRaiserGetView()
    begin
        RaiseAttributed('view', '');
    end;

    [Test]
    procedure AttributedRaiserGetFilters()
    begin
        RaiseAttributed('getfilters', 'filters=;');
    end;

    local procedure RaiseAttributed(What: Text; Want: Text)
    var
        Row: Record "BC Row";
    begin
        Seed();
        Log.SetMode(What);
        Row.SetRange(Status, Row.Status::Posted);
        Publisher.RaiseReadAttributed(Row);
        Expect(Want);
    end;

    [Test]
    procedure SubscriberFieldRead()
    begin
        RaiseRead('field', 'id=0;');
    end;

    [Test]
    procedure SubscriberGetView()
    begin
        RaiseRead('view', 'view=VERSION(1) SORTING(Field1);');
    end;

    [Test]
    procedure SubscriberFindFirst()
    begin
        RaiseRead('find', 'find=Yes;');
    end;

    [Test]
    procedure SubscriberGetFilter()
    begin
        RaiseRead('getfilter', 'status=;');
    end;

    [Test]
    procedure SubscriberCopyFilters()
    begin
        RaiseRead('copyfilters', 'copied=;');
    end;
}
"##;

#[test]
fn the_subscriber_cell_runs_and_each_neighbor_of_one_flipped_fact_refuses() {
    let o = run(CELL, "BC Test");
    let want = [
        // corpus:"BVV By Value View Tests"/ByValue_EventSubscriberParameter: `sub f={} n=3`, the caller keeps its filter.
        ("Cell", PASS, false),
        // The publisher with two parameters and two subscribers (measured); public and raised from the test, a subscriber in
        // a test codeunit, the skip flags set (not measured).
        ("TwoPublisherParameters", PASS, false),
        ("PublicPublisherFromTest", VIEW_REFUSED, false),
        ("TwoSubscribers", PASS, false),
        ("SubscriberInTestCodeunit", VIEW_REFUSED, false),
        ("SkipFlagsSet", VIEW_REFUSED, false),
        // The caller's record read a row or had a field written, two filters (measured); a filter on a FlowFilter field (not).
        ("RecordReadARow", PASS, false),
        ("RecordFieldWritten", PASS, false),
        ("TwoFilters", PASS, false),
        ("FlowFilterFilter", VIEW_REFUSED, false),
        // The argument of the raise is a global of the publisher codeunit (not measured) or a local of the raising procedure.
        ("ArgumentIsPublisherGlobal", VIEW_REFUSED, false),
        ("ArgumentIsPublisherLocal", PASS, false),
        // In the cell, a field read and every read of the view run.
        ("AttributedRaiserFieldRead", PASS, false),
        // Outside the two reads that cell pins, the copy is served under `by-value-subscriber-view`.
        ("AttributedRaiserGetFilters", PASS, false),
        ("AttributedRaiserGetView", PASS, true),
        ("SubscriberFieldRead", PASS, false),
        ("SubscriberGetView", PASS, false),
        ("SubscriberFindFirst", PASS, false),
        ("SubscriberGetFilter", PASS, false),
        ("SubscriberCopyFilters", PASS, false),
    ];
    check(&o, &want);
}
