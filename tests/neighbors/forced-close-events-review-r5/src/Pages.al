// Names: N no close code, B own close triggers, X only the close triggers of an extension, S own triggers and subscribers,
// U own triggers and a subscriber the runner has no code for, D a Document with own triggers; a T at the end: temporary source.
page 93300 "GT N"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(OutA) { trigger OnAction() begin Rec.Num := 8; Rec.Modify(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
            action(OutR) { RunObject = codeunit "GT Leave"; }
        }
    }
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

page 93301 "GT B"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(OutA) { trigger OnAction() begin Rec.Num := 8; Rec.Modify(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
            action(OutR) { RunObject = codeunit "GT Leave"; }
        }
    }
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

page 93302 "GT X"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(OutA) { trigger OnAction() begin Rec.Num := 8; Rec.Modify(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
            action(OutR) { RunObject = codeunit "GT Leave"; }
        }
    }
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

pageextension 93300 "GT X Ext" extends "GT X"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin TX.Add('X.query ' + Format(CloseAction) + ' ' + TX.State(Rec)); exit(true); end;
    trigger OnClosePage() begin TX.Add('X.close ' + TX.State(Rec)); end;

    var
        TX: Codeunit "GT Trace";
}

page 93303 "GT S"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(OutA) { trigger OnAction() begin Rec.Num := 8; Rec.Modify(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
            action(OutR) { RunObject = codeunit "GT Leave"; }
        }
    }
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

page 93304 "GT U"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(OutA) { trigger OnAction() begin Rec.Num := 8; Rec.Modify(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
            action(OutR) { RunObject = codeunit "GT Leave"; }
        }
    }
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

page 93305 "GT D"
{
    PageType = Document;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(OutA) { trigger OnAction() begin Rec.Num := 8; Rec.Modify(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
            action(OutR) { RunObject = codeunit "GT Leave"; }
        }
    }
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

page 93310 "GT NT"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableTemporary = true;
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(OutA) { trigger OnAction() begin Rec.Num := 8; Rec.Modify(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
            action(OutR) { RunObject = codeunit "GT Leave"; }
        }
    }
    trigger OnOpenPage() begin T.Fill(Rec); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

page 93311 "GT BT"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableTemporary = true;
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(OutA) { trigger OnAction() begin Rec.Num := 8; Rec.Modify(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
            action(OutR) { RunObject = codeunit "GT Leave"; }
        }
    }
    trigger OnOpenPage() begin T.Fill(Rec); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

page 93312 "GT XT"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableTemporary = true;
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(OutA) { trigger OnAction() begin Rec.Num := 8; Rec.Modify(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
            action(OutR) { RunObject = codeunit "GT Leave"; }
        }
    }
    trigger OnOpenPage() begin T.Fill(Rec); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

pageextension 93301 "GT XT Ext" extends "GT XT"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin TX.Add('X.query ' + Format(CloseAction) + ' ' + TX.State(Rec)); exit(true); end;
    trigger OnClosePage() begin TX.Add('X.close ' + TX.State(Rec)); end;

    var
        TX: Codeunit "GT Trace";
}

page 93313 "GT ST"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableTemporary = true;
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(OutA) { trigger OnAction() begin Rec.Num := 8; Rec.Modify(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
            action(OutR) { RunObject = codeunit "GT Leave"; }
        }
    }
    trigger OnOpenPage() begin T.Fill(Rec); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

page 93315 "GT DT"
{
    PageType = Document;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableTemporary = true;
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(OutA) { trigger OnAction() begin Rec.Num := 8; Rec.Modify(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
            action(OutR) { RunObject = codeunit "GT Leave"; }
        }
    }
    trigger OnOpenPage() begin T.Fill(Rec); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;
    procedure Now(): Text begin exit(T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}
