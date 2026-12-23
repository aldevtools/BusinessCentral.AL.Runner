// The cells of corpus PR 1780 (tests/al-language/record/filters/ByValuePagePartProcedureView.al), asserted, and the
// neighbors of al-runner issue 9839's two shapes, which keep main's refusal.
table 79050 "REC BVPP Item"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "Group Code"; Code[10]) { }
        field(3; "Location Filter"; Code[10]) { FieldClass = FlowFilter; }
        field(4; Inventory; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("REC BVPP Entry".Quantity where("Item No." = field("No."), "Location Code" = field("Location Filter")));
        }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByGroup; "Group Code", "No.") { }
    }
}

table 79051 "REC BVPP Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Item No."; Code[10]) { }
        field(3; "Location Code"; Code[10]) { }
        field(4; Quantity; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 79052 "REC BVPP Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Item No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Description; Text[100]) { }
    }

    keys
    {
        key(PK; "Item No.", "Line No.") { Clustered = true; }
    }
}

// The readings of the pages, by slot; the last call wins. Mode steers the host's OnAfterGetRecord.
codeunit 79053 "REC BVPP Log"
{
    SingleInstance = true;

    var
        Slots: Dictionary of [Text, Text];
        Mode: Integer;

    procedure Arm(NewMode: Integer)
    begin
        Clear(Slots);
        Mode := NewMode;
    end;

    procedure GetMode(): Integer
    begin
        exit(Mode);
    end;

    procedure SetSlot(Slot: Text; Entry: Text)
    begin
        Slots.Set(Slot, Entry);
    end;

    procedure GetSlot(Slot: Text): Text
    var
        Entry: Text;
    begin
        if Slots.Get(Slot, Entry) then
            exit(Entry);
        exit('(not logged)');
    end;
}

codeunit 79054 "REC BVPP Callee"
{
    // The record is the by-value parameter of a page procedure, passed on as var so it is not copied again.
    procedure Describe(var R: Record "REC BVPP Item"): Text
    var
        Group: Integer;
        Result: Text;
    begin
        Result := 'grp=' + Format(R.FilterGroup()) + ' key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending());
        foreach Group in GroupNos() do begin
            R.FilterGroup(Group);
            Result += ' ' + Format(Group) + '={' + R.GetFilters() + '}';
        end;
        R.FilterGroup(0);
        Result += ' n=' + Format(R.Count()) + ' holds=' + R."No.";
        R.SetFilter("Location Filter", 'L2');
        R.CalcFields(Inventory);
        Result += ' inv=' + Format(R.Inventory, 0, 9);
        R.SetFilter("Group Code", 'B');
        exit(Result + ' nB=' + Format(R.Count()));
    end;

    // The control: the same hand-over to a by-value parameter of a codeunit procedure.
    procedure DescribeByValue(Copy: Record "REC BVPP Item"): Text
    begin
        exit(Describe(Copy));
    end;

    procedure CallerView(var R: Record "REC BVPP Item"): Text
    var
        Saved: Integer;
        Group: Integer;
        Result: Text;
    begin
        Saved := R.FilterGroup();
        Result := 'grp=' + Format(Saved);
        foreach Group in GroupNos() do begin
            R.FilterGroup(Group);
            Result += ' ' + Format(Group) + '={' + R.GetFilters() + '}';
        end;
        R.FilterGroup(Saved);
        exit(Result + ' n=' + Format(R.Count()));
    end;

    procedure GroupNos(): List of [Integer]
    var
        Groups: List of [Integer];
        Group: Integer;
    begin
        for Group := -1 to 6 do
            Groups.Add(Group);
        exit(Groups);
    end;
}

