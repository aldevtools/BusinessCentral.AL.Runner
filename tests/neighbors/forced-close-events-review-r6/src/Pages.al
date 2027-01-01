// T temporary source, D database source. B own close triggers, N none. S: the manual subscriber targets the page.
// L/C: a ListPart / CardPart without close code. V0: no SourceTableView.
page 93400 "GC TB"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    SourceTableTemporary = true;
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions { area(Processing) { action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; } } }
    trigger OnOpenPage() begin T.Fill(Rec); T.MarkOnOpen(Rec); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93401 "GC TN"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    SourceTableTemporary = true;
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions { area(Processing) { action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; } } }
    trigger OnOpenPage() begin T.Fill(Rec); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93402 "GC DB"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; }
            action(DelR) { RunObject = codeunit "GC Run"; }
        }
    }
    trigger OnOpenPage() begin T.MarkOnOpen(Rec); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93403 "GC DN"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; }
            action(DelR) { RunObject = codeunit "GC Run"; }
        }
    }
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93404 "GC TBS"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    SourceTableTemporary = true;
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions { area(Processing) { action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; } } }
    trigger OnOpenPage() begin T.Fill(Rec); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93405 "GC TNS"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    SourceTableTemporary = true;
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions { area(Processing) { action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; } } }
    trigger OnOpenPage() begin T.Fill(Rec); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93406 "GC DBS"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; }
            action(DelR) { RunObject = codeunit "GC Run"; }
        }
    }
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93407 "GC DNS"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; }
            action(DelR) { RunObject = codeunit "GC Run"; }
        }
    }
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93408 "GC TL"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    SourceTableTemporary = true;
    SourceTableView = where(Num = const(7));
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "GC List Part") { SubPageLink = Id = field(Id); }
        }
    }
    actions { area(Processing) { action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; } } }
    trigger OnOpenPage() begin T.Fill(Rec); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93409 "GC TC"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    SourceTableTemporary = true;
    SourceTableView = where(Num = const(7));
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "GC Card Part") { SubPageLink = Id = field(Id); }
        }
    }
    actions { area(Processing) { action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; } } }
    trigger OnOpenPage() begin T.Fill(Rec); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93410 "GC DL"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    SourceTableView = where(Num = const(7));
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "GC List Part") { SubPageLink = Id = field(Id); }
        }
    }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; }
            action(DelR) { RunObject = codeunit "GC Run"; }
        }
    }
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93411 "GC DC"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    SourceTableView = where(Num = const(7));
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
            part(Lines; "GC Card Part") { SubPageLink = Id = field(Id); }
        }
    }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; }
            action(DelR) { RunObject = codeunit "GC Run"; }
        }
    }
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93412 "GC TV0"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions { area(Processing) { action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; } } }
    trigger OnOpenPage() begin T.Fill(Rec); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93413 "GC DV0"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GC Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Ops.Apply(Rec); end; }
            action(DelR) { RunObject = codeunit "GC Run"; }
        }
    }
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
}

page 93414 "GC List Part"
{
    PageType = ListPart;
    ApplicationArea = All;
    SourceTable = "GC Line";
    layout { area(Content) { repeater(R) { field(NoCtl; Rec.No) { } } } }
}

page 93415 "GC Card Part"
{
    PageType = CardPart;
    ApplicationArea = All;
    SourceTable = "GC Line";
    layout { area(Content) { field(NoCtl; Rec.No) { } } }
}
