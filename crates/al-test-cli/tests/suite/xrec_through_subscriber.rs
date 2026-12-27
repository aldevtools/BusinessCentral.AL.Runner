//! The xRec a table or table extension procedure reads when an event subscriber or a codeunit calls it on the record a field
//! OnValidate hands on as a `var` parameter (al-runner issue 8284). The first test is the reporter's repro, unchanged.

use super::xrec_validate_event::{run, run_on};
use al_builtins::assumptions::Assumption;

/// al-runner issue 8284, the reporter's app and tests as written.
const ISSUE_8284: &str = r##"
table 50120 "Repro Plan Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Mode; Option)
        {
            OptionMembers = Purchase,Production;
            trigger OnValidate()
            begin
                OnValidateModeCaseElse(Rec);
            end;
        }
        field(3; "Series"; Code[20]) { }
        field(4; ViaCodeunit; Boolean)
        {
            trigger OnValidate()
            var
                Helper: Codeunit "Repro Plan Helper";
            begin
                Helper.CallExtProc(Rec);
            end;
        }
        field(5; ViaOwnProc; Boolean)
        {
            trigger OnValidate()
            begin
                HandOffToCodeunit();
            end;
        }
    }
    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }

    local procedure HandOffToCodeunit()
    var
        Helper: Codeunit "Repro Plan Helper";
    begin
        Helper.CallTableProc(Rec);
    end;

    procedure TableProcReadsXRec()
    var
        XLog: Codeunit "Repro XLog";
    begin
        XLog.Add(StrSubstNo('table xRec Mode=%1 Series=%2', xRec.Mode, xRec.Series));
    end;

    [IntegrationEvent(false, false)]
    local procedure OnValidateModeCaseElse(var PlanLine: Record "Repro Plan Line")
    begin
    end;
}

tableextension 50121 "Repro Plan Line Ext" extends "Repro Plan Line"
{
    procedure ExtProcReadsXRec()
    var
        XLog: Codeunit "Repro XLog";
    begin
        XLog.Add(StrSubstNo('ext xRec Mode=%1 Series=%2', xRec.Mode, xRec.Series));
    end;
}

codeunit 50120 "Repro XLog"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Clear()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Joined(): Text
    begin
        exit(Entries);
    end;
}

codeunit 50121 "Repro Plan Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"Repro Plan Line", 'OnValidateModeCaseElse', '', true, false)]
    local procedure OnValidateModeCaseElse(var PlanLine: Record "Repro Plan Line")
    begin
        PlanLine.ExtProcReadsXRec();
        PlanLine.TableProcReadsXRec();
    end;
}

codeunit 50122 "Repro Plan Helper"
{
    procedure CallExtProc(var PlanLine: Record "Repro Plan Line")
    begin
        PlanLine.ExtProcReadsXRec();
    end;

    procedure CallTableProc(var PlanLine: Record "Repro Plan Line")
    begin
        PlanLine.TableProcReadsXRec();
    end;
}

codeunit 50131 "Repro XRec Measured Shape"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OwnProcHandsVarRecToCodeunit()
    var
        PlanLine: Record "Repro Plan Line";
        XLog: Codeunit "Repro XLog";
    begin
        PlanLine.DeleteAll();
        PlanLine.Init();
        PlanLine."Line No." := 1;
        PlanLine.Mode := PlanLine.Mode::Purchase;
        PlanLine.Series := 'OLD';
        PlanLine.Insert();
        PlanLine.Series := 'NEW';
        XLog.Clear();
        PlanLine.Validate(ViaOwnProc, true);
        if XLog.Joined() <> 'table xRec Mode=Purchase Series=NEW;' then
            Error('Logged %1', XLog.Joined());
    end;
}

codeunit 50130 "Repro XRec Through Code Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SubscriberCallsProceduresOnVarRec()
    var
        PlanLine: Record "Repro Plan Line";
        XLog: Codeunit "Repro XLog";
    begin
        Setup(PlanLine);
        XLog.Clear();
        PlanLine.Validate(Mode, PlanLine.Mode::Production);
        if XLog.Joined() <> 'ext xRec Mode=Purchase Series=NEW;table xRec Mode=Purchase Series=NEW;' then
            Error('Logged %1', XLog.Joined());
    end;

    [Test]
    procedure CodeunitCallsExtProcedureOnVarRec()
    var
        PlanLine: Record "Repro Plan Line";
        XLog: Codeunit "Repro XLog";
    begin
        Setup(PlanLine);
        XLog.Clear();
        PlanLine.Validate(ViaCodeunit, true);
        if XLog.Joined() <> 'ext xRec Mode=Purchase Series=NEW;' then
            Error('Logged %1', XLog.Joined());
    end;

    local procedure Setup(var PlanLine: Record "Repro Plan Line")
    begin
        PlanLine.DeleteAll();
        PlanLine.Init();
        PlanLine."Line No." := 1;
        PlanLine.Mode := PlanLine.Mode::Purchase;
        PlanLine.Series := 'OLD';
        PlanLine.Insert();
        PlanLine.Series := 'NEW';
    end;
}
"##;

#[test]
fn issue_8284_reporter_repro_hands_the_validate_xrec_through_a_subscriber_and_a_codeunit() {
    let mut o = run(ISSUE_8284, "Repro XRec Through Code Tests");
    o.extend(run(ISSUE_8284, "Repro XRec Measured Shape"));
    assert_eq!(o.len(), 3);
    for (name, outcome, hits) in &o {
        assert_eq!(outcome, "Pass", "{name}");
        assert!(hits.is_empty(), "{name}: {hits:?}");
    }
}

/// The cells of corpus:"XRS Tests" (pinned at corpus 8fcde9a6; measured on a local Business Central
/// container) and their neighbors. Each test validates a record whose stored row holds 0/OLD/I1 and whose variable holds
/// 0/NEW/I1 (Mode ordinal/Series/"Item No."), and checks the log of xRecs against what BC logged.
const CHAINS: &str = r##"
codeunit 50200 "XS Log"
{
    SingleInstance = true;
    var
        CfgMode: Text;
        Entries: Text;
    procedure Set(NewMode: Text) begin CfgMode := NewMode; Entries := ''; end;
    procedure Mode(): Text begin exit(CfgMode); end;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
    procedure Fmt(Line: Record "XS Line"): Text begin exit(Format(Line.Mode, 0, 2) + '/' + Line.Series + '/' + Line."Item No."); end;
}

table 50201 "XS Other" { fields { field(1; "Code"; Code[20]) { } } keys { key(PK; "Code") { Clustered = true; } } }

