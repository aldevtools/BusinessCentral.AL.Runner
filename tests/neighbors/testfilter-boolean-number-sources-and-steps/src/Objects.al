table 50840 "TFR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Shown; Boolean) { }
        field(4; Opt; Option) { OptionMembers = Quote,"Order"; }
        field(5; Size; Option) { OptionMembers = First,Second; OptionCaption = 'Alpha,Beta'; }
        field(6; Grade; Option) { OptionMembers = Low,Mid,High; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50841 "TFR Mode"
{
    SingleInstance = true;

    var
        Mode: Text;

    procedure Set(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure OnOpen(var Row: Record "TFR Row")
    begin
        if Mode = 'flag-true' then
            Row.SetRange(Flag, true);
    end;
}

page 50842 "TFR List"
{
    PageType = List;
    SourceTable = "TFR Row";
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

    actions
    {
        area(Processing)
        {
            action(FlagTrue)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }

    var
        Mode: Codeunit "TFR Mode";

    trigger OnOpenPage()
    begin
        Mode.OnOpen(Rec);
    end;
}

page 50843 "TFR Card"
{
    PageType = Card;
    SourceTable = "TFR Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
                field(FlagCtl; Rec.Flag) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(FlagTrue)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 50844 "TFR Temp List"
{
    PageType = List;
    SourceTable = "TFR Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }
}

page 50845 "TFR View List"
{
    PageType = List;
    SourceTable = "TFR Row";
    SourceTableView = where(Shown = const(true));
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }
}

page 50846 "TFR Trigger List"
{
    PageType = List;
    SourceTable = "TFR Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}
