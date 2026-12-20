table 50500 "PLS Numbered"
{
    fields { field(1; No; Integer) { } field(2; Label; Text[30]) { } }
    keys { key(PK; No) { Clustered = true; } }
}
table 50501 "PLS Entry"
{
    fields { field(1; Seq; Integer) { AutoIncrement = true; } field(2; Line; Text[250]) { } }
    keys { key(PK; Seq) { Clustered = true; } }
}

codeunit 50510 "PLS Log Shared"
{
    SingleInstance = true;
    var Lines: List of [Text]; AlsoToTable: Boolean;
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
}
