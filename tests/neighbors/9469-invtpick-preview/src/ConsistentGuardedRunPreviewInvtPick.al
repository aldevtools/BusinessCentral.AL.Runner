// Neighbor app of al-runner issue 9469 (branch fix-invtpick-preview-9469): the guarded preview run on an inventory pick argument.
// The objects are those of tests/neighbors/9469-preview-args (a stand-in of corpus PR 1709), with the enum member Invt. Pick (5)
// and the pick rows and cells of corpus PR 1748 (tests/al-language/errors/ConsistentGuardedRunPreviewArgs.al at 36087bb10).
// The A3_* cells are the measured cells of corpus PR 1748; the Nb_* cells change one fact each and keep main's result.
// The expected values of the Nb_* cells are not measured: they copy the measured cells; the run outcome is what the diff compares.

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
    value(5; "Invt. Pick") { }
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

    // The pick rows of corpus PR 1748 (InsertPickRows): Invt. Pick (1, 10000, 37) pick, (1, 20000, 37) pick2, (2, 10000, 39)
    // pick39; Invt. Put-away (3, 10000, 37) invt37; Pick (3, 10000, 37) pick37; plus Put-away (4, 10000, 37) put37 and Pick
    // (4, 10000, 39) pick39b, which only the neighbor cells read, and Invt. Pick (5, 10000, 38) pick38.
    local procedure InsertPickRows()
    begin
        InsertA3Source(Enum::"GRV Act Type"::"Invt. Pick", '1', 10000, 37, 'pick');
        InsertA3Source(Enum::"GRV Act Type"::"Invt. Pick", '1', 20000, 37, 'pick2');
        InsertA3Source(Enum::"GRV Act Type"::"Invt. Pick", '2', 10000, 39, 'pick39');
        InsertA3Source(Enum::"GRV Act Type"::"Invt. Put-away", '3', 10000, 37, 'invt37');
        InsertA3Source(Enum::"GRV Act Type"::Pick, '3', 10000, 37, 'pick37');
        InsertA3Source(Enum::"GRV Act Type"::"Put-away", '4', 10000, 37, 'put37');
        InsertA3Source(Enum::"GRV Act Type"::Pick, '4', 10000, 39, 'pick39b');
        InsertA3Source(Enum::"GRV Act Type"::"Invt. Pick", '5', 10000, 38, 'pick38');
        Commit();
        ClearLastError();
    end;

    local procedure InsertA3Source(ActivityType: Enum "GRV Act Type"; No: Code[20]; LineNo: Integer; SourceType: Integer; NewName: Text[30])
    var
        A3: Record "GRV A3";
    begin
        A3.Init();
        A3."Activity Type" := ActivityType;
        A3."No." := No;
        A3."Line No." := LineNo;
        A3."Source Type" := SourceType;
        A3."Source No." := 'S1';
        A3.Name := NewName;
        A3.Insert();
    end;

    // The pick argument: SetRange("Source Type", SourceType), SetRange("Source No.", 'S1'), SetRange("Activity Type", ActType),
    // in that order; ActFirst sets the Activity Type filter first.
    local procedure PickThenEnd(SourceType: Integer; ActType: Enum "GRV Act Type"; ActFirst: Boolean)
    var
        A3: Record "GRV A3";
        YesNo: Codeunit "GRV YesNo";
    begin
        if ActFirst then
            A3.SetRange("Activity Type", ActType);
        A3.SetRange("Source Type", SourceType);
        A3.SetRange("Source No.", 'S1');
        if not ActFirst then
            A3.SetRange("Activity Type", ActType);
        A3.FindFirst();
        YesNo.PreviewA3(A3);
        Error('NOT REACHED');
    end;

    local procedure PickCell(var Observer: Codeunit "Probe Observer"; SourceType: Integer; ActType: Enum "GRV Act Type"; ActFirst: Boolean; Steps: Text)
    begin
        Initialize(Steps, 'a3');
        InsertPickRows();
        asserterror PickThenEnd(SourceType, ActType, ActFirst);
        Observer.ObserveError('run end');
        Observer.Observe('log', Mode.GetLog());
        asserterror CommitThenEnd();
        Observer.ObserveError('commit');
        Observer.Observe('durable rows', DurableRows());
    end;

    // corpus PR 1748 :2410
    [Test]
    procedure A3_ThreeKeyInvtPick_ReleasedThenHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        PickCell(Observer, 37, Enum::"GRV Act Type"::"Invt. Pick", false, 'startx,txb,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Invt. Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=pick;arg fg=0 g0=[Activity Type: Invt. Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=pick;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=14 s2=3');
        Observer.Verify();
    end;

    // corpus PR 1748 :2425
    [Test]
    procedure A3_ThreeKeyInvtPickPurch_ReleasedThenHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        PickCell(Observer, 39, Enum::"GRV Act Type"::"Invt. Pick", false, 'startx,txb,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Invt. Pick, Source Type: 39, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=1 name=pick39;arg fg=0 g0=[Activity Type: Invt. Pick, Source Type: 39, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=1 name=pick39;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=14 s2=3');
        Observer.Verify();
    end;

    // corpus PR 1748 :2440
    [Test]
    procedure A3_ThreeKeyInvtSales_ReleasedThenHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        PickCell(Observer, 37, Enum::"GRV Act Type"::"Invt. Put-away", false, 'startx,txb,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Invt. Put-away, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=1 name=invt37;arg fg=0 g0=[Activity Type: Invt. Put-away, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=1 name=invt37;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=14 s2=3');
        Observer.Verify();
    end;

    // corpus PR 1748 :2455
    [Test]
    procedure A3_ThreeKeyPickSales_ReleasedThenHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        PickCell(Observer, 37, Enum::"GRV Act Type"::Pick, false, 'startx,txb,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=1 name=pick37;arg fg=0 g0=[Activity Type: Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=1 name=pick37;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=14 s2=3');
        Observer.Verify();
    end;

    // neighbor: pair (37, 1), not measured
    [Test]
    procedure Nb_PutAwaySales_ReleasedThenHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        PickCell(Observer, 37, Enum::"GRV Act Type"::"Put-away", false, 'startx,txb,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Put-away, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=1 name=put37;arg fg=0 g0=[Activity Type: Put-away, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=1 name=put37;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=14 s2=3');
        Observer.Verify();
    end;

    // neighbor: pair (39, 2), not measured
    [Test]
    procedure Nb_PickPurch_ReleasedThenHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        PickCell(Observer, 39, Enum::"GRV Act Type"::Pick, false, 'startx,txb,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Pick, Source Type: 39, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=1 name=pick39b;arg fg=0 g0=[Activity Type: Pick, Source Type: 39, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=1 name=pick39b;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=14 s2=3');
        Observer.Verify();
    end;

    // neighbor: Source Type 38, not measured
    [Test]
    procedure Nb_InvtPickSourceType38_ReleasedThenHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        PickCell(Observer, 38, Enum::"GRV Act Type"::"Invt. Pick", false, 'startx,txb,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Invt. Pick, Source Type: 38, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=1 name=pick38;arg fg=0 g0=[Activity Type: Invt. Pick, Source Type: 38, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=1 name=pick38;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=14 s2=3');
        Observer.Verify();
    end;

    // neighbor: filter order Activity Type first, not measured
    [Test]
    procedure Nb_InvtPickActivityFirst_ReleasedThenHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        PickCell(Observer, 37, Enum::"GRV Act Type"::"Invt. Pick", true, 'startx,txb,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Invt. Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=pick;arg fg=0 g0=[Activity Type: Invt. Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=pick;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=14 s2=3');
        Observer.Verify();
    end;

    // neighbor: marks A M (the S2 steps), not measured on this argument
    [Test]
    procedure Nb_InvtPick_AgainThenHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        PickCell(Observer, 37, Enum::"GRV Act Type"::"Invt. Pick", false, 'fxa,txb,fxc,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Invt. Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=pick;arg fg=0 g0=[Activity Type: Invt. Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=pick;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=14 s2=3');
        Observer.Verify();
    end;

    // neighbor: marks M only, not measured on this argument
    [Test]
    procedure Nb_InvtPick_Held()
    var
        Observer: Codeunit "Probe Observer";
    begin
        PickCell(Observer, 37, Enum::"GRV Act Type"::"Invt. Pick", false, 'startx,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Invt. Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=pick;arg fg=0 g0=[Activity Type: Invt. Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=pick;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=14 s2=3');
        Observer.Verify();
    end;

    // neighbor: two lifts of another table before, not measured on this argument
    [Test]
    procedure Nb_InvtPick_ReleasedThenHeldLifted()
    var
        Observer: Codeunit "Probe Observer";
    begin
        PickCell(Observer, 37, Enum::"GRV Act Type"::"Invt. Pick", false, 'startx,fwa,twa,fwa,twa,txb,fya,err');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Invt. Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=pick;arg fg=0 g0=[Activity Type: Invt. Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=pick;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=14 s2=3');
        Observer.Verify();
    end;

    // neighbor: the run ends with a Commit under CommitBehavior Error, not measured on this argument
    [Test]
    procedure Nb_InvtPick_ReleasedThenHeldCommit()
    var
        Observer: Codeunit "Probe Observer";
    begin
        PickCell(Observer, 37, Enum::"GRV Act Type"::"Invt. Pick", false, 'startx,txb,fya,commit');
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Activity Type: Invt. Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=pick;arg fg=0 g0=[Activity Type: Invt. Pick, Source Type: 37, Source No.: S1] g1=[] g2=[] g4=[] g6=[] count=2 name=pick;run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=14 s2=3');
        Observer.Verify();
    end;
}
