// Neighbors of the cells of XRecTableProcRoutes.al the runner now serves (al-runner issue 9498): each test changes one fact of
// a served cell. A record is logged as Mode ordinal/Series/Note; the row is stored as 0/OLD/ and the variable holds 0/NEW/.

table 97172 "XRN Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Mode; Option)
        {
            OptionMembers = Purchase,Production;

            trigger OnValidate()
            var
                Cfg: Codeunit "XRN Cfg";
                Helper: Codeunit "XRN Helper";
                PublicOther: Codeunit "XRN Public Other";
                Number: Record Integer;
            begin
                if (Cfg.Get() = '') or Cfg.Guarded() then
                    exit;
                Cfg.Add('T x=' + Cfg.Fmt(xRec));
                if Cfg.GetAssign() = 'direct' then
                    Series := 'TRG';
                case Cfg.Get() of
                    'event1':
                        OnModeEvent1(Rec);
                    'event2':
                        begin
                            Number.Number := 1;
                            OnModeEvent2(Rec, Number);
                        end;
                    'event3':
                        OnModeEvent3(Rec);
                    'event4':
                        begin
                            Number.Number := 1;
                            OnModeEvent4(Rec, Number);
                        end;
                    'event5':
                        begin
                            Number.Number := 1;
                            OnModeEvent5(Rec, Number);
                        end;
                    'event5twice':
                        begin
                            Number.Number := 1;
                            OnModeEvent5(Rec, Number);
                            OnModeEvent5(Rec, Number);
                        end;
                    'event6then7':
                        begin
                            OnModeEvent6(Rec);
                            Number.Number := 1;
                            OnModeEvent7(Rec, Number);
                        end;
                    'event6then8':
                        begin
                            OnModeEvent6(Rec);
                            Number.Number := 1;
                            OnModeEvent8(Rec, Number);
                        end;
                    'direct9':
                        begin
                            PublicOther.OnModeEvent9(Rec);
                            Number.Number := 1;
                            OnModeEvent9(Rec, Number);
                        end;
                    else
                        Helper.Run(Rec, Cfg.Get());
                end;
            end;
        }
        field(3; Series; Code[20]) { }
        field(4; Note; Code[20])
        {
            trigger OnValidate()
            var
                Cfg: Codeunit "XRN Cfg";
            begin
                if Cfg.Get() = '' then
                    exit;
                Cfg.Add('N x=' + Cfg.Fmt(xRec));
                case Cfg.GetInner() of
                    'modify':
                        Modify();
                    'init':
                        Init();
                    'init-nest':
                        begin
                            Init();
                            Validate(Extra, 'E');
                        end;
                    'nest-init':
                        begin
                            Validate(Extra, 'E');
                            Init();
                        end;
                end;
            end;
        }
        field(5; Extra; Code[20]) { }
        field(6; Planned; Code[20])
        {
            trigger OnValidate()
            var
                Cfg: Codeunit "XRN Cfg";
            begin
                if Cfg.Get() = '' then
                    exit;
                Cfg.Add('J x=' + Cfg.Fmt(xRec));
                case Cfg.GetOuter() of
                    'init':
                        Init();
                    'modify':
                        Modify();
                end;
                Series := 'MID';
                CopyFromItem();
            end;
        }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }

    local procedure CopyFromItem()
    begin
        UpdateMode();
    end;

    local procedure UpdateMode()
    begin
        Validate(Mode, Mode::Production);
    end;

    procedure TableProcRead(Tag: Text)
    var
        Cfg: Codeunit "XRN Cfg";
    begin
        Cfg.Add(Tag + ' x=' + Cfg.Fmt(xRec));
    end;

    [IntegrationEvent(false, false)]
    local procedure OnModeEvent1(var Line: Record "XRN Line")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnModeEvent2(var Line: Record "XRN Line"; var Number: Record Integer)
    begin
    end;

    // One parameter, two subscribers.
    [IntegrationEvent(false, false)]
    local procedure OnModeEvent3(var Line: Record "XRN Line")
    begin
    end;

    // Two parameters, two subscribers that both declare them.
    [IntegrationEvent(false, false)]
    local procedure OnModeEvent4(var Line: Record "XRN Line"; var Number: Record Integer)
    begin
    end;

    // Two parameters, the reading subscriber first, the other declaring only the record.
    [IntegrationEvent(false, false)]
    local procedure OnModeEvent5(var Line: Record "XRN Line"; var Number: Record Integer)
    begin
    end;

    // Review round 3: raised before OnModeEvent7 or OnModeEvent8; XRN Stacked Other and XRN Sibling Other subscribe.
    [IntegrationEvent(false, false)]
    local procedure OnModeEvent6(var Line: Record "XRN Line")
    begin
    end;

    // As OnModeEvent5; the other subscriber's routine also subscribes to OnModeEvent6 (XRN Stacked Other).
    [IntegrationEvent(false, false)]
    local procedure OnModeEvent7(var Line: Record "XRN Line"; var Number: Record Integer)
    begin
    end;

    // As OnModeEvent5; a sibling routine of the other subscriber calls it (XRN Sibling Other).
    [IntegrationEvent(false, false)]
    local procedure OnModeEvent8(var Line: Record "XRN Line"; var Number: Record Integer)
    begin
    end;

    // As OnModeEvent5; the other subscriber is not local and the trigger calls it (XRN Public Other).
    [IntegrationEvent(false, false)]
    local procedure OnModeEvent9(var Line: Record "XRN Line"; var Number: Record Integer)
    begin
    end;
}

