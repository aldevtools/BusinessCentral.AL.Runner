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

    [IntegrationEvent(false, false)]
    local procedure OnLineRequested(var Line: Record "XRN Line")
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
                    else
                        ValidatePlanned(LineItem);
                end;
            end;
        }
    }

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

    local procedure RunReport(var Line: Record "XRN Line")
    var
        GetLines: Report "XRN Report";
    begin
        Line.SetRange("Line No.", 1);
        GetLines.SetTableView(Line);
        GetLines.UseRequestPage(false);
        GetLines.Run();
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
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Cfg.SetCaller('direct-planned');
        RunReport(Line);
        Check('J x=0/NEW/;T x=0/NEW/;P x=0/NEW/;');
    end;

    // The report procedure validates the field that raises the event itself (no nest).
    [Test]
    procedure Report_Procedure_NotNested()
    var
        Line: Record "XRN Line";
    begin
        Initialize(Line);
        Cfg.Set('event1', '');
        Cfg.SetCaller('proc-mode');
        RunReport(Line);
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
}
