table 79700 "NB PVS Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Grp; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 79701 "NB PVS Other"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79700 "NB PVS Card"
{
    PageType = Card;
    SourceTable = "NB PVS Row";

    layout
    {
        area(Content)
        {
            group(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
        Opened := Rec."No." + '/' + Rec.Name + ' [' + Rec.GetFilters() + ']';
    end;

    procedure Describe(): Text
    begin
        exit(Rec."No." + '/' + Rec.Name + ' [' + Rec.GetFilters() + '] x=' + xRec."No." + ' open=' + Opened);
    end;

    procedure Constant(): Text
    begin
        exit('c');
    end;

    procedure SetName(N: Text[30])
    begin
        Rec.Name := N;
    end;

    var
        Opened: Text;
}

table 79702 "NB PVS Place"
{
    fields
    {
        field(11; First; Code[20]) { }
        field(12; Second; Integer) { }
        field(13; Third; Integer) { }
    }
    keys { key(PK; First) { Clustered = true; } }
}

pageextension 79700 "NB PVS Card Ext" extends "NB PVS Card"
{
    procedure ExtReadsRec(): Text
    begin
        exit(Rec."No." + '/' + Rec.Name);
    end;

    procedure ExtReadsCopy(): Text
    var
        Copied: Record "NB PVS Row";
    begin
        Copied := Rec;
        exit(Copied."No.");
    end;

    procedure ExtReadsThroughRef(): Text
    var
        Ref: RecordRef;
    begin
        Ref.GetTable(Rec);
        exit(Format(Ref.Field(1).Value));
    end;

    procedure ExtHandsRecOn(): Text
    var
        Reader: Codeunit "NB PVS Reader";
    begin
        exit(Reader.NameOf(Rec));
    end;

    procedure ExtReadsFilters(): Text
    begin
        exit(Rec.GetFilters());
    end;

    procedure ExtReadsOwn(): Text
    begin
        exit(Own + '.');
    end;

    var
        Own: Text;
}

page 79701 "NB PVS Init Card"
{
    PageType = Card;
    SourceTable = "NB PVS Row";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }

    trigger OnInit()
    begin
        Rec.Name := 'init';
    end;

    procedure Describe(): Text
    begin
        exit(Rec."No." + '/' + Rec.Name + ' [' + Rec.GetFilters() + ']');
    end;
}

page 79702 "NB PVS Temp Card"
{
    PageType = Card;
    SourceTable = "NB PVS Row";
    SourceTableTemporary = true;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }

    procedure Describe(): Text
    begin
        exit(Rec."No." + '/' + Rec.Name + ' [' + Rec.GetFilters() + ']');
    end;
}

page 79703 "NB PVS List Part"
{
    PageType = ListPart;
    SourceTable = "NB PVS Row";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } } } }

    procedure Describe(): Text
    begin
        exit(Inner());
    end;

    local procedure Inner(): Text
    begin
        exit(Rec."No." + '/' + Rec.Name + ' [' + Rec.GetFilters() + ']');
    end;
}

page 79704 "NB PVS Prompt"
{
    PageType = PromptDialog;
    Extensible = false;
    SourceTable = "NB PVS Row";
    SourceTableTemporary = true;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }

    procedure Describe(): Text
    begin
        exit(Rec."No." + '/' + Rec.Name + ' [' + Rec.GetFilters() + ']');
    end;
}