table 50202 "XS Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Mode; Option)
        {
            OptionMembers = Purchase,Production;
            trigger OnValidate()
            var
                Log: Codeunit "XS Log";
            begin
                if Log.Mode() = '' then
                    exit;
                Log.Add('T x=' + Log.Fmt(xRec));
                if Log.Mode() = 'nested-inner-assign' then
                    xRec.Series := 'INN';
                if Log.Mode() = 'sub-validate-first' then
                    Validate(Series, Series);
                case Log.Mode() of
                    'sub-manual':
                        OnModeManual(Rec);
                    'sub-single':
                        OnModeSingle(Rec);
                    'sub-two-subs':
                        OnModeTwoSubs(Rec);
                    'sub-two-single':
                        OnModeTwoSingle(Rec);
                    'sub-wide':
                        OnModeWide(Rec, OtherRow);
                    'sub-wide-other':
                        OnModeWideOther(Rec, OtherRow);
                    'sub-two-noparams':
                        OnModeTwoNoParams(Rec);
                    'sub', 'nested', 'nested0', 'nested1', 'nested3', 'nested4', 'sub-assign', 'nested-assign', 'nested-assign-err', 'nested-assign-restore', 'nested-cu', 'nested-peer', 'nested-ext',
                    'sub-modify', 'sub-get', 'sub-validate-first', 'sub-oninsert', 'sub-rec-proc', 'sub-own-proc',
                    'nested-outer-assign', 'nested-inner-assign', 'nested-filter', 'nested-marked', 'nested-recproc', 'nested-onearg', 'sub-proc-val':
                        OnModeElse(Rec);
                    'sub-two':
                        OnModeTwo(Rec, OtherRow);
                    'sub-sender':
                        OnModeSender(Rec);
                    'sub-byval2':
                        OnModeByValueSecond(Rec, OtherRow);
                    'sub-byvalue':
                        OnModeByValue(Rec);
                    'sub-fromproc':
                        RaiseFromProc();
                end;
                if Log.Mode() in ['sub-assign', 'nested-assign'] then
                    Log.Add('T after x=' + Log.Fmt(xRec));
                if Log.Mode() = 'nested-filter' then
                    Log.Add('T filters=' + xRec.GetFilters());
            end;
        }
        field(3; Series; Code[20]) { }
        field(4; "Item No."; Code[20])
        {
            trigger OnValidate()
            var
                Log: Codeunit "XS Log";
                Helper: Codeunit "XS Helper";
                Peer: Record "XS Line";
            begin
                if not (Log.Mode() in ['nested', 'nested0', 'nested1', 'nested3', 'nested4', 'nested-assign', 'nested-assign-err', 'nested-assign-restore', 'nested-cu', 'nested-peer',
                    'nested-outer-assign', 'nested-inner-assign', 'nested-filter', 'nested-marked', 'nested-recproc', 'nested-onearg'])
                then
                    exit;
                Log.Add('I x=' + Log.Fmt(xRec));
                Series := 'MID';
                if Log.Mode() = 'nested-outer-assign' then
                    xRec.Series := 'OUT';
                case Log.Mode() of
                    'nested', 'nested-assign', 'nested-assign-err', 'nested-assign-restore', 'nested-outer-assign', 'nested-inner-assign', 'nested-filter', 'nested-marked':
                        CopyFromItem();
                    'nested0':
                        Validate(Mode, Mode::Production);
                    'nested1':
                        UpdateMode();
                    'nested3':
                        PrepareFromItem();
                    'nested4':
                        StartFromItem();
                    'nested-cu':
                        Helper.ValidateMode(Rec);
                    'nested-peer':
                        Peer.ValidateModeOn(Rec);
                    'nested-recproc':
                        Rec.UpdateMode();
                    'nested-onearg':
                        begin
                            Mode := Mode::Production;
                            Validate(Mode);
                        end;
                end;
                if Log.Mode() in ['nested-assign', 'nested-outer-assign', 'nested-inner-assign'] then
                    Log.Add('I after x=' + Log.Fmt(xRec));
                if Log.Mode() = 'nested-filter' then
                    Log.Add('I filters=' + xRec.GetFilters());
            end;
        }
        field(5; ViaCodeunit; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "XS Log";
                Helper: Codeunit "XS Helper";
                IfaceMover: Codeunit "XS Iface Mover";
                SingleHelper: Codeunit "XS Single Helper";
                Mover: Interface "XS IMover";
            begin
                Log.Add('V x=' + Log.Fmt(xRec));
                case Log.Mode() of
                    'cu-ext':
                        Helper.CallExt(Rec);
                    'cu-base':
                        Helper.CallBase(Rec);
                    'cu-assign':
                        begin
                            Helper.CallExtAssign(Rec);
                            Log.Add('V after x=' + Log.Fmt(xRec));
                        end;
                    'cu-iface':
                        begin
                            Mover := IfaceMover;
                            Mover.Handle(Rec);
                        end;
                    'modify-event':
                        Rec.Modify(true);
                    'cu-try':
                        if Helper.TryCallExt(Rec) then
                            Log.Add('try ok');
                    'cu-single':
                        SingleHelper.CallExt(Rec);
                    'cu-single-write':
                        begin
                            SingleHelper.CallExtWrite(Rec);
                            Helper.CallExt(Rec);
                        end;
                end;
            end;
        }
        field(6; Other; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "XS Log";
            begin
                if Log.Mode() <> '' then
                    Log.Add('O x=' + Log.Fmt(xRec));
            end;
        }
    }
    keys { key(PK; "Line No.") { Clustered = true; } }
    var
        OtherRow: Record "XS Other";

    trigger OnInsert()
    var
        Log: Codeunit "XS Log";
    begin
        if Log.Mode() = 'sub-oninsert' then
            Validate(Mode, Mode::Production);
    end;

    local procedure StartFromItem() begin PrepareFromItem(); end;
    local procedure PrepareFromItem() begin CopyFromItem(); end;
    local procedure CopyFromItem() begin UpdateMode(); end;
    procedure UpdateMode() begin Validate(Mode, Mode::Production); end;
    local procedure RaiseFromProc() begin OnModeElse(Rec); end;

    procedure ValidateModeOn(var Target: Record "XS Line")
    begin
        Target.Validate(Mode, Target.Mode::Production);
    end;

    procedure TableRead(Tag: Text) var Log: Codeunit "XS Log"; begin Log.Add(Tag + ' x=' + Log.Fmt(xRec)); end;

    [IntegrationEvent(false, false)]
    local procedure OnModeElse(var Line: Record "XS Line") begin end;
    [IntegrationEvent(false, false)]
    local procedure OnModeManual(var Line: Record "XS Line") begin end;
    [IntegrationEvent(false, false)]
    local procedure OnModeSingle(var Line: Record "XS Line") begin end;
    [IntegrationEvent(false, false)]
    local procedure OnModeTwoSubs(var Line: Record "XS Line") begin end;
    [IntegrationEvent(false, false)]
    local procedure OnModeTwoSingle(var Line: Record "XS Line") begin end;
    [IntegrationEvent(false, false)]
    local procedure OnModeWide(var Line: Record "XS Line"; var Other: Record "XS Other") begin end;
    [IntegrationEvent(false, false)]
    local procedure OnModeWideOther(var Line: Record "XS Line"; var Other: Record "XS Other") begin end;
    [IntegrationEvent(false, false)]
    local procedure OnModeTwoNoParams(var Line: Record "XS Line") begin end;
    [IntegrationEvent(false, false)]
    local procedure OnModeTwo(var Line: Record "XS Line"; var Other: Record "XS Other") begin end;
    [IntegrationEvent(true, false)]
    local procedure OnModeSender(var Line: Record "XS Line") begin end;
    [IntegrationEvent(false, false)]
    local procedure OnModeByValueSecond(var Line: Record "XS Line"; Other: Record "XS Other") begin end;
    [IntegrationEvent(false, false)]
    local procedure OnModeByValue(Line: Record "XS Line") begin end;
}

