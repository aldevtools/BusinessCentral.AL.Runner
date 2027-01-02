// The dependency app of al-test-cli tests/suite/purchase_entries.rs, run with the Base Application's app id and publisher
// Microsoft: the non-test objects of src/ConsistentGuardedRunPreviewArgs.al in fix-lost-8970-rest of runner PR 9789 (corpus
// PR 1709) with GRV GL Post.ModifyEntry, UseEntry, OpenStream and WriteStream and a Blob field of GRV W added, then the purchase entry stand-ins (from LookAlike.al there).

// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-consistent-method
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/codeunit/codeunit-run-method
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-commitbehavior-attribute
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own objects 88447-88477 (GRV Kind, GRV Act Type, GRV X, GRV Y, GRV W, GRV D,
//   GRV A3, GRV S2, GRV Order Card, GRV Invoice Card, GRV Credit Memo Card, GRV Return Order Card, GRV Mode, GRV Steps, GRV Inner D,
//   GRV Inner A3, GRV Inner S2, GRV Preview, GRV YesNo, GRV Tests, GRV W Holder, GRV Seq Mgt, GRV Preview Handler, GRV GL Post,
//   GRV To GL, GRV Item Post, GRV Post Invoice, GRV Inner Post, GRV Post YesNo, GRV Inv Posting, GRV E), 88478-88480 (GRV V, GRV U,
//   GRV OV Steps) and the interface "GRV Invoice Posting"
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
//   - Doc_<Page>_DeepHolders / _DeepHoldersFirst (kind 'dd'; the call structure of Microsoft's purchase posting preview): the
//     subscriber runs GRV Inner Post guarded. Steps: seqactive = the SingleInstance GRV Seq Mgt state is active from an earlier
//     preview; seqstart = its preview start (lifts an active state with Consistent(true), then inserts and marks Consistent(false) on
//     a local of the SingleInstance codeunit); pcloc = a local GRV Preview Handler instance marks GRV Y; item = GRV Item Post inserts
//     GRV E with Insert(true), so the bound GRV Preview Handler instance marks GRV Y again; deferred = holder A (the global GRV W of the
//     GRV GL Post held by GRV To GL held by GRV Item Post) marks, inserts, marks, then lifts, inserts, lifts; blf/bl = holder B (the
//     global GRV GL Post of GRV Inner Post, passed by var through the interface held in a global) marks twice / lifts twice.
//     DeepHolders = seqactive,seqstart,pcloc,item,deferred,blf,bl,err (Order, Invoice, CreditMemo, ReturnOrder, InvoiceTpFilter);
//     DeepHoldersFirst = the same without seqactive (Invoice, InvoiceTpFilter); InvoiceTpFilter only: _DeepHoldersBMarkedTwice
//     (blf twice) and _DeepStartThenError (seqstart,err). Order, CreditMemo, ReturnOrder and InvoiceTpFilter also get the
//     _AgainLiftedTwoHoldersInterleaved and _AgainLiftedTwoVarsTwoRows cells of the Invoice page.
//   - Post_InvoiceCard_DeepHoldersCommitsThenFieldError: the Invoice card's PostDeep action: Commit, then the guarded run of
//     GRV Post YesNo through a codeunit id in a variable, which runs GRV Inner Post unguarded. Steps seqstop,commit,commit,
//     deferred,blf,ferr.
//   Steps: startx = insert a row into GRV X and Consistent(false) on that local variable (gone when the step returns);
//   fxa/fxc/fya/fyc/fwa/fwb = Consistent(false) on the variable XA/XC/YA/YC/WA/WB; txb/twa/twb = Consistent(true) on XB/WA/WB;
//   hfa/hfb = Consistent(false) and hta/htb = Consistent(true) on the global W of the holder instance HA/HB; iwa1/iwb2 = insert
//   GRV W row 1/2 through WA/WB; commit = Commit();
//   err = Error('inner failed'); ferr = YA.FieldError(Name). The step variables are locals of the step procedure.
//   - OV_<Path>_<Category>_<Table>_<Arm> (other variables): only Consistent calls should change a table's mark; these cells run
//     record methods on variables that never call Consistent. Path Preview = the Order card's Preview action (prefix startx in
//     the Err arms), Post = the Invoice card's Post action (prefix commit). GRV V is marked by mva/mvc = Consistent(false) on the
//     step locals VA/VC and lifted by lva = Consistent(true) on VA. Arms: HeldErr = mva,<b>,mvc,<a>,err; LiftedErr =
//     mva,<b>,lva,<a>,err; HeldEnd = mva,<b>,mvc,<a> (the run ends with the mark held); LiftedEnd = mva,<b>,lva,<a> (set back
//     to true). <b> (between the marks) and <a> (after the last Consistent call) run one category on VZ (another step local of
//     GRV V, table Marked) or on UZ (a step local of GRV U, never marked, table Unmarked), through GRV OV Steps (passed by var):
//     Read = Get, FindFirst, FindLast, Find('-'), FindSet/Next, IsEmpty, Count; Filter = SetRange, SetFilter, SetCurrentKey,
//     FilterGroup(2)/SetRange/FilterGroup(0), Reset; Write/WriteTrig = Insert, Modify, Delete, Insert (RunTrigger false/true);
//     Bulk/BulkTrig = two Inserts, ModifyAll, DeleteAll (RunTrigger false/true); Validate = Get, Validate of a field with
//     OnValidate; TestField = Get, TestField(Name, value), TestField(Id); LockTable; Copy = Copy from VA (Marked) or another
//     GRV U local (Unmarked), then TransferFields from UZ (Marked) or from VA (Unmarked); RecRef = Get, RecordRef.GetTable,
//     FieldRef value, RecordRef.Modify. FieldError cells end with Get and FieldError on VZ / UZ instead of err (Err arms only).
//     None = no other-variable method (the control). Both tables have insert, modify, delete and OnValidate triggers that log.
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
//   - The deep cells give the same result: run=No, text 'inner failed', code Dialog for every Doc deep cell (also the seqactive
//     variant, holder B marked twice, and the start-then-error cell); no row of GRV E is durable (e=0). The deep Post cell gives
//     run=No with text "Name must not be y1 in GRV Y Id='1'." and code NCLCSRTS:TableErrorStr after its two Commits.
//   - OV cells: the record methods on the other variables change nothing about the run's end, in every category, on both
//     tables, in both paths (each arm gives the result of its None control; only the trigger log lines and the rows written
//     differ): HeldErr and LiftedErr: run=No, text 'inner failed', code Dialog (FieldError cells: "Name must not be v1 in GRV V
//     Id='1'." / u1 in GRV U, code NCLCSRTS:TableErrorStr), nothing durable. HeldEnd: the run raises past the guard: the caller
//     sees "The transaction cannot be completed because it will cause inconsistencies in the GRV V table. ..." (code
//     TestWrapped:CSide, no run= log line), nothing durable. LiftedEnd: run=Yes with empty last error, and the run's writes are
//     durable in both paths (also under the preview's CommitBehavior Error): Write 12:kb, 13:ka; Bulk 22:bb, 32:ba; RecRef row 1
//     named rra; Validate without Modify writes nothing.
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
        field(3; Data; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 38 "Purchase Header"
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
    procedure SendToPostingShallow()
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

    // The deep SendToPosting shape: a Commit, then the guarded run of a posting codeunit whose id is in a variable; that codeunit
    // runs the inner posting codeunit unguarded (a nested Codeunit.Run).
    procedure SendToPosting()
    var
        LookAlike: Codeunit "LA Flag";
        Mode: Codeunit "GRV Mode";
        RecRef: RecordRef;
        PostingCodeunitID: Integer;
        Ok: Boolean;
    begin
        PostingCodeunitID := Codeunit::"GRV Post YesNo";
        if LookAlike.Get() then
            PostingCodeunitID := Codeunit::"Purch.-Post (Yes/No)";
        Commit();
        Ok := Codeunit.Run(PostingCodeunitID, Rec);
        Mode.Log('run=' + Format(Ok));
        Mode.Log('text=' + GetLastErrorText());
        Mode.Log('code=' + GetLastErrorCode());
        RecRef.GetTable(Rec);
        Mode.Log('arg ' + Mode.Describe(RecRef, Rec.FilterGroup()) + ' name=' + Rec.Name);
        ClearLastError();
        Error('END');
    end;
}

// The entry table of the deep shape: the item posting codeunit inserts into it with Insert(true); the bound preview handler
// subscribes to its OnAfterInsertEvent.
table 88477 "GRV E"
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

// The invoice posting interface of the deep shape: the inner posting codeunit holds it in a global and passes its own global
// GRV GL Post instance by var.
interface "GRV Invoice Posting"
{
    procedure PostLines(var GLPost: Codeunit "GRV GL Post"; Balanced: Boolean);
    procedure PostLedgerEntry(var GLPost: Codeunit "GRV GL Post");
}

enum 88476 "GRV Inv Posting" implements "GRV Invoice Posting"
{
    Extensible = false;

    value(0; Default) { Implementation = "GRV Invoice Posting" = "GRV Post Invoice"; }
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

// The marked table of the other-variable cells (the steps mva, mvc, lva mark and lift it). Its triggers and the OnValidate of Name
// log that they ran.
table 88478 "GRV V"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30])
        {
            trigger OnValidate()
            var
                Mode: Codeunit "GRV Mode";
            begin
                Upper := UpperCase(Name);
                Mode.Log('V.OnValidate');
            end;
        }
        field(3; Upper; Text[30]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(NameKey; Name) { }
    }

    trigger OnInsert()
    var
        Mode: Codeunit "GRV Mode";
    begin
        Mode.Log('V.OnInsert');
    end;

    trigger OnModify()
    var
        Mode: Codeunit "GRV Mode";
    begin
        Mode.Log('V.OnModify');
    end;

    trigger OnDelete()
    var
        Mode: Codeunit "GRV Mode";
    begin
        Mode.Log('V.OnDelete');
    end;
}

