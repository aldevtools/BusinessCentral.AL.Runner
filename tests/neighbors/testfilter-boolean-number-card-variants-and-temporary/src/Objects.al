table 52030 "TF4 Row"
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

    procedure Seed()
    var
        Child: Record "TF4 Child";
    begin
        DeleteAll();
        Child.DeleteAll();
        AddRow(1, false, 'Alpha one');
        AddRow(2, true, 'Beta two');
        AddRow(3, false, 'Gamma');
        AddRow(4, true, 'Delta');
        Child.Id := 1; Child.RowId := 1; Child.Label := 'k1'; Child.Insert();
        Child.Id := 2; Child.RowId := 2; Child.Label := 'k2'; Child.Insert();
        Child.Id := 3; Child.RowId := 4; Child.Label := 'k4'; Child.Insert();
    end;

    procedure SeedNoFlag()
    begin
        DeleteAll();
        AddRow(1, false, 'Alpha one');
        AddRow(3, false, 'Gamma');
    end;

    local procedure AddRow(NewId: Integer; NewFlag: Boolean; NewTxt: Text[30])
    var
        Row: Record "TF4 Row";
    begin
        Row.Init();
        Row.Id := NewId;
        Row.Flag := NewFlag;
        Row.Txt := NewTxt;
        Row.Insert();
    end;
}

table 52031 "TF4 Child"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; RowId; Integer) { }
        field(3; Label; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

page 52032 "TF4 Card"
{
    PageType = Card;
    SourceTable = "TF4 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
                field(TxtCtl; Rec.Txt) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(FindFirstAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    if Rec.FindFirst() then;
                end;
            }
            action(GetOne)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Get(1);
                end;
            }
        }
    }
}

page 52033 "TF4 Kids"
{
    PageType = ListPart;
    SourceTable = "TF4 Child";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LabelCtl; Rec.Label) { }
            }
        }
    }
}

page 52034 "TF4 Part Card"
{
    PageType = Card;
    SourceTable = "TF4 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
            part(Kids; "TF4 Kids")
            {
                SubPageLink = RowId = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(FindFirstAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    if Rec.FindFirst() then;
                end;
            }
            action(GetOne)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Get(1);
                end;
            }
        }
    }
}

page 52035 "TF4 Trigger Card"
{
    PageType = Card;
    SourceTable = "TF4 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
                field(TxtCtl; Rec.Txt)
                {
                    trigger OnValidate()
                    begin
                        Rec.Txt := UpperCase(Rec.Txt);
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(GetOne)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Get(1);
                end;
            }
        }
    }
}

page 52036 "TF4 Read Only Card"
{
    PageType = Card;
    SourceTable = "TF4 Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(GetOne)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Get(1);
                end;
            }
        }
    }
}

page 52037 "TF4 Temp List"
{
    PageType = List;
    SourceTable = "TF4 Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
                field(FlagCtl; Rec.Flag) { }
            }
        }
    }
}

page 52038 "TF4 Filled Temp List"
{
    PageType = List;
    SourceTable = "TF4 Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
                field(FlagCtl; Rec.Flag) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Id := 2;
        Rec.Flag := true;
        Rec.Insert();
    end;
}
