table 50100 "NB FAR Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Qty; Integer) { }
        field(3; "Head Code"; Code[10]) { }
        field(4; Note; Blob) { }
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

page 50110 "NB FAR Find Part"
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

    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;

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

page 50111 "NB FAR Find Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Find Part") { }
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

page 50112 "NB FAR Next Part"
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

    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;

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

page 50113 "NB FAR Next Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Next Part") { }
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

page 50114 "NB FAR Agr Part"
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

    trigger OnAfterGetRecord() begin end;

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

page 50115 "NB FAR Agr Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Agr Part") { }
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

page 50116 "NB FAR Agcr Part"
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

    trigger OnAfterGetCurrRecord() begin end;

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

page 50117 "NB FAR Agcr Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Agcr Part") { }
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

page 50118 "NB FAR Two Part"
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

page 50119 "NB FAR Two Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Part") { }
            part(Other; "NB FAR Part") { }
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

page 50120 "NB FAR Hidden Part"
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

page 50121 "NB FAR Hidden Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Part") { }
            part(Other; "NB FAR Part") { Visible = ShowOther; }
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

    var
        ShowOther: Boolean;
}

page 50122 "NB FAR SubView Part"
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

page 50123 "NB FAR SubView Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Part") { SubPageView = where(Qty = filter(1 .. 3)); }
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

page 50124 "NB FAR SrcView Part"
{
    PageType = ListPart;
    SourceTable = "NB FAR Row";
    SourceTableTemporary = true;
    SourceTableView = where(Qty = filter(1 .. 3));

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

page 50125 "NB FAR SrcView Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR SrcView Part") { }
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

page 50126 "NB FAR Sorted Part"
{
    PageType = ListPart;
    SourceTable = "NB FAR Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("Code") order(descending);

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

page 50127 "NB FAR Sorted Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Sorted Part") { }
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

page 50128 "NB FAR Sub Part"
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

page 50129 "NB FAR Sub Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Sub Part") { }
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

page 50130 "NB FAR Save Part"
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

    procedure DoResetSave()
    begin
        Rec.Reset();
        CurrPage.SaveRecord();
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

page 50131 "NB FAR Save Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Save Part") { }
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
            action(ResetSave) { trigger OnAction() begin CurrPage.Lines.Page.DoResetSave(); end; }
            action(Peek) { trigger OnAction() begin Message(CurrPage.Lines.Page.Shown()); end; }
        }
    }
}

page 50132 "NB FAR Key Part"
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

    procedure DoResetDesc()
    begin
        Rec.Reset();
        Rec.Ascending(false);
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

page 50133 "NB FAR Key Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Key Part") { }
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
            action(ResetDesc) { trigger OnAction() begin CurrPage.Lines.Page.DoResetDesc(); end; }
            action(Peek) { trigger OnAction() begin Message(CurrPage.Lines.Page.Shown()); end; }
        }
    }
}

page 50134 "NB FAR Retype Part"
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
            action(OwnCode) { trigger OnAction() begin DoOwnCode(); end; }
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

    procedure DoOwnCode()
    begin
        Rec.SetFilter("Code", 'R3');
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

page 50135 "NB FAR Retype Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Retype Part") { }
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
            action(ResetAsk) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); Message('retype'); end; }
            action(Nothing) { trigger OnAction() begin end; }
            action(Own) { trigger OnAction() begin CurrPage.Lines.Page.DoOwnCode(); end; }
            action(Peek) { trigger OnAction() begin Message(CurrPage.Lines.Page.Shown()); end; }
        }
    }
}

codeunit 50101 "NB FAR Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"NB FAR Sub Part", OnAfterGetCurrRecordEvent, '', false, false)]
    local procedure OnRow(var Rec: Record "NB FAR Row")
    begin
    end;
}

page 50136 "NB FAR ByKey Part"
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
        Rec.SetCurrentKey(Qty);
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

page 50137 "NB FAR ByKey Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR ByKey Part") { }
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

page 50138 "NB FAR Marked Part"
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
        if Rec.FindSet() then
            repeat
                Rec.Mark(true);
            until Rec.Next() = 0;
        Rec.MarkedOnly(true);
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

page 50139 "NB FAR Marked Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Marked Part") { }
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

page 50140 "NB FAR Grouped Part"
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
        Rec.FilterGroup(2);
        Rec.SetRange(Qty, 1, 3);
        Rec.FilterGroup(0);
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

page 50141 "NB FAR Grouped Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Grouped Part") { }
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