// The table no step marks in the other-variable cells; the same fields and triggers as GRV V.
table 88479 "GRV U"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30])
        {
            trigger OnValidate()
            var
                Mode: Codeunit "GRV Mode";
            begin
                Upper := UpperCase(Name);
                Mode.Log('U.OnValidate');
            end;
        }
        field(3; Upper; Text[30]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(NameKey; Name) { }
    }

    trigger OnInsert()
    var
        Mode: Codeunit "GRV Mode";
    begin
        Mode.Log('U.OnInsert');
    end;

    trigger OnModify()
    var
        Mode: Codeunit "GRV Mode";
    begin
        Mode.Log('U.OnModify');
    end;

    trigger OnDelete()
    var
        Mode: Codeunit "GRV Mode";
    begin
        Mode.Log('U.OnDelete');
    end;
}

page 88455 "GRV Order Card"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "Purchase Header";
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
                    Rec.SendToPostingShallow();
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
    SourceTable = "Purchase Header";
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
                    Rec.SendToPostingShallow();
                end;
            }
            action(PostDeep)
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
    SourceTable = "Purchase Header";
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
                    Rec.SendToPostingShallow();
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
    SourceTable = "Purchase Header";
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
                    Rec.SendToPostingShallow();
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
        PreventCalls: Integer;

    procedure Set(NewSteps: Text; NewKind: Text)
    begin
        Steps := NewSteps;
        Kind := NewKind;
        LogText := '';
        PreventCalls := 0;
    end;

    // Counts the PreventCommit calls that mark GRV Y (one per instance): the steps 'y2mod', 'y2ins', 'y2get' and 'y2rel' act on
    // the second only.
    procedure NextPreventCall(): Integer
    begin
        PreventCalls += 1;
        exit(PreventCalls);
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
        VA: Record "GRV V";
        VC: Record "GRV V";
        VZ: Record "GRV V";
        UZ: Record "GRV U";
        UZ2: Record "GRV U";
        OV: Codeunit "GRV OV Steps";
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
                'mva':
                    VA.Consistent(false);
                'mvc':
                    VC.Consistent(false);
                'lva':
                    VA.Consistent(true);
                else
                    OV.DoStep(Step, VA, VZ, UZ, UZ2);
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
    TableNo = "Purchase Header";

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
    var
        // Bound for the deep cells only (kind 'dd'), as the preview codeunit binds its preview event handler.
        PreviewHandler: Codeunit "GRV Preview Handler";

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
        if Mode.GetKind() = 'dd' then
            BindSubscription(PreviewHandler);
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

    procedure Preview(var D: Record "Purchase Header")
    var
        GRVPreview: Codeunit "GRV Preview";
        YesNo: Codeunit "GRV YesNo";
        PurchPostYesNo: Codeunit "Purch.-Post (Yes/No)";
        LookAlike: Codeunit "LA Flag";
    begin
        if LookAlike.Get() then begin
            PurchPostYesNo.Preview(D);
            exit;
        end;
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
        D: Record "Purchase Header";
        A3: Record "GRV A3";
        S2: Record "GRV S2";
        InnerD: Codeunit "GRV Inner D";
        InnerA3: Codeunit "GRV Inner A3";
        InnerS2: Codeunit "GRV Inner S2";
        InnerPost: Codeunit "GRV Inner Post";
        Mode: Codeunit "GRV Mode";
        RecRef: RecordRef;
    begin
        case Mode.GetKind() of
            'dd':
                begin
                    D.Copy(RecVar);
                    Result := InnerPost.Run(D);
                    RecRef.GetTable(D);
                    Mode.Log('arg ' + Mode.Describe(RecRef, D.FilterGroup()) + ' name=' + D.Name);
                end;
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

