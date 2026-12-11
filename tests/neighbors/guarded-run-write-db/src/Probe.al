// Objects 78400-78413 of corpus PR 2125 (cd8cd0fed), tests/al-language/errors/ConsistentGuardedRunWriteDb.al, copied unchanged
// (the scaffold of the probe: its tables, Invoice card, Mode, Preview, GL Post, Inner Post, Ops L, Held and Deep; not its Tests).
enum 78400 "GWM Kind"
{
    Extensible = false;

    value(0; Quote) { }
    value(1; Order) { }
    value(2; Invoice) { }
}

// The preview state table: startx marks it from a local; the preview codeunit lifts it after the run.
table 78401 "GWM X"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 78402 "GWM D"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc Kind"; Enum "GWM Kind") { }
        field(2; "No."; Code[20]) { }
        field(3; Name; Text[30]) { }
        field(4; "Date Filter"; Date) { FieldClass = FlowFilter; }
        field(5; Amount; Decimal) { }
    }

    keys
    {
        key(PK; "Doc Kind", "No.") { Clustered = true; }
    }

    // The SendToPosting shape: the guarded run on the record itself, without a CommitBehavior.
    procedure SendToPosting()
    var
        Mode: Codeunit "GWM Mode";
        RecRef: RecordRef;
        Ok: Boolean;
    begin
        Ok := Codeunit.Run(Codeunit::"GWM Inner Post", Rec);
        Mode.RunLog('run=' + Format(Ok));
        Mode.RunLog('text=' + GetLastErrorText());
        Mode.RunLog('code=' + GetLastErrorCode());
        RecRef.GetTable(Rec);
        Mode.RunLog('arg ' + Mode.Describe(RecRef) + ' name=' + Rec.Name);
        ClearLastError();
        Error('END');
    end;
}

// The marked table (the entry table): only GlobalV of GWM GL Post calls Consistent on it. The triggers log to the write log.
table 78403 "GWM V"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Amount; Decimal) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnInsert()
    var
        Mode: Codeunit "GWM Mode";
    begin
        Mode.WriteLog('ins-v' + Format(Rec.Id));
    end;

    trigger OnModify()
    var
        Mode: Codeunit "GWM Mode";
    begin
        Mode.WriteLog('mod-v' + Format(Rec.Id));
    end;

    trigger OnDelete()
    var
        Mode: Codeunit "GWM Mode";
    begin
        Mode.WriteLog('del-v' + Format(Rec.Id));
    end;

    trigger OnRename()
    var
        Mode: Codeunit "GWM Mode";
    begin
        Mode.WriteLog('ren-v' + Format(xRec.Id) + '>' + Format(Rec.Id));
    end;
}

// The never-marked table: the same fields as GWM V.
table 78404 "GWM U"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Amount; Decimal) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnInsert()
    var
        Mode: Codeunit "GWM Mode";
    begin
        Mode.WriteLog('ins-u' + Format(Rec.Id));
    end;

    trigger OnModify()
    var
        Mode: Codeunit "GWM Mode";
    begin
        Mode.WriteLog('mod-u' + Format(Rec.Id));
    end;

    trigger OnDelete()
    var
        Mode: Codeunit "GWM Mode";
    begin
        Mode.WriteLog('del-u' + Format(Rec.Id));
    end;

    trigger OnRename()
    var
        Mode: Codeunit "GWM Mode";
    begin
        Mode.WriteLog('ren-u' + Format(xRec.Id) + '>' + Format(Rec.Id));
    end;
}

page 78405 "GWM Invoice Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "GWM D";
    SourceTableView = where("Doc Kind" = filter(Invoice));

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Preview)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    YesNo: Codeunit "GWM YesNo";
                begin
                    YesNo.Preview(Rec);
                end;
            }
            action(Post)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.SendToPosting();
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("Date Filter", 0D, WorkDate());
    end;
}

codeunit 78406 "GWM Mode"
{
    SingleInstance = true;

    var
        Steps: Text;
        RunText: Text;
        WriteText: Text;

    procedure Set(NewSteps: Text)
    begin
        Steps := NewSteps;
        RunText := '';
        WriteText := '';
    end;

    procedure GetSteps(): Text
    begin
        exit(Steps);
    end;

    procedure RunLog(Line: Text)
    begin
        RunText += Line + ';';
    end;

    procedure GetRunLog(): Text
    begin
        exit(RunText);
    end;

    procedure WriteLog(Line: Text)
    begin
        WriteText += Line + ';';
    end;

    procedure GetWriteLog(): Text
    begin
        exit(WriteText);
    end;

    // The row a position acts on: p = 2, b = 3, a = 4.
    procedure RowOf(Pos: Text): Integer
    begin
        case Pos of
            'p':
                exit(2);
            'b':
                exit(3);
        end;
        exit(4);
    end;

    // The filter state of a record: the FilterGroup it reports, the filters of groups 0 and 2 and the filtered count.
    procedure Describe(var RecRef: RecordRef): Text
    var
        Original: Integer;
        Result: Text;
    begin
        Original := RecRef.FilterGroup();
        Result := 'fg=' + Format(Original);
        RecRef.FilterGroup(0);
        Result += ' g0=[' + RecRef.GetFilters() + ']';
        RecRef.FilterGroup(2);
        Result += ' g2=[' + RecRef.GetFilters() + ']';
        RecRef.FilterGroup(Original);
        Result += ' count=' + Format(RecRef.Count());
        // The work date differs between BC builds: the log shows it as WORKDATE.
        Result := Result.Replace(Format(WorkDate()), 'WORKDATE');
        exit(Result);
    end;
}