page 50142 "NB FAR Stored Part"
{
    PageType = ListPart;
    SourceTable = "NB FAR Row";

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
        Out: OutStream;
    begin
        Rec.DeleteAll();
        foreach i in Numbers do begin
            Rec.Init();
            Rec."Code" := 'R' + Format(i);
            Rec.Qty := i;
            Rec."Head Code" := 'H';
            Clear(Rec.Note);
            Rec.Note.CreateOutStream(Out);
            Out.WriteText('note');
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

    // what the table holds after a stream write on Rec with no Modify
    procedure NoteAfterWrite(): Text
    var
        Row: Record "NB FAR Row";
        Out: OutStream;
        InS: InStream;
        T: Text;
    begin
        Rec.Note.CreateOutStream(Out);
        Out.WriteText('over');
        Row.Get(Rec."Code");
        Row.CalcFields(Note);
        Row.Note.CreateInStream(InS);
        InS.ReadText(T);
        exit(T);
    end;

    procedure DoNothing()
    begin
    end;

    procedure DoRenameFreed()
    begin
        Rec.Reset();
        if Rec.Get('R3') then
            Rec.Delete();
        if Rec.Get('R2') then
            Rec.Rename('R3');
    end;

    procedure Shown(): Text
    begin
        exit(Rec.GetFilter("Code") + ';' + Rec.GetFilter(Qty));
    end;
}

page 50143 "NB FAR Stored Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Stored Part") { }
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
            action(DoNothing) { trigger OnAction() begin CurrPage.Lines.Page.DoNothing(); end; }
            action(DoRenameFreed) { trigger OnAction() begin CurrPage.Lines.Page.DoRenameFreed(); end; }
            action(PeekNote) { trigger OnAction() begin Message(CurrPage.Lines.Page.NoteAfterWrite()); end; }
            action(Peek) { trigger OnAction() begin Message(CurrPage.Lines.Page.Shown()); end; }
        }
    }
}

page 50144 "NB FAR Ext Part"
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

page 50145 "NB FAR Ext Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Ext Part") { }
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

pageextension 50146 "NB FAR Ext Part Ext" extends "NB FAR Ext Part"
{
    trigger OnAfterGetRecord()
    begin
    end;
}

page 50147 "NB FAR FieldDesc Part"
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
        Rec.SetAscending("Code", false);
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

page 50148 "NB FAR FieldDesc Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR FieldDesc Part") { }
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

page 50149 "NB FAR MarkedRow Part"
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
        Rec.Mark(true);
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

page 50150 "NB FAR MarkedRow Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR MarkedRow Part") { }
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

page 50151 "NB FAR Methods Part"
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

    procedure DoSetView()
    begin
        Rec.SetView('WHERE(Code=CONST(R3))');
    end;

    procedure DoSetRecFilter()
    begin
        Rec.Reset();
        if Rec.Get('R3') then
            Rec.SetRecFilter();
    end;

    procedure DoCopyFilters()
    var
        Other: Record "NB FAR Row";
    begin
        Other.SetRange("Code", 'R3');
        Rec.CopyFilters(Other);
    end;

    procedure DoSetFilter()
    begin
        Rec.SetFilter("Code", 'R3|R1');
    end;

    procedure DoRefill()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Code" := 'R9';
        Rec.Insert();
    end;

    procedure DoDeleteFirst()
    begin
        Rec.Reset();
        if Rec.Get('R1') then
            Rec.Delete();
    end;

    procedure DoDeleteSecond()
    begin
        Rec.Reset();
        if Rec.Get('R2') then
            Rec.Delete();
    end;

    procedure DoRenameSecond()
    begin
        Rec.Reset();
        if Rec.Get('R2') then
            Rec.Rename('R25');
    end;

    procedure DoGetOnly()
    begin
        if Rec.Get('R3') then;
    end;

    procedure DoGetFirst()
    begin
        if Rec.Get('R1') then;
    end;

    procedure DoRenameOnly()
    begin
        Rec.Reset();
        if Rec.Get('R2') then
            Rec.Rename('R9');
    end;

    procedure DoRenameDelete()
    begin
        Rec.Reset();
        if Rec.Get('R2') then
            Rec.Rename('R25');
        if Rec.Get('R3') then
            Rec.Delete();
    end;

    procedure DoDeleteInsert()
    begin
        Rec.Reset();
        if Rec.Get('R2') then
            Rec.Delete();
        Rec.Init();
        Rec."Code" := 'R9';
        Rec.Insert();
    end;

    // through a second variable, so `Rec` keeps its own place
    procedure DoInsertSecond()
    var
        Row: Record "NB FAR Row" temporary;
    begin
        Rec.Reset();
        Row.Copy(Rec, true);
        Row.Init();
        Row."Code" := 'R2';
        Row.Insert();
    end;

    procedure DoDeleteSecondAside()
    var
        Row: Record "NB FAR Row" temporary;
    begin
        Rec.Reset();
        Row.Copy(Rec, true);
        if Row.Get('R2') then
            Row.Delete();
    end;

    procedure DoDeleteTwo()
    begin
        Rec.Reset();
        if Rec.Get('R2') then
            Rec.Delete();
        if Rec.Get('R3') then
            Rec.Delete();
    end;

    procedure DoRenameFreed()
    begin
        Rec.Reset();
        if Rec.Get('R3') then
            Rec.Delete();
        if Rec.Get('R2') then
            Rec.Rename('R3');
    end;

    procedure DoFail()
    begin
        Error('no');
    end;

    procedure DoResetOnly()
    begin
        Rec.Reset();
    end;

    procedure DoAssign()
    begin
        Rec.Reset();
        Rec.Qty := 9;
    end;

    procedure DoQtyOut()
    begin
        Rec.Reset();
        if Rec.Get('R2') then begin
            Rec.Qty := 9;
            Rec.Modify();
        end;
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