codeunit 97178 "XRN Cfg"
{
    SingleInstance = true;

    var
        CfgMode: Text;
        AssignMode: Text;
        InnerMode: Text;
        OuterMode: Text;
        OtherMode: Text;
        CallerMode: Text;
        Guard: Boolean;
        Log: Text;

    procedure Reset()
    begin
        CfgMode := '';
        AssignMode := '';
        InnerMode := '';
        OuterMode := '';
        OtherMode := '';
        CallerMode := '';
        Guard := false;
        Log := '';
    end;

    procedure Set(NewMode: Text; NewAssign: Text)
    begin
        CfgMode := NewMode;
        AssignMode := NewAssign;
    end;

    procedure Get(): Text
    begin
        exit(CfgMode);
    end;

    procedure GetAssign(): Text
    begin
        exit(AssignMode);
    end;

    procedure SetInner(NewInner: Text)
    begin
        InnerMode := NewInner;
    end;

    procedure GetInner(): Text
    begin
        exit(InnerMode);
    end;

    procedure SetOuter(NewOuter: Text)
    begin
        OuterMode := NewOuter;
    end;

    procedure GetOuter(): Text
    begin
        exit(OuterMode);
    end;

    procedure SetOther(NewOther: Text)
    begin
        OtherMode := NewOther;
    end;

    procedure GetOther(): Text
    begin
        exit(OtherMode);
    end;

    procedure SetCaller(NewCaller: Text)
    begin
        CallerMode := NewCaller;
    end;

    procedure GetCaller(): Text
    begin
        exit(CallerMode);
    end;

    procedure SetGuard(NewGuard: Boolean)
    begin
        Guard := NewGuard;
    end;

    procedure Guarded(): Boolean
    begin
        exit(Guard);
    end;

    procedure Add(Value: Text)
    begin
        Log += Value + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Log;
        Log := '';
        exit(Result);
    end;

    procedure Fmt(Line: Record "XRN Line"): Text
    begin
        exit(Format(Line.Mode, 0, 2) + '/' + Line.Series + '/' + Line.Note);
    end;
}