page 79055 "REC BVPP Item Card"
{
    PageType = Card;
    SourceTable = "REC BVPP Item";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Probe; ProbeText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    LocalItem: Record "REC BVPP Item";
                begin
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    Log.SetSlot('validate local', DescribeOwn(LocalItem));
                end;
            }
            part(Lines; "REC BVPP Lines Part")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RecToPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Callee: Codeunit "REC BVPP Callee";
                begin
                    CurrPage.Lines.Page.SetSlot('action');
                    CurrPage.Lines.Page.DescribeItem(Rec);
                    Log.SetSlot('action caller', Callee.CallerView(Rec));
                end;
            }
            action(LocalToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Callee: Codeunit "REC BVPP Callee";
                    LocalItem: Record "REC BVPP Item";
                begin
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    Log.SetSlot('local to own', DescribeOwn(LocalItem));
                    Log.SetSlot('local to own caller', Callee.CallerView(LocalItem));
                end;
            }
            action(GlobalToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Callee: Codeunit "REC BVPP Callee";
                begin
                    GlobalItem.SetFilter("Group Code", 'A');
                    GlobalItem.FindSet();
                    Log.SetSlot('global to own', DescribeOwn(GlobalItem));
                    Log.SetSlot('global to own caller', Callee.CallerView(GlobalItem));
                end;
            }
            action(LocalToGlobalOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Callee: Codeunit "REC BVPP Callee";
                    LocalItem: Record "REC BVPP Item";
                begin
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    Log.SetSlot('global own', DescribeOwnGlobal(LocalItem));
                    Log.SetSlot('global own caller', Callee.CallerView(LocalItem));
                end;
            }
            action(LocalToCodeunit)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Callee: Codeunit "REC BVPP Callee";
                    LocalItem: Record "REC BVPP Item";
                begin
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    Log.SetSlot('local to codeunit', Callee.DescribeByValue(LocalItem));
                    Log.SetSlot('local to codeunit caller', Callee.CallerView(LocalItem));
                end;
            }
            action(XRecToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    xRec.SetFilter("Group Code", 'A');
                    Log.SetSlot('xrec to own', DescribeOwn(xRec));
                end;
            }
            action(GlobalArrayToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    GlobalItems[1].SetFilter("Group Code", 'A');
                    GlobalItems[1].FindSet();
                    Log.SetSlot('array to own', DescribeOwn(GlobalItems[1]));
                end;
            }
            action(OtherTableGlobalToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    GlobalEntry.SetFilter("Location Code", 'L2');
                    Log.SetSlot('other table to own', DescribeEntry(GlobalEntry));
                end;
            }
            action(GlobalToGlobalOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    GlobalItem.SetFilter("Group Code", 'A');
                    GlobalItem.FindSet();
                    Log.SetSlot('global to global own', DescribeOwnGlobal(GlobalItem));
                end;
            }
            action(LocalToTryOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    LocalItem: Record "REC BVPP Item";
                begin
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    if TryDescribeOwn(LocalItem) then;
                end;
            }
            action(Refresh)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
            action(RecToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.SetSlot('rec to own', DescribeOwn(Rec));
                end;
            }
            action(Group2ToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    LocalItem: Record "REC BVPP Item";
                begin
                    LocalItem.FilterGroup(2);
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FilterGroup(0);
                    LocalItem.FindSet();
                    Log.SetSlot('group 2 to own', DescribeOwn(LocalItem));
                end;
            }
            action(SecondaryKeyToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    LocalItem: Record "REC BVPP Item";
                begin
                    LocalItem.SetCurrentKey("Group Code", "No.");
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    Log.SetSlot('secondary key to own', DescribeOwn(LocalItem));
                end;
            }
            action(LocalToOwnTwoParams)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    LocalItem: Record "REC BVPP Item";
                begin
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    Log.SetSlot('two params', DescribeOwnTwo(LocalItem, 7));
                end;
            }
            action(LocalToOtherPage)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    LocalItem: Record "REC BVPP Item";
                    OtherPage: Page "REC BVPP Lines Part";
                begin
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    OtherPage.SetSlot('other page');
                    OtherPage.DescribeItem(LocalItem);
                end;
            }
            action(LocalToPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Callee: Codeunit "REC BVPP Callee";
                    LocalItem: Record "REC BVPP Item";
                begin
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    CurrPage.Lines.Page.SetSlot('local to part');
                    CurrPage.Lines.Page.DescribeItem(LocalItem);
                    Log.SetSlot('local to part caller', Callee.CallerView(LocalItem));
                end;
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        LocalItem: Record "REC BVPP Item";
    begin
        if Log.GetMode() = 7 then begin
            LocalItem.SetFilter("Group Code", 'A');
            LocalItem.FindSet();
            Log.SetSlot('new record local', DescribeOwn(LocalItem));
        end;
    end;

    trigger OnOpenPage()
    var
        Callee: Codeunit "REC BVPP Callee";
        LocalItem: Record "REC BVPP Item";
    begin
        case Log.GetMode() of
            3:
                begin
                    CurrPage.Lines.Page.SetSlot('open page');
                    CurrPage.Lines.Page.DescribeItem(Rec);
                    Log.SetSlot('open page caller', Callee.CallerView(Rec));
                end;
            9:
                begin
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    Log.SetSlot('open page global own', DescribeOwnGlobal(LocalItem));
                    Log.SetSlot('open page global own caller', Callee.CallerView(LocalItem));
                end;
            5:
                begin
                    GlobalItem.SetFilter("Group Code", 'A');
                    GlobalItem.FindSet();
                    Log.SetSlot('open page global', DescribeOwn(GlobalItem));
                end;
            8:
                begin
                    CurrPage.LookupMode(true);
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    Log.SetSlot('lookup local', DescribeOwn(LocalItem));
                end;
            4:
                begin
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    Log.SetSlot('open page local', DescribeOwn(LocalItem));
                    Log.SetSlot('open page local caller', Callee.CallerView(LocalItem));
                end;
        end;
    end;

    trigger OnAfterGetRecord()
    var
        Callee: Codeunit "REC BVPP Callee";
        LocalItem: Record "REC BVPP Item";
    begin
        case Log.GetMode() of
            1:
                begin
                    CurrPage.Lines.Page.SetSlot('get record');
                    CurrPage.Lines.Page.DescribeItem(Rec);
                    Log.SetSlot('get record caller', Callee.CallerView(Rec));
                end;
            6:
                begin
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    CurrPage.Lines.Page.SetSlot('get record local');
                    CurrPage.Lines.Page.DescribeItem(LocalItem);
                end;
            2:
                begin
                    Rec.SetFilter("Location Filter", 'L1');
                    CurrPage.Lines.Page.SetSlot('get record');
                    CurrPage.Lines.Page.DescribeItem(Rec);
                    Log.SetSlot('get record caller', Callee.CallerView(Rec));
                end;
        end;
    end;

    var
        Log: Codeunit "REC BVPP Log";
        GlobalItem: Record "REC BVPP Item";
        GlobalItems: array[2] of Record "REC BVPP Item";
        GlobalEntry: Record "REC BVPP Entry";
        ProbeText: Text;

    // A global procedure of the Card, the shape of al-runner issue 9839's repro.
    procedure DescribeOwnGlobal(Copy: Record "REC BVPP Item"): Text
    var
        Callee: Codeunit "REC BVPP Callee";
    begin
        exit(Callee.Describe(Copy));
    end;

    local procedure DescribeEntry(Copy: Record "REC BVPP Entry"): Text
    begin
        exit(Copy.GetFilters() + ' n=' + Format(Copy.Count()));
    end;

    [TryFunction]
    local procedure TryDescribeOwn(Copy: Record "REC BVPP Item")
    var
        Callee: Codeunit "REC BVPP Callee";
    begin
        Log.SetSlot('try own', Callee.Describe(Copy));
    end;

    local procedure DescribeOwnTwo(Copy: Record "REC BVPP Item"; Tag: Integer): Text
    var
        Callee: Codeunit "REC BVPP Callee";
    begin
        exit(Callee.Describe(Copy) + ' tag=' + Format(Tag));
    end;

    local procedure DescribeOwn(Copy: Record "REC BVPP Item"): Text
    var
        Callee: Codeunit "REC BVPP Callee";
    begin
        exit(Callee.Describe(Copy));
    end;
}