codeunit 79701 "NB PVS Source Tests"
{
    Subtype = Test;

    var
        Row: Record "NB PVS Row";
        F: Record "NB PVS Row";
        Got: Record "NB PVS Row";
        Place: Record "NB PVS Place";

    local procedure Init()
    begin
        Row.Reset();
        Row.DeleteAll();
        Row."No." := 'B';
        Row.Name := 'second';
        Row.Grp := 2;
        Row.Insert();
        Commit();
        F.Reset();
        Clear(F);
        F.SetRange(Grp, 1);
        Got.Reset();
        Clear(Got);
        Place.First := 'P';
        Place.Second := 5;
        Place.Third := 6;
    end;

    local procedure Seen(T: Text)
    begin
        Error('CELL %1', T);
    end;

    local procedure GotText(): Text
    begin
        exit(Got."No." + '/' + Got.Name + '/' + Format(Got.Grp) + ' [' + Got.GetFilters() + ']');
    end;

    [Test]
    procedure BlankRecordAfterView()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Clear(Row);
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Seen(Card.Describe());
    end;

    [Test]
    procedure ExtensionReadsRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Seen(Card.ExtReadsRec());
    end;

    [Test]
    procedure ExtensionReadsCopy()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Seen(Card.ExtReadsCopy());
    end;

    [Test]
    procedure ExtensionReadsThroughRecordRef()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Seen(Card.ExtReadsThroughRef());
    end;

    [Test]
    procedure ExtensionHandsRecToCodeunit()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Seen(Card.ExtHandsRecOn());
    end;

    [Test]
    procedure ExtensionReadsFiltersOnly()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Seen(Card.ExtReadsFilters());
    end;

    [Test]
    procedure ExtensionReadsOwnVariable()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Seen(Card.ExtReadsOwn());
    end;

    [Test]
    procedure OtherTableTwoOfThreePlaces()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetRecord(Place);
        Card.GetRecord(Got);
        Seen(Got."No." + '/' + Format(Got.Grp));
    end;

    [Test]
    procedure OtherTableAfterRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Card.SetRecord(Place);
        Card.GetRecord(Got);
        Seen(Got."No." + '/' + Format(Got.Grp));
    end;

    [Test]
    procedure RecordAfterOtherTable()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetRecord(Place);
        Card.SetRecord(Row);
        Seen(Card.Describe());
    end;

    [Test]
    procedure GetRecordAfterProcedure()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.Constant();
        Card.GetRecord(Got);
        Seen(GotText());
    end;

    [Test]
    procedure InitCardRecord()
    var
        Card: Page "NB PVS Init Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Seen(Card.Describe());
    end;

    [Test]
    procedure TempCardRecord()
    var
        Card: Page "NB PVS Temp Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Seen(Card.Describe());
    end;

    [Test]
    procedure TempCardRecordGetRecord()
    var
        Card: Page "NB PVS Temp Card";
    begin
        Init();
        Card.SetRecord(Row);
        Card.GetRecord(Got);
        Seen(GotText());
    end;

    [Test]
    procedure TempCardRecordAfterOtherTableGetRecord()
    var
        Card: Page "NB PVS Temp Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Card.SetRecord(Place);
        Card.SetRecord(Row);
        Card.GetRecord(Got);
        Seen(GotText());
    end;

    [Test]
    procedure ListPartRecordThroughInnerProcedure()
    var
        Part: Page "NB PVS List Part";
    begin
        Init();
        Part.SetTableView(F);
        Part.SetRecord(Row);
        Seen(Part.Describe());
    end;

    [Test]
    procedure PromptDialogRecord()
    var
        Prompt: Page "NB PVS Prompt";
    begin
        Init();
        Prompt.SetTableView(F);
        Prompt.SetRecord(Row);
        Seen(Prompt.Describe());
    end;

    [Test]
    procedure PromptDialogGetRecord()
    var
        Prompt: Page "NB PVS Prompt";
    begin
        Init();
        Prompt.GetRecord(Got);
        Seen(GotText());
    end;

    [Test]
    procedure OtherTableAfterRecordPageReads()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Card.SetRecord(Place);
        Seen(Card.Describe());
    end;

    [Test]
    procedure PageWriteBetweenRecordAndOtherTable()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Card.SetName('byproc');
        Card.SetRecord(Place);
        Seen(Card.Describe());
    end;

    [Test]
    procedure PageWriteBeforeRecordAndOtherTable()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetName('byproc');
        Card.SetRecord(Row);
        Row.Name := 'third';
        Card.SetRecord(Row);
        Card.SetRecord(Place);
        Seen(Card.Describe());
    end;

    [Test]
    procedure InitWriteBeforeRecordAndOtherTable()
    var
        Card: Page "NB PVS Init Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Card.SetRecord(Place);
        Seen(Card.Describe());
    end;
}

