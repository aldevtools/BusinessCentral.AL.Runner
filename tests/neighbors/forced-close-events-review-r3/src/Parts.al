page 93102 "GQ Lines P"
{
    PageType = ListPart;
    SourceTable = "GQ Line";

    layout { area(Content) { repeater(R) { field(LineNo; Rec.LineNo) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Trace.Add('P.query ' + Format(CloseAction) + ' ' + Format(Rec.HeadId));
        Trace.PartAct('pq', Rec.HeadId);
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Trace.Add('P.close ' + Format(Rec.HeadId));
        Trace.PartAct('pc', Rec.HeadId);
    end;

    var
        Trace: Codeunit "GQ Trace";
}

page 93103 "GQ Lines XQ"
{
    PageType = ListPart;
    SourceTable = "GQ Line";

    layout { area(Content) { repeater(R) { field(LineNo; Rec.LineNo) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Trace.Add('P.query ' + Format(Rec.HeadId));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Trace.Add('P.close ' + Format(Rec.HeadId));
    end;

    var
        Trace: Codeunit "GQ Trace";
}

page 93104 "GQ Lines XC"
{
    PageType = ListPart;
    SourceTable = "GQ Line";

    layout { area(Content) { repeater(R) { field(LineNo; Rec.LineNo) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Trace.Add('P.query ' + Format(Rec.HeadId));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Trace.Add('P.close ' + Format(Rec.HeadId));
    end;

    var
        Trace: Codeunit "GQ Trace";
}

page 93105 "GQ Lines XB"
{
    PageType = ListPart;
    SourceTable = "GQ Line";

    layout { area(Content) { repeater(R) { field(LineNo; Rec.LineNo) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Trace.Add('P.query ' + Format(Rec.HeadId));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Trace.Add('P.close ' + Format(Rec.HeadId));
    end;

    var
        Trace: Codeunit "GQ Trace";
}

pageextension 93103 "GQ Lines XQ Ext" extends "GQ Lines XQ"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        TraceX.Add('X.query ' + Format(Rec.HeadId));
        exit(true);
    end;

    var
        TraceX: Codeunit "GQ Trace";
}

pageextension 93104 "GQ Lines XC Ext" extends "GQ Lines XC"
{
    trigger OnClosePage()
    begin
        TraceX.Add('X.close ' + Format(Rec.HeadId));
    end;

    var
        TraceX: Codeunit "GQ Trace";
}

pageextension 93105 "GQ Lines XB Ext" extends "GQ Lines XB"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        TraceX.Add('X.query ' + Format(Rec.HeadId));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        TraceX.Add('X.close ' + Format(Rec.HeadId));
    end;

    var
        TraceX: Codeunit "GQ Trace";
}

page 93114 "GQ Card P"
{
    PageType = Card;
    SourceTable = "GQ Head";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(P; "GQ Lines P") { ApplicationArea = All; SubPageLink = HeadId = field(Id); }
        }
    }
    actions { area(Processing) { action(Delete) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(true); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Trace.Add('T.query ' + Format(CloseAction) + ' ' + Trace.State(Rec));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Trace.Add('T.close ' + Trace.State(Rec));
        Trace.Act('tc', Rec);
    end;

    var
        Trace: Codeunit "GQ Trace";
}

page 93115 "GQ Doc P"
{
    PageType = Document;
    SourceTable = "GQ Head";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(P; "GQ Lines P") { ApplicationArea = All; SubPageLink = HeadId = field(Id); }
        }
    }
    actions { area(Processing) { action(Delete) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(true); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Trace.Add('T.query ' + Format(CloseAction) + ' ' + Trace.State(Rec));
        exit(true);
    end;

    trigger OnClosePage() begin Trace.Add('T.close ' + Trace.State(Rec)); end;

    var
        Trace: Codeunit "GQ Trace";
}

page 93116 "GQ Card XQ"
{
    PageType = Card;
    SourceTable = "GQ Head";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(P; "GQ Lines XQ") { ApplicationArea = All; SubPageLink = HeadId = field(Id); }
        }
    }
    actions { area(Processing) { action(Delete) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(true); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Trace.Add('T.query ' + Format(CloseAction) + ' ' + Trace.State(Rec));
        exit(true);
    end;

    trigger OnClosePage() begin Trace.Add('T.close ' + Trace.State(Rec)); end;

    var
        Trace: Codeunit "GQ Trace";
}

page 93117 "GQ Card XC"
{
    PageType = Card;
    SourceTable = "GQ Head";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(P; "GQ Lines XC") { ApplicationArea = All; SubPageLink = HeadId = field(Id); }
        }
    }
    actions { area(Processing) { action(Delete) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(true); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Trace.Add('T.query ' + Format(CloseAction) + ' ' + Trace.State(Rec));
        exit(true);
    end;

    trigger OnClosePage() begin Trace.Add('T.close ' + Trace.State(Rec)); end;

    var
        Trace: Codeunit "GQ Trace";
}

page 93118 "GQ Card XB"
{
    PageType = Card;
    SourceTable = "GQ Head";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(P; "GQ Lines XB") { ApplicationArea = All; SubPageLink = HeadId = field(Id); }
        }
    }
    actions { area(Processing) { action(Delete) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(true); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Trace.Add('T.query ' + Format(CloseAction) + ' ' + Trace.State(Rec));
        exit(true);
    end;

    trigger OnClosePage() begin Trace.Add('T.close ' + Trace.State(Rec)); end;

    var
        Trace: Codeunit "GQ Trace";
}

page 93119 "GQ Doc XB"
{
    PageType = Document;
    SourceTable = "GQ Head";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(P; "GQ Lines XB") { ApplicationArea = All; SubPageLink = HeadId = field(Id); }
        }
    }
    actions { area(Processing) { action(Delete) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(true); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Trace.Add('T.query ' + Format(CloseAction) + ' ' + Trace.State(Rec));
        exit(true);
    end;

    trigger OnClosePage() begin Trace.Add('T.close ' + Trace.State(Rec)); end;

    var
        Trace: Codeunit "GQ Trace";
}