// The deep shape (the call structure of a purchase posting preview): the number series codeunit is SingleInstance and marks
// and lifts the preview state table GRV X through locals of its procedures.
codeunit 88468 "GRV Seq Mgt"
{
    SingleInstance = true;

    var
        Active: Boolean;

    procedure Reset()
    begin
        Active := false;
    end;

    // A preview that was not stopped before: the next start lifts the state first.
    procedure SetActive()
    begin
        Active := true;
    end;

    procedure SetPreviewMode(NewPreviewMode: Boolean)
    begin
        if NewPreviewMode then
            StartPreviewMode()
        else
            StopPreviewMode();
    end;

    local procedure StartPreviewMode()
    var
        X: Record "GRV X";
    begin
        if Active then
            StopPreviewMode();
        X.Init();
        X.Id := 60;
        X.Name := 'seq';
        X.Insert();
        X.Consistent(false);
        Active := true;
    end;

    local procedure StopPreviewMode()
    var
        X: Record "GRV X";
    begin
        Active := false;
        if X.Get(60) then
            X.Delete();
        X.Consistent(true);
    end;
}

// The preview event handler: PreventCommit marks GRV Y once per instance through a local; one instance is a local of the
// inner posting codeunit's procedure, the other is the instance the preview codeunit bound (it subscribes to the insert of GRV E).
codeunit 88469 "GRV Preview Handler"
{
    EventSubscriberInstance = Manual;

    var
        CommitPrevented: Boolean;

    // The steps 'ymod', 'yins' and 'yget' (not in the corpus cells): the local runs Modify, Insert or Get after its Init, before its
    // own mark, while GRV X's mark is held.
    procedure PreventCommit()
    var
        Y: Record "GRV Y";
        Mode: Codeunit "GRV Mode";
        Again: Boolean;
    begin
        if CommitPrevented then
            exit;
        Y.Init();
        if Mode.GetSteps().Contains('ymod') then begin
            Y.Id := 1;
            Y.Name := 'y1';
            Y.Modify();
        end;
        if Mode.GetSteps().Contains('yins') then begin
            Y.Id := 77;
            Y.Name := 'y77';
            Y.Insert();
        end;
        if Mode.GetSteps().Contains('yget') then
            Y.Get(1);
        Again := Mode.NextPreventCall() = 2;
        if Again then
            SecondInstanceSteps(Y);
        Y.Consistent(false);
        if Again then
            AfterMarkedAgainSteps(Y);
        CommitPrevented := true;
    end;

    // The step 'yagainlift' (not in the corpus cells): the second instance's local, which marked GRV Y again, then calls
    // Consistent(true) on it. The step 'yagainthird': a third local calls Consistent(true) on GRV Y after that mark.
    local procedure AfterMarkedAgainSteps(var Y: Record "GRV Y")
    var
        Y3: Record "GRV Y";
        Mode: Codeunit "GRV Mode";
    begin
        if Mode.GetSteps().Contains('yagainlift') then
            Y.Consistent(true);
        if Mode.GetSteps().Contains('yagainthird') then
            Y3.Consistent(true);
    end;

    // The steps 'y2mod', 'y2ins' and 'y2get' (not in the corpus cells): only the second instance's local runs Modify, Insert or
    // Get after its Init, before it marks GRV Y again. The step 'y2rel': a third local releases GRV Y's mark before the second
    // instance's local marks it again.
    local procedure SecondInstanceSteps(var Y: Record "GRV Y")
    var
        Y3: Record "GRV Y";
        Mode: Codeunit "GRV Mode";
    begin
        if Mode.GetSteps().Contains('y2mod') then begin
            Y.Id := 1;
            Y.Name := 'y1';
            Y.Modify();
        end;
        if Mode.GetSteps().Contains('y2ins') then begin
            Y.Id := 78;
            Y.Name := 'y78';
            Y.Insert();
        end;
        if Mode.GetSteps().Contains('y2get') then
            Y.Get(1);
        if Mode.GetSteps().Contains('y2rel') then
            Y3.Consistent(true);
    end;

    [EventSubscriber(ObjectType::Table, Database::"GRV E", OnAfterInsertEvent, '', false, false)]
    local procedure OnInsertEntry(var Rec: Record "GRV E"; RunTrigger: Boolean)
    begin
        if Rec.IsTemporary() then
            exit;
        PreventCommit();
    end;
}