codeunit 79700 "NB PVS Tests"
{
    Subtype = Test;

    var
        Row: Record "NB PVS Row";
        F: Record "NB PVS Row";
        Got: Record "NB PVS Row";

    local procedure Init()
    begin
        Row.Reset();
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Name := 'first';
        Row.Grp := 1;
        Row.Insert();
        Row."No." := 'B';
        Row.Name := 'second';
        Row.Grp := 2;
        Row.Insert();
        Commit();
        Row.Reset();
        Clear(Row);
        F.Reset();
        Clear(F);
        F.SetRange(Grp, 1);
        Got.Reset();
        Clear(Got);
    end;

    local procedure Seen(T: Text)
    begin
        Error('CELL %1', T);
    end;

    local procedure Give(var Card: Page "NB PVS Card"; No: Code[20])
    begin
        Row.Get(No);
        Card.SetTableView(F);
        Card.SetRecord(Row);
    end;

    [ModalPageHandler]
    procedure CardH(var P: TestPage "NB PVS Card")
    begin
    end;

    [Test]
    procedure ViewThenRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Seen(Card.Describe());
    end;

    [Test]
    procedure ViewThenRecordThenConstant()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Seen(Card.Constant());
    end;

    [Test]
    procedure RecordThenView()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Row.Get('B');
        Card.SetRecord(Row);
        Card.SetTableView(F);
        Seen(Card.Describe());
    end;

    [Test]
    procedure RecordOnly()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Row.Get('B');
        Card.SetRecord(Row);
        Seen(Card.Describe());
    end;

    [Test]
    procedure ViewOnly()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetTableView(F);
        Seen(Card.Describe());
    end;

    [Test]
    procedure RecordViewRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Row.Get('B');
        Card.SetRecord(Row);
        Give(Card, 'A');
        Seen(Card.Describe());
    end;

    [Test]
    procedure OtherTableRecord()
    var
        Card: Page "NB PVS Card";
        Other: Record "NB PVS Other";
    begin
        Init();
        Other."No." := 'X';
        Card.SetTableView(F);
        Card.SetRecord(Other);
        Seen(Card.Describe());
    end;

    [Test]
    procedure TemporaryRecord()
    var
        Card: Page "NB PVS Card";
        Temp: Record "NB PVS Row" temporary;
    begin
        Init();
        Temp."No." := 'T';
        Temp.Insert();
        Card.SetTableView(F);
        Card.SetRecord(Temp);
        Seen(Card.Describe());
    end;

    [Test]
    procedure PageProcedureWritesAfterRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Card.SetName('byproc');
        Seen(Card.Describe());
    end;

    [Test]
    procedure ClearedVariable()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Clear(Card);
        Seen(Card.Describe());
    end;

    [Test]
    procedure GetRecordAfterViewAndRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Card.GetRecord(Got);
        Seen(Got."No." + ' [' + Got.GetFilters() + ']');
    end;

    [Test]
    procedure SelectionFilterAfterRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Card.SetSelectionFilter(Got);
        Seen(Got.GetFilters());
    end;

    [Test]
    [HandlerFunctions('CardH')]
    procedure RunModalReadsOpen()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Card.RunModal();
        Seen(Card.Describe());
    end;

    [Test]
    [HandlerFunctions('CardH')]
    procedure RunModalThenGetRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Give(Card, 'B');
        Card.RunModal();
        Card.GetRecord(Got);
        Seen(Got."No.");
    end;
}

codeunit 79703 "NB PVS Reader"
{
    procedure NameOf(var R: Record "NB PVS Row"): Text
    begin
        exit(R.Name);
    end;
}

table 79703 "NB PVS Picture"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Pic; Blob) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79705 "NB PVS Picture Card"
{
    PageType = Card;
    SourceTable = "NB PVS Picture";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }
}

table 79704 "NB PVS Flow"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Cnt; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB PVS Row");
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79706 "NB PVS Flow Card"
{
    PageType = Card;
    SourceTable = "NB PVS Flow";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }

    procedure ReadsCnt(): Text
    begin
        exit(Format(Rec.Cnt));
    end;

    procedure CopyReadsCnt(): Text
    var
        Copied: Record "NB PVS Flow";
    begin
        Copied := Rec;
        exit(Format(Copied.Cnt));
    end;

    procedure RefReadsCnt(): Text
    var
        Ref: RecordRef;
    begin
        Ref.GetTable(Rec);
        exit(Format(Ref.Field(2).Value));
    end;

    procedure WritesThenReadsCnt(): Text
    begin
        Rec.Cnt := 5;
        exit(Format(Rec.Cnt));
    end;
}

