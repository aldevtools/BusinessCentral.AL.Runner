table 50860 "TF2 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Shown; Boolean) { }
        field(4; Opt; Option) { OptionMembers = Quote,"Order"; }
        field(5; OptC; Option) { OptionMembers = First,Second; OptionCaption = 'Alpha,Beta'; }
        field(6; OptML; Option) { OptionMembers = First,Second; OptionCaptionML = ENU = 'Alpha,Beta', DAN = 'Alfa,Beta'; }
        field(7; Kind; Enum "TF2 Kind") { }
        field(8; Tag; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Seed()
    begin
        DeleteAll();
        AddRow(1, false, false, Opt::Quote, 'A1');
        AddRow(2, true, false, Opt::"Order", 'B2');
        AddRow(3, false, true, Opt::"Order", 'C3');
        AddRow(4, true, true, Opt::Quote, 'D4');
    end;

    local procedure AddRow(NewId: Integer; NewFlag: Boolean; NewShown: Boolean; NewOpt: Option; NewTag: Code[10])
    var
        Row: Record "TF2 Row";
    begin
        Row.Init();
        Row.Id := NewId;
        Row.Flag := NewFlag;
        Row.Shown := NewShown;
        Row.Opt := NewOpt;
        Row.OptC := NewOpt;
        Row.OptML := NewOpt;
        Row.Tag := NewTag;
        Row.Insert();
    end;
}

enum 50861 "TF2 Kind"
{
    Extensible = false;
    value(0; A) { }
    value(1; B) { }
}

// What the subscriber of the list's open event sets on its Rec.
codeunit 50865 "TF2 Mode"
{
    SingleInstance = true;

    var
        Mode: Text;

    procedure Set(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure Apply(var Row: Record "TF2 Row")
    begin
        case Mode of
            'same':
                Row.SetRange(Flag, true);
            'other':
                Row.SetRange(Shown, true);
        end;
    end;
}

codeunit 50864 "TF2 Subs"
{
    var
        Mode: Codeunit "TF2 Mode";

    [EventSubscriber(ObjectType::Page, Page::"TF2 Sub List", 'OnAfterOpen', '', false, false)]
    local procedure OnAfterOpen(var Row: Record "TF2 Row")
    begin
        Mode.Apply(Row);
    end;
}

page 50862 "TF2 Editable List"
{
    PageType = List;
    SourceTable = "TF2 Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
                field(FlagCtl; Rec.Flag) { }
                field(OptCtl; Rec.Opt) { }
                field(KindCtl; Rec.Kind) { }
                field(TagCtl; Rec.Tag) { }
            }
        }
    }
}

page 50863 "TF2 Sub List"
{
    PageType = List;
    SourceTable = "TF2 Row";
    Editable = false;
    SourceTableView = sorting(Id) order(descending);

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
                field(FlagCtl; Rec.Flag) { }
                field(ShownCtl; Rec.Shown) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        OnAfterOpen(Rec);
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterOpen(var Row: Record "TF2 Row")
    begin
    end;
}

page 50866 "TF2 Card"
{
    PageType = Card;
    SourceTable = "TF2 Row";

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
            action(IdNine)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 9);
                end;
            }
        }
    }
}

page 50867 "TF2 Trigger Card"
{
    PageType = Card;
    SourceTable = "TF2 Row";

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
            action(FlagTrue)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

page 50868 "TF2 Worksheet"
{
    PageType = Worksheet;
    SourceTable = "TF2 Row";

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

page 50869 "TF2 Temp List"
{
    PageType = List;
    SourceTable = "TF2 Row";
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

page 50870 "TF2 Temp Filled List"
{
    PageType = List;
    SourceTable = "TF2 Row";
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
    var
        Row: Record "TF2 Row";
    begin
        if Row.FindSet() then
            repeat
                Rec := Row;
                Rec.Insert();
            until Row.Next() = 0;
    end;
}

page 50871 "TF2 List"
{
    PageType = List;
    SourceTable = "TF2 Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
                field(FlagCtl; Rec.Flag) { }
                field(OptCCtl; Rec.OptC) { }
            }
        }
    }
}

page 50875 "TF2 OnOpen Card"
{
    PageType = Card;
    SourceTable = "TF2 Row";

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
            action(FlagTrue)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Id, 1, 9);
    end;
}
