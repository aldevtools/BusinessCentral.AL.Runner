// Neighbors of the by-value view of a page's own Rec handed from the page's code (al-runner issue 8596, shapes 1 and 3) and of a
// temporary record with an ad hoc key handed by value to a parameter that is not temporary (al-runner issue 9662). Invented
// objects after corpus PR 1691 (record/filters/ByValuePageProcedureView.al); the same source as the al-test-cli suite test
// by_value_page_rec.rs.
table 50480 "BVPG Head"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50481 "BVPG Row"
{
    fields
    {
        field(1; "Head No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Amount; Decimal) { }
        field(4; Note; Text[30]) { }
        field(5; Kind; Code[10]) { }
    }
    keys
    {
        key(PK; "Head No.", "Line No.") { Clustered = true; }
        key(ByKind; Kind, "Line No.") { }
    }

    procedure Describe(Copy: Record "BVPG Row"): Text
    var
        Callee: Codeunit "BVPG Callee";
    begin
        exit(Callee.Describe(Copy));
    end;

    // Neighbor: Rec.Proc(Rec, X), a table procedure with a second parameter.
    procedure DescribeTagged(Copy: Record "BVPG Row"; Tag: Text): Text
    var
        Callee: Codeunit "BVPG Callee";
    begin
        exit(Tag + Callee.Describe(Copy));
    end;

    // `ByValue_PageTrigger_RowProcRowTwoParams_Group2`: Rec.Proc(Rec, X) with an Integer X.
    procedure DescribeTwo(Copy: Record "BVPG Row"; Tag: Integer): Text
    var
        Callee: Codeunit "BVPG Callee";
    begin
        exit(Format(Tag) + Callee.Describe(Copy));
    end;

    // Neighbor: a third parameter, no cell.
    procedure DescribeThree(Copy: Record "BVPG Row"; Tag: Integer; Other: Integer): Text
    var
        Callee: Codeunit "BVPG Callee";
    begin
        exit(Format(Tag + Other) + Callee.Describe(Copy));
    end;

    // `ByValue_PageTrigger_RowProcRow_Group2_SecondKeyField`, and in group 0 a neighbor: a filter on the second primary key
    // field.
    procedure SelectLine(Group: Integer)
    begin
        FilterGroup(Group);
        SetRange("Line No.", 10000);
        FilterGroup(0);
    end;

    procedure SelectBatch(Group: Integer)
    begin
        FilterGroup(Group);
        SetRange("Head No.", 'H1');
        FilterGroup(0);
    end;
}

table 50482 "BVPG Log"
{
    fields { field(1; Slot; Code[20]) { } field(2; Value; Text[250]) { } }
    keys { key(PK; Slot) { Clustered = true; } }
}

codeunit 50483 "BVPG Callee"
{
    procedure Describe(var R: Record "BVPG Row"): Text
    var
        Group: Integer;
        F2: Text;
        F4: Text;
    begin
        Group := R.FilterGroup();
        R.FilterGroup(2);
        F2 := R.GetFilters();
        R.FilterGroup(4);
        F4 := R.GetFilters();
        R.FilterGroup(0);
        exit(StrSubstNo('grp=%1 key=%2 f={%3} g2={%4} g4={%5} n=%6', Group, R.CurrentKey(), R.GetFilters(), F2, F4, R.Count()));
    end;

    procedure ByValue(R: Record "BVPG Row"): Text
    begin
        exit(Describe(R));
    end;

    procedure AdHoc(R: Record "BVPG Row"): Text
    begin
        exit('temp=' + Format(R.IsTemporary()) + ' key=' + R.CurrentKey() + ' view=' + R.GetView());
    end;

    procedure AdHocFiltered(R: Record "BVPG Row"): Text
    begin
        exit('temp=' + Format(R.IsTemporary()) + ' key=' + R.CurrentKey() + ' f={' + R.GetFilters() + '} view=' + R.GetView());
    end;

    // The callee's own local procedure is the by-value callee: the caller is this codeunit, not a test codeunit.
    procedure AdHocViaOwnLocal(var R: Record "BVPG Row"): Text
    begin
        exit(OwnAdHoc(R));
    end;

    local procedure OwnAdHoc(R: Record "BVPG Row"): Text
    begin
        exit('temp=' + Format(R.IsTemporary()) + ' key=' + R.CurrentKey() + ' view=' + R.GetView());
    end;

    procedure Put(Slot: Code[20]; Value: Text)
    var
        Log: Record "BVPG Log";
    begin
        Log.Slot := Slot;
        Log.Value := CopyStr(Value, 1, MaxStrLen(Log.Value));
        if not Log.Insert() then
            Log.Modify();
    end;

    procedure Got(Slot: Code[20]): Text
    var
        Log: Record "BVPG Log";
    begin
        if Log.Get(Slot) then
            exit(Log.Value);
        exit('(not logged)');
    end;

    procedure Seed()
    var
        Head: Record "BVPG Head";
        Row: Record "BVPG Row";
    begin
        Head.DeleteAll();
        Row.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Head."No." := 'H2';
        Head.Insert();
        AddRow('H1', 10000, 'K2');
        AddRow('H1', 20000, 'K1');
        AddRow('H2', 10000, 'K1');
    end;

    procedure AddRow(HeadNo: Code[10]; LineNo: Integer; Kind: Code[10])
    var
        Row: Record "BVPG Row";
    begin
        Row."Head No." := HeadNo;
        Row."Line No." := LineNo;
        Row.Note := 'old';
        Row.Kind := Kind;
        Row.Insert();
    end;

    procedure Expect(Actual: Text; Want: Text)
    begin
        if Actual <> Want then
            Error('%1', Actual);
    end;
}

page 50484 "BVPG Head Card"
{
    PageType = Document;
    SourceTable = "BVPG Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(CardPart; "BVPG Row Card Part") { SubPageLink = "Head No." = field("No."); }
            part(ListPart; "BVPG Row List Part") { SubPageLink = "Head No." = field("No."); }
        }
    }
}