codeunit 97173 "XRN Helper"
{
    procedure Run(var Line: Record "XRN Line"; What: Text)
    var
        Cfg: Codeunit "XRN Cfg";
    begin
        case What of
            'cu-validate':
                Line.Validate(Note, 'V');
            'cu-novalue':
                Line.Validate(Note);
            'cu-same':
                begin
                    Cfg.SetGuard(true);
                    Line.Validate(Mode, Line.Mode::Purchase);
                    Cfg.SetGuard(false);
                end;
            'cu-twice':
                begin
                    Line.Validate(Note, 'V');
                    Line.Validate(Note, 'W');
                end;
            'cu-deeper':
                ValidateNote(Line);
            'cu-modify':
                Line.Modify();
            'cu-validate-modify':
                begin
                    Line.Validate(Note, 'V');
                    Line.Modify();
                end;
        end;
        Line.TableProcRead('C');
    end;

    local procedure ValidateNote(var Line: Record "XRN Line")
    begin
        Line.Validate(Note, 'V');
    end;

    procedure ValidateMode(var Line: Record "XRN Line")
    begin
        Line.Validate(Mode, Line.Mode::Production);
    end;

    procedure RequestLine(var Line: Record "XRN Line")
    begin
        OnLineRequested(Line);
    end;

    procedure RequestLine2(var Line: Record "XRN Line")
    begin
        OnLineRequested2(Line);
    end;

    procedure RequestLineByValue(Line: Record "XRN Line")
    begin
        OnLineRequestedByValue(Line);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnLineRequested(var Line: Record "XRN Line")
    begin
    end;

    // Two subscribers.
    [IntegrationEvent(false, false)]
    local procedure OnLineRequested2(var Line: Record "XRN Line")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnLineRequestedByValue(Line: Record "XRN Line")
    begin
    end;
}

codeunit 97179 "XRN Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent1', '', false, false)]
    local procedure OnModeEvent1(var Line: Record "XRN Line")
    begin
        Line.TableProcRead('P');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent2', '', false, false)]
    local procedure OnModeEvent2(var Line: Record "XRN Line"; var Number: Record Integer)
    begin
        Line.TableProcRead('P2');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"XRN Helper", 'OnLineRequested', '', false, false)]
    local procedure OnLineRequested(var Line: Record "XRN Line")
    var
        Cfg: Codeunit "XRN Cfg";
    begin
        if Cfg.GetCaller() = 'planned' then
            Line.Validate(Planned, 'P1')
        else
            Line.Validate(Mode, Line.Mode::Production);
    end;

    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent3', '', false, false)]
    local procedure OnModeEvent3(var Line: Record "XRN Line")
    begin
        Line.TableProcRead('P3');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent4', '', false, false)]
    local procedure OnModeEvent4(var Line: Record "XRN Line"; var Number: Record Integer)
    begin
        Line.TableProcRead('P4');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent5', '', false, false)]
    local procedure OnModeEvent5(var Line: Record "XRN Line"; var Number: Record Integer)
    begin
        Line.TableProcRead('P5');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent7', '', false, false)]
    local procedure OnModeEvent7(var Line: Record "XRN Line"; var Number: Record Integer)
    begin
        Line.TableProcRead('P7');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent8', '', false, false)]
    local procedure OnModeEvent8(var Line: Record "XRN Line"; var Number: Record Integer)
    begin
        Line.TableProcRead('P8');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent9', '', false, false)]
    local procedure OnModeEvent9(var Line: Record "XRN Line"; var Number: Record Integer)
    begin
        Line.TableProcRead('P9');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"XRN Helper", 'OnLineRequested2', '', false, false)]
    local procedure OnLineRequested2(var Line: Record "XRN Line")
    begin
        Line.Validate(Planned, 'P1');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"XRN Helper", 'OnLineRequestedByValue', '', false, false)]
    local procedure OnLineRequestedByValue(Line: Record "XRN Line")
    begin
        Line.Validate(Planned, 'P1');
    end;
}