codeunit 79705 "NB PVS Flow Tests"
{
    Subtype = Test;

    local procedure Handed(var Card: Page "NB PVS Flow Card")
    var
        Other: Record "NB PVS Other";
    begin
        Other."No." := 'X';
        Card.SetRecord(Other);
    end;

    [Test]
    procedure RecFlowFieldBeyondOtherTable()
    var
        Card: Page "NB PVS Flow Card";
    begin
        Handed(Card);
        Error('CELL %1', Card.ReadsCnt());
    end;

    [Test]
    procedure CopyOfRecFlowField()
    var
        Card: Page "NB PVS Flow Card";
    begin
        Handed(Card);
        Error('CELL %1', Card.CopyReadsCnt());
    end;

    [Test]
    procedure RecordRefOfRecFlowField()
    var
        Card: Page "NB PVS Flow Card";
    begin
        Handed(Card);
        Error('CELL %1', Card.RefReadsCnt());
    end;

    [Test]
    procedure FlowFieldWrittenThenRead()
    var
        Card: Page "NB PVS Flow Card";
    begin
        Handed(Card);
        Error('CELL %1', Card.WritesThenReadsCnt());
    end;
}

table 79705 "NB PVS Line"
{
    fields
    {
        field(1; "Doc"; Code[20]) { }
        field(2; "Line"; Integer) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; "Doc", "Line") { Clustered = true; } }
}

page 79707 "NB PVS Save Card"
{
    PageType = Card;
    SourceTable = "NB PVS Row";

    procedure Write(N: Text[30])
    begin
        Rec.Name := N;
    end;

    procedure Save()
    begin
        CurrPage.Update();
    end;

    procedure WriteThroughRef(): Text
    var
        Ref: RecordRef;
        Fld: FieldRef;
    begin
        Ref.GetTable(Rec);
        Fld := Ref.Field(2);
        Fld.Value('ref');
        exit(Format(Fld.Value) + '/' + Rec.Name);
    end;

    procedure CaughtInsert(): Boolean
    begin
        exit(not TryInsert());
    end;

    [TryFunction]
    local procedure TryInsert()
    begin
        Rec.Insert();
    end;
}

page 79708 "NB PVS Split"
{
    PageType = List;
    SourceTable = "NB PVS Line";
    AutoSplitKey = true;

    procedure Write(N: Text[30])
    begin
        Rec.Note := N;
    end;

    procedure Save()
    begin
        CurrPage.Update();
    end;
}

page 79709 "NB PVS Save Sheet"
{
    PageType = Worksheet;
    SourceTable = "NB PVS Row";

    procedure Write(N: Text[30])
    begin
        Rec.Name := N;
    end;

    procedure Save()
    begin
        CurrPage.Update();
    end;

    procedure Filters(): Text
    begin
        exit(Rec.GetFilters());
    end;
}

codeunit 79707 "NB PVS Main Kept Tests"
{
    Subtype = Test;

    var
        Row: Record "NB PVS Row";
        Other: Record "NB PVS Other";

    [Test]
    procedure WorksheetStoredRowWriteThenUpdate()
    var
        Sheet: Page "NB PVS Save Sheet";
    begin
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'A';
        Row.Name := 'first';
        Row.Insert();
        Row.Get('A');
        Sheet.SetRecord(Row);
        Sheet.Write('page');
        Sheet.Save();
        Row.Get('A');
        Error('CELL %1', Row.Name);
    end;

    [Test]
    procedure OtherTableViewOnAWorksheet()
    var
        Sheet: Page "NB PVS Save Sheet";
    begin
        Other.SetRange("No.", 'X');
        Sheet.SetTableView(Other);
        Error('CELL %1', Sheet.Filters());
    end;

    [Test]
    procedure UnmeasuredSplitPageWithAStoredLine()
    var
        Line: Record "NB PVS Line";
        Sheet: Page "NB PVS Split Sheet";
    begin
        Line.DeleteAll();
        Line.Doc := 'D';
        Line.Line := 10000;
        Line.Insert();
        Sheet.Fill('D');
        Sheet.Save();
        Error('CELL %1', Line.Count());
    end;
}