tableextension 50203 "XS Line Ext" extends "XS Line"
{
    fields
    {
        field(50200; ExtTrig; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "XS Log";
            begin
                Log.Add('E x=' + Log.Fmt(xRec));
                Series := 'MID';
                Validate(Mode, Mode::Production);
            end;
        }
    }
    procedure ExtRead(Tag: Text) var Log: Codeunit "XS Log"; begin Log.Add(Tag + ' x=' + Log.Fmt(xRec)); end;
    procedure ExtWrite() begin xRec.Series := 'SET'; end;
    procedure ExtAssign() var Log: Codeunit "XS Log"; begin Log.Add('XS x=' + Log.Fmt(xRec)); xRec.Series := 'SET'; end;
    procedure ExtAssignThenError() begin xRec.Series := 'SET'; Error('stop'); end;
    procedure ExtAssignAndRestore() var Old: Code[20]; begin Old := xRec.Series; xRec.Series := 'SET'; xRec.Series := Old; end;
    procedure ExtFilter() var Log: Codeunit "XS Log"; begin xRec.SetRange(Series, 'F'); Log.Add('XF filters=' + xRec.GetFilters()); end;
    procedure ExtValidateOther() begin Rec.Validate(Other, 5); end;
    procedure ExtMarkedOnly() begin xRec.MarkedOnly(true); end;
    procedure ExtCallsRecProc() begin Rec.TableRead('R'); end;
    procedure ExtCallsOwnProc() begin ExtRead('U'); end;
}

interface "XS IMover"
{
    procedure Handle(var Line: Record "XS Line");
}

codeunit 50208 "XS Iface Mover" implements "XS IMover"
{
    procedure Handle(var Line: Record "XS Line") begin Line.ExtRead('CI'); end;
}

codeunit 50204 "XS Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeElse', '', false, false)]
    local procedure OnModeElse(var Line: Record "XS Line")
    var
        Log: Codeunit "XS Log";
    begin
        case Log.Mode() of
            'sub-modify':
                Line.Modify();
            'sub-get':
                Line.Get(Line."Line No.");
            'sub-rec-proc':
                begin
                    Line.ExtCallsRecProc();
                    exit;
                end;
            'sub-own-proc':
                begin
                    Line.ExtCallsOwnProc();
                    exit;
                end;
        end;
        if Log.Mode() in ['sub-assign', 'nested-assign'] then begin
            Line.ExtAssign();
            exit;
        end;
        if Log.Mode() = 'nested-assign-err' then begin
            asserterror Line.ExtAssignThenError();
            exit;
        end;
        if Log.Mode() = 'nested-assign-restore' then begin
            Line.ExtAssignAndRestore();
            exit;
        end;
        if Log.Mode() = 'nested-filter' then begin
            Line.ExtFilter();
            exit;
        end;
        if Log.Mode() = 'nested-marked' then begin
            Line.ExtMarkedOnly();
            exit;
        end;
        if Log.Mode() = 'sub-proc-val' then begin
            Line.ExtValidateOther();
            exit;
        end;
        Line.ExtRead('X');
        Line.TableRead('P');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeTwoSubs', '', false, false)]
    local procedure OnModeTwoSubs(var Line: Record "XS Line")
    begin
        Line.ExtRead('X');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeTwoSingle', '', false, false)]
    local procedure OnModeTwoSingle(var Line: Record "XS Line")
    begin
        Line.ExtRead('X');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeWide', '', false, false)]
    local procedure OnModeWide(var Line: Record "XS Line"; var Other: Record "XS Other")
    begin
        Line.ExtRead('X');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeWideOther', '', false, false)]
    local procedure OnModeWideOther(var Line: Record "XS Line"; var Other: Record "XS Other")
    begin
        Line.ExtRead('X');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeTwoNoParams', '', false, false)]
    local procedure OnModeTwoNoParams(var Line: Record "XS Line")
    begin
        Line.ExtRead('X');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeTwo', '', false, false)]
    local procedure OnModeTwo(var Line: Record "XS Line"; var Other: Record "XS Other")
    begin
        Line.ExtRead('X2');
        Line.TableRead('P2');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeSender', '', false, false)]
    local procedure OnModeSender(var Sender: Record "XS Line"; var Line: Record "XS Line")
    begin
        Line.ExtRead('XE');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeByValueSecond', '', false, false)]
    local procedure OnModeByValueSecond(var Line: Record "XS Line"; Other: Record "XS Other")
    begin
        Line.ExtRead('XB');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeByValue', '', false, false)]
    local procedure OnModeByValue(Line: Record "XS Line")
    begin
        Line.ExtRead('XV');
        Line.TableRead('PV');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnBeforeModifyEvent', '', false, false)]
    local procedure OnBeforeModify(var Rec: Record "XS Line"; var xRec: Record "XS Line"; RunTrigger: Boolean)
    var
        Log: Codeunit "XS Log";
    begin
        if Log.Mode() = 'modify-event' then
            Rec.ExtRead('XT');
    end;
}

codeunit 50205 "XS Manual Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeManual', '', false, false)]
    local procedure OnModeManual(var Line: Record "XS Line")
    begin
        Line.ExtRead('XM');
    end;
}

codeunit 50209 "XS Single Subscriber"
{
    SingleInstance = true;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeSingle', '', false, false)]
    local procedure OnModeSingle(var Line: Record "XS Line")
    begin
        Line.ExtRead('X');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeTwoSingle', '', false, false)]
    local procedure OnModeTwoSingle(var Line: Record "XS Line")
    begin
    end;
}

codeunit 50210 "XS Second Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeTwoSubs', '', false, false)]
    local procedure OnModeTwoSubs(var Line: Record "XS Line")
    begin
    end;

    // Base Application's Asm. Requisition Line: only the record of a two-parameter event.
    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeWide', '', false, false)]
    local procedure OnModeWide(var Line: Record "XS Line")
    begin
    end;

    // Parameters bind by name: only the second parameter of the event, which no cell measured.
    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeWideOther', '', false, false)]
    local procedure OnModeWideOther(var Other: Record "XS Other")
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Line", 'OnModeTwoNoParams', '', false, false)]
    local procedure OnModeTwoNoParams()
    begin
    end;
}

codeunit 50211 "XS Single Helper"
{
    SingleInstance = true;
    procedure CallExt(var Line: Record "XS Line") begin Line.ExtRead('C'); end;
    procedure CallExtWrite(var Line: Record "XS Line") begin Line.ExtWrite(); end;
    procedure ValidateMode(var Line: Record "XS Line") begin Line.Validate(Mode, Line.Mode::Production); end;
}

// The callers of the Validate record/validate/XRecTableProcCallers.al measured (corpus PR 1482): Codeunit.Run and a report.
codeunit 50212 "XS Runner"
{
    TableNo = "XS Line";

    trigger OnRun()
    var
        Log: Codeunit "XS Log";
    begin
        case Log.Mode() of
            'nested':
                Rec.Validate("Item No.", 'I2');
            'cu-ext':
                Rec.Validate(ViaCodeunit, true);
            else
                Rec.Validate(Mode, Rec.Mode::Production);
        end;
    end;
}

