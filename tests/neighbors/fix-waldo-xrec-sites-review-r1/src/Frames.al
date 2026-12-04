// Neighbor shapes of review round 1 of runner PR 10203, adapted from the probe of that round (BC 29.0 standalone):
// frames between a field OnValidate and the raise of the event whose subscriber calls a table procedure (H3), the codeunit
// publisher (M1), and manually bound subscribers (corpus PR 1891). Each site logs the implicit xRec only.

table 51800 "NXR Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Val; Code[20])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXR Log";
                Helper: Codeunit "NXR Helper";
            begin
                Log.Add('T' + ' x=' + xRec."Code" + '/' + xRec.Val + '/' + xRec.Name);
                case Log.Mode() of
                    'cu-var':
                        Helper.ViaVar(Rec);
                    'cu-val':
                        Helper.ViaVal(Rec);
                    'run':
                        Codeunit.Run(Codeunit::"NXR Runner", Rec);
                    'try-var':
                        if Helper.TryVar(Rec) then
                            Log.Add('try=ok');
                    'try-stmt':
                        Helper.TryVar(Rec);
                    'event2':
                        RaiseFirst();
                    'cu-event':
                        Helper.RaiseCu(Rec);
                    'manual':
                        OnManual(Rec);
                    'manual-try':
                        if Helper.TryManual(Rec) then
                            Log.Add('try=ok');
                end;
                Log.Add('T2' + ' x=' + xRec."Code" + '/' + xRec.Val + '/' + xRec.Name);
            end;
        }
        field(3; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }

    procedure RaiseProc()
    var
        Log: Codeunit "NXR Log";
        IsHandled: Boolean;
    begin
        Log.Add('P' + ' x=' + xRec."Code" + '/' + xRec.Val + '/' + xRec.Name);
        OnBeforeCheck(Rec, IsHandled);
        Log.Add('P2' + ' x=' + xRec."Code" + '/' + xRec.Val + '/' + xRec.Name);
    end;

    procedure RaiseFirst()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('F' + ' x=' + xRec."Code" + '/' + xRec.Val + '/' + xRec.Name);
        OnFirst(Rec);
    end;

    procedure RaiseManual()
    begin
        OnManual(Rec);
    end;

    procedure TblRead(Tag: Text)
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add(Tag + ' x=' + xRec."Code" + '/' + xRec.Val + '/' + xRec.Name);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeCheck(var Row: Record "NXR Row"; var IsHandled: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnFirst(var Row: Record "NXR Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnManual(var Row: Record "NXR Row")
    begin
    end;
}

tableextension 51801 "NXR Row Ext" extends "NXR Row"
{
    procedure ExtRead(Tag: Text)
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add(Tag + ' x=' + xRec."Code" + '/' + xRec.Val + '/' + xRec.Name);
    end;
}

codeunit 51802 "NXR Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        CurMode: Text;
        CurSub: Text;

    procedure Reset(NewMode: Text; NewSub: Text)
    begin
        Lines := '';
        CurMode := NewMode;
        CurSub := NewSub;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Sub(): Text
    begin
        exit(CurSub);
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Text(): Text
    begin
        exit(Lines);
    end;
}

codeunit 51803 "NXR Helper"
{
    procedure ViaVar(var R: Record "NXR Row")
    begin
        R.RaiseProc();
    end;

    procedure ViaVal(R: Record "NXR Row")
    begin
        R.RaiseProc();
    end;

    [TryFunction]
    procedure TryVar(var R: Record "NXR Row")
    begin
        R.RaiseProc();
    end;

    [TryFunction]
    procedure TryManual(var R: Record "NXR Row")
    begin
        R.RaiseManual();
    end;

    procedure RaiseCu(var R: Record "NXR Row")
    begin
        OnCuEvent(R);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCuEvent(var Row: Record "NXR Row")
    begin
    end;
}

codeunit 51804 "NXR Runner"
{
    TableNo = "NXR Row";

    trigger OnRun()
    begin
        Rec.TblRead('U');
        Rec.RaiseProc();
    end;
}