page 50485 "BVPG Row Card Part"
{
    PageType = CardPart;
    SourceTable = "BVPG Row";
    layout { area(Content) { field("Line No."; Rec."Line No.") { } } }

    trigger OnAfterGetRecord()
    var
        Callee: Codeunit "BVPG Callee";
    begin
        Callee.Put('part', OwnLocal(Rec));
    end;

    local procedure OwnLocal(Copy: Record "BVPG Row"): Text
    var
        Callee: Codeunit "BVPG Callee";
    begin
        exit(Callee.Describe(Copy));
    end;
}

page 50486 "BVPG Row List Part"
{
    PageType = ListPart;
    SourceTable = "BVPG Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { Editable = false; }
                field(Note; Rec.Note)
                {
                    trigger OnValidate()
                    var
                        Callee: Codeunit "BVPG Callee";
                    begin
                        Callee.Put('listpart', OwnLocal(Rec));
                    end;
                }
            }
        }
    }

    local procedure OwnLocal(Copy: Record "BVPG Row"): Text
    var
        Callee: Codeunit "BVPG Callee";
    begin
        exit(Callee.Describe(Copy));
    end;
}

page 50487 "BVPG Via Head Card"
{
    PageType = Document;
    SourceTable = "BVPG Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(ViaPart; "BVPG Via Card Part") { SubPageLink = "Head No." = field("No."); }
        }
    }
}

// The Base Application factbox's shape: the trigger calls a local procedure with no arguments, which hands Rec on.
page 50488 "BVPG Via Card Part"
{
    PageType = CardPart;
    SourceTable = "BVPG Row";
    layout { area(Content) { field("Line No."; Rec."Line No.") { } } }

    trigger OnAfterGetRecord()
    var
        Callee: Codeunit "BVPG Callee";
    begin
        Callee.Put('via', ViaPageProc());
    end;

    local procedure ViaPageProc(): Text
    begin
        exit(OwnLocal(Rec));
    end;

    local procedure OwnLocal(Copy: Record "BVPG Row"): Text
    var
        Callee: Codeunit "BVPG Callee";
    begin
        exit(Callee.Describe(Copy));
    end;
}