report 50213 "XS Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(Line; "XS Line")
        {
            trigger OnAfterGetRecord()
            begin
                Line.Series := 'NEW';
                Codeunit.Run(Codeunit::"XS Runner", Line);
            end;
        }
    }
}

report 50214 "XS Direct Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(Line; "XS Line")
        {
            trigger OnAfterGetRecord()
            begin
                Line.Series := 'NEW';
                Line.Validate(Mode, Line.Mode::Production);
            end;
        }
    }
}

// Base Application's Calculate Plan - Plan. Wksh.: a Commit, then the codeunit run guarded.
report 50215 "XS Guarded Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(Line; "XS Line")
        {
            trigger OnAfterGetRecord()
            var
                Log: Codeunit "XS Log";
            begin
                Line.Series := 'NEW';
                Commit();
                if Codeunit.Run(Codeunit::"XS Runner", Line) then
                    Log.Add('run ok');
            end;
        }
    }
}

interface "XS IValidator"
{
    procedure ValidateMode(var Line: Record "XS Line");
}

codeunit 50216 "XS Iface Validator" implements "XS IValidator"
{
    procedure ValidateMode(var Line: Record "XS Line") begin Line.Validate(Mode, Line.Mode::Production); end;
}

codeunit 50206 "XS Helper"
{
    procedure CallExt(var Line: Record "XS Line") begin Line.ExtRead('C'); end;
    procedure CallBase(var Line: Record "XS Line") begin Line.TableRead('CP'); end;
    procedure CallExtAssign(var Line: Record "XS Line") begin Line.ExtAssign(); end;
    procedure ValidateMode(var Line: Record "XS Line") begin Line.Validate(Mode, Line.Mode::Production); end;
    procedure ValidateViaCodeunit(var Line: Record "XS Line") begin Line.Validate(ViaCodeunit, true); end;
    [TryFunction] procedure TryValidateMode(var Line: Record "XS Line") begin Line.Validate(Mode, Line.Mode::Production); end;
    [TryFunction] procedure TryCallExt(var Line: Record "XS Line") begin Line.ExtRead('CT'); end;
}