// The second subscriber of OnModeEvent3, OnModeEvent4 and OnLineRequested2; it receives each after XRN Subscriber.
codeunit 97180 "XRN Late Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent3', '', false, false)]
    local procedure OnModeEvent3(var Line: Record "XRN Line")
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent4', '', false, false)]
    local procedure OnModeEvent4(var Line: Record "XRN Line"; var Number: Record Integer)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"XRN Helper", 'OnLineRequested2', '', false, false)]
    local procedure OnLineRequested2(var Line: Record "XRN Line")
    begin
        Line.Validate(Planned, 'P2');
    end;
}

// The second subscriber of OnModeEvent5, in a codeunit of its own as XRR Other Subscriber; it receives it after XRN Subscriber.
codeunit 97181 "XRN Event5 Other"
{
    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent5', '', false, false)]
    local procedure OnModeEvent5(var Line: Record "XRN Line")
    var
        Cfg: Codeunit "XRN Cfg";
    begin
        if Cfg.GetOther() = 'assign' then
            Line.Note := 'OTH';
    end;
}

// Review round 3, route 1: the other subscriber's routine carries a second EventSubscriber attribute, on OnModeEvent6.
codeunit 97182 "XRN Stacked Other"
{
    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent6', '', false, false)]
    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent7', '', false, false)]
    local procedure OnModeEvent7(var Line: Record "XRN Line")
    var
        Cfg: Codeunit "XRN Cfg";
    begin
        if Cfg.GetOther() = 'stacked' then
            Line.Note := 'OTH';
    end;
}

// Review round 3, route 2: a sibling subscriber of OnModeEvent6 calls the other subscriber's routine directly.
codeunit 97183 "XRN Sibling Other"
{
    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent6', '', false, false)]
    local procedure OnModeEvent6(var Line: Record "XRN Line")
    var
        Cfg: Codeunit "XRN Cfg";
    begin
        if Cfg.GetOther() = 'sibling' then
            OnModeEvent8(Line);
    end;

    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent8', '', false, false)]
    local procedure OnModeEvent8(var Line: Record "XRN Line")
    var
        Cfg: Codeunit "XRN Cfg";
    begin
        if Cfg.GetOther() = 'sibling' then
            Line.Note := 'OTH';
    end;
}

// Review round 3, route 3: the other subscriber's routine is not local; the Mode trigger calls it directly.
codeunit 97184 "XRN Public Other"
{
    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent9', '', false, false)]
    procedure OnModeEvent9(var Line: Record "XRN Line")
    var
        Cfg: Codeunit "XRN Cfg";
    begin
        if Cfg.GetOther() = 'public' then
            Line.Note := 'OTH';
    end;
}

codeunit 97174 "XRN Other Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"XRN Line", 'OnModeEvent2', '', false, false)]
    local procedure OnModeEvent2(var Line: Record "XRN Line")
    var
        Cfg: Codeunit "XRN Cfg";
    begin
        case Cfg.GetOther() of
            'assign':
                Line.Note := 'OTH';
            'modify':
                Line.Modify();
        end;
    end;
}

report 97176 "XRN Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(LineItem; "XRN Line")
        {
            trigger OnAfterGetRecord()
            var
                Cfg: Codeunit "XRN Cfg";
            begin
                LineItem.Series := 'NEW';
                case Cfg.GetCaller() of
                    'direct-planned':
                        LineItem.Validate(Planned, 'P1');
                    'proc-mode':
                        ValidateMode(LineItem);
                    'by-value':
                        ValidatePlannedByValue(LineItem);
                    'other-record':
                        begin
                            OtherLine := LineItem;
                            ValidatePlannedOf(OtherLine);
                        end;
                    else
                        ValidatePlanned(LineItem);
                end;
            end;
        }
    }

    var
        OtherLine: Record "XRN Line";

    local procedure ValidatePlannedByValue(Line: Record "XRN Line")
    begin
        Line.Validate(Planned, 'P1');
    end;

    local procedure ValidatePlannedOf(var Line: Record "XRN Line")
    begin
        Line.Validate(Planned, 'P1');
    end;

    local procedure ValidatePlanned(var Line: Record "XRN Line")
    begin
        Line.Validate(Planned, 'P1');
    end;

    local procedure ValidateMode(var Line: Record "XRN Line")
    begin
        Line.Validate(Mode, Line.Mode::Production);
    end;
}