page 50489 "BVPG Row List"
{
    PageType = List;
    SourceTable = "BVPG Row";
    layout { area(Content) { repeater(Lines) { field("Line No."; Rec."Line No.") { } } } }

    trigger OnAfterGetRecord()
    var
        Callee: Codeunit "BVPG Callee";
    begin
        Callee.Put('list', OwnLocal(Rec));
    end;

    local procedure OwnLocal(Copy: Record "BVPG Row"): Text
    var
        Callee: Codeunit "BVPG Callee";
    begin
        exit(Callee.Describe(Copy));
    end;
}

page 50490 "BVPG Journal"
{
    PageType = Worksheet;
    SourceTable = "BVPG Row";
    DelayedInsert = true;
    layout { area(Content) { repeater(Lines) { field(Amount; Rec.Amount) { } } } }
    actions
    {
        area(Processing)
        {
            action(DescribeAction)
            {
                trigger OnAction()
                var
                    Callee: Codeunit "BVPG Callee";
                begin
                    Callee.Put('action', Rec.Describe(Rec));
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SelectBatch(2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Callee: Codeunit "BVPG Callee";
    begin
        Callee.Put('journal', Rec.Describe(Rec));
        Callee.Put('journal_via', DescribeViaPage());
        Callee.Put('journal_cu', Callee.ByValue(Rec));
    end;

    local procedure DescribeViaPage(): Text
    begin
        exit(Rec.Describe(Rec));
    end;
}

// Neighbor: a Card page, a page type no cell has, hands its filtered Rec to its own procedure and to Rec.Describe(Rec).
page 50491 "BVPG Row Card"
{
    PageType = Card;
    SourceTable = "BVPG Row";
    layout { area(Content) { field("Line No."; Rec."Line No.") { } } }

    trigger OnOpenPage()
    begin
        Rec.SelectBatch(2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Callee: Codeunit "BVPG Callee";
    begin
        Callee.Put('card', OwnLocal(Rec));
    end;

    local procedure OwnLocal(Copy: Record "BVPG Row"): Text
    var
        Callee: Codeunit "BVPG Callee";
    begin
        exit(Callee.Describe(Copy));
    end;
}

page 50492 "BVPG Row Card RowProc"
{
    PageType = Card;
    SourceTable = "BVPG Row";
    layout { area(Content) { field("Line No."; Rec."Line No.") { } } }

    trigger OnOpenPage()
    begin
        Rec.SelectBatch(2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Callee: Codeunit "BVPG Callee";
    begin
        Callee.Put('cardrow', Rec.Describe(Rec));
    end;
}

// Neighbors: a local record of the page, not its Rec, handed from the page's trigger.
page 50493 "BVPG Local Journal"
{
    PageType = Worksheet;
    SourceTable = "BVPG Row";
    layout { area(Content) { repeater(Lines) { field(Amount; Rec.Amount) { } } } }

    trigger OnAfterGetCurrRecord()
    var
        Callee: Codeunit "BVPG Callee";
        Other: Record "BVPG Row";
    begin
        Other.SelectBatch(2);
        Callee.Put('local_row', Other.Describe(Other));
        Callee.Put('local_own', OwnLocal(Other));
    end;

    local procedure OwnLocal(Copy: Record "BVPG Row"): Text
    var
        Callee: Codeunit "BVPG Callee";
    begin
        exit(Callee.Describe(Copy));
    end;
}

// Neighbor: the page procedure of `ByValue_PageTrigger_ProcNoReceiver_Group2` called from OnAction, not from
// OnAfterGetCurrRecord, no cell. The page has no OnAfterGetCurrRecord, so only the action hands Rec on.
page 50502 "BVPG Journal Via Action"
{
    PageType = Worksheet;
    SourceTable = "BVPG Row";
    layout { area(Content) { repeater(Lines) { field(Amount; Rec.Amount) { } } } }
    actions
    {
        area(Processing)
        {
            action(ViaAction)
            {
                trigger OnAction()
                var
                    Callee: Codeunit "BVPG Callee";
                begin
                    Callee.Put('action_via', DescribeViaPage());
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SelectBatch(2);
    end;

    local procedure DescribeViaPage(): Text
    begin
        exit(Rec.Describe(Rec));
    end;
}

// Neighbor: an action's Rec.Proc(Rec) with the filter in group 0, no cell (the action cell holds it in group 2).
page 50495 "BVPG Journal Group0"
{
    PageType = Worksheet;
    SourceTable = "BVPG Row";
    layout { area(Content) { repeater(Lines) { field(Amount; Rec.Amount) { } } } }
    actions
    {
        area(Processing)
        {
            action(DescribeAction)
            {
                trigger OnAction()
                var
                    Callee: Codeunit "BVPG Callee";
                begin
                    Callee.Put('action0', Rec.Describe(Rec));
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SelectBatch(0);
    end;
}

// Neighbor: Rec.Proc(Rec, X) with a Text X from OnAfterGetCurrRecord with the group 2 filter, no cell (the cell's X is an
// Integer).
page 50503 "BVPG Journal Two Params"
{
    PageType = Worksheet;
    SourceTable = "BVPG Row";
    layout { area(Content) { repeater(Lines) { field(Amount; Rec.Amount) { } } } }

    trigger OnOpenPage()
    begin
        Rec.SelectBatch(2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Callee: Codeunit "BVPG Callee";
    begin
        Callee.Put('two_params', Rec.DescribeTagged(Rec, 'x'));
    end;
}

// `ByValue_PageTrigger_RowProcRow_Group2_SecondKeyField`: Rec.Proc(Rec) from OnAfterGetCurrRecord with the group 2
// filter on "Line No.", the second primary key field.
page 50504 "BVPG Journal Line Filter"
{
    PageType = Worksheet;
    SourceTable = "BVPG Row";
    layout { area(Content) { repeater(Lines) { field(Amount; Rec.Amount) { } } } }

    trigger OnOpenPage()
    begin
        Rec.SelectLine(2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Callee: Codeunit "BVPG Callee";
    begin
        Callee.Put('line_filter', Rec.Describe(Rec));
    end;
}

// `ByValue_PageTrigger_RowProcRowTwoParams_Group2`: Rec.DescribeTwo(Rec, 7) with the group 2 filter.
page 50507 "BVPG Journal Int Param"
{
    PageType = Worksheet;
    SourceTable = "BVPG Row";
    layout { area(Content) { repeater(Lines) { field(Amount; Rec.Amount) { } } } }

    trigger OnOpenPage()
    begin
        Rec.SelectBatch(2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Callee: Codeunit "BVPG Callee";
    begin
        Callee.Put('int_param', Rec.DescribeTwo(Rec, 7));
    end;
}

// Neighbor: Rec.DescribeThree(Rec, 7, 1), a third parameter, no cell.
page 50508 "BVPG Journal Three Params"
{
    PageType = Worksheet;
    SourceTable = "BVPG Row";
    layout { area(Content) { repeater(Lines) { field(Amount; Rec.Amount) { } } } }

    trigger OnOpenPage()
    begin
        Rec.SelectBatch(2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Callee: Codeunit "BVPG Callee";
    begin
        Callee.Put('three_params', Rec.DescribeThree(Rec, 7, 1));
    end;
}

// Neighbor: the filter on "Line No." in group 0, no cell (the second-key-field cell holds it in group 2).
page 50509 "BVPG Journal Line Filter G0"
{
    PageType = Worksheet;
    SourceTable = "BVPG Row";
    layout { area(Content) { repeater(Lines) { field(Amount; Rec.Amount) { } } } }

    trigger OnOpenPage()
    begin
        Rec.SelectLine(0);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Callee: Codeunit "BVPG Callee";
    begin
        Callee.Put('line_filter0', Rec.Describe(Rec));
    end;
}

codeunit 50494 "BVPG Tests"
{
    Subtype = Test;

    var
        Callee: Codeunit "BVPG Callee";

    // ByValue_CardPartLink_OwnLocalProc_FromOnAfterGetRecord.
    [Test]
    procedure CardPart_OwnLocalProc_Flagged()
    var
        Head: Record "BVPG Head";
        HeadCard: TestPage "BVPG Head Card";
    begin
        Callee.Seed();
        Head.Get('H1');
        HeadCard.OpenEdit();
        HeadCard.GoToRecord(Head);
        Callee.Expect(Callee.Got('part'), 'grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3');
        HeadCard.Close();
    end;

    // ByValue_ListPartLink_PageFieldOnValidate_OwnLocalProc.
    [Test]
    procedure ListPart_FieldOnValidate_OwnLocalProc_Flagged()
    var
        Head: Record "BVPG Head";
        Row: Record "BVPG Row";
        HeadCard: TestPage "BVPG Head Card";
    begin
        Callee.Seed();
        Head.Get('H1');
        HeadCard.OpenEdit();
        HeadCard.GoToRecord(Head);
        Row.Get('H1', 10000);
        HeadCard.ListPart.GoToRecord(Row);
        HeadCard.ListPart.Note.SetValue('new');
        Callee.Expect(Callee.Got('listpart'), 'grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3');
        HeadCard.Close();
    end;

    // ByValue_CardPartLink_OwnLocalProc_ViaPageProc.
    [Test]
    procedure CardPart_ViaPageProc_FactboxShape()
    var
        Head: Record "BVPG Head";
        HeadCard: TestPage "BVPG Via Head Card";
    begin
        Callee.Seed();
        Head.Get('H1');
        HeadCard.OpenEdit();
        HeadCard.GoToRecord(Head);
        Callee.Expect(Callee.Got('via'), 'grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3');
        HeadCard.Close();
    end;

    // ByValue_PageRec_Group0_OwnLocalProc: a declared secondary key and a group 0 filter.
    [Test]
    procedure List_SecondaryKeyGroup0_OwnLocalProc_Flagged()
    var
        Row: Record "BVPG Row";
        List: TestPage "BVPG Row List";
    begin
        Callee.Seed();
        Row.SetCurrentKey(Kind, "Line No.");
        Row.SetRange("Head No.", 'H1');
        List.Trap();
        Page.Run(Page::"BVPG Row List", Row);
        Callee.Expect(Callee.Got('list'), 'grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3');
        List.Close();
    end;

    // ByValue_PageTrigger_RowProcRow_Group2_StoredRow, ByValue_PageTrigger_ProcNoReceiver_Group2 and (main's answer)
    // ByValue_PageTrigger_Codeunit_Group2.
    [Test]
    procedure Worksheet_RowProcRow_Group2_Flagged()
    var
        Jnl: TestPage "BVPG Journal";
    begin
        Callee.Seed();
        Jnl.OpenEdit();
        Callee.Expect(Callee.Got('journal'), 'grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3');
        Callee.Expect(Callee.Got('journal_via'), 'grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3');
        Callee.Expect(Callee.Got('journal_cu'), 'grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3');
        Jnl.Close();
    end;

    // ByValue_PageTrigger_RowProcRow_Group2_NewLineSetValue.
    [Test]
    procedure Worksheet_RowProcRow_NewLine_Flagged()
    var
        Jnl: TestPage "BVPG Journal";
    begin
        Callee.Seed();
        Jnl.OpenEdit();
        Jnl.New();
        Jnl.Amount.SetValue(7);
        Callee.Expect(Callee.Got('journal'), 'grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3');
        Jnl.Close();
    end;

    // ByValue_PageAction_RowProcRow_Group2.
    [Test]
    procedure Worksheet_Action_RowProcRow_Flagged()
    var
        Jnl: TestPage "BVPG Journal";
    begin
        Callee.Seed();
        Jnl.OpenEdit();
        Jnl.DescribeAction.Invoke();
        Callee.Expect(Callee.Got('action'), 'grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3');
        Jnl.Close();
    end;

    // ByValue_PageTrigger_RowProcRowTwoParams_Group2.
    [Test]
    procedure Worksheet_RowProcRowIntParam_Flagged()
    var
        Jnl: TestPage "BVPG Journal Int Param";
    begin
        Callee.Seed();
        Jnl.OpenEdit();
        Callee.Expect(Callee.Got('int_param'), '7grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3');
        Jnl.Close();
    end;

    // ByValue_PageTrigger_RowProcRow_Group2_SecondKeyField.
    [Test]
    procedure Worksheet_RowProcRowSecondKeyField_Flagged()
    var
        Jnl: TestPage "BVPG Journal Line Filter";
    begin
        Callee.Seed();
        Jnl.OpenEdit();
        Callee.Expect(Callee.Got('line_filter'), 'grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3');
        Jnl.Close();
    end;

    // ByValue_TemporaryAdHocKey_ToStoredParameter.
    [Test]
    procedure TemporaryAdHocKey_ToStoredParameter_Flagged()
    var
        Temp: Record "BVPG Row" temporary;
    begin
        Callee.Seed();
        AddTemp(Temp);
        Callee.Expect(Callee.AdHoc(Temp), 'temp=No key=Head No.,Line No. view=VERSION(1) SORTING(Head No.,Line No.)');
        Callee.Expect(Temp.CurrentKey(), 'Note');
    end;

    // ByValue_TemporaryAdHocKeyFiltered_ToStoredParameter: a group 0 filter with the ad hoc key, dropped as well.
    [Test]
    procedure TemporaryAdHocKeyFiltered_ToStoredParameter_Flagged()
    var
        Temp: Record "BVPG Row" temporary;
    begin
        Callee.Seed();
        AddTemp(Temp);
        Temp.SetRange("Line No.", 2, 3);
        Callee.Expect(Callee.AdHocFiltered(Temp), 'temp=No key=Head No.,Line No. f={} view=VERSION(1) SORTING(Head No.,Line No.)');
        Callee.Expect(Temp.GetFilters(), 'Line No.: 2..3');
    end;

    // Neighbor: two filters with the ad hoc key, no cell: main's answer, the caller's view.
    [Test]
    procedure TemporaryAdHocKeyTwoFilters_ToStoredParameter_KeepsMain()
    var
        Temp: Record "BVPG Row" temporary;
    begin
        Callee.Seed();
        AddTemp(Temp);
        Temp.SetRange("Line No.", 2, 3);
        Temp.SetRange(Kind, 'K1');
        Callee.Expect(Callee.AdHocFiltered(Temp), 'temp=No key=Note f={Line No.: 2..3, Kind: K1} view=VERSION(1) SORTING(Note) WHERE(Line No.=FILTER(2..3),Kind=FILTER(K1))');
    end;

    // Neighbor: the filter in filter group 2 with the ad hoc key, no cell: main's answer, the caller's view.
    [Test]
    procedure TemporaryAdHocKeyGroup2Filter_ToStoredParameter_KeepsMain()
    var
        Temp: Record "BVPG Row" temporary;
    begin
        Callee.Seed();
        AddTemp(Temp);
        Temp.FilterGroup(2);
        Temp.SetRange("Line No.", 2, 3);
        Temp.FilterGroup(0);
        Callee.Expect(Callee.AdHocFiltered(Temp), 'temp=No key=Note f={} view=VERSION(1) SORTING(Note)');
    end;

    // ByValue_TemporaryAdHocKeyNonKeyFilter_ToStoredParameter: a filter on the ad hoc key's field, dropped as well.
    [Test]
    procedure TemporaryAdHocKeyNonKeyFilter_ToStoredParameter_Flagged()
    var
        Temp: Record "BVPG Row" temporary;
    begin
        Callee.Seed();
        AddTemp(Temp);
        Temp.SetRange(Note, 'a');
        Callee.Expect(Callee.AdHocFiltered(Temp), 'temp=No key=Head No.,Line No. f={} view=VERSION(1) SORTING(Head No.,Line No.)');
    end;

    // Neighbor: one filter on another field outside the primary key, no cell: main's answer, the caller's view.
    [Test]
    procedure TemporaryAdHocKeyOtherFieldFilter_ToStoredParameter_KeepsMain()
    var
        Temp: Record "BVPG Row" temporary;
    begin
        Callee.Seed();
        AddTemp(Temp);
        Temp.SetRange(Kind, 'K1');
        Callee.Expect(Callee.AdHocFiltered(Temp), 'temp=No key=Note f={Kind: K1} view=VERSION(1) SORTING(Note) WHERE(Kind=FILTER(K1))');
    end;

    // Neighbor: the callee codeunit's own local procedure (the caller is not a test codeunit): main's answer, the caller's
    // ad hoc key, not measured.
    [Test]
    procedure TemporaryAdHocKey_CodeunitOwnLocal_KeepsMain()
    var
        Temp: Record "BVPG Row" temporary;
    begin
        Callee.Seed();
        AddTemp(Temp);
        Callee.Expect(Callee.AdHocViaOwnLocal(Temp), 'temp=No key=Note view=VERSION(1) SORTING(Note)');
    end;

    // Neighbor: a declared secondary key on the temporary record, no cell: main's answer.
    [Test]
    procedure TemporaryDeclaredKey_ToStoredParameter_KeepsMain()
    var
        Temp: Record "BVPG Row" temporary;
    begin
        Callee.Seed();
        AddTemp(Temp);
        Temp.SetCurrentKey(Kind, "Line No.");
        Callee.Expect(Callee.AdHoc(Temp), 'temp=No key=Kind,Line No. view=VERSION(1) SORTING(Kind,Line No.)');
    end;

    // Neighbor: the filter on "Head No.", the first primary key field, with the ad hoc key, no cell (the key-field cell
    // filters "Line No."): main's answer, the caller's view.
    [Test]
    procedure TemporaryAdHocKeyHeadNoFilter_ToStoredParameter_KeepsMain()
    var
        Temp: Record "BVPG Row" temporary;
    begin
        Callee.Seed();
        AddTemp(Temp);
        Temp.SetRange("Head No.", 'T');
        Callee.Expect(Callee.AdHocFiltered(Temp), 'temp=No key=Note f={Head No.: T} view=VERSION(1) SORTING(Note) WHERE(Head No.=FILTER(T))');
    end;

    // Neighbor: the test codeunit's own local procedure as the callee, no cell (every cell calls another codeunit): main's
    // answer, the caller's ad hoc key.
    [Test]
    procedure TemporaryAdHocKey_TestCodeunitOwnLocal_KeepsMain()
    var
        Temp: Record "BVPG Row" temporary;
    begin
        Callee.Seed();
        AddTemp(Temp);
        Callee.Expect(LocalAdHoc(Temp), 'temp=No key=Note view=VERSION(1) SORTING(Note)');
    end;

    local procedure LocalAdHoc(R: Record "BVPG Row"): Text
    begin
        exit('temp=' + Format(R.IsTemporary()) + ' key=' + R.CurrentKey() + ' view=' + R.GetView());
    end;

    // Neighbor: an ad hoc key on "Line No.", a field of the primary key, no cell (every cell's ad hoc key is on Note, a
    // field in no key): main's answer.
    [Test]
    procedure TemporaryAdHocKeyOnKeyField_ToStoredParameter_KeepsMain()
    var
        Temp: Record "BVPG Row" temporary;
    begin
        Callee.Seed();
        AddTemp(Temp);
        Temp.SetCurrentKey("Line No.");
        Callee.Expect(Callee.AdHoc(Temp), 'temp=No key=Line No. view=VERSION(1) SORTING(Line No.)');
    end;

    local procedure AddTemp(var Temp: Record "BVPG Row" temporary)
    begin
        Temp."Head No." := 'T';
        Temp."Line No." := 1;
        Temp.Note := 'c';
        Temp.Insert();
        Temp."Line No." := 2;
        Temp.Note := 'a';
        Temp.Insert();
        Temp.SetCurrentKey(Note);
        Temp.FindFirst();
    end;
}

// Each refused neighbor runs in a codeunit of its own: a test after a refused one of the same codeunit is not trusted.

codeunit 50496 "BVPG N Card Proc"
{
    Subtype = Test;

    var
        Callee: Codeunit "BVPG Callee";

    // Neighbor: a Card page, no cell's page type, its own procedure the callee.
    [Test]
    procedure Card_OwnLocalProc_Refused()
    var
        Card: TestPage "BVPG Row Card";
    begin
        Callee.Seed();
        Card.OpenEdit();
        Callee.Expect(Callee.Got('card'), '');
        Card.Close();
    end;
}

codeunit 50497 "BVPG N Card RowProc"
{
    Subtype = Test;

    var
        Callee: Codeunit "BVPG Callee";

    // Neighbor: a Card page, no cell's page type, Rec.Describe(Rec) from its trigger.
    [Test]
    procedure Card_RowProcRow_Refused()
    var
        Card: TestPage "BVPG Row Card RowProc";
    begin
        Callee.Seed();
        Card.OpenEdit();
        Callee.Expect(Callee.Got('cardrow'), '');
        Card.Close();
    end;
}

codeunit 50498 "BVPG N List PK"
{
    Subtype = Test;

    var
        Callee: Codeunit "BVPG Callee";

    // Neighbor: a List on the primary key with a group 0 filter, no cell (the List cell stands on a declared key).
    [Test]
    procedure List_PrimaryKeyGroup0_OwnLocalProc_Refused()
    var
        Row: Record "BVPG Row";
        List: TestPage "BVPG Row List";
    begin
        Callee.Seed();
        Row.SetRange("Head No.", 'H1');
        List.Trap();
        Page.Run(Page::"BVPG Row List", Row);
        Callee.Expect(Callee.Got('list'), '');
        List.Close();
    end;
}

codeunit 50499 "BVPG N Action G0"
{
    Subtype = Test;

    var
        Callee: Codeunit "BVPG Callee";

    // Neighbor: an action's Rec.Proc(Rec) with a group 0 filter.
    [Test]
    procedure Worksheet_Action_Group0_RowProcRow_Refused()
    var
        Jnl: TestPage "BVPG Journal Group0";
    begin
        Callee.Seed();
        Jnl.OpenEdit();
        Jnl.DescribeAction.Invoke();
        Callee.Expect(Callee.Got('action0'), '');
        Jnl.Close();
    end;
}

codeunit 50500 "BVPG N Action Via"
{
    Subtype = Test;

    var
        Callee: Codeunit "BVPG Callee";

    // Neighbor: the page procedure called from OnAction, not from OnAfterGetCurrRecord.
    [Test]
    procedure Worksheet_ActionViaPageProc_Refused()
    var
        Jnl: TestPage "BVPG Journal Via Action";
    begin
        Callee.Seed();
        Jnl.OpenEdit();
        Jnl.ViaAction.Invoke();
        Callee.Expect(Callee.Got('action_via'), '');
        Jnl.Close();
    end;
}

codeunit 50501 "BVPG N Local Rec"
{
    Subtype = Test;

    var
        Callee: Codeunit "BVPG Callee";

    // Neighbor: a local record of the page, not its Rec, as Other.Describe(Other) and to the page's own procedure.
    [Test]
    procedure Worksheet_LocalRecord_Refused()
    var
        Jnl: TestPage "BVPG Local Journal";
    begin
        Callee.Seed();
        Jnl.OpenEdit();
        Callee.Expect(Callee.Got('local_row'), '');
        Jnl.Close();
    end;
}

codeunit 50505 "BVPG N Two Params"
{
    Subtype = Test;

    var
        Callee: Codeunit "BVPG Callee";

    [Test]
    procedure Worksheet_RowProcRowTwoParams_Refused()
    var
        Jnl: TestPage "BVPG Journal Two Params";
    begin
        Callee.Seed();
        Jnl.OpenEdit();
        Callee.Expect(Callee.Got('two_params'), '');
        Jnl.Close();
    end;
}

codeunit 50506 "BVPG N Line Filter G0"
{
    Subtype = Test;

    var
        Callee: Codeunit "BVPG Callee";

    [Test]
    procedure Worksheet_RowProcRowSecondKeyFieldGroup0_Refused()
    var
        Jnl: TestPage "BVPG Journal Line Filter G0";
    begin
        Callee.Seed();
        Jnl.OpenEdit();
        Callee.Expect(Callee.Got('line_filter0'), '');
        Jnl.Close();
    end;
}

codeunit 50510 "BVPG N Three Params"
{
    Subtype = Test;

    var
        Callee: Codeunit "BVPG Callee";

    [Test]
    procedure Worksheet_RowProcRowThreeParams_Refused()
    var
        Jnl: TestPage "BVPG Journal Three Params";
    begin
        Callee.Seed();
        Jnl.OpenEdit();
        Callee.Expect(Callee.Got('three_params'), '');
        Jnl.Close();
    end;
}
