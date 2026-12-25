table 50100 "NB FAR Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Qty; Integer) { }
        field(3; "Head Code"; Code[10]) { }
    }
    keys { key(PK; "Code") { } }
}

table 50101 "NB FAR Head"
{
    fields { field(1; "Code"; Code[10]) { } }
    keys { key(PK; "Code") { } }
}

page 50100 "NB FAR Part"
{
    PageType = ListPart;
    SourceTable = "NB FAR Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(C; Rec."Code") { }
                field(Qty; Rec.Qty) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(OwnReset) { trigger OnAction() begin Rec.Reset(); end; }
            action(OwnFilter) { trigger OnAction() begin Rec.SetFilter(Qty, '1..2'); end; }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        foreach i in Numbers do begin
            Rec.Init();
            Rec."Code" := 'R' + Format(i);
            Rec.Qty := i;
            Rec."Head Code" := 'H';
            Rec.Insert();
        end;
        if Rec.FindFirst() then;
    end;

    var
        Numbers: List of [Integer];

    trigger OnInit()
    begin
        Numbers.Add(1);
        Numbers.Add(2);
        Numbers.Add(3);
    end;

    procedure DoReset()
    begin
        Rec.Reset();
    end;

    procedure DoResetUpdate()
    begin
        Rec.Reset();
        CurrPage.Update(false);
    end;

    procedure DoResetLast()
    begin
        Rec.Reset();
        if Rec.FindLast() then;
    end;

    procedure DoQty()
    begin
        Rec.SetRange(Qty, 2, 3);
    end;

    procedure Shown(): Text
    begin
        exit(Rec.GetFilter("Code") + ';' + Rec.GetFilter(Qty));
    end;
}

page 50101 "NB FAR Card Part"
{
    PageType = CardPart;
    SourceTable = "NB FAR Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(C; Rec."Code") { }
                field(Qty; Rec.Qty) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(OwnReset) { trigger OnAction() begin Rec.Reset(); end; }
            action(OwnFilter) { trigger OnAction() begin Rec.SetFilter(Qty, '1..2'); end; }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        foreach i in Numbers do begin
            Rec.Init();
            Rec."Code" := 'R' + Format(i);
            Rec.Qty := i;
            Rec."Head Code" := 'H';
            Rec.Insert();
        end;
        if Rec.FindFirst() then;
    end;

    var
        Numbers: List of [Integer];

    trigger OnInit()
    begin
        Numbers.Add(1);
        Numbers.Add(2);
        Numbers.Add(3);
    end;

    procedure DoReset()
    begin
        Rec.Reset();
    end;

    procedure DoResetUpdate()
    begin
        Rec.Reset();
        CurrPage.Update(false);
    end;

    procedure DoResetLast()
    begin
        Rec.Reset();
        if Rec.FindLast() then;
    end;

    procedure DoQty()
    begin
        Rec.SetRange(Qty, 2, 3);
    end;

    procedure Shown(): Text
    begin
        exit(Rec.GetFilter("Code") + ';' + Rec.GetFilter(Qty));
    end;
}

page 50102 "NB FAR Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Part") { }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reset) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); end; }
            action(ResetPartUpdate) { trigger OnAction() begin CurrPage.Lines.Page.DoResetUpdate(); end; }
            action(ResetHostUpdate) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); CurrPage.Update(false); end; }
            action(ResetThenError) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); Error('stop'); end; }
            action(QtyOnly) { trigger OnAction() begin CurrPage.Lines.Page.DoQty(); end; }
            action(ResetLast) { trigger OnAction() begin CurrPage.Lines.Page.DoResetLast(); end; }
            action(Qty) { trigger OnAction() begin CurrPage.Lines.Page.DoQty(); end; }
            action(Peek) { trigger OnAction() begin Message(CurrPage.Lines.Page.Shown()); end; }
        }
    }
}

page 50103 "NB FAR Src Host"
{
    PageType = Card;
    SourceTable = "NB FAR Head";

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Part") { }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reset) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); end; }
            action(ResetPartUpdate) { trigger OnAction() begin CurrPage.Lines.Page.DoResetUpdate(); end; }
            action(ResetHostUpdate) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); CurrPage.Update(false); end; }
            action(ResetThenError) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); Error('stop'); end; }
            action(QtyOnly) { trigger OnAction() begin CurrPage.Lines.Page.DoQty(); end; }
            action(ResetLast) { trigger OnAction() begin CurrPage.Lines.Page.DoResetLast(); end; }
            action(Qty) { trigger OnAction() begin CurrPage.Lines.Page.DoQty(); end; }
            action(Peek) { trigger OnAction() begin Message(CurrPage.Lines.Page.Shown()); end; }
        }
    }
}

page 50104 "NB FAR Linked Host"
{
    PageType = Card;
    SourceTable = "NB FAR Head";

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Part") { SubPageLink = "Head Code" = field("Code"); }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reset) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); end; }
            action(ResetPartUpdate) { trigger OnAction() begin CurrPage.Lines.Page.DoResetUpdate(); end; }
            action(ResetHostUpdate) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); CurrPage.Update(false); end; }
            action(ResetThenError) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); Error('stop'); end; }
            action(QtyOnly) { trigger OnAction() begin CurrPage.Lines.Page.DoQty(); end; }
            action(ResetLast) { trigger OnAction() begin CurrPage.Lines.Page.DoResetLast(); end; }
            action(Qty) { trigger OnAction() begin CurrPage.Lines.Page.DoQty(); end; }
            action(Peek) { trigger OnAction() begin Message(CurrPage.Lines.Page.Shown()); end; }
        }
    }
}

page 50105 "NB FAR Card Part Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Card Part") { }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reset) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); end; }
            action(ResetPartUpdate) { trigger OnAction() begin CurrPage.Lines.Page.DoResetUpdate(); end; }
            action(ResetHostUpdate) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); CurrPage.Update(false); end; }
            action(ResetThenError) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); Error('stop'); end; }
            action(QtyOnly) { trigger OnAction() begin CurrPage.Lines.Page.DoQty(); end; }
            action(ResetLast) { trigger OnAction() begin CurrPage.Lines.Page.DoResetLast(); end; }
            action(Qty) { trigger OnAction() begin CurrPage.Lines.Page.DoQty(); end; }
            action(Peek) { trigger OnAction() begin Message(CurrPage.Lines.Page.Shown()); end; }
        }
    }
}

page 50106 "NB FAR Document Host"
{
    PageType = Document;
    SourceTable = "NB FAR Head";

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Part") { }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reset) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); end; }
            action(ResetPartUpdate) { trigger OnAction() begin CurrPage.Lines.Page.DoResetUpdate(); end; }
            action(ResetHostUpdate) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); CurrPage.Update(false); end; }
            action(ResetThenError) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); Error('stop'); end; }
            action(QtyOnly) { trigger OnAction() begin CurrPage.Lines.Page.DoQty(); end; }
            action(ResetLast) { trigger OnAction() begin CurrPage.Lines.Page.DoResetLast(); end; }
            action(Qty) { trigger OnAction() begin CurrPage.Lines.Page.DoQty(); end; }
            action(Peek) { trigger OnAction() begin Message(CurrPage.Lines.Page.Shown()); end; }
        }
    }
}
