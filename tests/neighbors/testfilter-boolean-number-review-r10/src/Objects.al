table 52270 "R10 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Txt; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    begin
        Error('OBS xrec=%1 rec=%2', xRec.Id, Rec.Id);
    end;

    procedure Seed()
    var
        I: Integer;
    begin
        DeleteAll();
        for I := 1 to 4 do begin
            Rec.Init();
            Rec.Id := I;
            Rec.Flag := (I mod 2) = 0;
            Rec.Insert();
        end;
    end;
}

table 52277 "R10 Flow Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Txt; Text[30]) { }
        field(4; Cnt; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("R10 Child" where(RowId = field(Id)));
            Editable = false;
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    begin
        Error('OBS xrec=%1 rec=%2', xRec.Id, Rec.Id);
    end;

    procedure Seed()
    var
        Child: Record "R10 Child";
        I: Integer;
        J: Integer;
    begin
        DeleteAll();
        Child.DeleteAll();
        for I := 1 to 4 do begin
            Rec.Init();
            Rec.Id := I;
            Rec.Flag := (I mod 2) = 0;
            Rec.Insert();
            if I >= 2 then
                for J := 1 to I do begin
                    Child.RowId := I;
                    Child.Seq := J;
                    Child.Insert();
                end;
        end;
    end;
}

table 52271 "R10 Child"
{
    fields
    {
        field(1; RowId; Integer) { }
        field(2; Seq; Integer) { }
    }
    keys
    {
        key(PK; RowId, Seq) { Clustered = true; }
    }
}

table 52275 "R10 Cls Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Cls; Text[30]) { CaptionClass = '3,Class'; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Seed()
    var
        I: Integer;
    begin
        DeleteAll();
        for I := 1 to 4 do begin
            Rec.Init();
            Rec.Id := I;
            Rec.Flag := (I mod 2) = 0;
            Rec.Insert();
        end;
    end;
}

page 52276 "R10 Card Cls"
{
    PageType = Card;
    SourceTable = "R10 Cls Row";
    ApplicationArea = All;
    Caption = 'R10 Card Cls';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52272 "R10 Card"
{
    PageType = Card;
    SourceTable = "R10 Row";
    ApplicationArea = All;
    Caption = 'R10 Card';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(ReadX)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Error('OBS xrec=%1 rec=%2', xRec.Id, Rec.Id);
                end;
            }
            action(ModTrig)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Txt := 'x';
                    Rec.Modify(true);
                end;
            }
            action(ModPlain)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Txt := 'M';
                    Rec.Modify();
                end;
            }
        }
    }
}

page 52274 "R10 Card Flow"
{
    PageType = Card;
    SourceTable = "R10 Flow Row";
    ApplicationArea = All;
    Caption = 'R10 Card Flow';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(CntCtl; Rec.Cnt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(ReadX)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Error('OBS xrec=%1 rec=%2', xRec.Id, Rec.Id);
                end;
            }
            action(ModTrig)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Txt := 'x';
                    Rec.Modify(true);
                end;
            }
            action(ModPlain)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Txt := 'M';
                    Rec.Modify();
                end;
            }
        }
    }
}