codeunit 78407 "GWM Preview"
{
    procedure Preview(Subscriber: Variant; RecVar: Variant)
    begin
        PreviewStart(Subscriber, RecVar);
    end;

    [CommitBehavior(CommitBehavior::Error)]
    local procedure PreviewStart(Subscriber: Variant; RecVar: Variant)
    var
        Mode: Codeunit "GWM Mode";
        RunResult: Boolean;
    begin
        RunResult := RunPreview(Subscriber, RecVar);
        Mode.RunLog('run=' + Format(RunResult));
        Mode.RunLog('text=' + GetLastErrorText());
        Mode.RunLog('code=' + GetLastErrorCode());
        StopX();
        ClearLastError();
        Error('END');
    end;

    local procedure RunPreview(Subscriber: Variant; RecVar: Variant): Boolean
    var
        Result: Boolean;
    begin
        OnRunPreview(Result, Subscriber, RecVar);
        exit(Result);
    end;

    local procedure StopX()
    var
        X: Record "GWM X";
    begin
        X.Consistent(true);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    begin
    end;
}

codeunit 78408 "GWM YesNo"
{
    EventSubscriberInstance = Manual;

    procedure Preview(var D: Record "GWM D")
    var
        GWMPreview: Codeunit "GWM Preview";
        YesNo: Codeunit "GWM YesNo";
    begin
        BindSubscription(YesNo);
        GWMPreview.Preview(YesNo, D);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"GWM Preview", 'OnRunPreview', '', false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        D: Record "GWM D";
        InnerPost: Codeunit "GWM Inner Post";
        Mode: Codeunit "GWM Mode";
        RecRef: RecordRef;
    begin
        D.Copy(RecVar);
        Result := InnerPost.Run(D);
        RecRef.GetTable(D);
        Mode.RunLog('arg ' + Mode.Describe(RecRef) + ' name=' + D.Name);
    end;
}

// The general ledger posting codeunit: its global GWM V is the entry record, the only variable that calls Consistent on GWM V.
// It holds GWM Held (level 2 below the run codeunit), which holds GWM Deep (level 3).
codeunit 78409 "GWM GL Post"
{
    var
        GlobalV: Record "GWM V";
        Held: Codeunit "GWM Held";

    procedure HeldWrite(Level: Text; T: Text; Kind: Text; Pos: Text)
    begin
        Held.Write(Level, T, Kind, Pos);
    end;

    procedure Mark()
    begin
        GlobalV.Consistent(false);
    end;

    procedure Lift()
    begin
        GlobalV.Consistent(true);
    end;
}

