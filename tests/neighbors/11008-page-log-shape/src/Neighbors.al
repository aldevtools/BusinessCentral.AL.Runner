table 50500 "PLS Numbered"
{
    fields { field(1; No; Integer) { } field(2; Label; Text[30]) { } }
    keys { key(PK; No) { Clustered = true; } }
}
table 50501 "PLS Entry"
{
    DataClassification = SystemMetadata;
    fields { field(1; Seq; Integer) { AutoIncrement = true; } field(2; Line; Text[250]) { } }
    keys { key(PK; Seq) { Clustered = true; } }
}

codeunit 50510 "PLS Log Shared"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50511 "PLS Page Shared"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log Shared";
}

codeunit 50514 "PLS Log Unconditional"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry";
    begin
        Lines.Add(Line);
        Entry.Line := CopyStr(Line, 1, 250);
        Entry.Insert();
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50515 "PLS Page Unconditional"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log Unconditional";
}

codeunit 50518 "PLS Log SecondList"
{
    SingleInstance = true;
    var Lines: List of [Text]; Other: List of [Integer]; AlsoToTable: Boolean;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
        Other.Add(1);
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50519 "PLS Page SecondList"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log SecondList";
}

codeunit 50522 "PLS Log IntList"
{
    SingleInstance = true;
    var Lines: List of [Text]; Other: List of [Integer]; AlsoToTable: Boolean;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry";
    begin
        Other.Add(StrLen(Line));
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
        Lines.Add(Line);
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50523 "PLS Page IntList"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log IntList";
}

codeunit 50526 "PLS Log Plain"
{
    SingleInstance = true;
    var Lines: List of [Text];
    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50527 "PLS Page Plain"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log Plain";
}

codeunit 50530 "PLS Log Old"
{
    SingleInstance = true;
    var Lines: List of [Text]; Entries: Text;
    procedure Add(Line: Text)
    begin
        Entries += Line + ' ';
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        Result := Entries; Entries := '';
    end;
}

page 50531 "PLS Page Old"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log Old";
}

table 50502 "PLS Entry Trigger"
{
    DataClassification = SystemMetadata;
    fields { field(1; Seq; Integer) { AutoIncrement = true; } field(2; Line; Text[250]) { } }
    keys { key(PK; Seq) { Clustered = true; } }
    trigger OnInsert()
    begin
    end;
}
table 50503 "PLS Entry Key"
{
    DataClassification = SystemMetadata;
    fields { field(1; Seq; Integer) { AutoIncrement = true; } field(2; Line; Text[250]) { } }
    keys { key(PK; Seq) { Clustered = true; } key(ByLine; Line) { } }
}

codeunit 50552 "PLS Log SharedOn"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50541 "PLS Page BoolOn"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log SharedOn";
}

codeunit 50542 "PLS Log IntoSource"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50543 "PLS Page IntoSource"
{
    PageType = NavigatePage;
    SourceTable = "PLS Entry";
    layout { area(Content) { field(KeyCtl; Rec.Seq) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.Seq));
    end;
    var Log: Codeunit "PLS Log IntoSource";
}

codeunit 50544 "PLS Log Temp"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry" temporary;
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50545 "PLS Page Temp"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log Temp";
}

codeunit 50546 "PLS Log TableTrigger"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry Trigger";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50547 "PLS Page TableTrigger"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log TableTrigger";
}

codeunit 50548 "PLS Log OtherKey"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry Key";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50549 "PLS Page OtherKey"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log OtherKey";
}

codeunit 50550 "PLS Log IntoSourceOn"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50551 "PLS Page IntoSourceOn"
{
    PageType = NavigatePage;
    SourceTable = "PLS Entry";
    layout { area(Content) { field(KeyCtl; Rec.Seq) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.Seq));
    end;
    var Log: Codeunit "PLS Log IntoSourceOn";
}

codeunit 50560 "PLS Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnLogToTable(On: Boolean)
    begin
    end;
    procedure Raise(On: Boolean)
    begin
        OnLogToTable(On);
    end;
}

codeunit 50561 "PLS Log Subscriber"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"PLS Publisher", 'OnLogToTable', '', false, false)]
    local procedure OnLogToTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50562 "PLS Log Subscriber Page"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log Subscriber";
}

codeunit 50563 "PLS Log ChangedParam"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
    procedure WriteTable(On: Boolean)
    begin
        On := true;
        AlsoToTable := On;
    end;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50564 "PLS Log ChangedParam Page"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log ChangedParam";
}