// The general ledger posting codeunit: its global GRV W is the entry record; each posting ends with FinishPosting, which calls
// Consistent(Balanced) on it, inserts a new GRV W row through it, and calls Consistent(Balanced) again.
codeunit 88470 "GRV GL Post"
{
    var
        GlobalW: Record "GRV W";
        Stream: OutStream;

    procedure RunWithCheck(Balanced: Boolean)
    begin
        Code(Balanced);
    end;

    local procedure Code(Balanced: Boolean)
    begin
        FinishPosting(Balanced);
    end;

    local procedure FinishPosting(Balanced: Boolean)
    var
        LastW: Record "GRV W";
        NextId: Integer;
    begin
        GlobalW.Consistent(Balanced);
        NextId := 100;
        if LastW.FindLast() then
            if LastW.Id >= NextId then
                NextId := LastW.Id + 1;
        GlobalW.Init();
        GlobalW.Id := NextId;
        GlobalW.Name := 'entry';
        GlobalW.Insert();
        GlobalW.Consistent(Balanced);
    end;

    // The step 'wmod' (codeunit 90 below): Modify on the marking global after its Consistent.
    procedure ModifyEntry()
    begin
        GlobalW.Name := 'modified';
        GlobalW.Modify();
    end;

    // The step 'wpre' (codeunit 90 below): the global, a later setter, runs Modify before its own first mark, while an earlier
    // setter's mark is held.
    procedure ModifyBeforeMark()
    begin
        GlobalW.Init();
        GlobalW.Id := 50;
        GlobalW.Insert();
        GlobalW.Name := 'before';
        GlobalW.Modify();
    end;

    // The steps 'lu=<uses>' (Lift) and 'hu=<uses>' (no lift) of codeunit 90 below: the global marks, runs the uses named in
    // Uses (joined by +) in that order, then lifts its mark when Lift is set. A stand-in for the use Microsoft's code makes of
    // its G/L Entry global: id = Id := 300, name = Name := 'ledger', init = Init(), ins = Insert(), ins1 = Insert(true),
    // ins0 = Insert(false), ins2 = Insert(true, true), mod = Modify(), tmp = IsTemporary(), rid = RecordId(),
    // tf1 = TestField(Name), tf2 = TestField(Name, 'ledger'), cl = CopyLinks(Other), ra = the buffer assigned from a record.
    procedure UseEntry(Uses: Text; Lift: Boolean)
    var
        Other: Record "GRV W";
        RecId: RecordId;
        Use: Text;
        IsTemp: Boolean;
    begin
        GlobalW.Consistent(false);
        foreach Use in Uses.Split('+') do
            case Use of
                'id':
                    GlobalW.Id := 300;
                'name':
                    GlobalW.Name := 'ledger';
                'init':
                    GlobalW.Init();
                'ins':
                    GlobalW.Insert();
                'ins1':
                    GlobalW.Insert(true);
                'ins0':
                    GlobalW.Insert(false);
                'ins2':
                    GlobalW.Insert(true, true);
                'mod':
                    GlobalW.Modify();
                'tmp':
                    IsTemp := GlobalW.IsTemporary();
                'rid':
                    RecId := GlobalW.RecordId();
                'tf1':
                    GlobalW.TestField(Name);
                'tf2':
                    GlobalW.TestField(Name, 'ledger');
                'cl':
                    GlobalW.CopyLinks(Other);
                'ra':
                    GlobalW := Other;
            end;
        if Lift then
            GlobalW.Consistent(true);
    end;

    // The steps 'sopen' and 'swrite': a stream made on the Blob of the global before any mark, written after one.
    procedure OpenStream()
    begin
        GlobalW.Data.CreateOutStream(Stream);
    end;

    procedure WriteStream()
    begin
        Stream.WriteText('streamed');
    end;
}