codeunit 78410 "GWM Inner Post"
{
    TableNo = "GWM D";

    var
        GLPost: Codeunit "GWM GL Post";
        RV: Record "GWM V";
        RU: Record "GWM U";
        TpV: Record "GWM V" temporary;
        TpU: Record "GWM U" temporary;

    trigger OnRun()
    var
        Mode: Codeunit "GWM Mode";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Rec);
        Mode.RunLog('inner ' + Mode.Describe(RecRef) + ' name=' + Rec.Name);
        RunSteps();
    end;

    local procedure RunSteps()
    var
        Mode: Codeunit "GWM Mode";
        OpsL: Codeunit "GWM Ops L";
        Parts: List of [Text];
        Step: Text;
        Holder: Text;
        T: Text;
    begin
        foreach Step in Mode.GetSteps().Split(',') do
            case Step of
                'startx':
                    StartX();
                'mf':
                    GLPost.Mark();
                'ml':
                    GLPost.Lift();
                'commit':
                    Commit();
                'err':
                    Error('inner failed');
                else begin
                    // w-<kind>-<holder><table>-<pos>: holder L local, G global of this codeunit, H global of GWM Held, D global of GWM Deep;
                    // table v, u, or x (no table: isolated storage and number sequences)
                    Parts := Step.Split('-');
                    Holder := CopyStr(Parts.Get(3), 1, 1);
                    T := CopyStr(Parts.Get(3), 2, 1);
                    if T = 'x' then
                        OpsL.DoMisc(Parts.Get(2), Parts.Get(4))
                    else
                        case Holder of
                            'L':
                                if T = 'v' then
                                    OpsL.DoV(Parts.Get(2), Parts.Get(4))
                                else
                                    OpsL.DoU(Parts.Get(2), Parts.Get(4));
                            'G':
                                if T = 'v' then
                                    DoV(Parts.Get(2), Parts.Get(4))
                                else
                                    DoU(Parts.Get(2), Parts.Get(4));
                            else
                                GLPost.HeldWrite(Holder, T, Parts.Get(2), Parts.Get(4));
                        end;
                end;
            end;
    end;

    // The preview state shape: insert a row and mark the table from a local variable that is gone when the procedure returns.
    local procedure StartX()
    var
        X: Record "GWM X";
    begin
        X.Init();
        X.Id := 50;
        X.Name := 'state';
        X.Insert();
        X.Consistent(false);
    end;

    procedure DoV(Kind: Text; Pos: Text)
    var
        Mode: Codeunit "GWM Mode";
        Row: Integer;
        Log: Text;
    begin
        Row := Mode.RowOf(Pos);
        RV.Reset();
        case Kind of
            'ren':
                begin
                    RV.Get(Row);
                    RV.Rename(Row + 100);
                    Log := 'id=' + Format(RV.Id) + ' name=' + RV.Name;
                end;
            'mall':
                begin
                    RV.SetRange(Id, Row);
                    RV.ModifyAll(Name, 'ma' + Pos);
                    RV.ModifyAll(Amount, 5);
                    RV.FindFirst();
                    Log := 'name=' + RV.Name + ' amount=' + Format(RV.Amount);
                    RV.Reset();
                end;
            'mallt':
                begin
                    RV.SetRange(Id, Row);
                    RV.ModifyAll(Name, 'mt' + Pos, true);
                    RV.ModifyAll(Amount, 6, true);
                    RV.FindFirst();
                    Log := 'name=' + RV.Name + ' amount=' + Format(RV.Amount);
                    RV.Reset();
                end;
            'mallu':
                begin
                    RV.ModifyAll(Amount, 7 + Row);
                    RV.FindFirst();
                    Log := 'first=' + Format(RV.Id) + '/' + Format(RV.Amount) + ' count=' + Format(RV.Count());
                end;
            'dall':
                begin
                    RV.SetRange(Id, Row);
                    RV.DeleteAll();
                    Log := 'count=' + Format(RV.Count());
                    RV.Reset();
                end;
            'dallt':
                begin
                    RV.SetRange(Id, Row);
                    RV.DeleteAll(true);
                    Log := 'count=' + Format(RV.Count());
                    RV.Reset();
                end;
            'dallu':
                begin
                    RV.DeleteAll();
                    Log := 'count=' + Format(RV.Count());
                end;
            'imd':
                begin
                    RV.Init();
                    RV.Id := Row * 1000;
                    RV.Name := 'im' + Pos;
                    RV.Insert(true);
                    RV.Amount := 99;
                    RV.Modify(true);
                    RV.Get(Row);
                    RV.Delete(true);
                    Log := 'count=' + Format(RV.Count());
                end;
            'tmp':
                begin
                    TpV.Reset();
                    TpV.DeleteAll();
                    TpV.Init();
                    TpV.Id := Row * 10;
                    TpV.Name := 't1';
                    TpV.Insert(true);
                    TpV.Id := Row * 10 + 1;
                    TpV.Name := 't2';
                    TpV.Insert(true);
                    TpV.Id := Row * 10 + 2;
                    TpV.Name := 't3';
                    TpV.Insert(true);
                    TpV.Get(Row * 10);
                    TpV.Rename(Row * 10 + 5);
                    TpV.SetRange(Id, Row * 10 + 1);
                    TpV.ModifyAll(Name, 'tm', true);
                    TpV.Reset();
                    TpV.SetRange(Id, Row * 10 + 2);
                    TpV.DeleteAll(true);
                    TpV.Reset();
                    Log := 'count=' + Format(TpV.Count());
                    if TpV.FindSet() then
                        repeat
                            Log += ' ' + Format(TpV.Id) + ':' + TpV.Name;
                        until TpV.Next() = 0;
                    TpV.Reset();
                    TpV.DeleteAll();
                end;
        end;
        Mode.WriteLog(Kind + '-v-' + Pos + ':' + Log);
    end;

    procedure DoU(Kind: Text; Pos: Text)
    var
        Mode: Codeunit "GWM Mode";
        Row: Integer;
        Log: Text;
    begin
        Row := Mode.RowOf(Pos);
        RU.Reset();
        case Kind of
            'ren':
                begin
                    RU.Get(Row);
                    RU.Rename(Row + 100);
                    Log := 'id=' + Format(RU.Id) + ' name=' + RU.Name;
                end;
            'mall':
                begin
                    RU.SetRange(Id, Row);
                    RU.ModifyAll(Name, 'ma' + Pos);
                    RU.ModifyAll(Amount, 5);
                    RU.FindFirst();
                    Log := 'name=' + RU.Name + ' amount=' + Format(RU.Amount);
                    RU.Reset();
                end;
            'mallt':
                begin
                    RU.SetRange(Id, Row);
                    RU.ModifyAll(Name, 'mt' + Pos, true);
                    RU.ModifyAll(Amount, 6, true);
                    RU.FindFirst();
                    Log := 'name=' + RU.Name + ' amount=' + Format(RU.Amount);
                    RU.Reset();
                end;
            'mallu':
                begin
                    RU.ModifyAll(Amount, 7 + Row);
                    RU.FindFirst();
                    Log := 'first=' + Format(RU.Id) + '/' + Format(RU.Amount) + ' count=' + Format(RU.Count());
                end;
            'dall':
                begin
                    RU.SetRange(Id, Row);
                    RU.DeleteAll();
                    Log := 'count=' + Format(RU.Count());
                    RU.Reset();
                end;
            'dallt':
                begin
                    RU.SetRange(Id, Row);
                    RU.DeleteAll(true);
                    Log := 'count=' + Format(RU.Count());
                    RU.Reset();
                end;
            'dallu':
                begin
                    RU.DeleteAll();
                    Log := 'count=' + Format(RU.Count());
                end;
            'imd':
                begin
                    RU.Init();
                    RU.Id := Row * 1000;
                    RU.Name := 'im' + Pos;
                    RU.Insert(true);
                    RU.Amount := 99;
                    RU.Modify(true);
                    RU.Get(Row);
                    RU.Delete(true);
                    Log := 'count=' + Format(RU.Count());
                end;
            'tmp':
                begin
                    TpU.Reset();
                    TpU.DeleteAll();
                    TpU.Init();
                    TpU.Id := Row * 10;
                    TpU.Name := 't1';
                    TpU.Insert(true);
                    TpU.Id := Row * 10 + 1;
                    TpU.Name := 't2';
                    TpU.Insert(true);
                    TpU.Id := Row * 10 + 2;
                    TpU.Name := 't3';
                    TpU.Insert(true);
                    TpU.Get(Row * 10);
                    TpU.Rename(Row * 10 + 5);
                    TpU.SetRange(Id, Row * 10 + 1);
                    TpU.ModifyAll(Name, 'tm', true);
                    TpU.Reset();
                    TpU.SetRange(Id, Row * 10 + 2);
                    TpU.DeleteAll(true);
                    TpU.Reset();
                    Log := 'count=' + Format(TpU.Count());
                    if TpU.FindSet() then
                        repeat
                            Log += ' ' + Format(TpU.Id) + ':' + TpU.Name;
                        until TpU.Next() = 0;
                    TpU.Reset();
                    TpU.DeleteAll();
                end;
        end;
        Mode.WriteLog(Kind + '-u-' + Pos + ':' + Log);
    end;
}