codeunit 51805 "NXR Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NXR Row", 'OnBeforeCheck', '', false, false)]
    local procedure OnBeforeCheck(var Row: Record "NXR Row"; var IsHandled: Boolean)
    begin
        Row.ExtRead('E');
        Row.TblRead('Q');
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXR Row", 'OnFirst', '', false, false)]
    local procedure OnFirst(var Row: Record "NXR Row")
    begin
        Row.ExtRead('E1');
        Row.RaiseProc();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NXR Helper", 'OnCuEvent', '', false, false)]
    local procedure OnCuEvent(var Row: Record "NXR Row")
    begin
        Row.ExtRead('CE');
        Row.TblRead('CQ');
    end;
}

codeunit 51806 "NXR Manual Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"NXR Row", 'OnManual', '', false, false)]
    local procedure OnManual(var Row: Record "NXR Row")
    begin
        Row.TblRead('S');
        Row.Name := 'SUB';
        Row.TblRead('S2');
    end;
}

codeunit 51808 "NXR Manual Sub Find"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"NXR Row", 'OnManual', '', false, false)]
    local procedure OnManual(var Row: Record "NXR Row")
    begin
        Row.TblRead('S');
        Row.Find('=');
        Row.Name := 'SUB';
        Row.TblRead('S2');
    end;
}

codeunit 51809 "NXR Manual Sub Ext"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"NXR Row", 'OnManual', '', false, false)]
    local procedure OnManual(var Row: Record "NXR Row")
    begin
        Row.ExtRead('S');
        Row.Name := 'SUB';
        Row.TblRead('S2');
    end;
}

codeunit 51807 "NXR Help"
{
    var
        Log: Codeunit "NXR Log";

    procedure Run(Mode: Text; Sub: Text; Temp: Boolean; Want: Text)
    var
        Row: Record "NXR Row";
        TempRow: Record "NXR Row" temporary;
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Val := 'OLD';
        Row.Name := 'OLDN';
        Row.Insert(false);
        Log.Reset(Mode, Sub);
        if Temp then begin
            TempRow := Row;
            TempRow.Insert(false);
            TempRow.Get('R1');
            TempRow.Name := 'MID';
            TempRow.Validate(Val, 'NEW');
        end else begin
            Row.Get('R1');
            Row.Name := 'MID';
            Row.Validate(Val, 'NEW');
        end;
        if Log.Text() <> Want then
            Error('log %1, want %2', Log.Text(), Want);
    end;
}

codeunit 51810 "NXR CodeunitVar"
{
    Subtype = Test;

    [Test]
    procedure CodeunitVar()
    var
        H: Codeunit "NXR Help";
    begin
        H.Run('cu-var', '', false, 'T x=R1/OLD/MID;P x=R1/OLD/MID;E x=R1/OLD/MID;Q x=R1/OLD/MID;P2 x=R1/OLD/MID;T2 x=R1/OLD/MID;');
    end;
}

codeunit 51811 "NXR CodeunitRun"
{
    Subtype = Test;

    [Test]
    procedure CodeunitRun()
    var
        H: Codeunit "NXR Help";
    begin
        H.Run('run', '', false, 'T x=R1/OLD/MID;U x=R1/OLD/MID;P x=R1/OLD/MID;E x=R1/OLD/MID;Q x=R1/OLD/MID;P2 x=R1/OLD/MID;T2 x=R1/OLD/MID;');
    end;
}

codeunit 51812 "NXR TryVarUsed"
{
    Subtype = Test;

    [Test]
    procedure TryVarUsed()
    var
        H: Codeunit "NXR Help";
    begin
        H.Run('try-var', '', false, 'T x=R1/OLD/MID;P x=R1/OLD/MID;E x=R1/OLD/MID;Q x=R1/OLD/MID;P2 x=R1/OLD/MID;try=ok;T2 x=R1/OLD/MID;');
    end;
}

codeunit 51813 "NXR TryStatement"
{
    Subtype = Test;

    [Test]
    procedure TryStatement()
    var
        H: Codeunit "NXR Help";
    begin
        H.Run('try-stmt', '', false, 'T x=R1/OLD/MID;P x=R1/OLD/MID;E x=R1/OLD/MID;Q x=R1/OLD/MID;P2 x=R1/OLD/MID;T2 x=R1/OLD/MID;');
    end;
}

codeunit 51814 "NXR SecondEvent"
{
    Subtype = Test;

    [Test]
    procedure SecondEvent()
    var
        H: Codeunit "NXR Help";
    begin
        H.Run('event2', '', false, 'T x=R1/OLD/MID;F x=R1/OLD/MID;E1 x=R1/OLD/MID;P x=R1/OLD/MID;E x=R1/OLD/MID;Q x=R1/OLD/MID;P2 x=R1/OLD/MID;T2 x=R1/OLD/MID;');
    end;
}

