codeunit 52000 "NB4B Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        ReadMode: Text;

    procedure Reset()
    begin
        Clear(Lines);
        ReadMode := '';
    end;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Count(): Integer
    begin
        exit(Lines.Count());
    end;

    procedure Line(Index: Integer): Text
    begin
        exit(Lines.Get(Index));
    end;

    procedure SetMode(Mode: Text)
    begin
        ReadMode := Mode;
    end;

    procedure Mode(): Text
    begin
        exit(ReadMode);
    end;
}

tableextension 52001 "NB4B Location Ext" extends Location
{
    trigger OnBeforeInsert()
    begin
        LogTrigger('BI');
    end;

    trigger OnInsert()
    begin
        LogTrigger('I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('AI');
    end;

    trigger OnModify()
    begin
        LogTrigger('M');
    end;

    trigger OnRename()
    begin
        LogTrigger('R');
    end;

    trigger OnDelete()
    begin
        LogTrigger('D');
    end;

    local procedure ShowX(): Text
    begin
        exit(xRec.Code + '|' + xRec.Name);
    end;

    local procedure LogTrigger(Tag: Text)
    var
        Log: Codeunit "NB4B Log";
        Extra: Text;
    begin
        case Log.Mode() of
            'count':
                Extra := ' n=' + Format(xRec.Count());
            'write':
                begin
                    xRec.Name := 'W';
                    Extra := ' w';
                end;
            'copy':
                begin
                    Extra := ' c=' + Format(xRec.Code);
                    Rec := xRec;
                end;
        end;
        Log.Add(Tag + ' r=' + Rec.Code + '|' + Rec.Name + ' x=' + ShowX() + ' f=' + Format(Format(xRec) = Format(Rec)) + Extra);
    end;
}

page 52002 "NB4B Card"
{
    PageType = Card;
    SourceTable = Location;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 52003 "NB4B Card Def"
{
    PageType = Card;
    SourceTable = Location;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Name := 'DEF';
    end;
}

page 52004 "NB4B Card Trig"
{
    PageType = Card;
    SourceTable = Location;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Rec.Name := 'TRIG';
        exit(true);
    end;
}

page 52005 "NB4B List"
{
    PageType = List;
    SourceTable = Location;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 52006 "NB4B Card Delayed"
{
    PageType = Card;
    SourceTable = Location;
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Noop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 52007 "NB4B Card Act"
{
    PageType = Card;
    SourceTable = Location;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Noop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 52008 "NB4B Card OnNew Key"
{
    PageType = Card;
    SourceTable = Location;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Noop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Code := 'NB4B1';
    end;
}

page 52009 "NB4B Card Del OnNew Key"
{
    PageType = Card;
    SourceTable = Location;
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Noop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Code := 'NB4B1';
    end;
}

page 52010 "NB4B Card Code"
{
    PageType = Card;
    SourceTable = Location;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DeleteTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Delete(true);
                end;
            }
            action(InsertWithCode)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Init();
                    Rec.Code := 'NB4B2';
                    Rec.Name := 'ACT';
                    Rec.Insert(true);
                end;
            }
            action(ModifyTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Name := 'MOD';
                    Rec.Modify(true);
                end;
            }
            action(RenameTo)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Rename('NB4B2');
                end;
            }
        }
    }
}

page 52011 "NB4B List Code"
{
    PageType = List;
    SourceTable = Location;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DeleteTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Delete(true);
                end;
            }
        }
    }
}

page 52012 "NB4B Card Self"
{
    PageType = Card;
    SourceTable = Location;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Rec.Name := 'SELF';
        Rec.Insert(true);
        exit(false);
    end;
}
