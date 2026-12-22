// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-consistent-method
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/codeunit/codeunit-run-method
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-commitbehavior-attribute
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own objects 88447-88467 (GRV Kind, GRV Act Type, GRV X, GRV Y, GRV W, GRV D,
//   GRV A3, GRV S2, GRV Order Card, GRV Invoice Card, GRV Credit Memo Card, GRV Return Order Card, GRV Mode, GRV Steps, GRV Inner D,
//   GRV Inner A3, GRV Inner S2, GRV Preview, GRV YesNo, GRV Tests, GRV W Holder)
// Probe: from al-runner issue 9469 (guarded Codeunit.Run with Consistent(false), follow-up of ConsistentGuardedRunRecTwoKey.al and
//   ConsistentGuardedRunPageConst.al). The posting preview flow: a page action or the test calls a "Yes/No" codeunit's Preview(Rec),
//   which binds itself and calls Preview(Subscriber, RecVar) of a preview codeunit; its [CommitBehavior(CommitBehavior::Error)]
//   procedure raises an integration event; the bound subscriber copies RecVar into a local record and runs the inner codeunit
//   guarded (Result := Inner.Run(Rec)); then the preview codeunit logs the result, calls Consistent(true) on a new variable of the
//   preview state table (the StopPreviewMode shape) and raises Error('END').
// Area: the cells (the preview under asserterror; then a Commit in the caller; then the durable rows):
//   - Doc_<Page>_Again / _AgainLifted: the argument is the Rec of a Document page on GRV D (key: Doc Kind Enum, No. Code) whose
//     SourceTableView is where("Doc Kind" = filter(<member>)), member Order (1), Invoice (2), Credit Memo (3) or Return Order (5),
//     and whose OnOpenPage sets SetRange("Date Filter", 0D, WorkDate()); the page is opened by Page.Run(Page, Rec) under Trap
//     (InvoiceTpFilter: OpenEdit and the TestPage filter No. = 1 instead). Steps: Again = startx,fya,fyc,err; AgainLifted =
//     startx,fwa,twa,fwa,twa,fya,fyc,err (W is marked and lifted twice by the same variable before).
//     Two variables of GRV W (each page): _AgainLiftedTwoVars = startx,fwa,twa,fwb,twb,fya,fyc,err (two locals);
//     _AgainLiftedTwoHolders = startx,hfa,hta,hfb,htb,fya,fyc,err (the global W of two instances of GRV W Holder, the shape of
//     two posting codeunit instances with their own global entry record). Invoice only: _AgainLiftedTwoHoldersInterleaved =
//     startx,hfa,hfb,hta,htb,fya,fyc,err; _AgainLiftedTwoVarsTwoRows = startx,iwa1,iwb2,fwa,twa,fwb,twb,fya,fyc,err.
//   - A3_ThreeKey_ReleasedThenHeld: the argument is a GRV A3 record (key: Activity Type Enum, No. Code, Line No. Integer) with
//     SetRange("Source Type", 39), SetRange("Source No.", 'S1'), SetRange("Activity Type", Put-away), called from the test.
//     Steps startx,txb,fya,err. A3_ThreeKeyInvt_ReleasedThenHeld: the same with SetRange("Activity Type", "Invt. Put-away") (4).
//   - S2_KeyFirst_AgainThenHeld / _StartAgainThenHeld: the argument is a GRV S2 record (key: No. Code, Line No. Integer) with
//     SetRange("No.", '1'), called from the test. Steps fxa,txb,fxc,fya,err / startx,txb,fxc,fya,err.
//   - D_NoFilter_CommitProhibited: the argument is a GRV D record without a filter, called from the test. Steps startx,fya,commit.
//   - Post_InvoiceCard_CommitThenFieldError: not the preview: the Invoice card's Post action calls a table procedure of GRV D that
//     runs the inner codeunit guarded on Rec (if not Codeunit.Run(Inner, Rec)), with no CommitBehavior; the page is opened with
//     OpenEdit and GoToRecord. Steps commit,fwa,twa,fwa,ferr (ferr = FieldError on a GRV Y record). Post_InvoiceCard_TwoCommits
//     ThenFieldError: commit,commit,fwa,twa,fwa,ferr; Post_InvoiceCard_CommitAfterLiftThenFieldError: commit,fwa,twa,commit,fwa,ferr.
//     The same three with the end mark set by another variable than the lifted one: ...OtherVariable (fwb instead of the last fwa)
//     and ...OtherHolder (hfa,hta lift, hfb marks at the end).
//   Steps: startx = insert a row into GRV X and Consistent(false) on that local variable (gone when the step returns);
//   fxa/fxc/fya/fyc/fwa/fwb = Consistent(false) on the variable XA/XC/YA/YC/WA/WB; txb/twa/twb = Consistent(true) on XB/WA/WB;
//   hfa/hfb = Consistent(false) and hta/htb = Consistent(true) on the global W of the holder instance HA/HB; iwa1/iwb2 = insert
//   GRV W row 1/2 through WA/WB; commit = Commit();
//   err = Error('inner failed'); ferr = YA.FieldError(Name). The step variables are locals of the step procedure.
//   Each cell reads: the error the asserterror sees, the log (the inner codeunit's view of the argument, the run's return value,
//   last error text and code, the argument's view after the run), the error of a later Commit, and the durable rows.
// What BC did: every cell: the guarded run returns false, the error stays Dialog-coded inside the run's last error, the caller's
//   asserterror sees END (the page cells as TestWrapped:Dialog), a later Commit in the caller works (END, Dialog), and no write of the
//   run is durable (x=0); the argument keeps the caller's filters and FilterGroup 0 after the run.
//   - Doc, A3 (Put-away and Invt. Put-away), S2 cells: run=No, text 'inner failed', code Dialog; marks held at the end or
//     lifted before do not change it, also when two different variables of GRV W (two locals, two holder instances,
//     interleaved, on two different rows) set and lift the marks.
//   - D_NoFilter_CommitProhibited: the Commit inside the run under the caller's CommitBehavior Error ends the run with run=No,
//     text 'Commit is prohibited in the current scope. ...', code DB:Ok.
//   - Post_InvoiceCard_CommitThenFieldError: no CommitBehavior; the Commit inside the run works, then the FieldError ends the run
//     with run=No, code NCLCSRTS:TableErrorStr. The same with two Commits before the marks (TwoCommits) and with the second Commit
//     after the lift (CommitAfterLift), and in all three when the end mark comes from another variable than the lifted one.
//   The log shows the work date as WORKDATE (it differs between BC builds).
// local object: the tests must commit (a guarded Codeunit.Run commits), and the preview flow is the code under test.
// BC versions: 27.5, 28.5, 29.0

enum 88447 "GRV Kind"
{
    Extensible = false;

    value(0; Quote) { }
    value(1; Order) { }
    value(2; Invoice) { }
    value(3; "Credit Memo") { }
    value(4; "Blanket Order") { }
    value(5; "Return Order") { }
}

enum 88448 "GRV Act Type"
{
    Extensible = false;

    value(0; " ") { }
    value(1; "Put-away") { }
    value(2; Pick) { }
    value(3; Movement) { }
    value(4; "Invt. Put-away") { }
}

table 88449 "GRV X"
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

table 88450 "GRV Y"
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

table 88451 "GRV W"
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

table 88452 "GRV D"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc Kind"; Enum "GRV Kind") { }
        field(2; "No."; Code[20]) { }
        field(3; Name; Text[30]) { }
        field(4; "Date Filter"; Date) { FieldClass = FlowFilter; }
    }

    keys
    {
        key(PK; "Doc Kind", "No.") { Clustered = true; }
    }

    // The SendToPosting shape: the guarded run on the record itself, without a CommitBehavior.
    procedure SendToPosting()
    var
        Mode: Codeunit "GRV Mode";
        RecRef: RecordRef;
        Ok: Boolean;
    begin
        Ok := Codeunit.Run(Codeunit::"GRV Inner D", Rec);
        Mode.Log('run=' + Format(Ok));
        Mode.Log('text=' + GetLastErrorText());
        Mode.Log('code=' + GetLastErrorCode());
        RecRef.GetTable(Rec);
        Mode.Log('arg ' + Mode.Describe(RecRef, Rec.FilterGroup()) + ' name=' + Rec.Name);
        ClearLastError();
        Error('END');
    end;
}