codeunit 50565 "PLS Log VarHelper"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
    procedure WriteTable(On: Boolean)
    begin
        Force(On);
        AlsoToTable := On;
    end;
    local procedure Force(var B: Boolean)
    begin
        B := true;
    end;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50566 "PLS Log VarHelper Page"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log VarHelper";
}

codeunit 50567 "PLS Log Negated"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
    procedure WriteTable(On: Boolean)
    begin
        On := not On;
        AlsoToTable := On;
    end;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50568 "PLS Log Negated Page"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log Negated";
}

codeunit 50569 "PLS Log Indirect"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;
    procedure Forward(On: Boolean)
    begin
        WriteTable(On);
    end;
    procedure Add(Line: Text)
    var Entry: Record "PLS Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, 250);
            Entry.Insert();
        end;
    end;
    procedure Take() Result: Text
    var L: Text;
    begin
        foreach L in Lines do Result += L + ' '; Clear(Lines);
    end;
}

page 50570 "PLS Log Indirect Page"
{
    PageType = NavigatePage;
    SourceTable = "PLS Numbered";
    layout { area(Content) { field(KeyCtl; Rec.No) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Format(Rec.No));
    end;
    var Log: Codeunit "PLS Log Indirect";
}

codeunit 50598 "PLS Tests"
{
    Subtype = Test;

    [Test]
    procedure Log_Shared()
    var
        P: TestPage "PLS Page Shared";
        R: Record "PLS Numbered";
        Log: Codeunit "PLS Log Shared";
        Got: Text;
    begin
        R.DeleteAll();
        Log.Take();
        P.OpenNew();
        Got := Log.Take();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_Unconditional()
    var
        P: TestPage "PLS Page Unconditional";
        R: Record "PLS Numbered";
        Log: Codeunit "PLS Log Unconditional";
        Got: Text;
    begin
        R.DeleteAll();
        Log.Take();
        P.OpenNew();
        Got := Log.Take();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_SecondList()
    var
        P: TestPage "PLS Page SecondList";
        R: Record "PLS Numbered";
        Log: Codeunit "PLS Log SecondList";
        Got: Text;
    begin
        R.DeleteAll();
        Log.Take();
        P.OpenNew();
        Got := Log.Take();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_IntList()
    var
        P: TestPage "PLS Page IntList";
        R: Record "PLS Numbered";
        Log: Codeunit "PLS Log IntList";
        Got: Text;
    begin
        R.DeleteAll();
        Log.Take();
        P.OpenNew();
        Got := Log.Take();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_Plain()
    var
        P: TestPage "PLS Page Plain";
        R: Record "PLS Numbered";
        Log: Codeunit "PLS Log Plain";
        Got: Text;
    begin
        R.DeleteAll();
        Log.Take();
        P.OpenNew();
        Got := Log.Take();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_Old()
    var
        P: TestPage "PLS Page Old";
        R: Record "PLS Numbered";
        Log: Codeunit "PLS Log Old";
        Got: Text;
    begin
        R.DeleteAll();
        Log.Take();
        P.OpenNew();
        Got := Log.Take();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;
    [Test]
    procedure Log_SharedBooleanOn()
    var
        P: TestPage "PLS Page BoolOn";
        R: Record "PLS Numbered";
        E: Record "PLS Entry";
        Log: Codeunit "PLS Log SharedOn";
        Got: Text;
    begin
        R.DeleteAll();
        E.DeleteAll();
        Log.Take();
        Log.WriteTable(true);
        P.OpenNew();
        Got := Log.Take();
        Log.WriteTable(false);
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_SharedBooleanOnAfterOpen()
    var
        P: TestPage "PLS Page BoolOn";
        R: Record "PLS Numbered";
        E: Record "PLS Entry";
        Log: Codeunit "PLS Log SharedOn";
        Got: Text;
    begin
        R.DeleteAll();
        E.DeleteAll();
        Log.Take();
        P.OpenNew();
        Log.WriteTable(true);
        P.Close();
        Got := Log.Take();
        Log.WriteTable(false);
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_IntoSourceTable()
    var
        P: TestPage "PLS Page IntoSource";
        R: Record "PLS Numbered";
        E: Record "PLS Entry";
        Log: Codeunit "PLS Log IntoSource";
        Got: Text;
    begin
        R.DeleteAll();
        E.DeleteAll();
        Log.Take();
        P.OpenNew();
        Got := Log.Take();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_IntoSourceTableOn()
    var
        P: TestPage "PLS Page IntoSourceOn";
        R: Record "PLS Numbered";
        E: Record "PLS Entry";
        Log: Codeunit "PLS Log IntoSourceOn";
        Got: Text;
    begin
        R.DeleteAll();
        E.DeleteAll();
        Log.Take();
        Log.WriteTable(true);
        P.OpenNew();
        Got := Log.Take();
        Log.WriteTable(false);
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_TemporaryRecord()
    var
        P: TestPage "PLS Page Temp";
        R: Record "PLS Numbered";
        E: Record "PLS Entry";
        Log: Codeunit "PLS Log Temp";
        Got: Text;
    begin
        R.DeleteAll();
        E.DeleteAll();
        Log.Take();
        P.OpenNew();
        Got := Log.Take();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_TableWithTrigger()
    var
        P: TestPage "PLS Page TableTrigger";
        R: Record "PLS Numbered";
        E: Record "PLS Entry";
        Log: Codeunit "PLS Log TableTrigger";
        Got: Text;
    begin
        R.DeleteAll();
        E.DeleteAll();
        Log.Take();
        P.OpenNew();
        Got := Log.Take();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_TableWithOtherKey()
    var
        P: TestPage "PLS Page OtherKey";
        R: Record "PLS Numbered";
        E: Record "PLS Entry";
        Log: Codeunit "PLS Log OtherKey";
        Got: Text;
    begin
        R.DeleteAll();
        E.DeleteAll();
        Log.Take();
        P.OpenNew();
        Got := Log.Take();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;
    [Test]
    procedure Log_SubscriberSetterOn()
    var
        P: TestPage "PLS Log Subscriber Page";
        R: Record "PLS Numbered";
        E: Record "PLS Entry";
        Log: Codeunit "PLS Log Subscriber";
        Pub: Codeunit "PLS Publisher";
        Got: Text;
    begin
        R.DeleteAll();
        E.DeleteAll();
        Log.Take();
        Pub.Raise(true);
        P.OpenNew();
        Got := Log.Take();
        Pub.Raise(false);
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_ChangedParameterOn()
    var
        P: TestPage "PLS Log ChangedParam Page";
        R: Record "PLS Numbered";
        E: Record "PLS Entry";
        Log: Codeunit "PLS Log ChangedParam";
        Got: Text;
    begin
        R.DeleteAll();
        E.DeleteAll();
        Log.Take();
        Log.WriteTable(false);
        P.OpenNew();
        Got := Log.Take();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_VarHelperOn()
    var
        P: TestPage "PLS Log VarHelper Page";
        R: Record "PLS Numbered";
        E: Record "PLS Entry";
        Log: Codeunit "PLS Log VarHelper";
        Got: Text;
    begin
        R.DeleteAll();
        E.DeleteAll();
        Log.Take();
        Log.WriteTable(false);
        P.OpenNew();
        Got := Log.Take();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_NegatedParameterOn()
    var
        P: TestPage "PLS Log Negated Page";
        R: Record "PLS Numbered";
        E: Record "PLS Entry";
        Log: Codeunit "PLS Log Negated";
        Got: Text;
    begin
        R.DeleteAll();
        E.DeleteAll();
        Log.Take();
        Log.WriteTable(false);
        P.OpenNew();
        Got := Log.Take();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    [Test]
    procedure Log_ForwardedSetterOn()
    var
        P: TestPage "PLS Log Indirect Page";
        R: Record "PLS Numbered";
        E: Record "PLS Entry";
        Log: Codeunit "PLS Log Indirect";
        Got: Text;
    begin
        R.DeleteAll();
        E.DeleteAll();
        Log.Take();
        Log.Forward(true);
        P.OpenNew();
        Got := Log.Take();
        Log.Forward(false);
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;
}

codeunit 50599 "PLS Tests Second"
{
    Subtype = Test;

    [Test]
    procedure Log_SharedSecondCodeunit()
    var
        P: TestPage "PLS Page Shared";
        R: Record "PLS Numbered";
        Got: Text;
    begin
        // No call of the trace before the open: the instance comes from the codeunit that ran before.
        R.DeleteAll();
        P.OpenNew();
        Got := LogTake();
        if Got <> 'C:1 ' then Error('open log [%1]', Got);
    end;

    local procedure LogTake(): Text
    var
        Log: Codeunit "PLS Log Shared";
    begin
        exit(Log.Take());
    end;
}
