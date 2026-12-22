codeunit 52300 "NB3 How"
{
    SingleInstance = true;

    var
        How: Code[10];

    procedure Set(NewHow: Code[10])
    begin
        How := UpperCase(NewHow);
    end;

    procedure Get(): Code[10]
    begin
        exit(How);
    end;
}

table 52300 "NB3 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnDelete()
    begin
        Act();
    end;

    trigger OnModify()
    begin
        Act();
    end;

    local procedure Act()
    var
        HowCu: Codeunit "NB3 How";
    begin
        if Rec.Id <> 1 then
            exit;
        case HowCu.Get() of
            'EXCLR':
                begin
                    Rec.SetFilter(Id, '<>3');
                end;
            'EXCLX':
                begin
                    xRec.SetFilter(Id, '<>3');
                end;
            'DESCR':
                begin
                    Rec.SetRange(Id, 1, 2);
                    Rec.Ascending(false);
                end;
            'DESCX':
                begin
                    xRec.SetRange(Id, 1, 2);
                    xRec.Ascending(false);
                end;
            'MARKR':
                begin
                    Rec.Mark(true);
                    Rec.MarkedOnly(true);
                end;
            'MARKX':
                begin
                    xRec.Mark(true);
                    xRec.MarkedOnly(true);
                end;
        end;
    end;
}

page 52300 "NB3 Bare Card"
{
    SourceTable = "NB3 Row";
    layout
    {
        area(content)
        {
            field(Id; Rec.Id)
            {
                trigger OnValidate()
                begin
                    xRec.SetRange(Amount, 0);
                    Message('v %1', Rec.GetFilters());
                    Rec.Reset();
                end;
            }
            field(Amount; Rec.Amount)
            {
                trigger OnAssistEdit()
                begin
                    Rec.SetRange(Amount, 0);
                    Message('a %1', xRec.GetFilters());
                    Rec.Reset();
                end;

                trigger OnDrillDown()
                begin
                    xRec.SetRange(Amount, 0);
                    Message('d %1', Rec.GetFilters());
                    Rec.Reset();
                end;
            }
        }
    }
    actions
    {
        area(processing)
        {
            action(Act)
            {
                trigger OnAction()
                begin
                    xRec.SetRange(Amount, 0);
                    Message('act %1', Rec.GetFilters());
                    Rec.Reset();
                end;
            }
        }
    }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        xRec.SetRange(Amount, 0);
        Message('q %1', Rec.GetFilters());
        exit(true);
    end;
}

page 52301 "NB3 Close Card"
{
    SourceTable = "NB3 Row";
    layout { area(content) { field(Id; Rec.Id) { } } }
    trigger OnClosePage()
    begin
        Rec.SetRange(Amount, 0);
        Message('c %1', xRec.GetFilters());
    end;
}

pageextension 52302 "NB3 Close Ext" extends "NB3 Close Card"
{
    actions
    {
        addlast(processing)
        {
            action(ExtAct)
            {
                trigger OnAction()
                begin
                    xRec.SetRange(Amount, 0);
                    Message('x %1', Rec.GetFilters());
                    Rec.Reset();
                end;
            }
        }
    }
}

page 52303 "NB3 Temp Card"
{
    SourceTable = "NB3 Row";
    SourceTableTemporary = true;
    layout { area(content) { field(Id; Rec.Id) { } } }
    actions
    {
        area(processing)
        {
            action(Act)
            {
                trigger OnAction()
                begin
                    xRec.SetRange(Amount, 0);
                    Message('t %1', Rec.GetFilters());
                end;
            }
        }
    }
}