codeunit 51815 "NXR CodeunitEvent"
{
    Subtype = Test;

    [Test]
    procedure CodeunitEvent()
    var
        H: Codeunit "NXR Help";
    begin
        H.Run('cu-event', '', false, 'T x=R1/OLD/MID;CE x=R1/OLD/MID;CQ x=R1/OLD/MID;T2 x=R1/OLD/MID;');
    end;
}

codeunit 51816 "NXR CodeunitValue"
{
    Subtype = Test;

    [Test]
    procedure CodeunitValue()
    var
        H: Codeunit "NXR Help";
    begin
        H.Run('cu-val', '', false, 'T x=R1/OLD/MID;P x=//;E x=//;Q x=//;P2 x=//;T2 x=R1/OLD/MID;');
    end;
}

codeunit 51817 "NXR ManualBound"
{
    Subtype = Test;

    [Test]
    procedure ManualBound()
    var
        H: Codeunit "NXR Help";
        Sub: Codeunit "NXR Manual Sub";
    begin
        BindSubscription(Sub);
        H.Run('manual', '', false, 'T x=R1/OLD/MID;S x=R1/OLD/MID;S2 x=R1/OLD/MID;T2 x=R1/OLD/MID;');
    end;
}

codeunit 51818 "NXR ManualSubscriberCallsFind"
{
    Subtype = Test;

    [Test]
    procedure ManualSubscriberCallsFind()
    var
        H: Codeunit "NXR Help";
        Sub: Codeunit "NXR Manual Sub Find";
    begin
        BindSubscription(Sub);
        H.Run('manual', 'find', false, 'T x=R1/OLD/MID;S x=R1/OLD/MID;S2 x=R1/OLD/MID;T2 x=R1/OLD/MID;');
    end;
}

codeunit 51819 "NXR ManualTableExtensionProc"
{
    Subtype = Test;

    [Test]
    procedure ManualTableExtensionProc()
    var
        H: Codeunit "NXR Help";
        Sub: Codeunit "NXR Manual Sub Ext";
    begin
        BindSubscription(Sub);
        H.Run('manual', 'ext', false, 'T x=R1/OLD/MID;S x=R1/OLD/MID;S2 x=R1/OLD/MID;T2 x=R1/OLD/MID;');
    end;
}

codeunit 51820 "NXR ManualTemporaryRecord"
{
    Subtype = Test;

    [Test]
    procedure ManualTemporaryRecord()
    var
        H: Codeunit "NXR Help";
        Sub: Codeunit "NXR Manual Sub";
    begin
        BindSubscription(Sub);
        H.Run('manual', '', true, 'T x=R1/OLD/MID;S x=R1/OLD/MID;S2 x=R1/OLD/MID;T2 x=R1/OLD/MID;');
    end;
}

codeunit 51821 "NXR ManualTryFunctionBetween"
{
    Subtype = Test;

    [Test]
    procedure ManualTryFunctionBetween()
    var
        H: Codeunit "NXR Help";
        Sub: Codeunit "NXR Manual Sub";
    begin
        BindSubscription(Sub);
        H.Run('manual-try', '', false, 'T x=R1/OLD/MID;S x=R1/OLD/MID;S2 x=R1/OLD/MID;try=ok;T2 x=R1/OLD/MID;');
    end;
}

codeunit 51822 "NXR ManualBoundFromTest"
{
    Subtype = Test;

    // ManualBound with the Validate called by the test procedure itself: the callers a changed record was measured with.
    [Test]
    procedure ManualBoundFromTest()
    var
        Row: Record "NXR Row";
        Log: Codeunit "NXR Log";
        Sub: Codeunit "NXR Manual Sub";
    begin
        BindSubscription(Sub);
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Val := 'OLD';
        Row.Name := 'OLDN';
        Row.Insert(false);
        Log.Reset('manual', '');
        Row.Get('R1');
        Row.Name := 'MID';
        Row.Validate(Val, 'NEW');
        if Log.Text() <> 'T x=R1/OLD/MID;S x=R1/OLD/MID;S2 x=R1/OLD/MID;T2 x=R1/OLD/MID;' then
            Error('log %1', Log.Text());
    end;
}
