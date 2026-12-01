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
            5:
                begin
                    GlobalItem.SetFilter("Group Code", 'A');
                    GlobalItem.FindSet();
                    Log.SetSlot('open page global', DescribeOwn(GlobalItem));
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
    begin
        case Log.GetMode() of
            1:
                begin
                    CurrPage.Lines.Page.SetSlot('get record');
                    CurrPage.Lines.Page.DescribeItem(Rec);
                    Log.SetSlot('get record caller', Callee.CallerView(Rec));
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