// Holder L: the record variables are locals of the procedures.
codeunit 78411 "GWM Ops L"
{
    procedure DoV(Kind: Text; Pos: Text)
    var
        Mode: Codeunit "GWM Mode";
        RV: Record "GWM V";
        TpV: Record "GWM V" temporary;
        Row: Integer;
        Log: Text;
    begin
        Row := Mode.RowOf(Pos);
        RV.Reset();
        case Kind of
            'ren':
                begin
                    RV.Get(Row);
                    RV.Rename(Row + 100);
                    Log := 'id=' + Format(RV.Id) + ' name=' + RV.Name;
                end;
            'mall':
                begin
                    RV.SetRange(Id, Row);
                    RV.ModifyAll(Name, 'ma' + Pos);
                    RV.ModifyAll(Amount, 5);
                    RV.FindFirst();
                    Log := 'name=' + RV.Name + ' amount=' + Format(RV.Amount);
                    RV.Reset();
                end;
            'mallt':
                begin
                    RV.SetRange(Id, Row);
                    RV.ModifyAll(Name, 'mt' + Pos, true);
                    RV.ModifyAll(Amount, 6, true);
                    RV.FindFirst();
                    Log := 'name=' + RV.Name + ' amount=' + Format(RV.Amount);
                    RV.Reset();
                end;
            'mallu':
                begin
                    RV.ModifyAll(Amount, 7 + Row);
                    RV.FindFirst();
                    Log := 'first=' + Format(RV.Id) + '/' + Format(RV.Amount) + ' count=' + Format(RV.Count());
                end;
            'dall':
                begin
                    RV.SetRange(Id, Row);
                    RV.DeleteAll();
                    Log := 'count=' + Format(RV.Count());
                    RV.Reset();
                end;
            'dallt':
                begin
                    RV.SetRange(Id, Row);
                    RV.DeleteAll(true);
                    Log := 'count=' + Format(RV.Count());
                    RV.Reset();
                end;
            'dallu':
                begin
                    RV.DeleteAll();
                    Log := 'count=' + Format(RV.Count());
                end;
            'imd':
                begin
                    RV.Init();
                    RV.Id := Row * 1000;
                    RV.Name := 'im' + Pos;
                    RV.Insert(true);
                    RV.Amount := 99;
                    RV.Modify(true);
                    RV.Get(Row);
                    RV.Delete(true);
                    Log := 'count=' + Format(RV.Count());
                end;
            'tmp':
                begin
                    TpV.Reset();
                    TpV.DeleteAll();
                    TpV.Init();
                    TpV.Id := Row * 10;
                    TpV.Name := 't1';
                    TpV.Insert(true);
                    TpV.Id := Row * 10 + 1;
                    TpV.Name := 't2';
                    TpV.Insert(true);
                    TpV.Id := Row * 10 + 2;
                    TpV.Name := 't3';
                    TpV.Insert(true);
                    TpV.Get(Row * 10);
                    TpV.Rename(Row * 10 + 5);
                    TpV.SetRange(Id, Row * 10 + 1);
                    TpV.ModifyAll(Name, 'tm', true);
                    TpV.Reset();
                    TpV.SetRange(Id, Row * 10 + 2);
                    TpV.DeleteAll(true);
                    TpV.Reset();
                    Log := 'count=' + Format(TpV.Count());
                    if TpV.FindSet() then
                        repeat
                            Log += ' ' + Format(TpV.Id) + ':' + TpV.Name;
                        until TpV.Next() = 0;
                    TpV.Reset();
                    TpV.DeleteAll();
                end;
        end;
        Mode.WriteLog(Kind + '-v-' + Pos + ':' + Log);
    end;

    procedure DoU(Kind: Text; Pos: Text)
    var
        Mode: Codeunit "GWM Mode";
        RU: Record "GWM U";
        TpU: Record "GWM U" temporary;
        Row: Integer;
        Log: Text;
    begin
        Row := Mode.RowOf(Pos);
        RU.Reset();
        case Kind of
            'ren':
                begin
                    RU.Get(Row);
                    RU.Rename(Row + 100);
                    Log := 'id=' + Format(RU.Id) + ' name=' + RU.Name;
                end;
            'mall':
                begin
                    RU.SetRange(Id, Row);
                    RU.ModifyAll(Name, 'ma' + Pos);
                    RU.ModifyAll(Amount, 5);
                    RU.FindFirst();
                    Log := 'name=' + RU.Name + ' amount=' + Format(RU.Amount);
                    RU.Reset();
                end;
            'mallt':
                begin
                    RU.SetRange(Id, Row);
                    RU.ModifyAll(Name, 'mt' + Pos, true);
                    RU.ModifyAll(Amount, 6, true);
                    RU.FindFirst();
                    Log := 'name=' + RU.Name + ' amount=' + Format(RU.Amount);
                    RU.Reset();
                end;
            'mallu':
                begin
                    RU.ModifyAll(Amount, 7 + Row);
                    RU.FindFirst();
                    Log := 'first=' + Format(RU.Id) + '/' + Format(RU.Amount) + ' count=' + Format(RU.Count());
                end;
            'dall':
                begin
                    RU.SetRange(Id, Row);
                    RU.DeleteAll();
                    Log := 'count=' + Format(RU.Count());
                    RU.Reset();
                end;
            'dallt':
                begin
                    RU.SetRange(Id, Row);
                    RU.DeleteAll(true);
                    Log := 'count=' + Format(RU.Count());
                    RU.Reset();
                end;
            'dallu':
                begin
                    RU.DeleteAll();
                    Log := 'count=' + Format(RU.Count());
                end;
            'imd':
                begin
                    RU.Init();
                    RU.Id := Row * 1000;
                    RU.Name := 'im' + Pos;
                    RU.Insert(true);
                    RU.Amount := 99;
                    RU.Modify(true);
                    RU.Get(Row);
                    RU.Delete(true);
                    Log := 'count=' + Format(RU.Count());
                end;
            'tmp':
                begin
                    TpU.Reset();
                    TpU.DeleteAll();
                    TpU.Init();
                    TpU.Id := Row * 10;
                    TpU.Name := 't1';
                    TpU.Insert(true);
                    TpU.Id := Row * 10 + 1;
                    TpU.Name := 't2';
                    TpU.Insert(true);
                    TpU.Id := Row * 10 + 2;
                    TpU.Name := 't3';
                    TpU.Insert(true);
                    TpU.Get(Row * 10);
                    TpU.Rename(Row * 10 + 5);
                    TpU.SetRange(Id, Row * 10 + 1);
                    TpU.ModifyAll(Name, 'tm', true);
                    TpU.Reset();
                    TpU.SetRange(Id, Row * 10 + 2);
                    TpU.DeleteAll(true);
                    TpU.Reset();
                    Log := 'count=' + Format(TpU.Count());
                    if TpU.FindSet() then
                        repeat
                            Log += ' ' + Format(TpU.Id) + ':' + TpU.Name;
                        until TpU.Next() = 0;
                    TpU.Reset();
                    TpU.DeleteAll();
                end;
        end;
        Mode.WriteLog(Kind + '-u-' + Pos + ':' + Log);
    end;

    procedure DoMisc(Kind: Text; Pos: Text)
    var
        Mode: Codeunit "GWM Mode";
        Log: Text;
        Value: Text;
    begin
        case Kind of
            'iso':
                Log := Iso(Pos, DataScope::Module);
            'isoc':
                Log := Iso(Pos, DataScope::Company);
            'seq':
                case Pos of
                    'p':
                        begin
                            NumberSequence.Insert('GWM SEQ', 10, 5);
                            Log := 'inserted';
                        end;
                    'b':
                        Log := 'n1=' + Format(NumberSequence.Next('GWM SEQ')) + ' n2=' + Format(NumberSequence.Next('GWM SEQ'));
                    else begin
                        Log := 'cur=' + Format(NumberSequence.Current('GWM SEQ'));
                        NumberSequence.Restart('GWM SEQ', 100);
                        Log += ' next=' + Format(NumberSequence.Next('GWM SEQ'));
                    end;
                end;
            'seqdel':
                case Pos of
                    'p':
                        begin
                            NumberSequence.Insert('GWM SEQ', 10, 5);
                            Log := 'next=' + Format(NumberSequence.Next('GWM SEQ'));
                        end;
                    'b':
                        begin
                            NumberSequence.Delete('GWM SEQ');
                            Log := 'deleted';
                        end;
                    else
                        Log := 'exists=' + Format(NumberSequence.Exists('GWM SEQ'));
                end;
        end;
        Mode.WriteLog(Kind + '-x-' + Pos + ':' + Log);
    end;

    local procedure Iso(Pos: Text; Scope: DataScope): Text
    var
        Value: Text;
        Log: Text;
    begin
        IsolatedStorage.Set('gwm-' + Pos, 'val-' + Pos, Scope);
        Log := 'set-' + Pos;
        if Pos = 'b' then begin
            if IsolatedStorage.Contains('gwm-p', Scope) then
                Log += ' del-p=' + Format(IsolatedStorage.Delete('gwm-p', Scope));
        end;
        if Pos = 'a' then begin
            IsolatedStorage.Get('gwm-b', Scope, Value);
            Log += ' get-b=' + Value;
        end;
        Log += ' has=' + Format(IsolatedStorage.Contains('gwm-p', Scope)) + Format(IsolatedStorage.Contains('gwm-b', Scope)) + Format(IsolatedStorage.Contains('gwm-a', Scope));
        exit(Log);
    end;
}

