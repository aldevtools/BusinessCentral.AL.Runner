page 50110 "EA WT"
{
    PageType = Worksheet;
    SourceTable = "EA Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(FillAction)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Fill();
                    Rec.FindFirst();
                end;
            }
        }
    }
}

page 50111 "EA LD"
{
    PageType = List;
    SourceTable = "EA Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
            }
        }
    }
}

page 50112 "EA WT Find"
{
    PageType = Worksheet;
    SourceTable = "EA Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(FillAction)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Fill();
                    Rec.FindFirst();
                end;
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
}

page 50113 "EA LD Find"
{
    PageType = List;
    SourceTable = "EA Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
}

page 50114 "EA WT Part Trig"
{
    PageType = Worksheet;
    SourceTable = "EA Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
            }
            part(Box; "EA Box Trig")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(FillAction)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Fill();
                    Rec.FindFirst();
                end;
            }
        }
    }
}

page 50115 "EA WT Part Plain"
{
    PageType = Worksheet;
    SourceTable = "EA Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
            }
            part(Box; "EA Box")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(FillAction)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Fill();
                    Rec.FindFirst();
                end;
            }
        }
    }
}

page 50116 "EA WT NoCtl"
{
    PageType = Worksheet;
    SourceTable = "EA Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(FillAction)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Fill();
                    Rec.FindFirst();
                end;
            }
        }
    }
}

page 50117 "EA LD PageFilter"
{
    PageType = List;
    SourceTable = "EA Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(DocType, "EA Doc"::Order);
    end;
}

page 50118 "EA Box"
{
    PageType = CardPart;
    SourceTable = "EA Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }
}

page 50119 "EA Box Trig"
{
    PageType = CardPart;
    SourceTable = "EA Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

page 50120 "EA Card"
{
    PageType = Card;
    SourceTable = "EA Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
        }
    }
}