codeunit 50207 "XS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XS Log";

    local procedure AfterInsert(var Line: Record "XS Line")
    begin
        Log.Set('');
        Line.DeleteAll();
        Line.Init();
        Line."Line No." := 1;
        Line.Series := 'OLD';
        Line."Item No." := 'I1';
        Line.Insert(false);
        Line.Series := 'NEW';
    end;

    local procedure AfterGet(var Line: Record "XS Line")
    begin
        AfterInsert(Line);
        Clear(Line);
        Line.Get(1);
        Line.Series := 'NEW';
    end;

    local procedure ValidateMode(var Line: Record "XS Line"; CfgMode: Text; Expected: Text)
    begin
        Log.Set(CfgMode);
        Line.Validate(Mode, Line.Mode::Production);
        Check(Expected);
    end;

    local procedure ValidateItem(var Line: Record "XS Line"; CfgMode: Text; Expected: Text)
    begin
        Log.Set(CfgMode);
        Line.Validate("Item No.", 'I2');
        Check(Expected);
    end;

    local procedure ValidateViaCodeunit(var Line: Record "XS Line"; CfgMode: Text; Expected: Text)
    begin
        Log.Set(CfgMode);
        Line.Validate(ViaCodeunit, true);
        Check(Expected);
    end;

    local procedure Check(Expected: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        Log.Set('');
        if Got <> Expected then
            Error('Logged %1', Got);
    end;

    [Test] procedure Sub_AfterInsert() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub', 'T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Sub_AfterGet() var L: Record "XS Line"; begin AfterGet(L); ValidateMode(L, 'sub', 'T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Sub_FreshRecord() var L: Record "XS Line"; begin L.DeleteAll(); L."Line No." := 1; L.Series := 'NEW'; L."Item No." := 'I1'; ValidateMode(L, 'sub', 'T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Sub_Temporary() var L: Record "XS Line" temporary; begin AfterInsert(L); ValidateMode(L, 'sub', 'T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Sub_TwoVarParams() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-two', 'T x=0/NEW/I1;X2 x=0/NEW/I1;P2 x=0/NEW/I1;'); end;
    [Test] procedure Sub_Assign() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-assign', 'T x=0/NEW/I1;XS x=0/NEW/I1;T after x=0/SET/I1;'); end;
    [Test] procedure OneXrec_Nested_NoProcedure() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested0', 'I x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure OneXrec_Nested_OneProcedure() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested1', 'I x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure OneXrec_Nested_TwoProcedures() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested', 'I x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure OneXrec_Nested_ThreeProcedures() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested3', 'I x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Nested_AfterGet() var L: Record "XS Line"; begin AfterGet(L); ValidateItem(L, 'nested', 'I x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    // One xRec for both Validates (records/nested_validate.rs `nested_validate_xrec`, record/validate/XRecTableProcThroughSubscriber.al:750).
    [Test] procedure OneXrec_Nested_SubscriberAssigns() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested-assign', 'I x=0/NEW/I1;T x=0/NEW/I1;XS x=0/NEW/I1;T after x=0/SET/I1;I after x=0/SET/I1;'); end;
    [Test] procedure OneXrec_Nested_ErrorCaughtAfterAssign() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested-assign-err', 'I x=0/NEW/I1;T x=0/NEW/I1;'); end;
    // The same from a buffer from Get and on a temporary record (BC 28.5, standalone).
    [Test] procedure OneXrec_Nested_SubscriberAssigns_AfterGet() var L: Record "XS Line"; begin AfterGet(L); ValidateItem(L, 'nested-assign', 'I x=0/NEW/I1;T x=0/NEW/I1;XS x=0/NEW/I1;T after x=0/SET/I1;I after x=0/SET/I1;'); end;
    [Test] procedure OneXrec_Nested_SubscriberAssigns_Temporary() var L: Record "XS Line" temporary; begin AfterInsert(L); ValidateItem(L, 'nested-assign', 'I x=0/NEW/I1;T x=0/NEW/I1;XS x=0/NEW/I1;T after x=0/SET/I1;I after x=0/SET/I1;'); end;
    // The value assigned back: neither trigger can tell (the record was assigned before, so `AreFieldsLoaded` reads the same).
    [Test] procedure OneXrec_Nested_AssignedAndRestored() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested-assign-restore', 'I x=0/NEW/I1;T x=0/NEW/I1;'); end;
    [Test] procedure Measured_Codeunit_ThroughInterfaceFromTrigger() var L: Record "XS Line"; begin AfterInsert(L); ValidateViaCodeunit(L, 'cu-iface', 'V x=0/NEW/I1;CI x=0/NEW/I1;'); end;
    [Test] procedure Codeunit_ExtProc() var L: Record "XS Line"; begin AfterInsert(L); ValidateViaCodeunit(L, 'cu-ext', 'V x=0/NEW/I1;C x=0/NEW/I1;'); end;
    [Test] procedure Codeunit_BaseProc() var L: Record "XS Line"; begin AfterInsert(L); ValidateViaCodeunit(L, 'cu-base', 'V x=0/NEW/I1;CP x=0/NEW/I1;'); end;
    [Test] procedure Codeunit_ExtProc_AfterGet() var L: Record "XS Line"; begin AfterGet(L); ValidateViaCodeunit(L, 'cu-ext', 'V x=0/NEW/I1;C x=0/NEW/I1;'); end;
    [Test] procedure Codeunit_Assign() var L: Record "XS Line"; begin AfterInsert(L); ValidateViaCodeunit(L, 'cu-assign', 'V x=0/NEW/I1;XS x=0/NEW/I1;V after x=0/SET/I1;'); end;
    [Test] procedure Sub_ByValueParam_KeepsMain() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-byvalue', 'T x=0/NEW/I1;XV x=0//;PV x=0//;'); end;
    [Test] procedure Sub_ReadByFindFirst() var L: Record "XS Line"; R: Record "XS Line"; begin AfterInsert(L); R.FindFirst(); R.Series := 'NEW'; ValidateMode(R, 'sub', 'T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Sub_TemporaryNeverInserted() var L: Record "XS Line" temporary; begin Log.Set(''); L."Line No." := 1; L.Series := 'NEW'; L."Item No." := 'I1'; ValidateMode(L, 'sub', 'T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Nested_ReadByFindLast() var L: Record "XS Line"; R: Record "XS Line"; begin AfterInsert(L); R.FindLast(); R.Series := 'NEW'; ValidateItem(R, 'nested', 'I x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test]
    procedure Nested_FoundThenInitNewLine()
    var
        L: Record "XS Line";
        R: Record "XS Line";
    begin
        // Base Application's planning line (Inventory Profile Offsetting.MaintainPlanningLine).
        AfterInsert(L);
        R.FindLast();
        R.Init();
        R."Line No." := 2;
        R.Series := 'NEW';
        R."Item No." := 'I2';
        Log.Set('nested');
        R.Validate(R."Item No.");
        Check('I x=0/NEW/I2;T x=0/NEW/I2;X x=0/NEW/I2;P x=0/NEW/I2;');
    end;

    [Test] procedure Assumed_Sub_IncludeSender() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-sender', 'T x=0/NEW/I1;XE x=0/NEW/I1;'); end;
    [Test] procedure Measured_Sub_SecondParamByValue() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-byval2', 'T x=0/NEW/I1;XB x=0/NEW/I1;'); end;
    [Test] procedure Measured_Sub_ManualSubscriber() var L: Record "XS Line"; M: Codeunit "XS Manual Subscriber"; begin AfterInsert(L); BindSubscription(M); ValidateMode(L, 'sub-manual', 'T x=0/NEW/I1;XM x=0/NEW/I1;'); end;
    [Test] procedure Measured_Sub_RaisedFromProcedure() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-fromproc', 'T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Measured_Nested_FourProcedures() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested4', 'I x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Measured_Nested_ThroughCodeunit() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested-cu', 'I x=0/NEW/I1;T x=0/MID/I2;X x=0/MID/I2;P x=0/MID/I2;'); end;
    [Test] procedure Assumed_Nested_ThroughOtherRecord() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested-peer', 'I x=0/NEW/I1;T x=0/MID/I2;X x=0/MID/I2;P x=0/MID/I2;'); end;
    [Test] procedure Assumed_Nested_FromExtensionTrigger() var L: Record "XS Line"; begin AfterInsert(L); Log.Set('nested-ext'); L.Validate(ExtTrig, 1); Check('E x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Measured_Codeunit_ReadByFindFirst() var L: Record "XS Line"; R: Record "XS Line"; begin AfterInsert(L); R.FindFirst(); ValidateViaCodeunit(R, 'cu-ext', 'V x=0/OLD/I1;C x=0/OLD/I1;'); end;
    [Test] procedure Assumed_TableEventSubscriberAboveTrigger() var L: Record "XS Line"; begin AfterInsert(L); ValidateViaCodeunit(L, 'modify-event', 'V x=0/NEW/I1;XT x=0/NEW/I1;'); end;
    [Test] procedure OneXrec_Nested_RecDotProcedure() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested-recproc', 'I x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Nested_OneArgumentValidate() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested-onearg', 'I x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Nested_Temporary() var L: Record "XS Line" temporary; begin AfterInsert(L); ValidateItem(L, 'nested', 'I x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Nested_FreshRecord() var L: Record "XS Line"; begin Log.Set(''); L.DeleteAll(); L."Line No." := 1; L.Series := 'NEW'; L."Item No." := 'I1'; ValidateItem(L, 'nested', 'I x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Sub_ProcedureValidatesOtherField() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-proc-val', 'T x=0/NEW/I1;O x=0/NEW/I1;'); end;
    [Test] procedure Codeunit_TryFunction() var L: Record "XS Line"; begin AfterInsert(L); ValidateViaCodeunit(L, 'cu-try', 'V x=0/NEW/I1;CT x=0/NEW/I1;try ok;'); end;
    // BC keeps one xRec for both Validates (XRecTableProcThroughSubscriber.al:1050, :1064); so does the runner in this shape.
    [Test] procedure OneXrec_Nested_OuterAssignsXRecFirst() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested-outer-assign', 'I x=0/NEW/I1;T x=0/OUT/I1;X x=0/OUT/I1;P x=0/OUT/I1;I after x=0/OUT/I1;'); end;
    [Test] procedure OneXrec_Nested_InnerAssignsXRecFirst() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested-inner-assign', 'I x=0/NEW/I1;T x=0/NEW/I1;X x=0/INN/I1;P x=0/INN/I1;I after x=0/INN/I1;'); end;
    // The one xRec: MarkedOnly on it is a change of the record both triggers hold.
    [Test] procedure OneXrec_Nested_ProcedureMarksXRec() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested-marked', 'I x=0/NEW/I1;T x=0/NEW/I1;'); end;
    // Shapes of the review of PR 8304.
    [Test] procedure Assumed_Sub_SingleInstanceSubscriber() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-single', 'T x=0/NEW/I1;X x=0/NEW/I1;'); end;
    // The value an assumed step wrote stays assumed when a pinned step reads it.
    [Test] procedure Assumed_Codeunit_PinnedReadOfAssumedWrite() var L: Record "XS Line"; begin AfterInsert(L); ValidateViaCodeunit(L, 'cu-single-write', 'V x=0/NEW/I1;C x=0/SET/I1;'); end;
    [Test] procedure Assumed_Codeunit_SingleInstanceHelper() var L: Record "XS Line"; begin AfterInsert(L); ValidateViaCodeunit(L, 'cu-single', 'V x=0/NEW/I1;C x=0/NEW/I1;'); end;
    // A temporary record after a Get: no pinned test hands one on (corpus PR 2671, `Hop_TP_TempGet`, `Hop_NS_TempGet`).
    [Test] procedure Assumed_Codeunit_TemporaryAfterGet() var L: Record "XS Line" temporary; begin AfterInsert(L); L.Get(1); L.Series := 'NEW'; ValidateViaCodeunit(L, 'cu-ext', 'V x=0/NEW/I1;C x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_TemporaryAfterGet() var L: Record "XS Line" temporary; begin AfterInsert(L); L.Get(1); L.Series := 'NEW'; ValidateMode(L, 'sub', 'T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_ModifyBeforeRead() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-modify', 'T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_GetBeforeRead() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-get', 'T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_OtherFieldValidatedFirst() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-validate-first', 'T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_ValidateFromOnInsert() var L: Record "XS Line"; begin Log.Set(''); L.DeleteAll(); L."Line No." := 1; L.Series := 'NEW'; L."Item No." := 'I1'; Log.Set('sub-oninsert'); L.Insert(true); Check('T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    // Rec.OtherProc() inside the procedure that shares the trigger's xRec: not measured; the unqualified call shares it.
    [Test] procedure Measured_Sub_RecDotProcInSharedProc() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-rec-proc', 'T x=0/NEW/I1;R x=0/NEW/I1;'); end;
    [Test] procedure Sub_UnqualifiedProcInSharedProc() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-own-proc', 'T x=0/NEW/I1;U x=0/NEW/I1;'); end;
    // BC: the filter shows in both triggers (XRecTableProcThroughSubscriber.al:1078).
    [Test] procedure OneXrec_Nested_ProcedureFiltersXRec() var L: Record "XS Line"; begin AfterInsert(L); ValidateItem(L, 'nested-filter', 'I x=0/NEW/I1;T x=0/NEW/I1;XF filters=Series: F;T filters=Series: F;I filters=Series: F;'); end;
    // Assumption xrec-innermost-operation (record/validate/XRecTableProcCallers.al, corpus PR 1482): the Validate
    // called by other code than the test procedure, and an event with two subscribers.
    [Test] procedure Measured_Sub_TwoSubscribers() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-two-subs', 'T x=0/NEW/I1;X x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_FromCodeunitProcedure() var L: Record "XS Line"; H: Codeunit "XS Helper"; begin AfterInsert(L); Log.Set('sub'); H.ValidateMode(L); Check('T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_FromCodeunitRun() var L: Record "XS Line"; begin AfterInsert(L); Log.Set('sub'); Codeunit.Run(Codeunit::"XS Runner", L); Check('T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_FromTryFunction() var L: Record "XS Line"; H: Codeunit "XS Helper"; begin AfterInsert(L); Log.Set('sub'); if H.TryValidateMode(L) then Log.Add('try ok'); Check('T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;try ok;'); end;
    [Test] procedure Assumed_Nested_FromReportThroughCodeunitRun() var L: Record "XS Line"; begin AfterInsert(L); Log.Set('nested'); L.SetRange("Line No.", 1); Report.Run(Report::"XS Report", false, false, L); Check('I x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Codeunit_FromCodeunitProcedure() var L: Record "XS Line"; H: Codeunit "XS Helper"; begin AfterInsert(L); Log.Set('cu-ext'); H.ValidateViaCodeunit(L); Check('V x=0/NEW/I1;C x=0/NEW/I1;'); end;
    // Further callers and subscribers.
    [Test] procedure Assumed_Codeunit_FromCodeunitRun() var L: Record "XS Line"; begin AfterInsert(L); Log.Set('cu-ext'); Codeunit.Run(Codeunit::"XS Runner", L); Check('V x=0/NEW/I1;C x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_FromReportDirectly() var L: Record "XS Line"; begin AfterInsert(L); Log.Set('sub'); L.SetRange("Line No.", 1); Report.Run(Report::"XS Direct Report", false, false, L); Check('T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_FromSingleInstanceCodeunit() var L: Record "XS Line"; H: Codeunit "XS Single Helper"; begin AfterInsert(L); Log.Set('sub'); H.ValidateMode(L); Check('T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Measured_Sub_TwoSubscribersOneSingleInstance() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-two-single', 'T x=0/NEW/I1;X x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_TwoSubscribersOneWithoutParams() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-two-noparams', 'T x=0/NEW/I1;X x=0/NEW/I1;'); end;
    [Test] procedure Measured_Sub_TwoSubscribersOtherDeclaresOnlySecond() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-wide-other', 'T x=0/NEW/I1;X x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_FromTryFunctionStatement() var L: Record "XS Line"; H: Codeunit "XS Helper"; begin AfterInsert(L); Log.Set('sub'); H.TryValidateMode(L); Check('T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_FromInterface() var L: Record "XS Line"; V: Codeunit "XS Iface Validator"; I: Interface "XS IValidator"; begin AfterInsert(L); Log.Set('sub'); I := V; I.ValidateMode(L); Check('T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Sub_FromGuardedCodeunitRunInTest() var L: Record "XS Line"; begin AfterInsert(L); Log.Set('sub'); Commit(); if Codeunit.Run(Codeunit::"XS Runner", L) then; Check('T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;'); end;
    // Base Application's planning shapes (record/validate/XRecTableProcCallers.al Wide_*, *ThroughGuardedCodeunitRun).
    [Test] procedure Measured_Sub_TwoSubscribersOneDeclaringOnlyTheRecord() var L: Record "XS Line"; begin AfterInsert(L); ValidateMode(L, 'sub-wide', 'T x=0/NEW/I1;X x=0/NEW/I1;'); end;
    [Test] procedure Assumed_Nested_FromReportThroughGuardedCodeunitRun() var L: Record "XS Line"; begin AfterInsert(L); Log.Set('nested'); L.SetRange("Line No.", 1); Report.Run(Report::"XS Guarded Report", false, false, L); Check('I x=0/NEW/I1;T x=0/NEW/I1;X x=0/NEW/I1;P x=0/NEW/I1;run ok;'); end;
}
"##;

#[test]
fn measured_chains_share_the_trigger_xrec() {
    let o = run(CHAINS, "XS Tests");
    let mut wrong = Vec::new();
    for (name, outcome, hits) in &o {
        // `Assumed_*`: the value comes from the probe of assumption xrec-innermost-operation (corpus PR 2671).
        let ok = if name.starts_with("Assumed_") {
            outcome == "Pass" && hits.as_slice() == [Assumption::XrecInnermostOperation]
        } else {
            outcome == "Pass" && hits.is_empty()
        };
        if !ok {
            wrong.push(format!("{name}: {outcome} {hits:?}"));
        }
    }
    assert_eq!(o.len(), 74);
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// Subscribers that leave out parameters of the event, and a write to xRec in a row of a `DeleteAll(true)`.
const LEAD: &str = r##"
codeunit 50190 "LD Log"
{
    SingleInstance = true;
    var
        M: Text;
        E: Text;
    procedure Reset(NewMode: Text) begin M := NewMode; E := ''; end;
    procedure Mode(): Text begin exit(M); end;
    procedure Add(T: Text) begin E += T + ';'; end;
    procedure Take(): Text begin exit(E); end;
}

table 50190 "LD Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[20]) { }
        field(3; Info; Integer)
        {
            trigger OnValidate()
            var
                L: Codeunit "LD Log";
                H: Boolean;
                N: Integer;
            begin
                case L.Mode() of
                    'one': OnOne(Rec, H, N);
                    'two': OnTwo(Rec, H, N);
                    'cu': OnCu(Rec, H, N);
                    'full': OnFull(Rec, H, N);
                    'other': OnOther(Rec, H, N);
                    'wide': OnWide(Rec, H, N);
                    'write':
                        begin
                            LogX('V');
                            xRec.Name := 'W';
                        end;
                end;
            end;
        }
    }
    keys { key(PK; "Code") { Clustered = true; } }
    trigger OnInsert()
    var
        L: Codeunit "LD Log";
        H: Boolean;
        N: Integer;
    begin
        if L.Mode() = 'insert' then
            OnOne(Rec, H, N);
    end;
    trigger OnDelete()
    var
        L: Codeunit "LD Log";
        C: Codeunit "LD Cu";
    begin
        if L.Mode() <> 'write' then
            exit;
        Rec.Name := 'T';
        Rec.Validate(Info, 7);
        Rec.LogX('rec');
        C.Go(Rec);
    end;
    procedure LogX(W: Text)
    var
        L: Codeunit "LD Log";
    begin
        L.Add(W + ' x=' + xRec."Code" + '/' + xRec.Name + ' r=' + Rec."Code" + '/' + Rec.Name);
    end;
    [IntegrationEvent(false, false)] local procedure OnOne(var Row: Record "LD Row"; var IsHandled: Boolean; FieldNo: Integer) begin end;
    [IntegrationEvent(false, false)] local procedure OnTwo(var Row: Record "LD Row"; var IsHandled: Boolean; FieldNo: Integer) begin end;
    [IntegrationEvent(false, false)] local procedure OnCu(var Row: Record "LD Row"; var IsHandled: Boolean; FieldNo: Integer) begin end;
    [IntegrationEvent(false, false)] local procedure OnFull(var Row: Record "LD Row"; var IsHandled: Boolean; FieldNo: Integer) begin end;
    [IntegrationEvent(false, false)] local procedure OnOther(var Row: Record "LD Row"; var IsHandled: Boolean; var FieldNo: Integer) begin end;
    [IntegrationEvent(false, false)] local procedure OnWide(var Row: Record "LD Row"; var IsHandled: Boolean; var FieldNo: Integer) begin end;
}

codeunit 50191 "LD Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"LD Row", 'OnOne', '', false, false)]
    local procedure One(var Row: Record "LD Row"; var IsHandled: Boolean) begin Row.LogX('one'); end;
    [EventSubscriber(ObjectType::Table, Database::"LD Row", 'OnTwo', '', false, false)]
    local procedure Two(var Row: Record "LD Row") begin Row.LogX('two'); end;
    [EventSubscriber(ObjectType::Table, Database::"LD Row", 'OnCu', '', false, false)]
    local procedure Cu(var Row: Record "LD Row"; var IsHandled: Boolean) var C: Codeunit "LD Cu"; begin C.Go(Row); end;
    [EventSubscriber(ObjectType::Table, Database::"LD Row", 'OnFull', '', false, false)]
    local procedure Full(var Row: Record "LD Row"; var IsHandled: Boolean; FieldNo: Integer) begin Row.LogX('full'); end;
    [EventSubscriber(ObjectType::Table, Database::"LD Row", 'OnOther', '', false, false)]
    local procedure Other(var Row: Record "LD Row"; var IsHandled: Boolean; var FieldNo: Integer) begin Row.LogX('other'); end;
    [EventSubscriber(ObjectType::Table, Database::"LD Row", 'OnWide', '', false, false)]
    local procedure Wide(var Row: Record "LD Row"; var IsHandled: Boolean; var FieldNo: Integer) begin Row.LogX('wide'); end;
    [EventSubscriber(ObjectType::Table, Database::"LD Row", 'OnBeforeValidateEvent', 'Info', false, false)]
    local procedure Before(var Rec: Record "LD Row") var L: Codeunit "LD Log"; begin if L.Mode() = 'before' then Rec.LogX('before'); end;
}

codeunit 50193 "LD Subs 2"
{
    [EventSubscriber(ObjectType::Table, Database::"LD Row", 'OnOther', '', false, false)]
    local procedure OtherLeads(var Row: Record "LD Row"; var IsHandled: Boolean) begin end;
    [EventSubscriber(ObjectType::Table, Database::"LD Row", 'OnWide', '', false, false)]
    local procedure OnlyTheRecord(var Row: Record "LD Row") begin end;
}

codeunit 50192 "LD Cu"
{
    procedure Go(var Row: Record "LD Row") begin Row.LogX('cu'); end;
}

codeunit 50194 "LD Tests"
{
    Subtype = Test;
    var
        L: Codeunit "LD Log";
    local procedure Check(Expected: Text) var Got: Text; begin Got := L.Take(); if Got <> Expected then Error('got %1', Got); end;
    local procedure Val(Mode: Text)
    var
        R: Record "LD Row";
    begin
        R."Code" := 'K1';
        R.Name := 'S1';
        R.Insert();
        L.Reset(Mode);
        R.Name := 'N';
        R.Validate(Info, 7);
        Check(Mode + ' x=K1/N r=K1/N;');
    end;
    [Test] procedure Leads_One() begin Val('one'); end;
    [Test] procedure Leads_OnlyTheRecord() begin Val('two'); end;
    [Test] procedure Leads_ThroughCodeunit() begin Val('cu'); end;
    [Test] procedure Leads_OtherSubscriber() begin Val('other'); end;
    [Test] procedure Leads_InInsertTrigger()
    var
        R: Record "LD Row";
    begin
        R."Code" := 'K1';
        R.Name := 'S1';
        L.Reset('insert');
        R.Insert(true);
        Check('one x=K1/S1 r=K1/S1;');
    end;
    [Test] procedure All_Full() begin Val('full'); end;
    [Test] procedure All_OtherDeclaresOnlyTheRecord() begin Val('wide'); end;
    [Test] procedure All_ValidateEvent() begin Val('before'); end;
}

codeunit 50195 "LD Delete Tests"
{
    Subtype = Test;
    var
        L: Codeunit "LD Log";
    [Test] procedure DeleteAll_NestedValidateWritesXRec()
    var
        S: Record "LD Row";
        R: Record "LD Row";
        Got: Text;
    begin
        S."Code" := 'K1'; S.Name := 'S1'; S.Insert();
        S."Code" := 'K2'; S.Name := 'S2'; S.Insert();
        L.Reset('write');
        R.DeleteAll(true);
        Got := L.Take();
        if Got <> 'V x=K1/S1 r=K1/T;rec x=K1/W r=K1/T;cu x=K1/W r=K1/T;V x=K2/S2 r=K2/T;rec x=K2/W r=K2/T;cu x=K2/W r=K2/T;' then
            Error('got %1', Got);
    end;
}
"##;

/// A subscriber that leaves out trailing parameters of the event, as the reading one or as the other one of the event: the 27
/// series keeps the refusal (`al_version::xrec_leading_params_measured`), the other series serve it flagged (corpus PR 2020,
/// merged, not pinned: "LT XHE Hand On Tests"/HandOn_SubscriberLeavesOutOneTrailingParam_CodeunitReadsTriggerXRec and
/// /HandOn_SubscriberLeavesOutTwoTrailingParams_CodeunitReadsTriggerXRec). One that declares all of them is no shape of the gate.
#[test]
fn a_subscriber_that_leaves_out_parameters_is_refused_on_the_27_series_and_flagged_on_the_others() {
    for bc in ["27.5", "28.5", "29.0"] {
        let o = run_on(LEAD, "LD Tests", Some(bc));
        assert_eq!(o.len(), 8, "{bc}");
        let mut wrong = Vec::new();
        for (name, outcome, hits) in &o {
            let ok = match (name.starts_with("Leads_"), bc) {
                (true, "27.5") => outcome.contains("xRec in a table procedure called through other code"),
                (true, _) => outcome == "Pass" && hits.contains(&Assumption::XrecInnermostOperation),
                (false, _) => outcome == "Pass",
            };
            if !ok {
                wrong.push(format!("{bc} {name}: {outcome} {hits:?}"));
            }
        }
        assert!(wrong.is_empty(), "{}", wrong.join("\n"));
    }
}

/// A subscriber that leaves out a parameter in the middle (parameters bind by name) refuses on every series: no cell has it.
#[test]
fn a_subscriber_that_leaves_out_a_middle_parameter_is_refused() {
    let all = r#"local procedure One(var Row: Record "LD Row"; var IsHandled: Boolean)"#;
    assert_eq!(LEAD.matches(all).count(), 1);
    let src = LEAD.replace(
        all,
        r#"local procedure One(var Row: Record "LD Row"; FieldNo: Integer)"#,
    );
    for bc in ["27.5", "28.5", "29.0"] {
        let o = run_on(&src, "LD Tests", Some(bc));
        let (_, outcome, _) = o.iter().find(|(name, ..)| name == "Leads_One").unwrap();
        assert!(
            outcome.contains("xRec in a table procedure called through other code"),
            "{bc}: {outcome}"
        );
    }
}

/// A Validate that OnDelete nests in a row of a `DeleteAll(true)` writes to xRec: every later reader of the row sees it
/// (measured on BC 28.5, two rows, `Rec.Proc()` and a codeunit).
#[test]
fn a_write_in_a_validate_nested_in_a_delete_all_row_stays_in_the_row_xrec() {
    let o = run(LEAD, "LD Delete Tests");
    assert_eq!(o.len(), 1);
    assert_eq!(o[0].1, "Pass", "{:?}", o[0]);
    assert!(o[0].2.contains(&Assumption::XrecInnermostOperation), "{:?}", o[0].2);
}

/// A table Validate event subscriber that declares `CurrFieldNo` and leaves out xRec: no pinned test has the shape, BC 28.5
/// gives the Validate's xRec (assumption `xrec-innermost-operation`, corpus PR 2671), so the read is flagged. One that declares
/// Rec alone is pinned (corpus:"XRS Tests"/BeforeValidateEvent_RecOnly) and stays clean.
const EVENT_LEFT_OUT: &str = r##"
table 50196 "EL Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Other; Integer) { }
    }
    keys { key(PK; Id) { } }
    procedure Proc() begin if xRec.Serial <> 7 then Error('got %1', xRec.Serial); end;
}
codeunit 50197 "EL Before"
{
    [EventSubscriber(ObjectType::Table, Database::"EL Row", 'OnBeforeValidateEvent', 'Other', false, false)]
    local procedure S(SIGNATURE)
    begin
        Rec.Serial += 1000;
        Rec.Proc();
    end;
}
codeunit 50198 "EL Tests"
{
    Subtype = Test;
    [Test]
    procedure Validates()
    var R: Record "EL Row";
    begin
        R.Serial := 7;
        R.Validate(Other, 5);
    end;
}
"##;

#[test]
fn a_validate_event_subscriber_that_leaves_out_xrec_is_flagged() {
    let rec = r#"var Rec: Record "EL Row""#;
    let xrec = r#"var xRec: Record "EL Row""#;
    for (signature, flagged) in [
        (format!("{rec}; CurrFieldNo: Integer"), true),
        (rec.to_string(), false),
        (format!("{rec}; {xrec}; CurrFieldNo: Integer"), false),
    ] {
        let o = run(&EVENT_LEFT_OUT.replace("SIGNATURE", &signature), "EL Tests");
        assert_eq!(o[0].1, "Pass", "{signature}: {:?}", o[0]);
        let has = o[0].2.contains(&Assumption::XrecInnermostOperation);
        assert_eq!(has, flagged, "{signature}: {:?}", o[0].2);
    }
}

/// The subscribers of the insert events of a row that a page or an XmlPort import inserts call a procedure of the table. BC 28.5
/// (standalone app, rows `Page_BI_CP` 0, `Page_AI_CP` 0, `Port_BI_CP` 42, `Port_AI_CP` 42): a page's insert has the page's own
/// xRec, blank at a new record, and an import's insert has Rec at the call (assumption `xrec-innermost-operation`, corpus PR 2671).
const INSERTED_BY: &str = r##"
table 50190 "IB Row"
{
    fields { field(1; Id; Integer) { } field(2; Serial; Integer) { } field(3; Log; Text[50]) { } }
    keys { key(PK; Id) { } }
    procedure Proc() begin Rec.Log += Format(xRec.Serial) + ';'; end;
}
codeunit 50191 "IB Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"IB Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure Before(var Rec: Record "IB Row"; RunTrigger: Boolean) begin Rec.Serial += 100; Rec.Proc(); end;
    [EventSubscriber(ObjectType::Table, Database::"IB Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure After(var Rec: Record "IB Row"; RunTrigger: Boolean)
    var Via: Codeunit "IB Via";
    begin Via.Proc(Rec); Rec.Modify(); end;
}
codeunit 50192 "IB Via" { procedure Proc(var R: Record "IB Row") begin R.Proc(); end; }
page 50193 "IB Card"
{
    PageType = Card; SourceTable = "IB Row"; DelayedInsert = true;
    layout { area(Content) { field(Id; Rec.Id) { } field(Serial; Rec.Serial) { } } }
}
xmlport 50194 "IB Port"
{
    Direction = Import; Format = Xml;
    schema { textelement(Root) { tableelement(Row; "IB Row") { fieldelement(Id; Row.Id) { } fieldelement(Serial; Row.Serial) { } } } }
}
table 50195 "IB Blob" { TableType = Temporary; fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } }
codeunit 50196 "IB Tests"
{
    Subtype = Test;
    [Test] procedure ByPage()
    var Card: TestPage "IB Card";
    begin
        Card.OpenNew(); Card.Id.SetValue(1); Card.Serial.SetValue(42); Card.Close();
        Check('0;0;');
    end;
    [Test] procedure ByXmlPort()
    var Doc: Record "IB Blob"; OutS: OutStream; InS: InStream;
    begin
        Doc.Data.CreateOutStream(OutS);
        OutS.WriteText('<Root><Row><Id>1</Id><Serial>42</Serial></Row></Root>');
        Doc.Data.CreateInStream(InS);
        Xmlport.Import(Xmlport::"IB Port", InS);
        Check('42;42;');
    end;
    local procedure Check(Expected: Text)
    var Row: Record "IB Row";
    begin Row.Get(1); if Row.Log <> Expected then Error('GOT %1', Row.Log); end;
}
"##;

#[test]
fn a_subscriber_reads_the_xrec_of_an_insert_by_a_page_and_by_an_xmlport() {
    let o = run(INSERTED_BY, "IB Tests");
    for (test, flagged) in [("ByPage", false), ("ByXmlPort", true)] {
        let (_, outcome, ids) = o.iter().find(|(name, ..)| name == test).unwrap();
        assert_eq!(outcome, "Pass", "{test}");
        assert_eq!(
            ids.contains(&Assumption::XrecInnermostOperation),
            flagged,
            "{test}: {ids:?}"
        );
    }
}