page 79710 "NB PVS Split Sheet"
{
    PageType = Worksheet;
    SourceTable = "NB PVS Line";
    AutoSplitKey = true;

    procedure Fill(D: Code[20])
    begin
        Rec.Doc := D;
        Rec.Note := 'page';
    end;

    procedure Save()
    begin
        CurrPage.Update();
    end;
}

codeunit 79706 "NB PVS Update Tests"
{
    Subtype = Test;

    var
        Row: Record "NB PVS Row";
        Line: Record "NB PVS Line";
        Other: Record "NB PVS Other";

    local procedure Rows(): Text
    var
        T: Text;
    begin
        if Row.FindSet() then
            repeat
                T += Row."No." + '=' + Row.Name + ';';
            until Row.Next() = 0;
        if Line.FindSet() then
            repeat
                T += Line.Doc + '/' + Format(Line.Line) + '=' + Line.Note + ';';
            until Line.Next() = 0;
        exit(T);
    end;

    local procedure Init()
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        Other.Init();
        Other."No." := 'X';
    end;

    [Test]
    procedure OtherTableSplitWriteThenUpdate()
    var
        Split: Page "NB PVS Split";
    begin
        Init();
        Split.SetRecord(Other);
        Split.Write('page');
        Split.Save();
        Error('CELL %1', Rows());
    end;

    [Test]
    procedure FieldRefWriteAfterRecord()
    var
        Card: Page "NB PVS Save Card";
        Given: Record "NB PVS Row";
    begin
        Init();
        Given."No." := 'G';
        Given.Name := 'given';
        Card.SetRecord(Given);
        Error('CELL %1', Card.WriteThroughRef());
    end;

    [Test]
    procedure InsertInUsedTryAfterRecord()
    var
        Card: Page "NB PVS Save Card";
        Given: Record "NB PVS Row";
    begin
        Init();
        Given."No." := 'G';
        Given.Insert();
        Card.SetRecord(Given);
        Error('CELL %1', Card.CaughtInsert());
    end;

    [Test]
    procedure OtherTableNeverWrittenThenUpdate()
    var
        Card: Page "NB PVS Save Card";
        Blank: Record "NB PVS Other";
    begin
        Init();
        Card.SetRecord(Blank);
        Card.Write('page');
        Card.Save();
        Error('CELL %1', Rows());
    end;

    [Test]
    procedure OtherTablePageWriteThenUpdate()
    var
        Card: Page "NB PVS Save Card";
    begin
        Init();
        Card.SetRecord(Other);
        Card.Write('page');
        Card.Save();
        Error('CELL %1', Rows());
    end;
}