table 88453 "GRV A3"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Activity Type"; Enum "GRV Act Type") { }
        field(2; "No."; Code[20]) { }
        field(3; "Line No."; Integer) { }
        field(4; "Source Type"; Integer) { }
        field(5; "Source No."; Code[20]) { }
        field(6; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "Activity Type", "No.", "Line No.") { Clustered = true; }
    }
}

table 88454 "GRV S2"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "No.", "Line No.") { Clustered = true; }
    }
}

page 88455 "GRV Order Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "GRV D";
    SourceTableView = where("Doc Kind" = filter(Order));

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
                    YesNo: Codeunit "GRV YesNo";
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

page 88456 "GRV Invoice Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "GRV D";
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
                    YesNo: Codeunit "GRV YesNo";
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

page 88457 "GRV Credit Memo Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "GRV D";
    SourceTableView = where("Doc Kind" = filter("Credit Memo"));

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
                    YesNo: Codeunit "GRV YesNo";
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

page 88458 "GRV Return Order Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "GRV D";
    SourceTableView = where("Doc Kind" = filter("Return Order"));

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
                    YesNo: Codeunit "GRV YesNo";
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

// The steps, the argument kind and a log (a SingleInstance codeunit is not rolled back).
codeunit 88459 "GRV Mode"
{
    SingleInstance = true;

    var
        Steps: Text;
        Kind: Text;
        LogText: Text;

    procedure Set(NewSteps: Text; NewKind: Text)
    begin
        Steps := NewSteps;
        Kind := NewKind;
        LogText := '';
    end;

    procedure GetSteps(): Text
    begin
        exit(Steps);
    end;

    procedure GetKind(): Text
    begin
        exit(Kind);
    end;

    procedure Log(Line: Text)
    begin
        LogText += Line + ';';
    end;

    procedure GetLog(): Text
    begin
        exit(LogText);
    end;

    // The filter state of a record: the FilterGroup it reports, the filters of groups 0, 1, 2, 4, 6 and the filtered count.
    procedure Describe(var RecRef: RecordRef; Fg: Integer): Text
    var
        Groups: List of [Integer];
        G: Integer;
        Original: Integer;
        Result: Text;
    begin
        Groups.Add(0);
        Groups.Add(1);
        Groups.Add(2);
        Groups.Add(4);
        Groups.Add(6);
        Original := RecRef.FilterGroup();
        Result := 'fg=' + Format(Fg);
        foreach G in Groups do begin
            RecRef.FilterGroup(G);
            Result += ' g' + Format(G) + '=[' + RecRef.GetFilters() + ']';
        end;
        RecRef.FilterGroup(Original);
        Result += ' count=' + Format(RecRef.Count());
        // The work date differs between BC builds: the log shows it as WORKDATE.
        Result := Result.Replace(Format(WorkDate()), 'WORKDATE');
        exit(Result);
    end;
}