// The inventory to G/L codeunit: holds its own GRV GL Post instance in a global and posts one unbalanced, then one balanced line.
codeunit 88471 "GRV To GL"
{
    var
        GLPost: Codeunit "GRV GL Post";

    procedure PostBuf()
    begin
        PostGenJnlLine(false);
        PostGenJnlLine(true);
    end;

    local procedure PostGenJnlLine(Balanced: Boolean)
    begin
        GLPost.RunWithCheck(Balanced);
    end;
}

// The item posting codeunit: holds GRV To GL in a global. RunWithCheck inserts a GRV E row with Insert(true); PostDeferredToGL
// posts its value entries to the G/L through GRV To GL.
codeunit 88472 "GRV Item Post"
{
    var
        ToGL: Codeunit "GRV To GL";

    procedure RunWithCheck()
    begin
        Code();
    end;

    local procedure Code()
    begin
        InsertEntry();
    end;

    local procedure InsertEntry()
    var
        E: Record "GRV E";
        NextId: Integer;
    begin
        NextId := 1;
        if E.FindLast() then
            NextId := E.Id + 1;
        E.Init();
        E.Id := NextId;
        E.Name := 'entry';
        E.Insert(true);
    end;

    procedure PostDeferredToGL()
    begin
        PostValueEntryToGL();
    end;

    local procedure PostValueEntryToGL()
    begin
        ToGL.PostBuf();
    end;
}

// The invoice posting implementation: posts through the GRV GL Post instance the caller passes by var.
codeunit 88473 "GRV Post Invoice" implements "GRV Invoice Posting"
{
    procedure PostLines(var GLPost: Codeunit "GRV GL Post"; Balanced: Boolean)
    begin
        RunGLPost(GLPost, Balanced);
    end;

    procedure PostLedgerEntry(var GLPost: Codeunit "GRV GL Post")
    begin
        GLPost.RunWithCheck(true);
    end;

    local procedure RunGLPost(var GLPost: Codeunit "GRV GL Post"; Balanced: Boolean)
    begin
        GLPost.RunWithCheck(Balanced);
    end;
}

// The inner posting codeunit of the deep cells. Its globals: GRV GL Post (holder B), GRV Item Post (which holds GRV To GL, which
// holds another GRV GL Post: holder A) and the invoice posting interface. It logs the filter state of its argument, then runs
// the deep steps (see the header).
codeunit 88474 "GRV Inner Post"
{
    TableNo = "Purchase Header";

    var
        GLPost: Codeunit "GRV GL Post";
        ItemPost: Codeunit "GRV Item Post";
        InvoicePosting: Interface "GRV Invoice Posting";

    trigger OnRun()
    var
        Mode: Codeunit "GRV Mode";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Rec);
        Mode.Log('inner ' + Mode.Describe(RecRef, Rec.FilterGroup()) + ' name=' + Rec.Name);
        RunWithCheck(Rec);
    end;

    local procedure RunWithCheck(var D: Record "Purchase Header")
    var
        SeqMgt: Codeunit "GRV Seq Mgt";
        Mode: Codeunit "GRV Mode";
        YA: Record "GRV Y";
        Step: Text;
    begin
        InvoicePosting := Enum::"GRV Inv Posting"::Default;
        foreach Step in Mode.GetSteps().Split(',') do
            case Step of
                'seqactive':
                    SeqMgt.SetActive();
                'seqstart':
                    SeqMgt.SetPreviewMode(true);
                'seqstop':
                    SeqMgt.SetPreviewMode(false);
                'pcloc':
                    CheckAndUpdate();
                'item':
                    PostItemLine();
                'deferred':
                    PostDeferred();
                'blf':
                    PostInvoiceLines();
                'bl':
                    PostLedgerEntry();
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

    local procedure CheckAndUpdate()
    begin
        InsertPostedHeaders();
    end;

    local procedure InsertPostedHeaders()
    var
        PreviewHandler: Codeunit "GRV Preview Handler";
    begin
        PreviewHandler.PreventCommit();
    end;

    local procedure PostItemLine()
    begin
        ItemPost.RunWithCheck();
    end;

    local procedure PostDeferred()
    begin
        ItemPost.PostDeferredToGL();
    end;

    local procedure PostInvoiceLines()
    begin
        InvoicePosting.PostLines(GLPost, false);
    end;

    local procedure PostLedgerEntry()
    begin
        InvoicePosting.PostLedgerEntry(GLPost);
    end;
}