page 50152 "NB FAR Methods Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FAR Methods Part") { }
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
            action(DoSetView) { trigger OnAction() begin CurrPage.Lines.Page.DoSetView(); end; }
            action(DoSetRecFilter) { trigger OnAction() begin CurrPage.Lines.Page.DoSetRecFilter(); end; }
            action(DoCopyFilters) { trigger OnAction() begin CurrPage.Lines.Page.DoCopyFilters(); end; }
            action(DoSetFilter) { trigger OnAction() begin CurrPage.Lines.Page.DoSetFilter(); end; }
            action(DoRefill) { trigger OnAction() begin CurrPage.Lines.Page.DoRefill(); end; }
            action(DoDeleteFirst) { trigger OnAction() begin CurrPage.Lines.Page.DoDeleteFirst(); end; }
            action(DoQtyOut) { trigger OnAction() begin CurrPage.Lines.Page.DoQtyOut(); end; }
            action(DoDeleteSecond) { trigger OnAction() begin CurrPage.Lines.Page.DoDeleteSecond(); end; }
            action(DoRenameSecond) { trigger OnAction() begin CurrPage.Lines.Page.DoRenameSecond(); end; }
            action(DoGetOnly) { trigger OnAction() begin CurrPage.Lines.Page.DoGetOnly(); end; }
            action(DoAssign) { trigger OnAction() begin CurrPage.Lines.Page.DoAssign(); end; }
            action(DoGetFirst) { trigger OnAction() begin CurrPage.Lines.Page.DoGetFirst(); end; }
            action(DoRenameOnly) { trigger OnAction() begin CurrPage.Lines.Page.DoRenameOnly(); end; }
            action(DoRenameDelete) { trigger OnAction() begin CurrPage.Lines.Page.DoRenameDelete(); end; }
            action(DoDeleteInsert) { trigger OnAction() begin CurrPage.Lines.Page.DoDeleteInsert(); end; }
            action(DoInsertSecond) { trigger OnAction() begin CurrPage.Lines.Page.DoInsertSecond(); end; }
            action(DoDeleteSecondAside) { trigger OnAction() begin CurrPage.Lines.Page.DoDeleteSecondAside(); end; }
            action(DoDeleteTwo) { trigger OnAction() begin CurrPage.Lines.Page.DoDeleteTwo(); end; }
            action(DoRenameFreed) { trigger OnAction() begin CurrPage.Lines.Page.DoRenameFreed(); end; }
            action(DoFail) { trigger OnAction() begin CurrPage.Lines.Page.DoFail(); end; }
            action(DoResetOnly) { trigger OnAction() begin CurrPage.Lines.Page.DoResetOnly(); end; }
            action(Peek) { trigger OnAction() begin Message(CurrPage.Lines.Page.Shown()); end; }
        }
    }
}

pageextension 50153 "NB FAR Methods Host Ext" extends "NB FAR Methods Host"
{
    actions
    {
        addlast(Processing)
        {
            action(ExtReset) { trigger OnAction() begin CurrPage.Lines.Page.DoReset(); end; }
        }
    }
}

table 50103 "NB FAR Other"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
    }
    keys { key(PK; "Entry No.") { } }
}
