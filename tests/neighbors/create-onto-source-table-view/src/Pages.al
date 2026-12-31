// Neighbors of the Create action onto a page with a SourceTableView (corpus PR 3140, codeunit "LT RCV Tests").

table 54700 "N11 Row"
{
    fields
    {
        field(1; Kind; Option) { OptionMembers = First,Second,Third; }
        field(2; "No."; Code[10]) { }
        field(3; Cust; Code[10]) { }
        field(4; Name; Text[30]) { }
        field(5; Checked; Text[30]) { trigger OnValidate() begin Name := Checked; end; }
        field(6; Amount; Integer) { }
        field(7; "Cust Filter"; Code[10]) { FieldClass = FlowFilter; }
    }
    keys { key(PK; Kind, "No.") { Clustered = true; } }
}

table 54701 "N11 Line"
{
    fields
    {
        field(1; "Row No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; "Row No.", "Line No.") { Clustered = true; } }
}

codeunit 54702 "N11 Trace"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;

    procedure Take() Result: Text begin Result := Entries; Entries := ''; end;
}

page 54703 "N11 Lines"
{
    PageType = ListPart;
    SourceTable = "N11 Line";
    AutoSplitKey = true;
    layout { area(Content) { repeater(Lines) { field(Note; Rec.Note) { } } } }
}

page 54704 "N11 Document"
{
    PageType = Document;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(Second));
    layout
    {
        area(Content)
        {
            group(General) { field("No."; Rec."No.") { } field(Cust; Rec.Cust) { } field(Name; Rec.Name) { } }
            part(Lines; "N11 Lines") { SubPageLink = "Row No." = field("No."); }
        }
    }
    trigger OnNewRecord(BelowxRec: Boolean) begin Rec.Cust := CopyStr(Rec.GetFilter(Cust), 1, 10); end;
}

page 54705 "N11 Document None"
{
    PageType = Document;
    SourceTable = "N11 Row";
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } } } }
    var Trace: Codeunit "N11 Trace";
    trigger OnOpenPage() begin Trace.Add('open ' + Rec.Name); end;
}

page 54706 "N11 Card"
{
    PageType = Card;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(Second));
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Checked; Rec.Checked) { } } } }
}

page 54707 "N11 Card None"
{
    PageType = Card;
    SourceTable = "N11 Row";
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } } } }
    var Trace: Codeunit "N11 Trace";
    trigger OnOpenPage() begin Trace.Add('open ' + Rec.Name); end;
}

page 54708 "N11 List None"
{
    PageType = List;
    SourceTable = "N11 Row";
    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } } } }
}

page 54709 "N11 Worksheet"
{
    PageType = Worksheet;
    SourceTable = "N11 Row";
    SourceTableView = where(Kind = const(Second));
    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } } } }
}

page 54710 "N11 Card Position"
{
    PageType = Card;
    SourceTable = "N11 Row";
    layout { area(Content) { group(General) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } } } }
    var Trace: Codeunit "N11 Trace";
    trigger OnOpenPage() begin Trace.Add('open ' + Rec.GetPosition(false)); end;
}

page 54711 "N11 Launcher"
{
    PageType = Card;
    SourceTable = "N11 Row";
    layout { area(Content) { group(General) { field(Cust; Rec.Cust) { } } } }
    actions
    {
        area(Processing)
        {
            action(DocumentLink) { RunObject = page "N11 Document"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(DocumentView) { RunObject = page "N11 Document"; RunPageMode = Create; RunPageView = where(Name = const('view')); }
            action(DocumentNoneView) { RunObject = page "N11 Document None"; RunPageMode = Create; RunPageView = where(Name = const('view')); }
            action(CardLink) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(CardLinkConst) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageLink = Cust = const('C2'); }
            action(CardViewSorted) { RunObject = page "N11 Card"; RunPageMode = Create; RunPageView = sorting(Kind, "No.") where(Name = const('view')); }
            action(CardNoneView) { RunObject = page "N11 Card None"; RunPageMode = Create; RunPageView = where(Name = const('view')); }
            action(CardNoneViewSorted) { RunObject = page "N11 Card None"; RunPageMode = Create; RunPageView = sorting(Kind, "No.") where(Name = const('view')); }
            action(CardNoneViewEdit) { RunObject = page "N11 Card None"; RunPageMode = Edit; RunPageView = where(Name = const('view')); }
            action(ListNoneLink) { RunObject = page "N11 List None"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(WorksheetLink) { RunObject = page "N11 Worksheet"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
            action(PositionLink) { RunObject = page "N11 Card Position"; RunPageMode = Create; RunPageLink = Cust = field(Cust); }
        }
    }
}