// The posting "Yes/No" codeunit of the deep Post cell: finds its record, copies it and runs the inner posting codeunit
// unguarded on the copy.
codeunit 88475 "GRV Post YesNo"
{
    TableNo = "Purchase Header";

    trigger OnRun()
    var
        D: Record "Purchase Header";
    begin
        if not Rec.Find() then
            Error('nothing to post');
        D.Copy(Rec);
        Code(D);
        Rec := D;
    end;

    local procedure Code(var D: Record "Purchase Header")
    begin
        Codeunit.Run(Codeunit::"GRV Inner Post", D);
    end;
}

// The steps of the other-variable cells (see the header): every record variable is a local of "GRV Steps".DoSteps passed by var;
// o-<category>-<v|u>-<b|a> runs one category of record methods on VZ (GRV V, the marked table) or UZ (GRV U, never marked);
// ofe-v / ofe-u end the run with a FieldError on VZ / UZ.
codeunit 88480 "GRV OV Steps"
{
    procedure DoStep(Step: Text; var VA: Record "GRV V"; var VZ: Record "GRV V"; var UZ: Record "GRV U"; var UZ2: Record "GRV U")
    var
        Parts: List of [Text];
    begin
        case Step of
            'ofe-v':
                begin
                    VZ.Get(1);
                    VZ.FieldError(Name);
                end;
            'ofe-u':
                begin
                    UZ.Get(1);
                    UZ.FieldError(Name);
                end;
            else begin
                Parts := Step.Split('-');
                if Parts.Get(3) = 'v' then
                    OpV(Parts.Get(2), Parts.Get(4), VZ, VA, UZ)
                else
                    OpU(Parts.Get(2), Parts.Get(4), UZ, UZ2, VA);
            end;
        end;
    end;

    // One category of record methods on R (a variable of GRV V that never calls Consistent); Pos b = between the marks (row ids 2,
    // 12, 21, 22), a = after the last Consistent call (row ids 3, 13, 31, 32).
    local procedure OpV(Cat: Text; Pos: Text; var R: Record "GRV V"; var CopyFrom: Record "GRV V"; var TransferFrom: Record "GRV U")
    var
        RecRef: RecordRef;
        K: Integer;
        N: Integer;
    begin
        K := 2;
        if Pos = 'a' then
            K := 3;
        case Cat of
            'read':
                begin
                    R.Get(1);
                    R.FindFirst();
                    R.FindLast();
                    R.Find('-');
                    if R.FindSet() then
                        repeat
                            N += 1;
                        until R.Next() = 0;
                    if R.IsEmpty() then
                        N += 100;
                    N += R.Count();
                end;
            'filter':
                begin
                    R.SetRange(Id, 1);
                    R.SetFilter(Name, '<>%1', '');
                    R.SetCurrentKey(Name);
                    R.FilterGroup(2);
                    R.SetRange(Id, 1, 5);
                    R.FilterGroup(0);
                    R.Reset();
                end;
            'write', 'writetrig':
                begin
                    R.Init();
                    R.Id := K;
                    R.Name := 'n' + Pos;
                    R.Insert(Cat = 'writetrig');
                    R.Name := 'm' + Pos;
                    R.Modify(Cat = 'writetrig');
                    R.Delete(Cat = 'writetrig');
                    R.Init();
                    R.Id := 10 + K;
                    R.Name := 'k' + Pos;
                    R.Insert(Cat = 'writetrig');
                end;
            'bulk', 'bulktrig':
                begin
                    R.Init();
                    R.Id := 10 * K + 1;
                    R.Insert();
                    R.Id := 10 * K + 2;
                    R.Insert();
                    R.SetRange(Id, 10 * K + 1, 10 * K + 2);
                    R.ModifyAll(Name, 'b' + Pos, Cat = 'bulktrig');
                    R.SetRange(Id, 10 * K + 1);
                    R.DeleteAll(Cat = 'bulktrig');
                    R.Reset();
                end;
            'validate':
                begin
                    R.Get(1);
                    R.Validate(Name, 'val' + Pos);
                end;
            'testfield':
                begin
                    R.Get(1);
                    R.TestField(Name, 'v1');
                    R.TestField(Id);
                end;
            'locktable':
                R.LockTable();
            'copy':
                begin
                    R.Copy(CopyFrom);
                    R.TransferFields(TransferFrom);
                end;
            'recref':
                begin
                    R.Get(1);
                    RecRef.GetTable(R);
                    RecRef.Field(2).Value := 'rr' + Pos;
                    RecRef.Modify();
                end;
        end;
    end;

    // One category of record methods on R (a variable of GRV U that never calls Consistent); Pos b = between the marks (row ids 2,
    // 12, 21, 22), a = after the last Consistent call (row ids 3, 13, 31, 32).
    local procedure OpU(Cat: Text; Pos: Text; var R: Record "GRV U"; var CopyFrom: Record "GRV U"; var TransferFrom: Record "GRV V")
    var
        RecRef: RecordRef;
        K: Integer;
        N: Integer;
    begin
        K := 2;
        if Pos = 'a' then
            K := 3;
        case Cat of
            'read':
                begin
                    R.Get(1);
                    R.FindFirst();
                    R.FindLast();
                    R.Find('-');
                    if R.FindSet() then
                        repeat
                            N += 1;
                        until R.Next() = 0;
                    if R.IsEmpty() then
                        N += 100;
                    N += R.Count();
                end;
            'filter':
                begin
                    R.SetRange(Id, 1);
                    R.SetFilter(Name, '<>%1', '');
                    R.SetCurrentKey(Name);
                    R.FilterGroup(2);
                    R.SetRange(Id, 1, 5);
                    R.FilterGroup(0);
                    R.Reset();
                end;
            'write', 'writetrig':
                begin
                    R.Init();
                    R.Id := K;
                    R.Name := 'n' + Pos;
                    R.Insert(Cat = 'writetrig');
                    R.Name := 'm' + Pos;
                    R.Modify(Cat = 'writetrig');
                    R.Delete(Cat = 'writetrig');
                    R.Init();
                    R.Id := 10 + K;
                    R.Name := 'k' + Pos;
                    R.Insert(Cat = 'writetrig');
                end;
            'bulk', 'bulktrig':
                begin
                    R.Init();
                    R.Id := 10 * K + 1;
                    R.Insert();
                    R.Id := 10 * K + 2;
                    R.Insert();
                    R.SetRange(Id, 10 * K + 1, 10 * K + 2);
                    R.ModifyAll(Name, 'b' + Pos, Cat = 'bulktrig');
                    R.SetRange(Id, 10 * K + 1);
                    R.DeleteAll(Cat = 'bulktrig');
                    R.Reset();
                end;
            'validate':
                begin
                    R.Get(1);
                    R.Validate(Name, 'val' + Pos);
                end;
            'testfield':
                begin
                    R.Get(1);
                    R.TestField(Name, 'u1');
                    R.TestField(Id);
                end;
            'locktable':
                R.LockTable();
            'copy':
                begin
                    R.Copy(CopyFrom);
                    R.TransferFields(TransferFrom);
                end;
            'recref':
                begin
                    R.Get(1);
                    RecRef.GetTable(R);
                    RecRef.Field(2).Value := 'rr' + Pos;
                    RecRef.Modify();
                end;
        end;
    end;
}

