codeunit 52100 "NB11090 Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        Mode: Text;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Dump(): Text
    var
        L: Text;
        T: Text;
    begin
        foreach L in Lines do
            T += L + ' ## ';
        exit(T);
    end;

    procedure Reset()
    begin
        Clear(Lines);
        Mode := '';
    end;

    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure GetMode(): Text
    begin
        exit(Mode);
    end;
}

codeunit 52101 "NB11090 Chain"
{
    procedure FromTrigger(var Loc: Record Location)
    var
        Log: Codeunit "NB11090 Log";
    begin
        Log.Add('chain1 rp=' + Loc.ReadXRecM());
    end;

    procedure FromValidate(var Loc: Record Location)
    var
        Log: Codeunit "NB11090 Log";
    begin
        Log.Add('chain2 rp=' + Loc.ReadXRecM());
    end;
}

tableextension 52102 "NB11090 Location Ext" extends Location
{
    fields
    {
        field(52100; "NB11090 Chain"; Integer)
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            var
                Chain: Codeunit "NB11090 Chain";
            begin
                Chain.FromValidate(Rec);
            end;
        }
        field(52101; "NB11090 Chain X"; Integer)
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            var
                Log: Codeunit "NB11090 Log";
                Chain: Codeunit "NB11090 Chain";
            begin
                Log.Add('chain3 V r=' + Show() + ' x=' + ShowX() + ' xi=' + xRec.Code + '|' + xRec.Name + '|' + Format(xRec."NB11090 Chain X") + ' ri=' + Format(Rec."NB11090 Chain X"));
                Chain.FromValidate(Rec);
            end;
        }
    }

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
        ChainStep();
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('BD');
    end;

    trigger OnDelete()
    begin
        LogTrigger('D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('AD');
        ChainStep();
    end;

    local procedure ChainStep()
    var
        Log: Codeunit "NB11090 Log";
        Chain: Codeunit "NB11090 Chain";
    begin
        case Log.GetMode() of
            'chain1':
                Chain.FromTrigger(Rec);
            'chain2':
                Validate("NB11090 Chain", 1);
            'chain3':
                Validate("NB11090 Chain X", 1);
        end;
    end;

    local procedure Show(): Text
    begin
        exit(Code + '|' + "Name" + '|' + Format("Name 2" = ''));
    end;

    local procedure ShowX(): Text
    begin
        exit(xRec.Code + '|' + xRec."Name" + '|' + Format(xRec."Name 2" = ''));
    end;

    procedure ReadXRecM(): Text
    begin
        exit(xRec.Code + '|' + xRec."Name" + '|' + Format(xRec."Name 2" = ''));
    end;

    local procedure LogTrigger(Tag: Text)
    var
        Log: Codeunit "NB11090 Log";
    begin
        Log.Add(Tag + ' r=' + Show() + ' x=' + ShowX() + ' f=' + Format(Format(xRec) = Format(Rec)) + ' rp=' + ReadXRecM());
    end;
}

page 52103 "NB11090 Card"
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
                    Rec.Code := 'XPB';
                    Rec.Name := 'ACT';
                    Rec.Insert(true);
                end;
            }
        }
    }
}

page 52104 "NB11090 Card Def"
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

page 52105 "NB11090 List"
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

page 52106 "NB11090 Card Self"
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