codeunit 97175 "XRN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cfg: Codeunit "XRN Cfg";

    local procedure Initialize(var Line: Record "XRN Line")
    begin
        Cfg.Reset();
        Line.DeleteAll();
        Line.Init();
        Line."Line No." := 1;
        Line.Series := 'OLD';
        Line.Insert(false);
        Line.Series := 'NEW';
    end;

    local procedure ValidateMode(var Line: Record "XRN Line"; CfgMode: Text; Assign: Text)
    begin
        Cfg.Set(CfgMode, Assign);
        Line.Validate(Mode, Line.Mode::Production);
    end;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Cfg.Take();
        Cfg.Reset();
        if Actual <> Expected then
            Error('log %1, expected %2', Actual, Expected);
    end;

    // The codeunit's Validate without a value (the cells hand one).
    [Test]
    procedure Cu_ValidateWithoutValue()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        ValidateMode(Line, 'cu-novalue', '');
        Check('T x=0/NEW/;N x=1/NEW/;C x=0/NEW/;');
    end;

    // The codeunit validates the outer field again.
    [Test]
    procedure Cu_ValidateSameField()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        ValidateMode(Line, 'cu-same', '');
        Check('T x=0/NEW/;C x=0/NEW/;');
    end;

    // Two Validates by the codeunit.
    [Test]
    procedure Cu_ValidateTwice()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        ValidateMode(Line, 'cu-twice', '');
        Check('T x=0/NEW/;N x=1/NEW/;N x=1/NEW/V;C x=0/NEW/;');
    end;

    // The Validate called one procedure deeper in the codeunit.
    [Test]
    procedure Cu_ValidateFromOwnProcedure()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        ValidateMode(Line, 'cu-deeper', '');
        Check('T x=0/NEW/;N x=1/NEW/;C x=0/NEW/;');
    end;

    // A Modify instead of the Validate.
    [Test]
    procedure Cu_ModifyThenTableProc()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        ValidateMode(Line, 'cu-modify', '');
        Check('T x=0/NEW/;C x=0/NEW/;');
    end;

    // A Modify after the Validate.
    [Test]
    procedure Cu_ValidateThenModify()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        ValidateMode(Line, 'cu-validate-modify', '');
        Check('T x=0/NEW/;N x=1/NEW/;C x=0/NEW/;');
    end;

    // The inner trigger runs a Modify on its Rec.
    [Test]
    procedure Cu_InnerTriggerModifies()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.SetInner('modify');
        ValidateMode(Line, 'cu-validate', '');
        Check('T x=0/NEW/;N x=1/NEW/;C x=0/NEW/;');
    end;

    // The inner trigger runs Init without the nested Validate.
    [Test]
    procedure Cu_InnerTriggerInitOnly()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.SetInner('init');
        ValidateMode(Line, 'cu-validate', 'direct');
        Check('T x=0/NEW/;N x=1/TRG/;C x=0/NEW/;');
    end;

    // The inner trigger nests the Validate before Init.
    [Test]
    procedure Cu_InnerTriggerNestThenInit()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.SetInner('nest-init');
        ValidateMode(Line, 'cu-validate', 'direct');
        Check('T x=0/NEW/;N x=1/TRG/;C x=0/NEW/;');
    end;

    // The inner trigger runs Init, then nests the Validate of a third field: the Heavy cell's sequence.
    [Test]
    procedure Cu_InnerTriggerInitThenNest()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.SetInner('init-nest');
        ValidateMode(Line, 'cu-validate', 'direct');
        Check('T x=0/NEW/;N x=1/TRG/;C x=0/NEW/;');
    end;

    // The plain Validate by the codeunit, the outer Validate called through another codeunit's procedure.
    [Test]
    procedure Cu_ValidatePlain_FromCodeunit()
    var
        Line: Record "XRN Line";
        Helper: Codeunit "XRN Helper";
    begin
        Initialize(Line);
        Cfg.Set('cu-validate', '');
        Helper.ValidateMode(Line);
        Check('T x=0/NEW/;N x=1/NEW/;C x=0/NEW/;');
    end;

    // Two subscribers, the other one assigning a field of the record.
    [Test]
    procedure TwoSubs_OtherAssigns()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.SetOther('assign');
        ValidateMode(Line, 'event2', 'direct');
        Check('T x=0/NEW/;P2 x=0/NEW/;');
    end;

    // Two subscribers, the other one running Modify on the record.
    [Test]
    procedure TwoSubs_OtherModifies()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.SetOther('modify');
        ValidateMode(Line, 'event2', 'direct');
        Check('T x=0/NEW/;P2 x=0/NEW/;');
    end;

    // The nest after Init, two subscribers, the nested trigger assigning: the Planned No. cell's sequence.
    [Test]
    procedure Nested_InitThenAssign_TwoSubs()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.Set('event2', 'direct');
        Cfg.SetOuter('init');
        Line.Validate(Planned, 'P1');
        Check('J x=0/NEW/;T x=0/NEW/;P2 x=0/NEW/;');
    end;

    // The nest without Init.
    [Test]
    procedure Nested_NoInit_TwoSubs()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.Set('event2', 'direct');
        Line.Validate(Planned, 'P1');
        Check('J x=0/NEW/;T x=0/NEW/;P2 x=0/NEW/;');
    end;

    // The nest after a Modify.
    [Test]
    procedure Nested_Modify_TwoSubs()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.Set('event2', 'direct');
        Cfg.SetOuter('modify');
        Line.Validate(Planned, 'P1');
        Check('J x=0/NEW/;T x=0/NEW/;P2 x=0/NEW/;');
    end;

    // The nest after Init with one subscriber.
    [Test]
    procedure Nested_Init_OneSub()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.Set('event1', 'direct');
        Cfg.SetOuter('init');
        Line.Validate(Planned, 'P1');
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;');
    end;

    // The report's OnAfterGetRecord validates itself.
    [Test]
    procedure Report_DirectValidate_Nested()
    var
        Line: Record "XRN Line";
        GetLines: Report "XRN Report";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Cfg.SetCaller('direct-planned');
        // The report run from the test procedure itself, as the cells run it.
        Line.SetRange("Line No.", 1);
        GetLines.SetTableView(Line);
        GetLines.UseRequestPage(false);
        GetLines.Run();
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;');
    end;

    // The report procedure validates the field that raises the event itself (no nest).
    [Test]
    procedure Report_Procedure_NotNested()
    var
        Line: Record "XRN Line";
        GetLines: Report "XRN Report";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Cfg.SetCaller('proc-mode');
        // The report run from the test procedure itself, as the cells run it.
        Line.SetRange("Line No.", 1);
        GetLines.SetTableView(Line);
        GetLines.UseRequestPage(false);
        GetLines.Run();
        Check('T x=0/NEW/;P x=0/NEW/;');
    end;

    // The integration event subscriber validates the field that raises the event itself (no nest).
    [Test]
    procedure EventSub_NotNested()
    var
        Line: Record "XRN Line";
        Helper: Codeunit "XRN Helper";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Helper.RequestLine(Line);
        Check('T x=0/NEW/;P x=0/NEW/;');
    end;

    // The integration event subscriber's nest after Init, two subscribers, the nested trigger assigning.
    [Test]
    procedure EventSub_NestedInitThenAssign_TwoSubs()
    var
        Line: Record "XRN Line";
        Helper: Codeunit "XRN Helper";
    begin
        Initialize(Line);
        Cfg.Set('event2', 'direct');
        Cfg.SetOuter('init');
        Cfg.SetCaller('planned');
        Helper.RequestLine(Line);
        Check('J x=0/NEW/;T x=0/NEW/;P2 x=0/NEW/;');
    end;

    // Review round 1, finding 1: two subscribers on a changed record outside the routes cells' set.
    // Both subscribers declare both parameters.
    [Test]
    procedure TwoSubs_BothFullParams_Changed()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        ValidateMode(Line, 'event4', 'direct');
        Check('T x=0/NEW/;P4 x=0/NEW/;');
    end;

    // A one-parameter event with two subscribers.
    [Test]
    procedure TwoSubs_OneParamEvent_Changed()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        ValidateMode(Line, 'event3', 'direct');
        Check('T x=0/NEW/;P3 x=0/NEW/;');
    end;

    // The other subscriber receives the event first and does nothing.
    [Test]
    procedure TwoSubs_OtherFirstIdle()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        ValidateMode(Line, 'event2', 'direct');
        Check('T x=0/NEW/;P2 x=0/NEW/;');
    end;

    // The routes cells' set on another table: the reading subscriber first, the other declaring only the record; the other
    // assigns after the read.
    [Test]
    procedure TwoSubs_ReaderFirst_OtherAssignsAfter()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.SetOther('assign');
        ValidateMode(Line, 'event5', 'direct');
        Check('T x=0/NEW/;P5 x=0/NEW/;');
    end;

    // The Planned No. cell's sequence on another table with the routes cells' subscriber set.
    [Test]
    procedure Nested_InitThenAssign_TwoSubsReaderFirst()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.Set('event5', 'direct');
        Cfg.SetOuter('init');
        Line.Validate(Planned, 'P1');
        Check('J x=0/NEW/;T x=0/NEW/;P5 x=0/NEW/;');
    end;

    // Review round 2, finding 1: the trigger raises the event twice; the other subscriber assigns in the first raise, the
    // reader reads again in the second.
    [Test]
    procedure TwoSubs_ReaderFirst_RaisedTwice_OtherAssigns()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.SetOther('assign');
        ValidateMode(Line, 'event5twice', 'direct');
        Check('T x=0/NEW/;P5 x=0/NEW/;P5 x=0/NEW/;');
    end;

    // The same inside the Planned No. nest, after Init.
    [Test]
    procedure Nested_TwoSubsReaderFirst_RaisedTwice_OtherAssigns()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.SetOther('assign');
        Cfg.Set('event5twice', 'direct');
        Cfg.SetOuter('init');
        Line.Validate(Planned, 'P1');
        Check('J x=0/NEW/;T x=0/NEW/;P5 x=0/NEW/;P5 x=0/NEW/;');
    end;

    // Review round 3, finding 1, route 1: the other subscriber's routine also subscribes to OnModeEvent6, raised first; it
    // assigns there, then OnModeEvent7 is raised once and the reader reads.
    [Test]
    procedure TwoSubs_ReaderFirst_OtherStackedAttribute_Assigns()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.SetOther('stacked');
        ValidateMode(Line, 'event6then7', 'direct');
        Check('T x=0/NEW/;P7 x=0/NEW/;');
    end;

    // Route 2: a sibling subscriber of OnModeEvent6 calls the other subscriber's routine, which assigns; then OnModeEvent8
    // is raised once.
    [Test]
    procedure TwoSubs_ReaderFirst_OtherCalledBySibling_Assigns()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.SetOther('sibling');
        ValidateMode(Line, 'event6then8', 'direct');
        Check('T x=0/NEW/;P8 x=0/NEW/;');
    end;

    // Route 3: the other subscriber's routine is public; the trigger calls it, it assigns, then OnModeEvent9 is raised once.
    [Test]
    procedure TwoSubs_ReaderFirst_OtherPublicCalledDirectly_Assigns()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.SetOther('public');
        ValidateMode(Line, 'direct9', 'direct');
        Check('T x=0/NEW/;P9 x=0/NEW/;');
    end;

    // Review round 1, finding 2: what the outer trigger runs before the nest, from the report and event subscriber callers.
    // The caller cells' sequence on another table: only the nest, from the report procedure.
    [Test]
    procedure Report_BareNest_OneSub()
    var
        Line: Record "XRN Line";
        GetLines: Report "XRN Report";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        // The report run from the test procedure itself, as the cells run it.
        Line.SetRange("Line No.", 1);
        GetLines.SetTableView(Line);
        GetLines.UseRequestPage(false);
        GetLines.Run();
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;');
    end;

    [Test]
    procedure Report_OuterInitThenNest_OneSub()
    var
        Line: Record "XRN Line";
        GetLines: Report "XRN Report";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Cfg.SetOuter('init');
        // The report run from the test procedure itself, as the cells run it.
        Line.SetRange("Line No.", 1);
        GetLines.SetTableView(Line);
        GetLines.UseRequestPage(false);
        GetLines.Run();
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;');
    end;

    [Test]
    procedure Report_OuterModifyThenNest_OneSub()
    var
        Line: Record "XRN Line";
        GetLines: Report "XRN Report";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Cfg.SetOuter('modify');
        // The report run from the test procedure itself, as the cells run it.
        Line.SetRange("Line No.", 1);
        GetLines.SetTableView(Line);
        GetLines.UseRequestPage(false);
        GetLines.Run();
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;');
    end;

    // The caller cells' sequence on another table: only the nest, from the integration event subscriber.
    [Test]
    procedure EventSub_BareNest_OneSub()
    var
        Line: Record "XRN Line";
        Helper: Codeunit "XRN Helper";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Cfg.SetCaller('planned');
        Helper.RequestLine(Line);
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;');
    end;

    [Test]
    procedure EventSub_OuterModifyThenNest_OneSub()
    var
        Line: Record "XRN Line";
        Helper: Codeunit "XRN Helper";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Cfg.SetOuter('modify');
        Cfg.SetCaller('planned');
        Helper.RequestLine(Line);
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;');
    end;

    // Review round 1, finding 3: the facts of the report and event subscriber callers.
    // Two subscribers on the caller's event, both validating the line.
    [Test]
    procedure EventSub_TwoCallerSubscribers_Nested()
    var
        Line: Record "XRN Line";
        Helper: Codeunit "XRN Helper";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Helper.RequestLine2(Line);
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;J x=1/MID/;T x=1/MID/;P x=1/MID/;');
    end;

    // The caller's event and its subscriber take the record by value.
    [Test]
    procedure EventSub_ByValueParam_Nested()
    var
        Line: Record "XRN Line";
        Helper: Codeunit "XRN Helper";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Helper.RequestLineByValue(Line);
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;');
    end;

    // The report procedure takes the record by value.
    [Test]
    procedure Report_ByValueParam_Nested()
    var
        Line: Record "XRN Line";
        GetLines: Report "XRN Report";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Cfg.SetCaller('by-value');
        // The report run from the test procedure itself, as the cells run it.
        Line.SetRange("Line No.", 1);
        GetLines.SetTableView(Line);
        GetLines.UseRequestPage(false);
        GetLines.Run();
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;');
    end;

    // The report procedure validates another record than the dataitem's.
    [Test]
    procedure Report_OtherRecord_Nested()
    var
        Line: Record "XRN Line";
        GetLines: Report "XRN Report";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Cfg.SetCaller('other-record');
        // The report run from the test procedure itself, as the cells run it.
        Line.SetRange("Line No.", 1);
        GetLines.SetTableView(Line);
        GetLines.UseRequestPage(false);
        GetLines.Run();
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;');
    end;

    // The report started by RunModal on the variable.
    [Test]
    procedure Report_RunModal_Nested()
    var
        Line: Record "XRN Line";
        GetLines: Report "XRN Report";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Line.SetRange("Line No.", 1);
        GetLines.SetTableView(Line);
        GetLines.UseRequestPage(false);
        GetLines.RunModal();
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;');
    end;

    // The report started by the static Report.Run with the record.
    [Test]
    procedure Report_StaticRun_Nested()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Line.SetRange("Line No.", 1);
        Report.Run(Report::"XRN Report", false, false, Line);
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;');
    end;
}