// Stand-ins of the purchase entry points of guarded-run-consistent-preview-purchase (al-vm consistent_marks/posting_entry.rs):
// codeunit 19 "Gen. Jnl.-Post Preview", codeunit 91 "Purch.-Post (Yes/No)", codeunit 90 "Purch.-Post" and (in Objects.al)
// table 38 "Purchase Header" with its procedure SendToPosting, with the ids, names and procedure names of the Base Application,
// run with the Base Application's app id and publisher, so the purchase entries read them. Codeunit 90 runs the deep steps
// of "GRV Inner Post", plus the steps: 'evt' raises OnAfterPostInvoiceLines (purchase-entry-partner.al subscribes), 'wmod' runs
// Modify on the marking global of holder B after its Consistent, 'wlift' lifts holder B's mark by a local of codeunit 90,
// 'evh' raises OnAfterPostInvoiceLinesHeader with the record of codeunit 90, 'sopen' and 'swrite' make a stream on the Blob of
// the global and write it, 'lu=<uses>' and 'hu=<uses>' mark the global, run the uses (GRV GL Post.UseEntry), then lift or not, and
// the first step 'direct' makes codeunit 91 hand its own record to the posting codeunits.

// Whether the deep cells run from the look-alikes (a SingleInstance flag; Initialize clears it).
codeunit 88481 "LA Flag"
{
    SingleInstance = true;

    var
        FromLookAlike: Boolean;

    procedure Set(Value: Boolean)
    begin
        FromLookAlike := Value;
    end;

    procedure Get(): Boolean
    begin
        exit(FromLookAlike);
    end;
}