table 79706 "NB PVS Both"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Cnt; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB PVS Row");
        }
        field(4; Flt; Integer) { FieldClass = FlowFilter; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 79707 "NB PVS Flt"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Flt; Integer) { FieldClass = FlowFilter; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 79708 "NB PVS Capt"
{
    Caption = 'NB PVS Shown Name';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79711 "NB PVS Both Card"
{
    PageType = Card;
    SourceTable = "NB PVS Both";

    procedure Describe(): Text
    begin
        exit(Rec."No." + '/' + Rec.Name);
    end;
}

page 79712 "NB PVS Flt Card"
{
    PageType = Card;
    SourceTable = "NB PVS Flt";

    procedure Describe(): Text
    begin
        exit(Rec."No." + '/' + Rec.Name);
    end;
}

page 79713 "NB PVS False Card"
{
    PageType = Card;
    SourceTable = "NB PVS Row";

    procedure Write(N: Text[30])
    begin
        Rec.Name := N;
    end;

    procedure Save()
    begin
        CurrPage.Update();
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        exit(false);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        exit(false);
    end;
}

page 79714 "NB PVS Capt Card"
{
    PageType = Card;
    SourceTable = "NB PVS Capt";

    procedure Filters(): Text
    begin
        exit(Rec.GetFilters());
    end;
}

page 79715 "NB PVS Raise List"
{
    PageType = List;
    SourceTable = "NB PVS Row";

    trigger OnInit()
    begin
        Error('raised in OnInit');
    end;
}

// One test for each shape next to a cell. Main and head answer them the same, except where differences.tsv has a row.
codeunit 79708 "NB PVS Narrow Tests"
{
    Subtype = Test;

    var
        Row: Record "NB PVS Row";
        Line: Record "NB PVS Line";
        Other: Record "NB PVS Other";

    local procedure Init()
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        Row.Init();
        Row."No." := 'A';
        Row.Name := 'first';
    end;

    local procedure Rows(): Text
    var
        T: Text;
    begin
        if Row.FindSet() then
            repeat
                T += Row."No." + '=' + Row.Name + ';';
            until Row.Next() = 0;
        exit(T);
    end;

    [Test]
    procedure FlowFieldAndFlowFilterInOneTable()
    var
        Card: Page "NB PVS Both Card";
    begin
        Init();
        Card.SetRecord(Row);
        Error('CELL %1', Card.Describe());
    end;

    [Test]
    procedure OtherTableIntoTableWithFlowFilter()
    var
        Card: Page "NB PVS Flt Card";
    begin
        Init();
        Card.SetRecord(Row);
        Error('CELL %1', Card.Describe());
    end;

    [Test]
    procedure SourceWithFilteredFlowFilter()
    var
        Flt: Record "NB PVS Flt";
        Card: Page "NB PVS Card";
    begin
        Init();
        Flt."No." := 'F';
        Flt.Name := 'flt';
        Flt.SetRange(Flt, 5);
        Card.SetRecord(Flt);
        Error('CELL %1', Card.Describe());
    end;

    [Test]
    procedure SecondUpdateAfterModify()
    var
        Card: Page "NB PVS Save Card";
    begin
        Init();
        Row.Insert();
        Card.SetRecord(Row);
        Card.Write('one');
        Card.Save();
        Card.Write('two');
        Card.Save();
        Error('CELL %1', Rows());
    end;

    [Test]
    procedure ModifyTriggerAnswersFalse()
    var
        Card: Page "NB PVS False Card";
    begin
        Init();
        Row.Insert();
        Card.SetRecord(Row);
        Card.Write('page');
        Card.Save();
        Error('CELL %1', Rows());
    end;

    [Test]
    procedure ModifyTriggerAnswersFalseNoPageWrite()
    var
        Card: Page "NB PVS False Card";
    begin
        Init();
        Row.Insert();
        Row.Name := 'given';
        Card.SetRecord(Row);
        Card.Save();
        Error('CELL %1', Rows());
    end;

    [Test]
    procedure OtherTableViewOnACardWithCaption()
    var
        Card: Page "NB PVS Capt Card";
    begin
        Other.SetRange("No.", 'X');
        Card.SetTableView(Other);
        Error('CELL %1', Card.Filters());
    end;

    [Test]
    procedure OtherTableViewOnACard()
    var
        Card: Page "NB PVS Card";
    begin
        Other.SetRange("No.", 'X');
        Card.SetTableView(Other);
        Error('CELL %1', Card.Describe());
    end;

    [Test]
    procedure ListWithRaisingOnInitAtTheView()
    var
        List: Page "NB PVS Raise List";
    begin
        Init();
        List.SetTableView(Row);
        Error('CELL no error');
    end;

    // Main refuses the tests below. They stay the last ones, so that no test of this codeunit runs after them.
    [Test]
    procedure SecondUpdateAfterInsert()
    var
        Card: Page "NB PVS Save Card";
    begin
        Init();
        Card.SetRecord(Row);
        Card.Write('one');
        Card.Save();
        Card.Write('two');
        Card.Save();
        Error('CELL %1', Rows());
    end;

    [Test]
    procedure FirstLineBesideAStoredLine()
    var
        Given: Record "NB PVS Line";
        Split: Page "NB PVS Split";
        T: Text;
    begin
        Init();
        Line.Doc := 'D';
        Line.Line := 10000;
        Line.Insert();
        Given.Doc := 'D';
        Split.SetRecord(Given);
        Split.Write('page');
        Split.Save();
        if Line.FindSet() then
            repeat
                T += Format(Line.Line) + '=' + Line.Note + ';';
            until Line.Next() = 0;
        Error('CELL %1', T);
    end;

    [Test]
    procedure InsertTriggerAnswersFalse()
    var
        Card: Page "NB PVS False Card";
    begin
        Init();
        Card.SetRecord(Row);
        Card.Write('page');
        Card.Save();
        Error('CELL %1', Rows());
    end;
}

table 79709 "NB PVS Big"
{
    fields
    {
        field(1; "Doc"; Code[20]) { }
        field(2; "Line"; BigInteger) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; "Doc", "Line") { Clustered = true; } }
}

page 79716 "NB PVS Big Split"
{
    PageType = List;
    SourceTable = "NB PVS Big";
    AutoSplitKey = true;

    procedure Fill()
    begin
        Rec.Doc := 'D';
        Rec.Note := 'page';
    end;

    procedure Save()
    begin
        CurrPage.Update(true);
    end;
}

page 79717 "NB PVS Raise Proc List"
{
    PageType = List;
    SourceTable = "NB PVS Row";

    trigger OnInit()
    begin
        Error('raised in OnInit');
    end;

    procedure Ping(): Text
    begin
        exit('pong');
    end;
}

page 79718 "NB PVS Raise Proc Card"
{
    PageType = Card;
    SourceTable = "NB PVS Row";

    trigger OnInit()
    begin
        Error('raised in OnInit');
    end;

    procedure Ping(): Text
    begin
        exit('pong');
    end;
}

page 79719 "NB PVS Maybe Card"
{
    PageType = Card;
    SourceTable = "NB PVS Row";

    procedure Save()
    begin
        CurrPage.Update();
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'no' then
            exit(false);
        Rec.Name := 'trigger';
        exit(true);
    end;
}

page 79720 "NB PVS Key Card"
{
    PageType = Card;
    SourceTable = "NB PVS Row";

    procedure Rename(K: Code[20])
    begin
        Rec."No." := K;
    end;

    procedure Save()
    begin
        CurrPage.Update();
    end;
}

// The shapes the third review named: the head answers them as main does.
codeunit 79709 "NB PVS Left Out Tests"
{
    Subtype = Test;

    var
        Row: Record "NB PVS Row";

    local procedure Add(K: Code[20])
    begin
        Row.Init();
        Row."No." := K;
        Row.Name := 'stored ' + K;
        Row.Insert();
    end;

    local procedure Rows(): Text
    var
        T: Text;
    begin
        if Row.FindSet() then
            repeat
                T += Row."No." + '=' + Row.Name + ';';
            until Row.Next() = 0;
        exit(T);
    end;

    [Test]
    procedure ListProcedureAfterARaisingOnInit()
    var
        List: Page "NB PVS Raise Proc List";
    begin
        asserterror List.Ping();
        Error('CELL %1', List.Ping());
    end;

    [Test]
    procedure CardProcedureAfterARaisingOnInit()
    var
        Card: Page "NB PVS Raise Proc Card";
    begin
        asserterror Card.Ping();
        Error('CELL %1', Card.Ping());
    end;

    [Test]
    procedure NeverWrittenOtherRecordAfterAPageWrite()
    var
        Blank: Record "NB PVS Other";
        Card: Page "NB PVS Card";
    begin
        Card.SetName('page');
        Card.SetRecord(Blank);
        Error('CELL %1', Card.Describe());
    end;

    [Test]
    procedure NeverWrittenOtherRecordFlowFieldPastEnd()
    var
        Blank: Record "NB PVS Other";
        Card: Page "NB PVS Flow Card";
    begin
        Card.SetRecord(Blank);
        Error('CELL %1', Card.ReadsCnt());
    end;

    [Test]
    procedure NeverWrittenOtherRecordAfterOwnRecord()
    var
        Blank: Record "NB PVS Other";
        Card: Page "NB PVS Card";
    begin
        Row.DeleteAll();
        Add('A');
        Card.SetRecord(Row);
        Card.SetRecord(Blank);
        Error('CELL %1', Card.Describe());
    end;

    [Test]
    procedure KeyChangedToAnotherStoredRowThenUpdate()
    var
        Card: Page "NB PVS Key Card";
    begin
        Row.DeleteAll();
        Add('B');
        Add('A');
        Card.SetRecord(Row);
        Card.Rename('B');
        Card.Save();
        Error('CELL %1', Rows());
    end;

    [Test]
    procedure ModifyTriggerThatCanAnswerFalse()
    var
        Card: Page "NB PVS Maybe Card";
    begin
        Row.DeleteAll();
        Add('A');
        Card.SetRecord(Row);
        Card.Save();
        Error('CELL %1', Rows());
    end;

    // Main refuses the tests below. They stay the last ones.
    [Test]
    procedure DeletedRowThenUpdate()
    var
        Card: Page "NB PVS Key Card";
    begin
        Row.DeleteAll();
        Add('A');
        Card.SetRecord(Row);
        Row.Delete();
        Card.Save();
        Error('CELL %1', Rows());
    end;

    [Test]
    procedure BigIntegerLineThenUpdate()
    var
        Big: Record "NB PVS Big";
        Split: Page "NB PVS Big Split";
    begin
        Split.Fill();
        Split.Save();
        Big.FindFirst();
        Error('CELL %1', Big.Line);
    end;
}

// Main refuses each test of this codeunit. It stays the last one, so that no other test runs after a refused one.
codeunit 79704 "NB PVS Unrun Get Tests"
{
    Subtype = Test;

    var
        Row: Record "NB PVS Row";
        F: Record "NB PVS Row";
        Got: Record "NB PVS Row";

    local procedure Init()
    begin
        Row.Reset();
        Row.DeleteAll();
        Row."No." := 'B';
        Row.Name := 'second';
        Row.Grp := 2;
        Row.Insert();
        Commit();
        F.Reset();
        Clear(F);
        F.SetRange(Grp, 1);
        Got.Reset();
        Clear(Got);
    end;

    local procedure SeenGot()
    begin
        Error('CELL %1', Got."No." + '/' + Got.Name + '/' + Format(Got.Grp) + ' [' + Got.GetFilters() + ']');
    end;

    [Test]
    procedure GetRecordAlone()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.GetRecord(Got);
        SeenGot();
    end;

    [Test]
    procedure GetRecordAfterRecord()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetRecord(Row);
        Card.GetRecord(Got);
        SeenGot();
    end;

    [Test]
    procedure GetRecordAfterRecordThenView()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetRecord(Row);
        Card.SetTableView(F);
        Card.GetRecord(Got);
        SeenGot();
    end;

    [Test]
    procedure GetRecordAfterPageWrite()
    var
        Card: Page "NB PVS Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.SetRecord(Row);
        Card.SetName('byproc');
        Card.GetRecord(Got);
        SeenGot();
    end;

    [Test]
    procedure InitCardViewGetRecord()
    var
        Card: Page "NB PVS Init Card";
    begin
        Init();
        Card.SetTableView(F);
        Card.GetRecord(Got);
        SeenGot();
    end;

    [Test]
    procedure BlobTableMissingFields()
    var
        Card: Page "NB PVS Picture Card";
        Other: Record "NB PVS Other";
        Picture: Record "NB PVS Picture";
    begin
        Other."No." := 'X';
        Card.SetRecord(Other);
        Card.GetRecord(Picture);
        Error('CELL %1', Picture."No." + '/' + Picture.Name);
    end;

    [Test]
    procedure GetRecordFlowFieldBeyondOtherTable()
    var
        Card: Page "NB PVS Flow Card";
        Flow: Record "NB PVS Flow";
    begin
        Handed(Card);
        Card.GetRecord(Flow);
        Error('CELL %1', Flow.Cnt);
    end;

    [Test]
    procedure GetRecordCodeBesideTheFlowField()
    var
        Card: Page "NB PVS Flow Card";
        Flow: Record "NB PVS Flow";
    begin
        Handed(Card);
        Card.GetRecord(Flow);
        Error('CELL %1', Flow."No.");
    end;

    [Test]
    procedure AssignedGetRecordFlowField()
    var
        Card: Page "NB PVS Flow Card";
        Flow: Record "NB PVS Flow";
        Copied: Record "NB PVS Flow";
    begin
        Handed(Card);
        Card.GetRecord(Flow);
        Copied := Flow;
        Error('CELL %1', Copied.Cnt);
    end;

    [Test]
    procedure ListWithRaisingOnInitAtGetRecord()
    var
        List: Page "NB PVS Raise List";
    begin
        Init();
        List.GetRecord(Got);
        SeenGot();
    end;

    local procedure Handed(var Card: Page "NB PVS Flow Card")
    var
        Other: Record "NB PVS Other";
    begin
        Other."No." := 'X';
        Card.SetRecord(Other);
    end;
}
