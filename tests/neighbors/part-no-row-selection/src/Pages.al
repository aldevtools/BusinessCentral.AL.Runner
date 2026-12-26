page 79910 "PN Lines Logged"
{
    PageType = ListPart; SourceTable = "PN Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean var Found: Boolean; begin Found := Rec.Find(Which); Log.Add('PF' + Which); exit(Found); end;
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('PN' + Format(Steps) + '=' + Format(Moved)); exit(Moved); end;
    trigger OnAfterGetRecord() begin Log.Add('PR ' + Rec.Doc + '/' + Format(Rec."Line No.")); end;
    procedure Selected(): Text
    var Sel: Record "PN Line"; Fresh: Record "PN Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "PN Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "PN Log";
}
page 79911 "PN Host Logged"
{
    PageType = ListPlus; SourceTable = "PN Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "PN Lines Logged") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    
    procedure Selected(): Text
    var Line: Record "PN Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "PN Log";
}
page 79912 "PN Lines GetOnly"
{
    PageType = ListPart; SourceTable = "PN Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnAfterGetRecord() begin Log.Add('PR ' + Rec.Doc + '/' + Format(Rec."Line No.")); end;
    procedure Selected(): Text
    var Sel: Record "PN Line"; Fresh: Record "PN Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "PN Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "PN Log";
}
page 79913 "PN Host GetOnly"
{
    PageType = ListPlus; SourceTable = "PN Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "PN Lines GetOnly") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    
    procedure Selected(): Text
    var Line: Record "PN Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "PN Log";
}
page 79914 "PN Lines Silent"
{
    PageType = ListPart; SourceTable = "PN Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean
    begin
        OnBeforeFind(Rec, Which);
        if Rec.Find(Which) then begin
            Kept := Rec;
            while true do begin
                Shown := IsShown(Rec);
                if Shown then exit(true);
                if Rec.Next(1) = 0 then begin
                    Rec := Kept;
                    exit(Rec.Find(Which));
                end;
            end;
        end;
        exit(false);
    end;
    local procedure IsShown(Line: Record "PN Line"): Boolean begin Qty := Line."Line No."; exit(Qty > 0); end;
    [IntegrationEvent(false, false)] local procedure OnBeforeFind(var Line: Record "PN Line"; var Which: Text) begin end;
    var Kept: Record "PN Line"; Buffer: Record "PN Line" temporary; Shown: Boolean; Qty: Integer;
    trigger OnNextRecord(Steps: Integer): Integer
    var Moved: Integer;
    begin
        Kept := Rec;
        Moved := Rec.Next(Steps);
        Shown := IsShown(Rec);
        if Moved <> 0 then Kept := Rec;
        Rec := Kept;
        exit(Moved);
    end;
    trigger OnAfterGetRecord()
    begin
        Buffer.SetRange(Doc, Rec.Doc);
        if not Buffer.FindFirst() then begin Buffer := Rec; Buffer.Insert(); end;
    end;
    procedure Selected(): Text
    var Sel: Record "PN Line"; Fresh: Record "PN Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "PN Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "PN Log";
}
page 79915 "PN Host Silent"
{
    PageType = ListPlus; SourceTable = "PN Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "PN Lines Silent") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    
    procedure Selected(): Text
    var Line: Record "PN Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "PN Log";
}
page 79916 "PN Lines NextWrites"
{
    PageType = ListPart; SourceTable = "PN Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer var Seen: Record "PN Seen"; begin Seen.DeleteAll(); Seen.Id := 1; Seen.Insert(); exit(Rec.Next(Steps)); end;
    procedure Selected(): Text
    var Sel: Record "PN Line"; Fresh: Record "PN Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "PN Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "PN Log";
}
page 79917 "PN Host NextWrites"
{
    PageType = ListPlus; SourceTable = "PN Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "PN Lines NextWrites") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    
    procedure Selected(): Text
    var Line: Record "PN Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "PN Log";
}
page 79918 "PN Lines GetWrites"
{
    PageType = ListPart; SourceTable = "PN Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
    trigger OnAfterGetRecord() var Seen: Record "PN Seen"; begin Seen.DeleteAll(); Seen.Id := 1; Seen.Insert(); end;
    procedure Selected(): Text
    var Sel: Record "PN Line"; Fresh: Record "PN Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "PN Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "PN Log";
}
page 79919 "PN Host GetWrites"
{
    PageType = ListPlus; SourceTable = "PN Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "PN Lines GetWrites") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    
    procedure Selected(): Text
    var Line: Record "PN Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "PN Log";
}
page 79920 "PN Lines GetSays"
{
    PageType = ListPart; SourceTable = "PN Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
    trigger OnAfterGetRecord() begin Message('row'); end;
    procedure Selected(): Text
    var Sel: Record "PN Line"; Fresh: Record "PN Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "PN Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "PN Log";
}
page 79921 "PN Host GetSays"
{
    PageType = ListPlus; SourceTable = "PN Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "PN Lines GetSays") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    
    procedure Selected(): Text
    var Line: Record "PN Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "PN Log";
}
page 79922 "PN Lines ProcView"
{
    PageType = ListPart; SourceTable = "PN Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean begin Narrow(); exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
    local procedure Narrow() begin Rec.SetRange("Line No.", 1); end;
    procedure Selected(): Text
    var Sel: Record "PN Line"; Fresh: Record "PN Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "PN Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "PN Log";
}
page 79923 "PN Host ProcView"
{
    PageType = ListPlus; SourceTable = "PN Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "PN Lines ProcView") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    
    procedure Selected(): Text
    var Line: Record "PN Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "PN Log";
}
page 79924 "PN Lines HostClose"
{
    PageType = ListPart; SourceTable = "PN Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean var Found: Boolean; begin Found := Rec.Find(Which); Log.Add('PF' + Which); exit(Found); end;
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('PN' + Format(Steps) + '=' + Format(Moved)); exit(Moved); end;
    trigger OnAfterGetRecord() begin Log.Add('PR ' + Rec.Doc + '/' + Format(Rec."Line No.")); end;
    procedure Selected(): Text
    var Sel: Record "PN Line"; Fresh: Record "PN Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "PN Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "PN Log";
}
page 79925 "PN Host HostClose"
{
    PageType = ListPlus; SourceTable = "PN Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "PN Lines HostClose") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin Log.Add('HQ'); exit(true); end;
    procedure Selected(): Text
    var Line: Record "PN Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "PN Log";
}
page 79926 "PN Lines HostCurr"
{
    PageType = ListPart; SourceTable = "PN Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean var Found: Boolean; begin Found := Rec.Find(Which); Log.Add('PF' + Which); exit(Found); end;
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('PN' + Format(Steps) + '=' + Format(Moved)); exit(Moved); end;
    trigger OnAfterGetRecord() begin Log.Add('PR ' + Rec.Doc + '/' + Format(Rec."Line No.")); end;
    procedure Selected(): Text
    var Sel: Record "PN Line"; Fresh: Record "PN Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "PN Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "PN Log";
}
page 79927 "PN Host HostCurr"
{
    PageType = ListPlus; SourceTable = "PN Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "PN Lines HostCurr") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('HC'); end;
    procedure Selected(): Text
    var Line: Record "PN Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "PN Log";
}
page 79936 "PN Lines Stale"
{
    PageType = ListPart; SourceTable = "PN Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean
    var Other: Record "PN Line";
    begin
        if Rec.Find(Which) then begin
            Other."Line No." := 9;
            Rec := Other;
        end;
        exit(Rec.Find(Which));
    end;
    local procedure IsShown(Line: Record "PN Line"): Boolean begin Qty := Line."Line No."; exit(Qty > 0); end;
    [IntegrationEvent(false, false)] local procedure OnBeforeFind(var Line: Record "PN Line"; var Which: Text) begin end;
    var Kept: Record "PN Line"; Buffer: Record "PN Line" temporary; Shown: Boolean; Qty: Integer;
    trigger OnNextRecord(Steps: Integer): Integer
    var Moved: Integer;
    begin
        Kept := Rec;
        Moved := Rec.Next(Steps);
        Shown := IsShown(Rec);
        if Moved <> 0 then Kept := Rec;
        Rec := Kept;
        exit(Moved);
    end;
    trigger OnAfterGetRecord()
    begin
        Buffer.SetRange(Doc, Rec.Doc);
        if not Buffer.FindFirst() then begin Buffer := Rec; Buffer.Insert(); end;
    end;
    procedure Selected(): Text
    var Sel: Record "PN Line"; Fresh: Record "PN Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "PN Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "PN Log";
}
page 79937 "PN Host Stale"
{
    PageType = ListPlus; SourceTable = "PN Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "PN Lines Stale") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    
    procedure Selected(): Text
    var Line: Record "PN Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "PN Log";
}
page 79938 "PN Lines Reads"
{
    PageType = ListPart; SourceTable = "PN Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnOpenPage() begin Log.Add('POpen'); end;
    trigger OnFindRecord(Which: Text): Boolean
    begin
        if Rec.IsEmpty() then;
        exit(Rec.Find(Which));
    end;
    local procedure IsShown(Line: Record "PN Line"): Boolean begin Qty := Line."Line No."; exit(Qty > 0); end;
    [IntegrationEvent(false, false)] local procedure OnBeforeFind(var Line: Record "PN Line"; var Which: Text) begin end;
    var Kept: Record "PN Line"; Buffer: Record "PN Line" temporary; Shown: Boolean; Qty: Integer;
    trigger OnNextRecord(Steps: Integer): Integer
    var Moved: Integer;
    begin
        Kept := Rec;
        Moved := Rec.Next(Steps);
        Shown := IsShown(Rec);
        if Moved <> 0 then Kept := Rec;
        Rec := Kept;
        exit(Moved);
    end;
    trigger OnAfterGetRecord()
    begin
        Buffer.SetRange(Doc, Rec.Doc);
        if not Buffer.FindFirst() then begin Buffer := Rec; Buffer.Insert(); end;
    end;
    procedure Selected(): Text
    var Sel: Record "PN Line"; Fresh: Record "PN Line";
    begin
        Sel.Copy(Rec);
        CurrPage.SetSelectionFilter(Sel);
        CurrPage.SetSelectionFilter(Fresh);
        exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));
    end;
    local procedure Describe(var Sel: Record "PN Line"): Text
    begin
        exit(Format(Sel.Cust) + '/' + Sel.Doc + '/' + Format(Sel."Line No.") + ' ' + Format(Sel.Count()) + ' ' + Sel.GetFilters());
    end;
    var Log: Codeunit "PN Log";
}
page 79939 "PN Host Reads"
{
    PageType = ListPlus; SourceTable = "PN Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "PN Lines Reads") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnInit() begin Log.Add('HInit'); end;
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    trigger OnAfterGetRecord() begin Log.Add('HR'); end;
    
    procedure Selected(): Text
    var Line: Record "PN Line"; Answer: Text;
    begin
        Answer := CurrPage.Lines.Page.Selected();
        CurrPage.Lines.Page.GetRecord(Line);
        exit(Answer + ' got ' + Format(Line.Cust) + '/' + Line.Doc + '/' + Format(Line."Line No."));
    end;
    var Log: Codeunit "PN Log";
}
page 79940 "PN Lines Idle"
{
    PageType = ListPart; SourceTable = "PN Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnFindRecord(Which: Text): Boolean var Found: Boolean; begin Found := Rec.Find(Which); Log.Add('PF' + Which); exit(Found); end;
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('PN' + Format(Steps)); exit(Moved); end;
    trigger OnAfterGetRecord() begin Log.Add('PR ' + Format(Rec."Line No.")); end;
    procedure Name(): Text begin exit(Rec.Doc); end;
    var Log: Codeunit "PN Log";
}
page 79941 "PN Host Idle"
{
    PageType = ListPlus; SourceTable = "PN Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            field(MenuCtl; Menu) { trigger OnValidate() begin Log.Add('v'); end; }
            part(Lines; "PN Lines Idle") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    var Log: Codeunit "PN Log"; Menu: Integer;
}
page 79942 "PN Lines Asks"
{
    PageType = ListPart; SourceTable = "PN Line"; Editable = false;
    layout { area(Content) { repeater(Lines) { field(DocCtl; Rec.Doc) { } field(LineNoCtl; Rec."Line No.") { } } } }
    trigger OnFindRecord(Which: Text): Boolean var Found: Boolean; begin Found := Rec.Find(Which); Log.Add('PF' + Which); exit(Found); end;
    trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('PN' + Format(Steps)); exit(Moved); end;
    trigger OnAfterGetRecord() begin Log.Add('PR ' + Format(Rec."Line No.")); end;
    procedure Name(): Text begin exit(Rec.Doc); end;
    var Log: Codeunit "PN Log";
}
page 79943 "PN Host Asks"
{
    PageType = ListPlus; SourceTable = "PN Head"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            field(MenuCtl; Menu) { trigger OnValidate() begin Log.Add('v ' + CurrPage.Lines.Page.Name()); end; }
            part(Lines; "PN Lines Asks") { SubPageLink = Cust = field(Id); SubPageView = sorting(Cust); }
        }
    }
    trigger OnOpenPage() begin Log.Add('HOpen'); Rec.SetRange(Id, Rec.Id); end;
    var Log: Codeunit "PN Log"; Menu: Integer;
}