codeunit 19 "Gen. Jnl.-Post Preview"
{
    var
        PreviewHandler: Codeunit "GRV Preview Handler";

    procedure Preview(Subscriber: Variant; RecVar: Variant)
    begin
        PreviewStart(Subscriber, RecVar);
    end;

    [CommitBehavior(CommitBehavior::Error)]
    local procedure PreviewStart(Subscriber: Variant; RecVar: Variant)
    var
        Mode: Codeunit "GRV Mode";
        X: Record "GRV X";
        RunResult: Boolean;
    begin
        BindSubscription(PreviewHandler);
        RunResult := RunPreview(Subscriber, RecVar);
        Mode.Log('run=' + Format(RunResult));
        Mode.Log('text=' + GetLastErrorText());
        Mode.Log('code=' + GetLastErrorCode());
        X.Consistent(true);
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

    [IntegrationEvent(false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    begin
    end;
}

codeunit 91 "Purch.-Post (Yes/No)"
{
    TableNo = "Purchase Header";
    EventSubscriberInstance = Manual;

    // The Post action's run (SendToPosting): finds its record, copies it and runs codeunit 90 unguarded on the copy.
    trigger OnRun()
    var
        D: Record "Purchase Header";
        Mode: Codeunit "GRV Mode";
    begin
        if not Rec.Find() then
            Error('nothing to post');
        // The step 'direct' (first step): the posting codeunits get the run's own record, not a copy of it.
        if Mode.GetSteps().StartsWith('direct,') then begin
            Code(Rec);
            exit;
        end;
        D.Copy(Rec);
        Code(D);
        Rec := D;
    end;

    local procedure Code(var D: Record "Purchase Header")
    begin
        Codeunit.Run(Codeunit::"Purch.-Post", D);
    end;

    procedure Preview(var D: Record "Purchase Header")
    var
        GenJnlPostPreview: Codeunit "Gen. Jnl.-Post Preview";
        PurchPostYesNo: Codeunit "Purch.-Post (Yes/No)";
    begin
        BindSubscription(PurchPostYesNo);
        GenJnlPostPreview.Preview(PurchPostYesNo, D);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Preview", 'OnRunPreview', '', false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        D: Record "Purchase Header";
        PurchPost: Codeunit "Purch.-Post";
        Mode: Codeunit "GRV Mode";
        RecRef: RecordRef;
    begin
        D.Copy(RecVar);
        Result := PurchPost.Run(D);
        RecRef.GetTable(D);
        Mode.Log('arg ' + Mode.Describe(RecRef, D.FilterGroup()) + ' name=' + D.Name);
    end;
}

codeunit 90 "Purch.-Post"
{
    TableNo = "Purchase Header";

    var
        GLPost: Codeunit "GRV GL Post";
        ItemPost: Codeunit "GRV Item Post";
        InvoicePosting: Interface "GRV Invoice Posting";

    trigger OnRun()
    var
        Mode: Codeunit "GRV Mode";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Rec);
        Mode.Log('inner ' + Mode.Describe(RecRef, Rec.FilterGroup()) + ' name=' + Rec.Name);
        RunWithCheck(Rec);
    end;

    local procedure RunWithCheck(var D: Record "Purchase Header")
    var
        SeqMgt: Codeunit "GRV Seq Mgt";
        Mode: Codeunit "GRV Mode";
        YA: Record "GRV Y";
        WA: Record "GRV W";
        WB: Record "GRV W";
        DB: Record "Purchase Header";
        WRef: RecordRef;
        Step: Text;
    begin
        InvoicePosting := Enum::"GRV Inv Posting"::Default;
        foreach Step in Mode.GetSteps().Split(',') do
            case Step of
                'seqactive':
                    SeqMgt.SetActive();
                'seqstart':
                    SeqMgt.SetPreviewMode(true);
                'seqstop':
                    SeqMgt.SetPreviewMode(false);
                'pcloc':
                    CheckAndUpdate();
                'item':
                    PostItemLine();
                'deferred':
                    PostDeferred();
                'blf':
                    PostInvoiceLines();
                'bl':
                    PostLedgerEntry();
                'evt':
                    OnAfterPostInvoiceLines();
                'wmod':
                    GLPost.ModifyEntry();
                'evh':
                    OnAfterPostInvoiceLinesHeader(D);
                'wlift':
                    WA.Consistent(true);
                'wpre':
                    GLPost.ModifyBeforeMark();
                'ora':
                    WB := WA;
                'ost':
                    begin
                        WRef.GetTable(WA);
                        WRef.SetTable(WB);
                    end;
                'oev':
                    Evaluate(WB.Name, 'evaluated');
                'aev':
                    Evaluate(D.Name, 'evaluated');
                'ara':
                    D := DB;
                'avr':
                    WriteBack(D.Name);
                'ovr':
                    WriteBack(WB.Name);
                'ofa':
                    WB.Name := 'field';
                'sopen':
                    GLPost.OpenStream();
                'swrite':
                    GLPost.WriteStream();
                'commit':
                    Commit();
                'err':
                    Error('inner failed');
                'ferr':
                    begin
                        YA.Get(1);
                        YA.FieldError(Name);
                    end;
                else
                    if Step.StartsWith('lu=') then
                        GLPost.UseEntry(CopyStr(Step, 4), true)
                    else
                        if Step.StartsWith('hu=') then
                            GLPost.UseEntry(CopyStr(Step, 4), false);
            end;
    end;

    local procedure WriteBack(var NewName: Text[30])
    begin
        NewName := 'written back';
    end;

    local procedure CheckAndUpdate()
    begin
        InsertPostedHeaders();
    end;

    local procedure InsertPostedHeaders()
    var
        PreviewHandler: Codeunit "GRV Preview Handler";
    begin
        PreviewHandler.PreventCommit();
    end;

    local procedure PostItemLine()
    begin
        ItemPost.RunWithCheck();
    end;

    local procedure PostDeferred()
    begin
        ItemPost.PostDeferredToGL();
    end;

    local procedure PostInvoiceLines()
    begin
        InvoicePosting.PostLines(GLPost, false);
    end;

    local procedure PostLedgerEntry()
    begin
        InvoicePosting.PostLedgerEntry(GLPost);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterPostInvoiceLines()
    begin
    end;

    // The step 'evh': an event that hands the run's own record to its subscribers.
    [IntegrationEvent(false, false)]
    local procedure OnAfterPostInvoiceLinesHeader(var PurchHeader: Record "Purchase Header")
    begin
    end;
}