// Holder H: globals of a codeunit held in a global of GWM GL Post (level 2 below the run codeunit); it holds GWM Deep.
codeunit 78412 "GWM Held"
{
    var
        Deep: Codeunit "GWM Deep";
        RV: Record "GWM V";
        RU: Record "GWM U";
        TpV: Record "GWM V" temporary;
        TpU: Record "GWM U" temporary;

    procedure Write(Level: Text; T: Text; Kind: Text; Pos: Text)
    begin
        if Level = 'D' then begin
            Deep.Write(Level, T, Kind, Pos);
            exit;
        end;
        if T = 'v' then
            DoV(Kind, Pos)
        else
            DoU(Kind, Pos);
    end;

    procedure DoV(Kind: Text; Pos: Text)
    var
        Mode: Codeunit "GWM Mode";
        Row: Integer;
        Log: Text;
    begin
        Row := Mode.RowOf(Pos);
        RV.Reset();
        case Kind of
            'ren':
                begin
                    RV.Get(Row);
                    RV.Rename(Row + 100);
                    Log := 'id=' + Format(RV.Id) + ' name=' + RV.Name;
                end;
            'mall':
                begin
                    RV.SetRange(Id, Row);
                    RV.ModifyAll(Name, 'ma' + Pos);
                    RV.ModifyAll(Amount, 5);
                    RV.FindFirst();
                    Log := 'name=' + RV.Name + ' amount=' + Format(RV.Amount);
                    RV.Reset();
                end;
            'mallt':
                begin
                    RV.SetRange(Id, Row);
                    RV.ModifyAll(Name, 'mt' + Pos, true);
                    RV.ModifyAll(Amount, 6, true);
                    RV.FindFirst();
                    Log := 'name=' + RV.Name + ' amount=' + Format(RV.Amount);
                    RV.Reset();
                end;
            'mallu':
                begin
                    RV.ModifyAll(Amount, 7 + Row);
                    RV.FindFirst();
                    Log := 'first=' + Format(RV.Id) + '/' + Format(RV.Amount) + ' count=' + Format(RV.Count());
                end;
            'dall':
                begin
                    RV.SetRange(Id, Row);
                    RV.DeleteAll();
                    Log := 'count=' + Format(RV.Count());
                    RV.Reset();
                end;
            'dallt':
                begin
                    RV.SetRange(Id, Row);
                    RV.DeleteAll(true);
                    Log := 'count=' + Format(RV.Count());
                    RV.Reset();
                end;
            'dallu':
                begin
                    RV.DeleteAll();
                    Log := 'count=' + Format(RV.Count());
                end;
            'imd':
                begin
                    RV.Init();
                    RV.Id := Row * 1000;
                    RV.Name := 'im' + Pos;
                    RV.Insert(true);
                    RV.Amount := 99;
                    RV.Modify(true);
                    RV.Get(Row);
                    RV.Delete(true);
                    Log := 'count=' + Format(RV.Count());
                end;
            'tmp':
                begin
                    TpV.Reset();
                    TpV.DeleteAll();
                    TpV.Init();
                    TpV.Id := Row * 10;
                    TpV.Name := 't1';
                    TpV.Insert(true);
                    TpV.Id := Row * 10 + 1;
                    TpV.Name := 't2';
                    TpV.Insert(true);
                    TpV.Id := Row * 10 + 2;
                    TpV.Name := 't3';
                    TpV.Insert(true);
                    TpV.Get(Row * 10);
                    TpV.Rename(Row * 10 + 5);
                    TpV.SetRange(Id, Row * 10 + 1);
                    TpV.ModifyAll(Name, 'tm', true);
                    TpV.Reset();
                    TpV.SetRange(Id, Row * 10 + 2);
                    TpV.DeleteAll(true);
                    TpV.Reset();
                    Log := 'count=' + Format(TpV.Count());
                    if TpV.FindSet() then
                        repeat
                            Log += ' ' + Format(TpV.Id) + ':' + TpV.Name;
                        until TpV.Next() = 0;
                    TpV.Reset();
                    TpV.DeleteAll();
                end;
        end;
        Mode.WriteLog(Kind + '-v-' + Pos + ':' + Log);
    end;

    procedure DoU(Kind: Text; Pos: Text)
    var
        Mode: Codeunit "GWM Mode";
        Row: Integer;
        Log: Text;
    begin
        Row := Mode.RowOf(Pos);
        RU.Reset();
        case Kind of
            'ren':
                begin
                    RU.Get(Row);
                    RU.Rename(Row + 100);
                    Log := 'id=' + Format(RU.Id) + ' name=' + RU.Name;
                end;
            'mall':
                begin
                    RU.SetRange(Id, Row);
                    RU.ModifyAll(Name, 'ma' + Pos);
                    RU.ModifyAll(Amount, 5);
                    RU.FindFirst();
                    Log := 'name=' + RU.Name + ' amount=' + Format(RU.Amount);
                    RU.Reset();
                end;
            'mallt':
                begin
                    RU.SetRange(Id, Row);
                    RU.ModifyAll(Name, 'mt' + Pos, true);
                    RU.ModifyAll(Amount, 6, true);
                    RU.FindFirst();
                    Log := 'name=' + RU.Name + ' amount=' + Format(RU.Amount);
                    RU.Reset();
                end;
            'mallu':
                begin
                    RU.ModifyAll(Amount, 7 + Row);
                    RU.FindFirst();
                    Log := 'first=' + Format(RU.Id) + '/' + Format(RU.Amount) + ' count=' + Format(RU.Count());
                end;
            'dall':
                begin
                    RU.SetRange(Id, Row);
                    RU.DeleteAll();
                    Log := 'count=' + Format(RU.Count());
                    RU.Reset();
                end;
            'dallt':
                begin
                    RU.SetRange(Id, Row);
                    RU.DeleteAll(true);
                    Log := 'count=' + Format(RU.Count());
                    RU.Reset();
                end;
            'dallu':
                begin
                    RU.DeleteAll();
                    Log := 'count=' + Format(RU.Count());
                end;
            'imd':
                begin
                    RU.Init();
                    RU.Id := Row * 1000;
                    RU.Name := 'im' + Pos;
                    RU.Insert(true);
                    RU.Amount := 99;
                    RU.Modify(true);
                    RU.Get(Row);
                    RU.Delete(true);
                    Log := 'count=' + Format(RU.Count());
                end;
            'tmp':
                begin
                    TpU.Reset();
                    TpU.DeleteAll();
                    TpU.Init();
                    TpU.Id := Row * 10;
                    TpU.Name := 't1';
                    TpU.Insert(true);
                    TpU.Id := Row * 10 + 1;
                    TpU.Name := 't2';
                    TpU.Insert(true);
                    TpU.Id := Row * 10 + 2;
                    TpU.Name := 't3';
                    TpU.Insert(true);
                    TpU.Get(Row * 10);
                    TpU.Rename(Row * 10 + 5);
                    TpU.SetRange(Id, Row * 10 + 1);
                    TpU.ModifyAll(Name, 'tm', true);
                    TpU.Reset();
                    TpU.SetRange(Id, Row * 10 + 2);
                    TpU.DeleteAll(true);
                    TpU.Reset();
                    Log := 'count=' + Format(TpU.Count());
                    if TpU.FindSet() then
                        repeat
                            Log += ' ' + Format(TpU.Id) + ':' + TpU.Name;
                        until TpU.Next() = 0;
                    TpU.Reset();
                    TpU.DeleteAll();
                end;
        end;
        Mode.WriteLog(Kind + '-u-' + Pos + ':' + Log);
    end;
}

