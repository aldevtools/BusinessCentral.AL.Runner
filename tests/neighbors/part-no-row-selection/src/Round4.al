// Round 4 of runner PR 12109: one row per added rule. The sources are those of the Rust tests of the same rules.
table 79950 "R4 Head" { fields { field(1; Id; Integer) { } field(2; Name; Text[20]) { } field(3; LinkNo; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 79951 "R4 Line"
{
    fields { field(1; Doc; Code[20]) { } field(2; "Line No."; Integer) { } field(3; Cust; Integer) { } field(4; Qty; Integer) { } }
    keys { key(PK; Doc, "Line No.") { Clustered = true; } key(Link; Cust) { } }
}
codeunit 79950 "R4 Log" { SingleInstance = true; var L: Text; procedure Add(E: Text) begin if L <> '' then L += ' | '; L += E; end;
    procedure Take(): Text var R: Text; begin R := L; L := ''; exit(R); end; }
// Open_DescendingFindPartWithoutRowTriggers
page 79950 "R4A Lines"
{
    PageType = ListPart; SourceTable = "R4 Line"; SourceTableView = where(Cust = filter(< 99)); Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(QtyCtl; Rec.Qty) { } field(LineNoCtl; Rec."Line No.") { } } } }
actions { area(Processing) { action(PartAct) { trigger OnAction() begin Log.Add('pAct'); end; } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean var Found: Boolean; begin Found := Rec.Find(Which); Log.Add('PF' + Which); exit(Found); end;
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('PN' + Format(Steps) + '=' + Format(Moved)); exit(Moved); end;
    procedure Selected(): Text
    var Sel: Record "R4 Line"; Fresh: Record "R4 Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "R4 Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "R4 Log";
}
page 79951 "R4A Lookup"
{
    PageType = ListPlus; SourceTable = "R4 Head"; InsertAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { } field(LinkCtl; Rec.LinkNo) { }
            part(Lines; "R4A Lines") { SubPageLink = Cust = field(Id); SubPageView = sorting(Doc, "Line No.") order(descending); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    procedure Selected(): Text
    var Line: Record "R4 Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "R4 Log";
}
codeunit 79970 "PN R4 A Tests"
{
    Subtype = Test;
    var DocFilter: Text; CloseBy: Text; Log: Codeunit "R4 Log"; Steps: Text;
    [ModalPageHandler] procedure Handler(var Lookup: TestPage "R4A Lookup")
    begin
 Steps := 'filter [' + Log.Take() + ']';
        ; Steps += ' step [' + Log.Take() + ']';
        Lookup.OK().Invoke();
    end;
    local procedure Run(NewFilter: Text; NewClose: Text)
    var Head: Record "R4 Head"; Lookup: Page "R4A Lookup"; Result: Action;
    begin
        AddLine('S1', 1, 1); AddLine('S1', 2, 1); AddLine('S2', 1, 1); AddLine('S9', 1, 2);
        Head.Id := 1; Head.LinkNo := 1; Head.Insert();
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2]', Steps, Log.Take());
    end;
    local procedure AddLine(Doc: Code[20]; LineNo: Integer; Cust: Integer)
    var Line: Record "R4 Line";
    begin
        Line.Doc := Doc; Line."Line No." := LineNo; Line.Cust := Cust; Line.Insert();
    end;
    [Test] [HandlerFunctions('Handler')] procedure Open_DescendingFindPartWithoutRowTriggers() begin Run('S1', ''); end;
}
// GoToKey_ThenPartAction_OnePendingRead
page 79952 "R4B Lines"
{
    PageType = ListPart; SourceTable = "R4 Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(QtyCtl; Rec.Qty) { } field(LineNoCtl; Rec."Line No.") { } } } }
actions { area(Processing) { action(PartAct) { trigger OnAction() begin Log.Add('pAct'); end; } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean var Found: Boolean; begin Found := Rec.Find(Which); Log.Add('PF' + Which); exit(Found); end;
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('PN' + Format(Steps) + '=' + Format(Moved)); exit(Moved); end;
    trigger OnAfterGetRecord() begin Log.Add('PR ' + Rec.Doc + '/' + Format(Rec."Line No.")); end;
    procedure Selected(): Text
    var Sel: Record "R4 Line"; Fresh: Record "R4 Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "R4 Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "R4 Log";
}
page 79953 "R4B Lookup"
{
    PageType = ListPlus; SourceTable = "R4 Head"; InsertAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { } field(LinkCtl; Rec.LinkNo) { }
            part(Lines; "R4B Lines") { SubPageLink = Cust = field(Id); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    procedure Selected(): Text
    var Line: Record "R4 Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "R4 Log";
}
codeunit 79971 "PN R4 B Tests"
{
    Subtype = Test;
    var DocFilter: Text; CloseBy: Text; Log: Codeunit "R4 Log"; Steps: Text;
    [ModalPageHandler] procedure Handler(var Lookup: TestPage "R4B Lookup")
    begin
        Log.Take();
 Steps := 'filter [' + Log.Take() + ']';
        Lookup.Lines.GoToKey('S1', 2); Lookup.Lines.PartAct.Invoke(); Steps += ' step [' + Log.Take() + ']';
        Lookup.OK().Invoke();
    end;
    local procedure Run(NewFilter: Text; NewClose: Text)
    var Head: Record "R4 Head"; Lookup: Page "R4B Lookup"; Result: Action;
    begin
        AddLine('S1', 1, 1); AddLine('S1', 2, 1); AddLine('S2', 1, 1); AddLine('S9', 1, 2);
        Head.Id := 1; Head.LinkNo := 1; Head.Insert();
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2]', Steps, Log.Take());
    end;
    local procedure AddLine(Doc: Code[20]; LineNo: Integer; Cust: Integer)
    var Line: Record "R4 Line";
    begin
        Line.Doc := Doc; Line."Line No." := LineNo; Line.Cust := Cust; Line.Insert();
    end;
    [Test] [HandlerFunctions('Handler')] procedure GoToKey_ThenPartAction_OnePendingRead() begin Run('S1', ''); end;
}
// TypedRowInSecondPart_ThenCancel
page 79954 "R4C Lines"
{
    PageType = ListPart; SourceTable = "R4 Line";
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(QtyCtl; Rec.Qty) { } field(LineNoCtl; Rec."Line No.") { } } } }
actions { area(Processing) { action(PartAct) { trigger OnAction() begin Log.Add('pAct'); end; } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnAfterGetRecord() begin Log.Add('PR ' + Rec.Doc + '/' + Format(Rec."Line No.")); end;
    procedure Selected(): Text
    var Sel: Record "R4 Line"; Fresh: Record "R4 Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "R4 Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "R4 Log";
}
page 79955 "R4C Lookup"
{
    PageType = ListPlus; SourceTable = "R4 Head"; InsertAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { } field(LinkCtl; Rec.LinkNo) { }
            part(Lines; "R4C Lines") { SubPageLink = Cust = field(Id); } part(Lines2; "R4C Lines") { SubPageLink = Cust = field(Id); SubPageView = sorting(Doc, "Line No.") order(descending); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    procedure Selected(): Text
    var Line: Record "R4 Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "R4 Log";
}
codeunit 79972 "PN R4 C Tests"
{
    Subtype = Test;
    var DocFilter: Text; CloseBy: Text; Log: Codeunit "R4 Log"; Steps: Text;
    [ModalPageHandler] procedure Handler(var Lookup: TestPage "R4C Lookup")
    begin
        Log.Take();
 Steps := 'filter [' + Log.Take() + ']';
        Lookup.Lines2.QtyCtl.SetValue(5); Steps += ' step [' + Log.Take() + ']';
        Lookup.Cancel().Invoke();
    end;
    local procedure Run(NewFilter: Text; NewClose: Text)
    var Head: Record "R4 Head"; Lookup: Page "R4C Lookup"; Result: Action;
    begin
        AddLine('S1', 1, 1); AddLine('S1', 2, 1); AddLine('S2', 1, 1); AddLine('S9', 1, 2);
        Head.Id := 1; Head.LinkNo := 1; Head.Insert();
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2]', Steps, Log.Take());
    end;
    local procedure AddLine(Doc: Code[20]; LineNo: Integer; Cust: Integer)
    var Line: Record "R4 Line";
    begin
        Line.Doc := Doc; Line."Line No." := LineNo; Line.Cust := Cust; Line.Insert();
    end;
    [Test] [HandlerFunctions('Handler')] procedure TypedRowInSecondPart_ThenCancel() begin Run('S1', ''); end;
}
// SetLinkValue_DescendingPartByLinkField
page 79956 "R4D Lines"
{
    PageType = ListPart; SourceTable = "R4 Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(QtyCtl; Rec.Qty) { } field(LineNoCtl; Rec."Line No.") { } } } }
actions { area(Processing) { action(PartAct) { trigger OnAction() begin Log.Add('pAct'); end; } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnAfterGetRecord() begin Log.Add('PR ' + Rec.Doc + '/' + Format(Rec."Line No.")); end;
    procedure Selected(): Text
    var Sel: Record "R4 Line"; Fresh: Record "R4 Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "R4 Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "R4 Log";
}
page 79957 "R4D Lookup"
{
    PageType = ListPlus; SourceTable = "R4 Head"; InsertAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { } field(LinkCtl; Rec.LinkNo) { }
            part(Lines; "R4D Lines") { SubPageLink = Cust = field(LinkNo); SubPageView = sorting(Cust) order(descending); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    procedure Selected(): Text
    var Line: Record "R4 Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "R4 Log";
}
codeunit 79973 "PN R4 D Tests"
{
    Subtype = Test;
    var DocFilter: Text; CloseBy: Text; Log: Codeunit "R4 Log"; Steps: Text;
    [ModalPageHandler] procedure Handler(var Lookup: TestPage "R4D Lookup")
    begin
        Log.Take();
 Steps := 'filter [' + Log.Take() + ']';
        Lookup.LinkCtl.SetValue(2); Steps += ' step [' + Log.Take() + ']';
        Lookup.OK().Invoke();
    end;
    local procedure Run(NewFilter: Text; NewClose: Text)
    var Head: Record "R4 Head"; Lookup: Page "R4D Lookup"; Result: Action;
    begin
        AddLine('S1', 1, 1); AddLine('S1', 2, 1); AddLine('S2', 1, 1); AddLine('S9', 1, 2); AddLine('S9', 2, 2); AddLine('S9', 3, 2);
        Head.Id := 1; Head.LinkNo := 1; Head.Insert();
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2]', Steps, Log.Take());
    end;
    local procedure AddLine(Doc: Code[20]; LineNo: Integer; Cust: Integer)
    var Line: Record "R4 Line";
    begin
        Line.Doc := Doc; Line."Line No." := LineNo; Line.Cust := Cust; Line.Insert();
    end;
    [Test] [HandlerFunctions('Handler')] procedure SetLinkValue_DescendingPartByLinkField() begin Run('S1', ''); end;
}
// GoToKey_HeldRow_PartWithoutRowTriggers
page 79958 "R4E Lines"
{
    PageType = ListPart; SourceTable = "R4 Line"; SourceTableView = where(Cust = filter(< 99)); Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(QtyCtl; Rec.Qty) { } field(LineNoCtl; Rec."Line No.") { } } } }
actions { area(Processing) { action(PartAct) { trigger OnAction() begin Log.Add('pAct'); end; } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean var Found: Boolean; begin Found := Rec.Find(Which); Log.Add('PF' + Which); exit(Found); end;
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('PN' + Format(Steps) + '=' + Format(Moved)); exit(Moved); end;
    procedure Selected(): Text
    var Sel: Record "R4 Line"; Fresh: Record "R4 Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "R4 Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "R4 Log";
}
page 79959 "R4E Lookup"
{
    PageType = ListPlus; SourceTable = "R4 Head"; InsertAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { } field(LinkCtl; Rec.LinkNo) { }
            part(Lines; "R4E Lines") { SubPageLink = Cust = field(Id); SubPageView = sorting(Doc, "Line No.") order(descending); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    procedure Selected(): Text
    var Line: Record "R4 Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "R4 Log";
}
codeunit 79974 "PN R4 E Tests"
{
    Subtype = Test;
    var DocFilter: Text; CloseBy: Text; Log: Codeunit "R4 Log"; Steps: Text;
    [ModalPageHandler] procedure Handler(var Lookup: TestPage "R4E Lookup")
    begin
 Steps := 'filter [' + Log.Take() + ']';
        Lookup.Lines.GoToKey('S1', 2); Steps += ' step [' + Log.Take() + ']';
        Lookup.OK().Invoke();
    end;
    local procedure Run(NewFilter: Text; NewClose: Text)
    var Head: Record "R4 Head"; Lookup: Page "R4E Lookup"; Result: Action;
    begin
        AddLine('S1', 1, 1); AddLine('S1', 2, 1); AddLine('S2', 1, 1); AddLine('S9', 1, 2);
        Head.Id := 1; Head.LinkNo := 1; Head.Insert();
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2]', Steps, Log.Take());
    end;
    local procedure AddLine(Doc: Code[20]; LineNo: Integer; Cust: Integer)
    var Line: Record "R4 Line";
    begin
        Line.Doc := Doc; Line."Line No." := LineNo; Line.Cust := Cust; Line.Insert();
    end;
    [Test] [HandlerFunctions('Handler')] procedure GoToKey_HeldRow_PartWithoutRowTriggers() begin Run('S1', ''); end;
}
// PartAction_PartSortedByLinkField
page 79960 "R4F Lines"
{
    PageType = ListPart; SourceTable = "R4 Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(QtyCtl; Rec.Qty) { } field(LineNoCtl; Rec."Line No.") { } } } }
actions { area(Processing) { action(PartAct) { trigger OnAction() begin Log.Add('pAct'); end; } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean var Found: Boolean; begin Found := Rec.Find(Which); Log.Add('PF' + Which); exit(Found); end;
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('PN' + Format(Steps) + '=' + Format(Moved)); exit(Moved); end;
    trigger OnAfterGetRecord() begin Log.Add('PR ' + Rec.Doc + '/' + Format(Rec."Line No.")); end;
    procedure Selected(): Text
    var Sel: Record "R4 Line"; Fresh: Record "R4 Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "R4 Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "R4 Log";
}
page 79961 "R4F Lookup"
{
    PageType = ListPlus; SourceTable = "R4 Head"; InsertAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { } field(LinkCtl; Rec.LinkNo) { }
            part(Lines; "R4F Lines") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    procedure Selected(): Text
    var Line: Record "R4 Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "R4 Log";
}
codeunit 79975 "PN R4 F Tests"
{
    Subtype = Test;
    var DocFilter: Text; CloseBy: Text; Log: Codeunit "R4 Log"; Steps: Text;
    [ModalPageHandler] procedure Handler(var Lookup: TestPage "R4F Lookup")
    begin
        Log.Take();
Lookup.Lines.Filter.SetFilter(Doc, DocFilter); Steps := 'filter [' + Log.Take() + ']';
        Lookup.Lines.PartAct.Invoke(); Steps += ' step [' + Log.Take() + ']';
        Lookup.OK().Invoke();
    end;
    local procedure Run(NewFilter: Text; NewClose: Text)
    var Head: Record "R4 Head"; Lookup: Page "R4F Lookup"; Result: Action;
    begin
        AddLine('S1', 1, 1); AddLine('S1', 2, 1); AddLine('S2', 1, 1); AddLine('S9', 1, 2);
        Head.Id := 1; Head.LinkNo := 1; Head.Insert();
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2]', Steps, Log.Take());
    end;
    local procedure AddLine(Doc: Code[20]; LineNo: Integer; Cust: Integer)
    var Line: Record "R4 Line";
    begin
        Line.Doc := Doc; Line."Line No." := LineNo; Line.Cust := Cust; Line.Insert();
    end;
    [Test] [HandlerFunctions('Handler')] procedure PartAction_PartSortedByLinkField() begin Run('S1', ''); end;
}
// Last_OnTwentyRows_AfterTheOpen
page 79962 "R4G Lines"
{
    PageType = ListPart; SourceTable = "R4 Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(QtyCtl; Rec.Qty) { } field(LineNoCtl; Rec."Line No.") { } } } }
actions { area(Processing) { action(PartAct) { trigger OnAction() begin Log.Add('pAct'); end; } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean var Found: Boolean; begin Found := Rec.Find(Which); Log.Add('PF' + Which); exit(Found); end;
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('PN' + Format(Steps) + '=' + Format(Moved)); exit(Moved); end;
    trigger OnAfterGetRecord() begin Log.Add('PR ' + Rec.Doc + '/' + Format(Rec."Line No.")); end;
    procedure Selected(): Text
    var Sel: Record "R4 Line"; Fresh: Record "R4 Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "R4 Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "R4 Log";
}
page 79963 "R4G Lookup"
{
    PageType = ListPlus; SourceTable = "R4 Head"; InsertAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { } field(LinkCtl; Rec.LinkNo) { }
            part(Lines; "R4G Lines") { SubPageLink = Cust = field(Id); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    procedure Selected(): Text
    var Line: Record "R4 Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "R4 Log";
}
codeunit 79976 "PN R4 G Tests"
{
    Subtype = Test;
    var DocFilter: Text; CloseBy: Text; Log: Codeunit "R4 Log"; Steps: Text;
    [ModalPageHandler] procedure Handler(var Lookup: TestPage "R4G Lookup")
    begin
        Log.Take();
 Steps := 'filter [' + Log.Take() + ']';
        Lookup.Lines.Last(); Steps += ' step [' + Log.Take() + ']';
        Lookup.OK().Invoke();
    end;
    local procedure Run(NewFilter: Text; NewClose: Text)
    var LineNo: Integer; Head: Record "R4 Head"; Lookup: Page "R4G Lookup"; Result: Action;
    begin
        AddLine('S1', 1, 1); for LineNo := 2 to 20 do AddLine('S1', LineNo, 1); AddLine('S9', 1, 2);
        Head.Id := 1; Head.LinkNo := 1; Head.Insert();
        DocFilter := NewFilter; CloseBy := NewClose;
        Lookup.SetRecord(Head);
        Lookup.LookupMode(true);
        Result := Lookup.RunModal();
        Error('%1 close [%2]', Steps, Log.Take());
    end;
    local procedure AddLine(Doc: Code[20]; LineNo: Integer; Cust: Integer)
    var Line: Record "R4 Line";
    begin
        Line.Doc := Doc; Line."Line No." := LineNo; Line.Cust := Cust; Line.Insert();
    end;
    [Test] [HandlerFunctions('Handler')] procedure Last_OnTwentyRows_AfterTheOpen() begin Run('S1', ''); end;
}