// The step interpreter: runs the steps of "GRV Mode", comma separated (see the header).
codeunit 88460 "GRV Steps"
{
    procedure DoSteps()
    var
        Mode: Codeunit "GRV Mode";
        XA: Record "GRV X";
        XB: Record "GRV X";
        XC: Record "GRV X";
        YA: Record "GRV Y";
        YC: Record "GRV Y";
        WA: Record "GRV W";
        WB: Record "GRV W";
        HA: Codeunit "GRV W Holder";
        HB: Codeunit "GRV W Holder";
        Step: Text;
    begin
        foreach Step in Mode.GetSteps().Split(',') do
            case Step of
                'startx':
                    StartX();
                'fxa':
                    XA.Consistent(false);
                'fxc':
                    XC.Consistent(false);
                'txb':
                    XB.Consistent(true);
                'fya':
                    YA.Consistent(false);
                'fyc':
                    YC.Consistent(false);
                'fwa':
                    WA.Consistent(false);
                'twa':
                    WA.Consistent(true);
                'fwb':
                    WB.Consistent(false);
                'twb':
                    WB.Consistent(true);
                'iwa1':
                    InsertW(WA, 1);
                'iwb2':
                    InsertW(WB, 2);
                'hfa':
                    HA.Mark();
                'hta':
                    HA.Lift();
                'hfb':
                    HB.Mark();
                'htb':
                    HB.Lift();
                'commit':
                    Commit();
                'err':
                    Error('inner failed');
                'ferr':
                    begin
                        YA.Get(1);
                        YA.FieldError(Name);
                    end;
            end;
    end;

    // Puts the variable on its own new row of GRV W (the two variables then point at different rows).
    local procedure InsertW(var W: Record "GRV W"; Id: Integer)
    begin
        W.Init();
        W.Id := Id;
        W.Name := 'w';
        W.Insert();
    end;

    // The preview state shape: insert a row and mark the table from a local variable that is gone when the procedure returns.
    local procedure StartX()
    var
        X: Record "GRV X";
    begin
        X.Init();
        X.Id := 50;
        X.Name := 'state';
        X.Insert();
        X.Consistent(false);
    end;
}