page 79056 "REC BVPP Lines Part"
{
    PageType = ListPart;
    SourceTable = "REC BVPP Line";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "REC BVPP Log";
        Slot: Text;

    // One parameter, as the partner's procedure: the slot comes from SetSlot.
    procedure DescribeItem(Copy: Record "REC BVPP Item")
    var
        Callee: Codeunit "REC BVPP Callee";
    begin
        Log.SetSlot(Slot, Callee.Describe(Copy));
    end;

    procedure SetSlot(NewSlot: Text)
    begin
        Slot := NewSlot;
    end;
}

codeunit 79057 "BVPP N Probe Cells"
{
    Subtype = Test;

    var
        Log: Codeunit "REC BVPP Log";

    local procedure Initialize()
    var
        Item: Record "REC BVPP Item";
        Entry: Record "REC BVPP Entry";
    begin
        Item.DeleteAll();
        Entry.DeleteAll();
        InsertItem('I1', 'A');
        InsertItem('I2', 'A');
        InsertItem('I3', 'B');
        InsertItem('I4', 'A');
        InsertItem('I5', 'B');
        InsertEntry(1, 'I1', 'L1', 5);
        InsertEntry(2, 'I1', 'L2', 7);
        InsertEntry(3, 'I3', 'L2', 11);
        Log.Arm(0);
    end;

    local procedure InsertItem(No: Code[10]; GroupCode: Code[10])
    var
        Item: Record "REC BVPP Item";
    begin
        Item."No." := No;
        Item."Group Code" := GroupCode;
        Item.Insert();
    end;

    local procedure InsertEntry(EntryNo: Integer; ItemNo: Code[10]; LocationCode: Code[10]; Qty: Decimal)
    var
        Entry: Record "REC BVPP Entry";
    begin
        Entry."Entry No." := EntryNo;
        Entry."Item No." := ItemNo;
        Entry."Location Code" := LocationCode;
        Entry.Quantity := Qty;
        Entry.Insert();
    end;

    local procedure OpenCard(var Card: TestPage "REC BVPP Item Card"; FilterOnNo: Boolean)
    var
        Item: Record "REC BVPP Item";
    begin
        Item.Get('I1');
        if FilterOnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"REC BVPP Item Card", Item);
    end;

    [Test]
    procedure ByValue_HostRecToPartProc_FromOnAfterGetRecord_HostOpenedWithoutFilter()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(1);
        OpenCard(Card, false);
        Got.Set('callee', Log.GetSlot('get record'));
        Got.Set('caller', Log.GetSlot('get record caller'));
        Card.Close();
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5');
    end;

    [Test]
    procedure ByValue_HostRecToPartProc_FromOnAfterGetRecord_HostOpenedWithRangeOnNo()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(1);
        OpenCard(Card, true);
        Got.Set('callee', Log.GetSlot('get record'));
        Got.Set('caller', Log.GetSlot('get record caller'));
        Card.Close();
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={No.: I1} 1={} 2={} 3={} 4={} 5={} 6={} n=1');
    end;

    [Test]
    procedure ByValue_HostRecToPartProc_FromOnAfterGetRecord_FlowFilterSetInTrigger()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(2);
        OpenCard(Card, true);
        Got.Set('callee', Log.GetSlot('get record'));
        Got.Set('caller', Log.GetSlot('get record caller'));
        Card.Close();
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={No.: I1, Location Filter: L1} 1={} 2={} 3={} 4={} 5={} 6={} n=1');
    end;

    [Test]
    procedure ByValue_HostRecToPartProc_FromOnAction()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        OpenCard(Card, true);
        Card.RecToPart.Invoke();
        Got.Set('callee', Log.GetSlot('action'));
        Got.Set('caller', Log.GetSlot('action caller'));
        Card.Close();
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={No.: I1} 1={} 2={} 3={} 4={} 5={} 6={} n=1');
    end;

    [Test]
    procedure ByValue_PageLocalRecToOwnProc()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        OpenCard(Card, true);
        Card.LocalToOwn.Invoke();
        Got.Set('callee', Log.GetSlot('local to own'));
        Got.Set('caller', Log.GetSlot('local to own caller'));
        Card.Close();
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_PageGlobalRecToOwnProc()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        OpenCard(Card, true);
        Card.GlobalToOwn.Invoke();
        Got.Set('callee', Log.GetSlot('global to own'));
        Got.Set('caller', Log.GetSlot('global to own caller'));
        Card.Close();
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_PageLocalRecToPartProc()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        OpenCard(Card, true);
        Card.LocalToPart.Invoke();
        Got.Set('callee', Log.GetSlot('local to part'));
        Got.Set('caller', Log.GetSlot('local to part caller'));
        Card.Close();
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_PageLocalRecToCodeunitProc_Control()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        OpenCard(Card, true);
        Card.LocalToCodeunit.Invoke();
        Got.Set('callee', Log.GetSlot('local to codeunit'));
        Got.Set('caller', Log.GetSlot('local to codeunit caller'));
        Card.Close();
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_HostRecToPartProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(3);
        OpenCard(Card, true);
        Got.Set('callee', Log.GetSlot('open page'));
        Got.Set('caller', Log.GetSlot('open page caller'));
        Card.Close();
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={No.: I1} 1={} 2={} 3={} 4={} 5={} 6={} n=1');
    end;

    [Test]
    procedure ByValue_PageLocalRecToOwnProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(4);
        OpenCard(Card, true);
        Got.Set('callee', Log.GetSlot('open page local'));
        Got.Set('caller', Log.GetSlot('open page local caller'));
        Card.Close();
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_Route_OpenView_HostRecToPartProc_FromOnAfterGetRecord_FlowFilterSetInTrigger()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(2);
        Card.OpenView();
        Card.Close();
        Got.Set('callee', Log.GetSlot('get record'));
        Got.Set('caller', Log.GetSlot('get record caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Location Filter: L1} 1={} 2={} 3={} 4={} 5={} 6={} n=5');
    end;

    [Test]
    procedure ByValue_Route_OpenEdit_HostRecToPartProc_FromOnAfterGetRecord_FlowFilterSetInTrigger()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(2);
        Card.OpenEdit();
        Card.Close();
        Got.Set('callee', Log.GetSlot('get record'));
        Got.Set('caller', Log.GetSlot('get record caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Location Filter: L1} 1={} 2={} 3={} 4={} 5={} 6={} n=5');
    end;

    [Test]
    [HandlerFunctions('CloseCardModal')]
    procedure ByValue_Route_RunModal_HostRecToPartProc_FromOnAfterGetRecord_FlowFilterSetInTrigger()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Log.Arm(2);
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.RunModal(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('get record'));
        Got.Set('caller', Log.GetSlot('get record caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={No.: I1, Location Filter: L1} 1={} 2={} 3={} 4={} 5={} 6={} n=1');
    end;

    [Test]
    [HandlerFunctions('CloseCard')]
    procedure ByValue_Route_RunPageHandler_HostRecToPartProc_FromOnAfterGetRecord_FlowFilterSetInTrigger()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Log.Arm(2);
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.Run(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('get record'));
        Got.Set('caller', Log.GetSlot('get record caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={No.: I1, Location Filter: L1} 1={} 2={} 3={} 4={} 5={} 6={} n=1');
    end;

    [Test]
    procedure ByValue_Route_OpenView_PageLocalRecToOwnProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(4);
        Card.OpenView();
        Card.Close();
        Got.Set('callee', Log.GetSlot('open page local'));
        Got.Set('caller', Log.GetSlot('open page local caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_Route_OpenEdit_PageLocalRecToOwnProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(4);
        Card.OpenEdit();
        Card.Close();
        Got.Set('callee', Log.GetSlot('open page local'));
        Got.Set('caller', Log.GetSlot('open page local caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    [HandlerFunctions('CloseCardModal')]
    procedure ByValue_Route_RunModal_PageLocalRecToOwnProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Log.Arm(4);
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.RunModal(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('open page local'));
        Got.Set('caller', Log.GetSlot('open page local caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    [HandlerFunctions('CloseCard')]
    procedure ByValue_Route_RunPageHandler_PageLocalRecToOwnProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Log.Arm(4);
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.Run(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('open page local'));
        Got.Set('caller', Log.GetSlot('open page local caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [ModalPageHandler]
    procedure CloseCardModal(var Card: TestPage "REC BVPP Item Card")
    begin
    end;

    [PageHandler]
    procedure CloseCard(var Card: TestPage "REC BVPP Item Card")
    begin
    end;

    [Test]
    procedure ByValue_Route2_OpenView_HostRecToPartProc_FromOnAction()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Card.OpenView();
        Card.RecToPart.Invoke();
        Card.Close();
        Got.Set('callee', Log.GetSlot('action'));
        Got.Set('caller', Log.GetSlot('action caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5');
    end;

    [Test]
    procedure ByValue_Route2_OpenEdit_HostRecToPartProc_FromOnAction()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.RecToPart.Invoke();
        Card.Close();
        Got.Set('callee', Log.GetSlot('action'));
        Got.Set('caller', Log.GetSlot('action caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5');
    end;

    [Test]
    [HandlerFunctions('RunModalRecToPart')]
    procedure ByValue_Route2_RunModal_HostRecToPartProc_FromOnAction()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.RunModal(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('action'));
        Got.Set('caller', Log.GetSlot('action caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={No.: I1} 1={} 2={} 3={} 4={} 5={} 6={} n=1');
    end;

    [Test]
    [HandlerFunctions('RunPageHandlerRecToPart')]
    procedure ByValue_Route2_RunPageHandler_HostRecToPartProc_FromOnAction()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.Run(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('action'));
        Got.Set('caller', Log.GetSlot('action caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={No.: I1} 1={} 2={} 3={} 4={} 5={} 6={} n=1');
    end;

    [Test]
    procedure ByValue_Route2_OpenView_PageLocalRecToOwnProc()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Card.OpenView();
        Card.LocalToOwn.Invoke();
        Card.Close();
        Got.Set('callee', Log.GetSlot('local to own'));
        Got.Set('caller', Log.GetSlot('local to own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_Route2_OpenEdit_PageLocalRecToOwnProc()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.LocalToOwn.Invoke();
        Card.Close();
        Got.Set('callee', Log.GetSlot('local to own'));
        Got.Set('caller', Log.GetSlot('local to own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    [HandlerFunctions('RunModalLocalToOwn')]
    procedure ByValue_Route2_RunModal_PageLocalRecToOwnProc()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.RunModal(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('local to own'));
        Got.Set('caller', Log.GetSlot('local to own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    [HandlerFunctions('RunPageHandlerLocalToOwn')]
    procedure ByValue_Route2_RunPageHandler_PageLocalRecToOwnProc()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.Run(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('local to own'));
        Got.Set('caller', Log.GetSlot('local to own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_Route2_OpenView_PageGlobalRecToOwnProc()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Card.OpenView();
        Card.GlobalToOwn.Invoke();
        Card.Close();
        Got.Set('callee', Log.GetSlot('global to own'));
        Got.Set('caller', Log.GetSlot('global to own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_Route2_OpenEdit_PageGlobalRecToOwnProc()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.GlobalToOwn.Invoke();
        Card.Close();
        Got.Set('callee', Log.GetSlot('global to own'));
        Got.Set('caller', Log.GetSlot('global to own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    [HandlerFunctions('RunModalGlobalToOwn')]
    procedure ByValue_Route2_RunModal_PageGlobalRecToOwnProc()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.RunModal(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('global to own'));
        Got.Set('caller', Log.GetSlot('global to own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    [HandlerFunctions('RunPageHandlerGlobalToOwn')]
    procedure ByValue_Route2_RunPageHandler_PageGlobalRecToOwnProc()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.Run(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('global to own'));
        Got.Set('caller', Log.GetSlot('global to own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_Route2_OpenView_PageLocalRecToPartProc()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Card.OpenView();
        Card.LocalToPart.Invoke();
        Card.Close();
        Got.Set('callee', Log.GetSlot('local to part'));
        Got.Set('caller', Log.GetSlot('local to part caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_Route2_OpenEdit_PageLocalRecToPartProc()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.LocalToPart.Invoke();
        Card.Close();
        Got.Set('callee', Log.GetSlot('local to part'));
        Got.Set('caller', Log.GetSlot('local to part caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    [HandlerFunctions('RunModalLocalToPart')]
    procedure ByValue_Route2_RunModal_PageLocalRecToPartProc()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.RunModal(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('local to part'));
        Got.Set('caller', Log.GetSlot('local to part caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    [HandlerFunctions('RunPageHandlerLocalToPart')]
    procedure ByValue_Route2_RunPageHandler_PageLocalRecToPartProc()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.Run(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('local to part'));
        Got.Set('caller', Log.GetSlot('local to part caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_Route2_OpenView_HostRecToPartProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(3);
        Card.OpenView();
        Card.Close();
        Got.Set('callee', Log.GetSlot('open page'));
        Got.Set('caller', Log.GetSlot('open page caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds= inv=0 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5');
    end;

    [Test]
    procedure ByValue_Route2_OpenEdit_HostRecToPartProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(3);
        Card.OpenEdit();
        Card.Close();
        Got.Set('callee', Log.GetSlot('open page'));
        Got.Set('caller', Log.GetSlot('open page caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds= inv=0 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5');
    end;

    [Test]
    [HandlerFunctions('RunModalOpen')]
    procedure ByValue_Route2_RunModal_HostRecToPartProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Log.Arm(3);
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.RunModal(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('open page'));
        Got.Set('caller', Log.GetSlot('open page caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={No.: I1} 1={} 2={} 3={} 4={} 5={} 6={} n=1');
    end;

    [Test]
    [HandlerFunctions('RunPageHandlerOpen')]
    procedure ByValue_Route2_RunPageHandler_HostRecToPartProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Log.Arm(3);
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.Run(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('open page'));
        Got.Set('caller', Log.GetSlot('open page caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={No.: I1} 1={} 2={} 3={} 4={} 5={} 6={} n=1');
    end;

    [Test]
    procedure ByValue_Route2_OpenView_HostRecToPartProc_FromOnAfterGetRecord_AfterNext()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(2);
        Card.OpenView();
        Card.First();
        Card.Next();
        Got.Set('No.', Card."No.".Value());
        Got.Set('callee', Log.GetSlot('get record'));
        Got.Set('caller', Log.GetSlot('get record caller'));
        Card.Close();
        Check(Got, 'No.', 'I2');
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I2 inv=0 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Location Filter: L1} 1={} 2={} 3={} 4={} 5={} 6={} n=5');
    end;

    [ModalPageHandler]
    procedure RunModalRecToPart(var Card: TestPage "REC BVPP Item Card")
    begin
        Card.RecToPart.Invoke();
    end;

    [PageHandler]
    procedure RunPageHandlerRecToPart(var Card: TestPage "REC BVPP Item Card")
    begin
        Card.RecToPart.Invoke();
    end;

    [ModalPageHandler]
    procedure RunModalLocalToOwn(var Card: TestPage "REC BVPP Item Card")
    begin
        Card.LocalToOwn.Invoke();
    end;

    [PageHandler]
    procedure RunPageHandlerLocalToOwn(var Card: TestPage "REC BVPP Item Card")
    begin
        Card.LocalToOwn.Invoke();
    end;

    [ModalPageHandler]
    procedure RunModalGlobalToOwn(var Card: TestPage "REC BVPP Item Card")
    begin
        Card.GlobalToOwn.Invoke();
    end;

    [PageHandler]
    procedure RunPageHandlerGlobalToOwn(var Card: TestPage "REC BVPP Item Card")
    begin
        Card.GlobalToOwn.Invoke();
    end;

    [ModalPageHandler]
    procedure RunModalLocalToPart(var Card: TestPage "REC BVPP Item Card")
    begin
        Card.LocalToPart.Invoke();
    end;

    [PageHandler]
    procedure RunPageHandlerLocalToPart(var Card: TestPage "REC BVPP Item Card")
    begin
        Card.LocalToPart.Invoke();
    end;

    [ModalPageHandler]
    procedure RunModalOpen(var Card: TestPage "REC BVPP Item Card")
    begin
    end;

    [PageHandler]
    procedure RunPageHandlerOpen(var Card: TestPage "REC BVPP Item Card")
    begin
    end;

    [Test]
    procedure ByValue_Global_RunTrap_LocalToGlobalOwnProc_FromOnAction()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"REC BVPP Item Card", Item);
        Card.LocalToGlobalOwn.Invoke();
        Card.Close();
        Got.Set('callee', Log.GetSlot('global own'));
        Got.Set('caller', Log.GetSlot('global own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_Global_OpenView_LocalToGlobalOwnProc_FromOnAction()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Card.OpenView();
        Card.LocalToGlobalOwn.Invoke();
        Card.Close();
        Got.Set('callee', Log.GetSlot('global own'));
        Got.Set('caller', Log.GetSlot('global own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_Global_OpenEdit_LocalToGlobalOwnProc_FromOnAction()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Card.OpenEdit();
        Card.LocalToGlobalOwn.Invoke();
        Card.Close();
        Got.Set('callee', Log.GetSlot('global own'));
        Got.Set('caller', Log.GetSlot('global own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    [HandlerFunctions('RunModalGlobalLocalToGlobalOwn')]
    procedure ByValue_Global_RunModal_LocalToGlobalOwnProc_FromOnAction()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.RunModal(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('global own'));
        Got.Set('caller', Log.GetSlot('global own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    [HandlerFunctions('RunPageHandlerGlobalLocalToGlobalOwn')]
    procedure ByValue_Global_RunPageHandler_LocalToGlobalOwnProc_FromOnAction()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.Run(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('global own'));
        Got.Set('caller', Log.GetSlot('global own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_Global_RunTrap_LocalToGlobalOwnProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(9);
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"REC BVPP Item Card", Item);
        Card.Close();
        Got.Set('callee', Log.GetSlot('open page global own'));
        Got.Set('caller', Log.GetSlot('open page global own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_Global_OpenView_LocalToGlobalOwnProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(9);
        Card.OpenView();
        Card.Close();
        Got.Set('callee', Log.GetSlot('open page global own'));
        Got.Set('caller', Log.GetSlot('open page global own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    procedure ByValue_Global_OpenEdit_LocalToGlobalOwnProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Card: TestPage "REC BVPP Item Card";
    begin
        Initialize();
        Log.Arm(9);
        Card.OpenEdit();
        Card.Close();
        Got.Set('callee', Log.GetSlot('open page global own'));
        Got.Set('caller', Log.GetSlot('open page global own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    [HandlerFunctions('RunModalGlobalOpen')]
    procedure ByValue_Global_RunModal_LocalToGlobalOwnProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Log.Arm(9);
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.RunModal(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('open page global own'));
        Got.Set('caller', Log.GetSlot('open page global own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [Test]
    [HandlerFunctions('RunPageHandlerGlobalOpen')]
    procedure ByValue_Global_RunPageHandler_LocalToGlobalOwnProc_FromOnOpenPage()
    var
        Got: Dictionary of [Text, Text];
        Item: Record "REC BVPP Item";
    begin
        Initialize();
        Log.Arm(9);
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Page.Run(Page::"REC BVPP Item Card", Item);
        Got.Set('callee', Log.GetSlot('open page global own'));
        Got.Set('caller', Log.GetSlot('open page global own caller'));
        Check(Got, 'callee', 'grp=0 key=No. asc=Yes -1={} 0={} 1={} 2={} 3={} 4={} 5={} 6={} n=5 holds=I1 inv=7 nB=2');
        Check(Got, 'caller', 'grp=0 -1={} 0={Group Code: A} 1={} 2={} 3={} 4={} 5={} 6={} n=3');
    end;

    [ModalPageHandler]
    procedure RunModalGlobalLocalToGlobalOwn(var Card: TestPage "REC BVPP Item Card")
    begin
        Card.LocalToGlobalOwn.Invoke();
    end;

    [PageHandler]
    procedure RunPageHandlerGlobalLocalToGlobalOwn(var Card: TestPage "REC BVPP Item Card")
    begin
        Card.LocalToGlobalOwn.Invoke();
    end;

    [ModalPageHandler]
    procedure RunModalGlobalOpen(var Card: TestPage "REC BVPP Item Card")
    begin
    end;

    [PageHandler]
    procedure RunPageHandlerGlobalOpen(var Card: TestPage "REC BVPP Item Card")
    begin
    end;

    local procedure Check(Got: Dictionary of [Text, Text]; Name: Text; Expected: Text)
    begin
        if Got.Get(Name) <> Expected then
            Error('%1: expected %2, got %3', Name, Expected, Got.Get(Name));
    end;
}

// Shared by the neighbors, each in a test codeunit of its own (a test after a refused one of the same codeunit is not
// trusted).
codeunit 79058 "BVPP N Setup"
{
    procedure Initialize()
    var
        Item: Record "REC BVPP Item";
        Log: Codeunit "REC BVPP Log";
    begin
        Item.DeleteAll();
        Item."No." := 'I1';
        Item."Group Code" := 'A';
        Item.Insert();
        Item."No." := 'I2';
        Item.Insert();
        Item."No." := 'I3';
        Item."Group Code" := 'B';
        Item.Insert();
        Log.Arm(0);
    end;

    procedure OpenCard(var Card: TestPage "REC BVPP Item Card")
    var
        Item: Record "REC BVPP Item";
    begin
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"REC BVPP Item Card", Item);
    end;
}

codeunit 79059 "BVPP N Rec To Own"
{
    Subtype = Test;

    [Test]
    procedure RecToOwnProc_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Setup.OpenCard(Card);
        Card.RecToOwn.Invoke();
        Card.Close();
        if Log.GetSlot('rec to own') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79060 "BVPP N Open Page Global"
{
    Subtype = Test;

    [Test]
    procedure GlobalToOwnProc_FromOnOpenPage_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Log.Arm(5);
        Setup.OpenCard(Card);
        Card.Close();
        if Log.GetSlot('open page global') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79061 "BVPP N Group 2"
{
    Subtype = Test;

    [Test]
    procedure Group2FilterToOwnProc_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Setup.OpenCard(Card);
        Card.Group2ToOwn.Invoke();
        Card.Close();
        if Log.GetSlot('group 2 to own') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79062 "BVPP N Secondary Key"
{
    Subtype = Test;

    [Test]
    procedure SecondaryKeyToOwnProc_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Setup.OpenCard(Card);
        Card.SecondaryKeyToOwn.Invoke();
        Card.Close();
        if Log.GetSlot('secondary key to own') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79063 "BVPP N Two Params"
{
    Subtype = Test;

    [Test]
    procedure OwnProcWithTwoParams_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Setup.OpenCard(Card);
        Card.LocalToOwnTwoParams.Invoke();
        Card.Close();
        if Log.GetSlot('two params') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79064 "BVPP N Other Page"
{
    Subtype = Test;

    [Test]
    procedure ProcOfAPageThatIsNoPart_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Setup.OpenCard(Card);
        Card.LocalToOtherPage.Invoke();
        Card.Close();
        if Log.GetSlot('other page') = '(not logged)' then
            Error('the callee did not run');
    end;
}

// Hosts outside the measured part and page: a ListPart with a stored source table, a ListPart over the Card's own table,
// a part in the FactBox area, a Card with a SourceTableView, and a List page.
page 79073 "BVPP N Stored Lines"
{
    PageType = ListPart;
    SourceTable = "REC BVPP Line";
    ApplicationArea = All;

    layout { area(Content) { repeater(Rows) { field("Line No."; Rec."Line No.") { ApplicationArea = All; } } } }

    procedure DescribeItem(Copy: Record "REC BVPP Item")
    var
        Callee: Codeunit "REC BVPP Callee";
        Log: Codeunit "REC BVPP Log";
    begin
        Log.SetSlot('variant', Callee.Describe(Copy));
    end;
}

page 79074 "BVPP N Item Lines"
{
    PageType = ListPart;
    SourceTable = "REC BVPP Item";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } } } }

    procedure DescribeItem(Copy: Record "REC BVPP Item")
    var
        Callee: Codeunit "REC BVPP Callee";
        Log: Codeunit "REC BVPP Log";
    begin
        Log.SetSlot('variant', Callee.Describe(Copy));
    end;
}

page 79075 "BVPP N Stored Host"
{
    PageType = Card;
    SourceTable = "REC BVPP Item";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "BVPP N Stored Lines") { ApplicationArea = All; }
        }
    }

    actions { area(Processing) { action(RecToPart) { ApplicationArea = All; trigger OnAction() begin Rec.SetFilter("Location Filter", 'L1'); CurrPage.Lines.Page.DescribeItem(Rec); end; } } }
}

page 79076 "BVPP N Item Host"
{
    PageType = Card;
    SourceTable = "REC BVPP Item";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "BVPP N Item Lines") { ApplicationArea = All; }
        }
    }

    actions { area(Processing) { action(RecToPart) { ApplicationArea = All; trigger OnAction() begin Rec.SetFilter("Location Filter", 'L1'); CurrPage.Lines.Page.DescribeItem(Rec); end; } } }
}

page 79077 "BVPP N FactBox Host"
{
    PageType = Card;
    SourceTable = "REC BVPP Item";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Lines; "REC BVPP Lines Part") { ApplicationArea = All; }
        }
    }

    actions { area(Processing) { action(RecToPart) { ApplicationArea = All; trigger OnAction() begin Rec.SetFilter("Location Filter", 'L1'); CurrPage.Lines.Page.SetSlot('variant'); CurrPage.Lines.Page.DescribeItem(Rec); end; } } }
}

page 79078 "BVPP N View Card"
{
    PageType = Card;
    SourceTable = "REC BVPP Item";
    SourceTableView = sorting("No.");
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }

    actions
    {
        area(Processing)
        {
            action(LocalToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    LocalItem: Record "REC BVPP Item";
                    Log: Codeunit "REC BVPP Log";
                begin
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    Log.SetSlot('variant', DescribeOwn(LocalItem));
                end;
            }
        }
    }

    local procedure DescribeOwn(Copy: Record "REC BVPP Item"): Text
    var
        Callee: Codeunit "REC BVPP Callee";
    begin
        exit(Callee.Describe(Copy));
    end;
}

page 79079 "BVPP N List"
{
    PageType = List;
    SourceTable = "REC BVPP Item";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(LocalToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    LocalItem: Record "REC BVPP Item";
                    Log: Codeunit "REC BVPP Log";
                begin
                    LocalItem.SetFilter("Group Code", 'A');
                    LocalItem.FindSet();
                    Log.SetSlot('variant', DescribeOwn(LocalItem));
                end;
            }
        }
    }

    local procedure DescribeOwn(Copy: Record "REC BVPP Item"): Text
    var
        Callee: Codeunit "REC BVPP Callee";
    begin
        exit(Callee.Describe(Copy));
    end;
}

codeunit 79080 "BVPP N XRec"
{
    Subtype = Test;

    [Test]
    procedure XRecToOwnProc_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Setup.OpenCard(Card);
        Card.XRecToOwn.Invoke();
        Card.Close();
        if Log.GetSlot('xrec to own') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79081 "BVPP N Array"
{
    Subtype = Test;

    [Test]
    procedure GlobalArrayElementToOwnProc_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Setup.OpenCard(Card);
        Card.GlobalArrayToOwn.Invoke();
        Card.Close();
        if Log.GetSlot('array to own') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79082 "BVPP N Other Table"
{
    Subtype = Test;

    [Test]
    procedure GlobalOfAnotherTableToOwnProc_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Setup.OpenCard(Card);
        Card.OtherTableGlobalToOwn.Invoke();
        Card.Close();
        if Log.GetSlot('other table to own') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79083 "BVPP N Get Record Local"
{
    Subtype = Test;

    [Test]
    procedure LocalToPartProc_FromOnAfterGetRecord_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Log.Arm(6);
        Setup.OpenCard(Card);
        Card.Close();
        if Log.GetSlot('get record local') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79084 "BVPP N New Record"
{
    Subtype = Test;

    [Test]
    procedure LocalToOwnProc_FromOnNewRecord_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Log.Arm(7);
        Card.OpenNew();
        Card.Close();
        if Log.GetSlot('new record local') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79085 "BVPP N Validate"
{
    Subtype = Test;

    [Test]
    procedure LocalToOwnProc_FromFieldOnValidate_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Setup.OpenCard(Card);
        Card.Probe.SetValue('x');
        Card.Close();
        if Log.GetSlot('validate local') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79086 "BVPP N Open New"
{
    Subtype = Test;

    [Test]
    procedure LocalToOwnProc_FromOnOpenPage_OpenNew_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Log.Arm(4);
        Card.OpenNew();
        Card.Close();
        if Log.GetSlot('open page local') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79087 "BVPP N Stored Part"
{
    Subtype = Test;

    [Test]
    procedure RecToStoredListPartProc_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Host: TestPage "BVPP N Stored Host";
    begin
        Setup.Initialize();
        Host.OpenView();
        Host.RecToPart.Invoke();
        Host.Close();
        if Log.GetSlot('variant') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79088 "BVPP N Same Table Part"
{
    Subtype = Test;

    [Test]
    procedure RecToListPartOfTheCardsTableProc_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Host: TestPage "BVPP N Item Host";
    begin
        Setup.Initialize();
        Host.OpenView();
        Host.RecToPart.Invoke();
        Host.Close();
        if Log.GetSlot('variant') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79089 "BVPP N FactBox"
{
    Subtype = Test;

    [Test]
    procedure RecToFactBoxPartProc_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Host: TestPage "BVPP N FactBox Host";
    begin
        Setup.Initialize();
        Host.OpenView();
        Host.RecToPart.Invoke();
        Host.Close();
        if Log.GetSlot('variant') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79090 "BVPP N View"
{
    Subtype = Test;

    [Test]
    procedure LocalToOwnProc_CardWithSourceTableView_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Host: TestPage "BVPP N View Card";
    begin
        Setup.Initialize();
        Host.OpenView();
        Host.LocalToOwn.Invoke();
        Host.Close();
        if Log.GetSlot('variant') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79091 "BVPP N List Page"
{
    Subtype = Test;

    [Test]
    procedure LocalToOwnProc_FromAListPage_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Host: TestPage "BVPP N List";
    begin
        Setup.Initialize();
        Host.OpenView();
        Host.LocalToOwn.Invoke();
        Host.Close();
        if Log.GetSlot('variant') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79092 "BVPP N Run Modal Used"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure LocalToOwnProc_RunModalWithItsResultUsed_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Item: Record "REC BVPP Item";
        Result: Action;
    begin
        Setup.Initialize();
        Log.Arm(4);
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        Result := Page.RunModal(Page::"REC BVPP Item Card", Item);
        if Log.GetSlot('open page local') = '(not logged)' then
            Error('the callee did not run');
    end;

    [ModalPageHandler]
    procedure CardModal(var Card: TestPage "REC BVPP Item Card")
    begin
    end;
}

codeunit 79093 "BVPP N Table View Run"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CardRun')]
    procedure LocalToOwnProc_PageVariableSetTableViewThenRun_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Item: Record "REC BVPP Item";
        CardPage: Page "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Log.Arm(4);
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        CardPage.SetTableView(Item);
        CardPage.Run();
        if Log.GetSlot('open page local') = '(not logged)' then
            Error('the callee did not run');
    end;

    [PageHandler]
    procedure CardRun(var Card: TestPage "REC BVPP Item Card")
    begin
    end;
}

codeunit 79094 "BVPP N Set Record Modal"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure LocalToOwnProc_PageVariableSetRecordThenRunModal_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Item: Record "REC BVPP Item";
        CardPage: Page "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Log.Arm(4);
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        CardPage.SetRecord(Item);
        CardPage.RunModal();
        if Log.GetSlot('open page local') = '(not logged)' then
            Error('the callee did not run');
    end;

    [ModalPageHandler]
    procedure CardModal(var Card: TestPage "REC BVPP Item Card")
    begin
    end;
}

codeunit 79095 "BVPP N Lookup Mode"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure LocalToOwnProc_PageVariableLookupMode_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Item: Record "REC BVPP Item";
        CardPage: Page "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Log.Arm(4);
        Item.Get('I1');
        Item.SetRange("No.", 'I1');
        CardPage.SetRecord(Item);
        CardPage.LookupMode(true);
        CardPage.RunModal();
        if Log.GetSlot('open page local') = '(not logged)' then
            Error('the callee did not run');
    end;

    [ModalPageHandler]
    procedure CardModal(var Card: TestPage "REC BVPP Item Card")
    begin
    end;
}

codeunit 79096 "BVPP N New Then View"
{
    Subtype = Test;

    [Test]
    procedure LocalToOwnProc_OpenNewThenView_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Card.OpenNew();
        Card.View().Invoke();
        Card.LocalToOwn.Invoke();
        Card.Close();
        if Log.GetSlot('local to own') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79097 "BVPP N View Then Edit"
{
    Subtype = Test;

    [Test]
    procedure LocalToOwnProc_OpenViewThenEdit_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Card.OpenView();
        Card.Edit().Invoke();
        Card.LocalToOwn.Invoke();
        Card.Close();
        if Log.GetSlot('local to own') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79098 "BVPP N Lookup"
{
    Subtype = Test;

    [Test]
    procedure LocalToOwnProc_LookupModeInOnOpenPage_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Log.Arm(8);
        Card.OpenView();
        Card.Close();
        if Log.GetSlot('lookup local') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79100 "BVPP N Try Own"
{
    Subtype = Test;

    [Test]
    procedure LocalToATryFunctionOwnProc_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Card.OpenView();
        Card.LocalToTryOwn.Invoke();
        Card.Close();
        if Log.GetSlot('try own') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79106 "BVPP N Global To Global"
{
    Subtype = Test;

    [Test]
    procedure GlobalRecToAGlobalOwnProc_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Card.OpenView();
        Card.GlobalToGlobalOwn.Invoke();
        Card.Close();
        if Log.GetSlot('global to global own') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79107 "BVPP N Next Then First"
{
    Subtype = Test;

    [Test]
    procedure RecToPartProc_OnAfterGetRecordAfterNextThenFirst_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Card.OpenView();
        Card.Next();
        Log.Arm(2);
        Card.First();
        Card.Close();
        if Log.GetSlot('get record') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79101 "BVPP N Last"
{
    Subtype = Test;

    [Test]
    procedure RecToPartProc_OnAfterGetRecordAfterLast_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Card.OpenView();
        Log.Arm(2);
        Card.Last();
        Card.Close();
        if Log.GetSlot('get record') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79102 "BVPP N Previous"
{
    Subtype = Test;

    [Test]
    procedure RecToPartProc_OnAfterGetRecordAfterPrevious_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Card.OpenView();
        Log.Arm(2);
        Card.Last();
        Card.Previous();
        Card.Close();
        if Log.GetSlot('get record') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79103 "BVPP N GoToKey"
{
    Subtype = Test;

    [Test]
    procedure RecToPartProc_OnAfterGetRecordAfterGoToKey_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Card.OpenView();
        Log.Arm(2);
        Card.GoToKey('I3');
        Card.Close();
        if Log.GetSlot('get record') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79104 "BVPP N Filter"
{
    Subtype = Test;

    [Test]
    procedure RecToPartProc_OnAfterGetRecordAfterTestPageFilter_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Card.OpenView();
        Log.Arm(2);
        Card.Filter.SetFilter("No.", 'I2');
        Card.Close();
        if Log.GetSlot('get record') = '(not logged)' then
            Error('the callee did not run');
    end;
}

codeunit 79105 "BVPP N Update"
{
    Subtype = Test;

    [Test]
    procedure RecToPartProc_OnAfterGetRecordAfterCurrPageUpdate_Refused()
    var
        Setup: Codeunit "BVPP N Setup";
        Log: Codeunit "REC BVPP Log";
        Card: TestPage "REC BVPP Item Card";
    begin
        Setup.Initialize();
        Card.OpenView();
        Log.Arm(2);
        Card.Refresh.Invoke();
        Card.Close();
        if Log.GetSlot('get record') = '(not logged)' then
            Error('the callee did not run');
    end;
}