// Holder D: globals of a codeunit held by GWM Held (level 3 below the run codeunit).
codeunit 78413 "GWM Deep"
{
    var
        RV: Record "GWM V";
        RU: Record "GWM U";
        TpV: Record "GWM V" temporary;
        TpU: Record "GWM U" temporary;

    procedure Write(Level: Text; T: Text; Kind: Text; Pos: Text)
    begin
        if T = 'v' then
            DoV(Kind, Pos)
        else
            DoU(Kind, Pos);
    end;

    procedure DoV(Kind: Text; Pos: Text)
    var
        Mode: Codeunit "GWM Mode";
        Row: Integer;
        Log: Text;
    begin
        Row := Mode.RowOf(Pos);
        RV.Reset();
        case Kind of
            'ren':
                begin
                    RV.Get(Row);
                    RV.Rename(Row + 100);
                    Log := 'id=' + Format(RV.Id) + ' name=' + RV.Name;
                end;
            'mall':
                begin
                    RV.SetRange(Id, Row);
                    RV.ModifyAll(Name, 'ma' + Pos);
                    RV.ModifyAll(Amount, 5);
                    RV.FindFirst();
                    Log := 'name=' + RV.Name + ' amount=' + Format(RV.Amount);
                    RV.Reset();
                end;
            'mallt':
                begin
                    RV.SetRange(Id, Row);
                    RV.ModifyAll(Name, 'mt' + Pos, true);
                    RV.ModifyAll(Amount, 6, true);
                    RV.FindFirst();
                    Log := 'name=' + RV.Name + ' amount=' + Format(RV.Amount);
                    RV.Reset();
                end;
            'mallu':
                begin
                    RV.ModifyAll(Amount, 7 + Row);
                    RV.FindFirst();
                    Log := 'first=' + Format(RV.Id) + '/' + Format(RV.Amount) + ' count=' + Format(RV.Count());
                end;
            'dall':
                begin
                    RV.SetRange(Id, Row);
                    RV.DeleteAll();
                    Log := 'count=' + Format(RV.Count());
                    RV.Reset();
                end;
            'dallt':
                begin
                    RV.SetRange(Id, Row);
                    RV.DeleteAll(true);
                    Log := 'count=' + Format(RV.Count());
                    RV.Reset();
                end;
            'dallu':
                begin
                    RV.DeleteAll();
                    Log := 'count=' + Format(RV.Count());
                end;
            'imd':
                begin
                    RV.Init();
                    RV.Id := Row * 1000;
                    RV.Name := 'im' + Pos;
                    RV.Insert(true);
                    RV.Amount := 99;
                    RV.Modify(true);
                    RV.Get(Row);
                    RV.Delete(true);
                    Log := 'count=' + Format(RV.Count());
                end;
            'tmp':
                begin
                    TpV.Reset();
                    TpV.DeleteAll();
                    TpV.Init();
                    TpV.Id := Row * 10;
                    TpV.Name := 't1';
                    TpV.Insert(true);
                    TpV.Id := Row * 10 + 1;
                    TpV.Name := 't2';
                    TpV.Insert(true);
                    TpV.Id := Row * 10 + 2;
                    TpV.Name := 't3';
                    TpV.Insert(true);
                    TpV.Get(Row * 10);
                    TpV.Rename(Row * 10 + 5);
                    TpV.SetRange(Id, Row * 10 + 1);
                    TpV.ModifyAll(Name, 'tm', true);
                    TpV.Reset();
                    TpV.SetRange(Id, Row * 10 + 2);
                    TpV.DeleteAll(true);
                    TpV.Reset();
                    Log := 'count=' + Format(TpV.Count());
                    if TpV.FindSet() then
                        repeat
                            Log += ' ' + Format(TpV.Id) + ':' + TpV.Name;
                        until TpV.Next() = 0;
                    TpV.Reset();
                    TpV.DeleteAll();
                end;
        end;
        Mode.WriteLog(Kind + '-v-' + Pos + ':' + Log);
    end;

    procedure DoU(Kind: Text; Pos: Text)
    var
        Mode: Codeunit "GWM Mode";
        Row: Integer;
        Log: Text;
    begin
        Row := Mode.RowOf(Pos);
        RU.Reset();
        case Kind of
            'ren':
                begin
                    RU.Get(Row);
                    RU.Rename(Row + 100);
                    Log := 'id=' + Format(RU.Id) + ' name=' + RU.Name;
                end;
            'mall':
                begin
                    RU.SetRange(Id, Row);
                    RU.ModifyAll(Name, 'ma' + Pos);
                    RU.ModifyAll(Amount, 5);
                    RU.FindFirst();
                    Log := 'name=' + RU.Name + ' amount=' + Format(RU.Amount);
                    RU.Reset();
                end;
            'mallt':
                begin
                    RU.SetRange(Id, Row);
                    RU.ModifyAll(Name, 'mt' + Pos, true);
                    RU.ModifyAll(Amount, 6, true);
                    RU.FindFirst();
                    Log := 'name=' + RU.Name + ' amount=' + Format(RU.Amount);
                    RU.Reset();
                end;
            'mallu':
                begin
                    RU.ModifyAll(Amount, 7 + Row);
                    RU.FindFirst();
                    Log := 'first=' + Format(RU.Id) + '/' + Format(RU.Amount) + ' count=' + Format(RU.Count());
                end;
            'dall':
                begin
                    RU.SetRange(Id, Row);
                    RU.DeleteAll();
                    Log := 'count=' + Format(RU.Count());
                    RU.Reset();
                end;
            'dallt':
                begin
                    RU.SetRange(Id, Row);
                    RU.DeleteAll(true);
                    Log := 'count=' + Format(RU.Count());
                    RU.Reset();
                end;
            'dallu':
                begin
                    RU.DeleteAll();
                    Log := 'count=' + Format(RU.Count());
                end;
            'imd':
                begin
                    RU.Init();
                    RU.Id := Row * 1000;
                    RU.Name := 'im' + Pos;
                    RU.Insert(true);
                    RU.Amount := 99;
                    RU.Modify(true);
                    RU.Get(Row);
                    RU.Delete(true);
                    Log := 'count=' + Format(RU.Count());
                end;
            'tmp':
                begin
                    TpU.Reset();
                    TpU.DeleteAll();
                    TpU.Init();
                    TpU.Id := Row * 10;
                    TpU.Name := 't1';
                    TpU.Insert(true);
                    TpU.Id := Row * 10 + 1;
                    TpU.Name := 't2';
                    TpU.Insert(true);
                    TpU.Id := Row * 10 + 2;
                    TpU.Name := 't3';
                    TpU.Insert(true);
                    TpU.Get(Row * 10);
                    TpU.Rename(Row * 10 + 5);
                    TpU.SetRange(Id, Row * 10 + 1);
                    TpU.ModifyAll(Name, 'tm', true);
                    TpU.Reset();
                    TpU.SetRange(Id, Row * 10 + 2);
                    TpU.DeleteAll(true);
                    TpU.Reset();
                    Log := 'count=' + Format(TpU.Count());
                    if TpU.FindSet() then
                        repeat
                            Log += ' ' + Format(TpU.Id) + ':' + TpU.Name;
                        until TpU.Next() = 0;
                    TpU.Reset();
                    TpU.DeleteAll();
                end;
        end;
        Mode.WriteLog(Kind + '-u-' + Pos + ':' + Log);
    end;
}