// One instance holds its own global GRV W variable (the shape of a posting codeunit's global entry record): two instances
// mark and lift GRV W through two different variables.
codeunit 88467 "GRV W Holder"
{
    var
        W: Record "GRV W";

    procedure Mark()
    begin
        W.Consistent(false);
    end;

    procedure Lift()
    begin
        W.Consistent(true);
    end;
}

// The inner codeunit for a record of GRV D. It logs the filter state of its argument, then runs the steps.
codeunit 88461 "GRV Inner D"
{
    TableNo = "GRV D";

    trigger OnRun()
    var
        Steps: Codeunit "GRV Steps";
        Mode: Codeunit "GRV Mode";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Rec);
        Mode.Log('inner ' + Mode.Describe(RecRef, Rec.FilterGroup()) + ' name=' + Rec.Name);
        Steps.DoSteps();
    end;
}

// The inner codeunit for a record of GRV A3. It logs the filter state of its argument, then runs the steps.
codeunit 88462 "GRV Inner A3"
{
    TableNo = "GRV A3";

    trigger OnRun()
    var
        Steps: Codeunit "GRV Steps";
        Mode: Codeunit "GRV Mode";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Rec);
        Mode.Log('inner ' + Mode.Describe(RecRef, Rec.FilterGroup()) + ' name=' + Rec.Name);
        Steps.DoSteps();
    end;
}

// The inner codeunit for a record of GRV S2. It logs the filter state of its argument, then runs the steps.
codeunit 88463 "GRV Inner S2"
{
    TableNo = "GRV S2";

    trigger OnRun()
    var
        Steps: Codeunit "GRV Steps";
        Mode: Codeunit "GRV Mode";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Rec);
        Mode.Log('inner ' + Mode.Describe(RecRef, Rec.FilterGroup()) + ' name=' + Rec.Name);
        Steps.DoSteps();
    end;
}

// The preview codeunit: Preview -> PreviewStart (CommitBehavior Error) -> RunPreview -> the OnRunPreview event; after the run it logs
// the result, ends the preview state with Consistent(true) on a new variable of GRV X, and raises Error('END').
codeunit 88464 "GRV Preview"
{
    procedure Preview(Subscriber: Variant; RecVar: Variant)
    begin
        PreviewStart(Subscriber, RecVar);
    end;

    [CommitBehavior(CommitBehavior::Error)]
    local procedure PreviewStart(Subscriber: Variant; RecVar: Variant)
    var
        Mode: Codeunit "GRV Mode";
        RunResult: Boolean;
    begin
        RunResult := RunPreview(Subscriber, RecVar);
        Mode.Log('run=' + Format(RunResult));
        Mode.Log('text=' + GetLastErrorText());
        Mode.Log('code=' + GetLastErrorCode());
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
        X: Record "GRV X";
    begin
        X.Consistent(true);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    begin
    end;
}

// The "Yes/No" codeunit: binds an instance of itself and calls the preview; its subscriber copies RecVar and runs the inner
// codeunit guarded.
codeunit 88465 "GRV YesNo"
{
    EventSubscriberInstance = Manual;

    procedure Preview(var D: Record "GRV D")
    var
        GRVPreview: Codeunit "GRV Preview";
        YesNo: Codeunit "GRV YesNo";
    begin
        BindSubscription(YesNo);
        GRVPreview.Preview(YesNo, D);
    end;

    procedure PreviewA3(var A3: Record "GRV A3")
    var
        GRVPreview: Codeunit "GRV Preview";
        YesNo: Codeunit "GRV YesNo";
    begin
        BindSubscription(YesNo);
        GRVPreview.Preview(YesNo, A3);
    end;

    procedure PreviewS2(var S2: Record "GRV S2")
    var
        GRVPreview: Codeunit "GRV Preview";
        YesNo: Codeunit "GRV YesNo";
    begin
        BindSubscription(YesNo);
        GRVPreview.Preview(YesNo, S2);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"GRV Preview", 'OnRunPreview', '', false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        D: Record "GRV D";
        A3: Record "GRV A3";
        S2: Record "GRV S2";
        InnerD: Codeunit "GRV Inner D";
        InnerA3: Codeunit "GRV Inner A3";
        InnerS2: Codeunit "GRV Inner S2";
        Mode: Codeunit "GRV Mode";
        RecRef: RecordRef;
    begin
        case Mode.GetKind() of
            'd':
                begin
                    D.Copy(RecVar);
                    Result := InnerD.Run(D);
                    RecRef.GetTable(D);
                    Mode.Log('arg ' + Mode.Describe(RecRef, D.FilterGroup()) + ' name=' + D.Name);
                end;
            'a3':
                begin
                    A3.Copy(RecVar);
                    Result := InnerA3.Run(A3);
                    RecRef.GetTable(A3);
                    Mode.Log('arg ' + Mode.Describe(RecRef, A3.FilterGroup()) + ' name=' + A3.Name);
                end;
            's2':
                begin
                    S2.Copy(RecVar);
                    Result := InnerS2.Run(S2);
                    RecRef.GetTable(S2);
                    Mode.Log('arg ' + Mode.Describe(RecRef, S2.FilterGroup()) + ' name=' + S2.Name);
                end;
        end;
    end;
}

