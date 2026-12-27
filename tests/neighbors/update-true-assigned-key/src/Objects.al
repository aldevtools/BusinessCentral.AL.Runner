table 78700 "UTK Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 78701 "UTK Cfg"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Op; Integer) { }
        field(3; RecAfter; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 78702 "UTK Trigger Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    begin
        Name := 'M';
    end;
}

table 78703 "UTK Sub Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 78704 "UTK Ext Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

tableextension 78700 "UTK Ext Row Ext" extends "UTK Ext Row"
{
    fields
    {
        field(78700; Extra; Integer) { }
    }
}

codeunit 78701 "UTK Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"UTK Sub Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "UTK Sub Row"; var xRec: Record "UTK Sub Row"; RunTrigger: Boolean)
    begin
        Rec.Name := 'S';
    end;
}

page 78700 "UTK List"
{
    PageType = List;
    SourceTable = "UTK Row";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Id; Rec.Id) { }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Go)
            {
                trigger OnAction()
                var
                    Cfg: Record "UTK Cfg";
                    Other: Record "UTK Row";
                begin
                    Cfg.Get(1);
                    case Cfg.Op of
                        1:
                            Rec.Id := 3;
                        2:
                            Rec.Id := 99;
                        3:
                            Rec.Id := 0;
                        4:
                            begin
                                Rec.Id := 3;
                                Rec.Name := 'X';
                            end;
                        5:
                            Rec.Name := 'X';
                        6:
                            Rec.Rename(99);
                        7:
                            begin
                                Rec.Name := 'X';
                                Rec.Modify();
                                Rec.Id := 3;
                            end;
                        8:
                            begin
                                Other.Get(1);
                                Other.Name := 'Y';
                                Other.Modify();
                                Rec.Id := 3;
                            end;
                        9:
                            begin
                                Rec.Id := 3;
                                CurrPage.SaveRecord();
                            end;
                        10:
                            Rec.Get(3);
                    end;
                    if Cfg.Op <> 9 then
                        CurrPage.Update(true);
                    Cfg.RecAfter := Rec.Id;
                    Cfg.Modify();
                end;
            }
        }
    }
}

page 78701 "UTK Navigate"
{
    PageType = NavigatePage;
    SourceTable = "UTK Row";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Id; Rec.Id) { }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Go)
            {
                InFooterBar = true;
                trigger OnAction()
                begin
                    Rec.Id := 3;
                    CurrPage.Update(true);
                end;
            }
        }
    }
}

page 78702 "UTK Card"
{
    PageType = Card;
    SourceTable = "UTK Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
            field(Name; Rec.Name) { }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Go)
            {
                trigger OnAction()
                begin
                    Rec.Id := 3;
                    CurrPage.Update(true);
                end;
            }
        }
    }
}

page 78703 "UTK Trigger List"
{
    PageType = List;
    SourceTable = "UTK Trigger Row";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Id; Rec.Id) { }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Go)
            {
                trigger OnAction()
                begin
                    Rec.Id := 3;
                    CurrPage.Update(true);
                end;
            }
        }
    }
}

page 78704 "UTK Sub List"
{
    PageType = List;
    SourceTable = "UTK Sub Row";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Id; Rec.Id) { }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Go)
            {
                trigger OnAction()
                begin
                    Rec.Id := 3;
                    CurrPage.Update(true);
                end;
            }
        }
    }
}

page 78705 "UTK Ext Table List"
{
    PageType = List;
    SourceTable = "UTK Ext Row";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Id; Rec.Id) { }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Go)
            {
                trigger OnAction()
                begin
                    Rec.Id := 3;
                    CurrPage.Update(true);
                end;
            }
        }
    }
}

page 78706 "UTK OnModify List"
{
    PageType = List;
    SourceTable = "UTK Row";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Id; Rec.Id) { }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Go)
            {
                trigger OnAction()
                begin
                    Rec.Id := 3;
                    CurrPage.Update(true);
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        exit(true);
    end;
}

page 78707 "UTK Temp List"
{
    PageType = List;
    SourceTable = "UTK Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Id; Rec.Id) { }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Go)
            {
                trigger OnAction()
                begin
                    Rec.Id := 3;
                    CurrPage.Update(true);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        I: Integer;
    begin
        for I := 1 to 3 do begin
            Rec.Id := I;
            Rec.Name := 'N' + Format(I);
            Rec.Insert();
        end;
        Rec.FindFirst();
    end;
}

page 78708 "UTK Part"
{
    PageType = ListPart;
    SourceTable = "UTK Row";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Id; Rec.Id) { }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Go)
            {
                trigger OnAction()
                begin
                    Rec.Id := 3;
                    CurrPage.Update(true);
                end;
            }
        }
    }
}

page 78709 "UTK Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "UTK Part") { }
        }
    }
}