codeunit 88466 "GRV Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "GRV Mode";

    // Every cell starts with committed rows: GRV D (Order, 1) o1, (Invoice, 1) i1, (Invoice, 2) i2, (Credit Memo, 1) c1,
    // (Return Order, 1) r1; GRV A3 (Put-away, 1, 10000, S1) caller, (Put-away, 1, 20000, S1) line2, (Pick, 1, 10000, S1) twin,
    // (Put-away, 2, 10000, S2) other,
    // (Invt. Put-away, 1, 10000, S1) invt, (Invt. Put-away, 1, 20000, S1) invt2; GRV S2 (1, 10000) caller, (1, 20000) line2, (2, 10000) other; GRV Y 1 'y1'.
    local procedure Initialize(Steps: Text; Kind: Text)
    var
        X: Record "GRV X";
        Y: Record "GRV Y";
        W: Record "GRV W";
        D: Record "GRV D";
        A3: Record "GRV A3";
        S2: Record "GRV S2";
    begin
        X.Consistent(true);
        Y.Consistent(true);
        W.Consistent(true);
        X.DeleteAll();
        Y.DeleteAll();
        W.DeleteAll();
        D.DeleteAll();
        A3.DeleteAll();
        S2.DeleteAll();
        InsertD(D."Doc Kind"::Order, '1', 'o1');
        InsertD(D."Doc Kind"::Invoice, '1', 'i1');
        InsertD(D."Doc Kind"::Invoice, '2', 'i2');
        InsertD(D."Doc Kind"::"Credit Memo", '1', 'c1');
        InsertD(D."Doc Kind"::"Return Order", '1', 'r1');
        InsertA3(A3."Activity Type"::"Put-away", '1', 10000, 'S1', 'caller');
        InsertA3(A3."Activity Type"::"Put-away", '1', 20000, 'S1', 'line2');
        InsertA3(A3."Activity Type"::Pick, '1', 10000, 'S1', 'twin');
        InsertA3(A3."Activity Type"::"Put-away", '2', 10000, 'S2', 'other');
        InsertA3(A3."Activity Type"::"Invt. Put-away", '1', 10000, 'S1', 'invt');
        InsertA3(A3."Activity Type"::"Invt. Put-away", '1', 20000, 'S1', 'invt2');
        InsertS2('1', 10000, 'caller');
        InsertS2('1', 20000, 'line2');
        InsertS2('2', 10000, 'other');
        Y.Init();
        Y.Id := 1;
        Y.Name := 'y1';
        Y.Insert();
        Commit();
        ClearLastError();
        Mode.Set(Steps, Kind);
    end;

    local procedure InsertD(DocKind: Enum "GRV Kind"; No: Code[20]; NewName: Text[30])
    var
        D: Record "GRV D";
    begin
        D.Init();
        D."Doc Kind" := DocKind;
        D."No." := No;
        D.Name := NewName;
        D.Insert();
    end;

    local procedure InsertA3(ActivityType: Enum "GRV Act Type"; No: Code[20]; LineNo: Integer; SourceNo: Code[20]; NewName: Text[30])
    var
        A3: Record "GRV A3";
    begin
        A3.Init();
        A3."Activity Type" := ActivityType;
        A3."No." := No;
        A3."Line No." := LineNo;
        A3."Source Type" := 39;
        A3."Source No." := SourceNo;
        A3.Name := NewName;
        A3.Insert();
    end;

    local procedure InsertS2(No: Code[20]; LineNo: Integer; NewName: Text[30])
    var
        S2: Record "GRV S2";
    begin
        S2.Init();
        S2."No." := No;
        S2."Line No." := LineNo;
        S2.Name := NewName;
        S2.Insert();
    end;

    // The rows a commit made durable: an unrelated error undoes every write since the last commit.
    local procedure DurableRows(): Text
    var
        X: Record "GRV X";
        Y: Record "GRV Y";
        W: Record "GRV W";
        D: Record "GRV D";
        A3: Record "GRV A3";
        S2: Record "GRV S2";
    begin
        asserterror Error('unrelated');
        ClearLastError();
        exit(StrSubstNo('x=%1 y=%2 w=%3 d=%4 a3=%5 s2=%6', X.Count(), Y.Count(), W.Count(), D.Count(), A3.Count(), S2.Count()));
    end;

    local procedure CommitThenEnd()
    begin
        Commit();
        Error('END');
    end;

    // Opens the Document page of the cell and invokes Preview (or Post).
    local procedure DocThenEnd(Shape: Text)
    var
        D: Record "GRV D";
        OrderCard: TestPage "GRV Order Card";
        InvoiceCard: TestPage "GRV Invoice Card";
        CreditMemoCard: TestPage "GRV Credit Memo Card";
        ReturnOrderCard: TestPage "GRV Return Order Card";
    begin
        case Shape of
            'Order':
                begin
                    D.Get(D."Doc Kind"::Order, '1');
                    OrderCard.Trap();
                    Page.Run(Page::"GRV Order Card", D);
                    OrderCard.Preview.Invoke();
                end;
            'Invoice':
                begin
                    D.Get(D."Doc Kind"::Invoice, '1');
                    InvoiceCard.Trap();
                    Page.Run(Page::"GRV Invoice Card", D);
                    InvoiceCard.Preview.Invoke();
                end;
            'CreditMemo':
                begin
                    D.Get(D."Doc Kind"::"Credit Memo", '1');
                    CreditMemoCard.Trap();
                    Page.Run(Page::"GRV Credit Memo Card", D);
                    CreditMemoCard.Preview.Invoke();
                end;
            'ReturnOrder':
                begin
                    D.Get(D."Doc Kind"::"Return Order", '1');
                    ReturnOrderCard.Trap();
                    Page.Run(Page::"GRV Return Order Card", D);
                    ReturnOrderCard.Preview.Invoke();
                end;
            'InvoiceTpFilter':
                begin
                    InvoiceCard.OpenEdit();
                    InvoiceCard.Filter.SetFilter("No.", '1');
                    InvoiceCard.Preview.Invoke();
                end;
            'PostInvoice':
                begin
                    D.Get(D."Doc Kind"::Invoice, '1');
                    InvoiceCard.OpenEdit();
                    InvoiceCard.GoToRecord(D);
                    InvoiceCard.Post.Invoke();
                end;
        end;
        Error('NOT REACHED');
    end;

    // Hands a record from the test to the preview.
    local procedure RecThenEnd(Shape: Text)
    var
        D: Record "GRV D";
        A3: Record "GRV A3";
        S2: Record "GRV S2";
        YesNo: Codeunit "GRV YesNo";
    begin
        case Shape of
            'ThreeKey':
                begin
                    A3.SetRange("Source Type", 39);
                    A3.SetRange("Source No.", 'S1');
                    A3.SetRange("Activity Type", A3."Activity Type"::"Put-away");
                    A3.FindFirst();
                    YesNo.PreviewA3(A3);
                end;
            'ThreeKeyInvt':
                begin
                    A3.SetRange("Source Type", 39);
                    A3.SetRange("Source No.", 'S1');
                    A3.SetRange("Activity Type", A3."Activity Type"::"Invt. Put-away");
                    A3.FindFirst();
                    YesNo.PreviewA3(A3);
                end;
            'KeyFirst':
                begin
                    S2.SetRange("No.", '1');
                    S2.FindFirst();
                    YesNo.PreviewS2(S2);
                end;
            'NoFilter':
                begin
                    D.Get(D."Doc Kind"::Invoice, '1');
                    YesNo.Preview(D);
                end;
        end;
        Error('NOT REACHED');
    end;

    local procedure Cell(var Observer: Codeunit "Probe Observer"; Kind: Text; Shape: Text; Steps: Text)
    begin
        Initialize(Steps, Kind);
        if Kind = 'd' then
            asserterror DocThenEnd(Shape)
        else
            asserterror RecThenEnd(Shape);
        Observer.ObserveError('run end');
        Observer.Observe('log', Mode.GetLog());
        asserterror CommitThenEnd();
        Observer.ObserveError('commit');
        Observer.Observe('durable rows', DurableRows());
    end;

    // The doc cells hand the page's Rec (kind 'd'); the D_NoFilter cell hands a GRV D record from the test (kind 'dr').
    local procedure RecCell(var Observer: Codeunit "Probe Observer"; Kind: Text; Shape: Text; Steps: Text)
    begin
        Initialize(Steps, Kind);
        if Kind = 'dr' then
            Mode.Set(Steps, 'd');
        asserterror RecThenEnd(Shape);
        Observer.ObserveError('run end');
        Observer.Observe('log', Mode.GetLog());
        asserterror CommitThenEnd();
        Observer.ObserveError('commit');
        Observer.Observe('durable rows', DurableRows());
    end;

    [Test]
    procedure Doc_Order_Again()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'Order', 'startx,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Order] g4=[] g6=[] count=1 name=o1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Order] g4=[] g6=[] count=1 name=o1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_Order_AgainLifted()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'Order', 'startx,fwa,twa,fwa,twa,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Order] g4=[] g6=[] count=1 name=o1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Order] g4=[] g6=[] count=1 name=o1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_Invoice_Again()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'Invoice', 'startx,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_Invoice_AgainLifted()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'Invoice', 'startx,fwa,twa,fwa,twa,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_CreditMemo_Again()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'CreditMemo', 'startx,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Credit Memo] g4=[] g6=[] count=1 name=c1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Credit Memo] g4=[] g6=[] count=1 name=c1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_CreditMemo_AgainLifted()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'CreditMemo', 'startx,fwa,twa,fwa,twa,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Credit Memo] g4=[] g6=[] count=1 name=c1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Credit Memo] g4=[] g6=[] count=1 name=c1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_ReturnOrder_Again()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'ReturnOrder', 'startx,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Return Order] g4=[] g6=[] count=1 name=r1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Return Order] g4=[] g6=[] count=1 name=r1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_ReturnOrder_AgainLifted()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'ReturnOrder', 'startx,fwa,twa,fwa,twa,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Return Order] g4=[] g6=[] count=1 name=r1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Return Order] g4=[] g6=[] count=1 name=r1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_InvoiceTpFilter_Again()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'InvoiceTpFilter', 'startx,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[No.: 1, Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=1 name=i1;arg fg=0 g0=[No.: 1, Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=1 name=i1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_InvoiceTpFilter_AgainLifted()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'InvoiceTpFilter', 'startx,fwa,twa,fwa,twa,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[No.: 1, Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=1 name=i1;arg fg=0 g0=[No.: 1, Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=1 name=i1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure A3_ThreeKey_ReleasedThenHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RecCell(Observer, 'a3', 'ThreeKey', 'startx,txb,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Put-away, Source Type: 39, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=caller;arg fg=0 g0=[Activity Type: Put-away, Source Type: 39, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=caller;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure A3_ThreeKeyInvt_ReleasedThenHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RecCell(Observer, 'a3', 'ThreeKeyInvt', 'startx,txb,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Invt. Put-away, Source Type: 39, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=invt;arg fg=0 g0=[Activity Type: Invt. Put-away, Source Type: 39, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=invt;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure S2_KeyFirst_AgainThenHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RecCell(Observer, 's2', 'KeyFirst', 'fxa,txb,fxc,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[No.: 1] g1=[] g2=[] g4=[] g6=[] count=2 name=caller;arg fg=0 g0=[No.: 1] g1=[] g2=[] g4=[] g6=[] count=2 name=caller;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure S2_KeyFirst_StartAgainThenHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RecCell(Observer, 's2', 'KeyFirst', 'startx,txb,fxc,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[No.: 1] g1=[] g2=[] g4=[] g6=[] count=2 name=caller;arg fg=0 g0=[No.: 1] g1=[] g2=[] g4=[] g6=[] count=2 name=caller;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure D_NoFilter_CommitProhibited()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RecCell(Observer, 'dr', 'NoFilter', 'startx,fya,commit');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[] g1=[] g2=[] g4=[] g6=[] count=5 name=i1;arg fg=0 g0=[] g1=[] g2=[] g4=[] g6=[] count=5 name=i1;run=No;text=Commit is prohibited in the current scope. The operation cannot continue. Contact your system administrator.;code=DB:Ok;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Post_InvoiceCard_CommitThenFieldError()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'PostInvoice', 'commit,fwa,twa,fwa,ferr');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=Name must not be y1 in GRV Y Id=''1''.;code=NCLCSRTS:TableErrorStr;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Post_InvoiceCard_TwoCommitsThenFieldError()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'PostInvoice', 'commit,commit,fwa,twa,fwa,ferr');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=Name must not be y1 in GRV Y Id=''1''.;code=NCLCSRTS:TableErrorStr;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Post_InvoiceCard_CommitAfterLiftThenFieldError()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'PostInvoice', 'commit,fwa,twa,commit,fwa,ferr');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=Name must not be y1 in GRV Y Id=''1''.;code=NCLCSRTS:TableErrorStr;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_Order_AgainLiftedTwoVars()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'Order', 'startx,fwa,twa,fwb,twb,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Order] g4=[] g6=[] count=1 name=o1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Order] g4=[] g6=[] count=1 name=o1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_Order_AgainLiftedTwoHolders()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'Order', 'startx,hfa,hta,hfb,htb,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Order] g4=[] g6=[] count=1 name=o1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Order] g4=[] g6=[] count=1 name=o1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_Invoice_AgainLiftedTwoVars()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'Invoice', 'startx,fwa,twa,fwb,twb,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_Invoice_AgainLiftedTwoHolders()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'Invoice', 'startx,hfa,hta,hfb,htb,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_CreditMemo_AgainLiftedTwoVars()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'CreditMemo', 'startx,fwa,twa,fwb,twb,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Credit Memo] g4=[] g6=[] count=1 name=c1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Credit Memo] g4=[] g6=[] count=1 name=c1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_CreditMemo_AgainLiftedTwoHolders()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'CreditMemo', 'startx,hfa,hta,hfb,htb,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Credit Memo] g4=[] g6=[] count=1 name=c1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Credit Memo] g4=[] g6=[] count=1 name=c1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_ReturnOrder_AgainLiftedTwoVars()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'ReturnOrder', 'startx,fwa,twa,fwb,twb,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Return Order] g4=[] g6=[] count=1 name=r1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Return Order] g4=[] g6=[] count=1 name=r1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_ReturnOrder_AgainLiftedTwoHolders()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'ReturnOrder', 'startx,hfa,hta,hfb,htb,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Return Order] g4=[] g6=[] count=1 name=r1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Return Order] g4=[] g6=[] count=1 name=r1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_InvoiceTpFilter_AgainLiftedTwoVars()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'InvoiceTpFilter', 'startx,fwa,twa,fwb,twb,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[No.: 1, Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=1 name=i1;arg fg=0 g0=[No.: 1, Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=1 name=i1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_InvoiceTpFilter_AgainLiftedTwoHolders()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'InvoiceTpFilter', 'startx,hfa,hta,hfb,htb,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[No.: 1, Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=1 name=i1;arg fg=0 g0=[No.: 1, Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=1 name=i1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_Invoice_AgainLiftedTwoHoldersInterleaved()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'Invoice', 'startx,hfa,hfb,hta,htb,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_Invoice_AgainLiftedTwoVarsTwoRows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'Invoice', 'startx,iwa1,iwb2,fwa,twa,fwb,twb,fya,fyc,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Post_InvoiceCard_CommitThenFieldErrorOtherVariable()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'PostInvoice', 'commit,fwa,twa,fwb,ferr');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=Name must not be y1 in GRV Y Id=''1''.;code=NCLCSRTS:TableErrorStr;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Post_InvoiceCard_CommitThenFieldErrorOtherHolder()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'PostInvoice', 'commit,hfa,hta,hfb,ferr');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=Name must not be y1 in GRV Y Id=''1''.;code=NCLCSRTS:TableErrorStr;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Post_InvoiceCard_TwoCommitsThenFieldErrorOtherVariable()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'PostInvoice', 'commit,commit,fwa,twa,fwb,ferr');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=Name must not be y1 in GRV Y Id=''1''.;code=NCLCSRTS:TableErrorStr;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Post_InvoiceCard_TwoCommitsThenFieldErrorOtherHolder()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'PostInvoice', 'commit,commit,hfa,hta,hfb,ferr');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=Name must not be y1 in GRV Y Id=''1''.;code=NCLCSRTS:TableErrorStr;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Post_InvoiceCard_CommitAfterLiftThenFieldErrorOtherVariable()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'PostInvoice', 'commit,fwa,twa,commit,fwb,ferr');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=Name must not be y1 in GRV Y Id=''1''.;code=NCLCSRTS:TableErrorStr;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;

    [Test]
    procedure Post_InvoiceCard_CommitAfterLiftThenFieldErrorOtherHolder()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Cell(Observer, 'd', 'PostInvoice', 'commit,hfa,hta,commit,hfb,ferr');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=Name must not be y1 in GRV Y Id=''1''.;code=NCLCSRTS:TableErrorStr;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Verify();
    end;
}
