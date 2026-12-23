table 52130 "R7 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Shown; Boolean) { }
        field(4; Txt; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Seed()
    begin
        DeleteAll();
        Add(1, false); Add(2, true); Add(3, false); Add(4, true);
    end;

    local procedure Add(NewId: Integer; NewFlag: Boolean)
    var
        Row: Record "R7 Row";
    begin
        Row.Id := NewId;
        Row.Flag := NewFlag;
        Row.Shown := NewFlag;
        Row.Insert();
    end;
}

codeunit 52131 "R7 Noop"
{
    trigger OnRun()
    begin
    end;
}

codeunit 52132 "R7 Observer"
{
    SingleInstance = true;

    var
        Snapped: Dictionary of [Text, Text];
        Saved: Record "R7 Row";

    procedure Fill(RowId: Integer)
    begin
        Saved.Get(RowId);
    end;

    procedure Snap(Where: Text; var Row: Record "R7 Row")
    begin
        Snapped.Set(Where, FilterOf(Row));
    end;

    // Overwrites Rec with a row of the table.
    procedure SnapAssignsRow(Where: Text; var Row: Record "R7 Row")
    begin
        Snapped.Set(Where, 'x');
        Row := Saved;
    end;

    procedure SnapAssignsRowNested(Where: Text; var Row: Record "R7 Row")
    begin
        Snapped.Set(Where, 'x');
        Helper(Where, Row);
    end;

    local procedure Helper(Where: Text; var Row: Record "R7 Row")
    begin
        Snapped.Set(Where + 'h', 'x');
        Row := Saved;
    end;

    // Copies Rec into a record of its own.
    procedure SnapAssignsCopy(Where: Text; var Row: Record "R7 Row")
    var
        Tmp: Record "R7 Row";
    begin
        Snapped.Set(Where, 'x');
        Tmp := Row;
    end;

    // Assigns a record parameter that is by value: a copy.
    procedure SnapByValueAssign(Where: Text; var Row: Record "R7 Row")
    begin
        Snapped.Set(Where, 'x');
        ByValueAssign(Where, Row);
    end;

    local procedure ByValueAssign(Where: Text; Row: Record "R7 Row")
    begin
        Snapped.Set(Where + 'v', 'x');
        Row := Saved;
    end;

    // Hands Rec on by value and reads it there.
    procedure SnapByValueRead(Where: Text; var Row: Record "R7 Row")
    begin
        Snapped.Set(Where, 'x');
        ByValueRead(Where, Row);
    end;

    local procedure ByValueRead(Where: Text; Row: Record "R7 Row")
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Row);
        Snapped.Set(Where + 'v', RecRef.Field(1).GetFilter());
    end;

    // Assigns a local Text.
    procedure SnapAssignsLocalText(Where: Text; var Row: Record "R7 Row")
    var
        T: Text;
    begin
        T := FilterOf(Row);
        Snapped.Set(Where, T);
    end;

    local procedure FilterOf(var Row: Record "R7 Row"): Text
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Row);
        exit(RecRef.Field(1).GetFilter());
    end;
}

page 52133 "R7 Card"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All;  }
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
            action(GoShown)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.SetRange(Shown, true);
                end;
            }
            action(GoShownModify)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.SetRange(Shown, true);
                    Rec.Flag := true;
                    Rec.Modify();
                end;
            }
        }
    }
}

page 52134 "R7 Card Obs"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card Obs';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All;  }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ObAssignsRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs.SnapAssignsRow('action', Rec);
                end;
            }
            action(ObAssignsRowNested)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs.SnapAssignsRowNested('action', Rec);
                end;
            }
            action(ObAssignsCopy)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs.SnapAssignsCopy('action', Rec);
                end;
            }
            action(ObByValueAssign)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs.SnapByValueAssign('action', Rec);
                end;
            }
            action(ObByValueRead)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs.SnapByValueRead('action', Rec);
                end;
            }
            action(ObAssignsLocalText)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs.SnapAssignsLocalText('action', Rec);
                end;
            }
            action(ObRead)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs.Snap('action', Rec);
                end;
            }
        }
    }

    var
        Obs: Codeunit "R7 Observer";
}

page 52135 "R7 Card VisibleFalse"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card VisibleFalse';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; Visible = false; }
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

page 52136 "R7 Card EnabledFalse"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card EnabledFalse';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; Enabled = false; }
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

page 52137 "R7 Card EditableFalse"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card EditableFalse';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; Editable = false; }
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

page 52138 "R7 Card Importance"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card Importance';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; Importance = Promoted; }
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

page 52139 "R7 Card ToolTip"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card ToolTip';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; ToolTip = 'x'; }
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

page 52140 "R7 Card Promoted"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card Promoted';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All;  }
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
                Promoted = true;
                PromotedCategory = Process;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52141 "R7 Card RunObject"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card RunObject';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All;  }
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
            action(Run)
            {
                ApplicationArea = All;
                RunObject = codeunit "R7 Noop";
            }
        }
    }
}

page 52142 "R7 Card ActionGroup"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card ActionGroup';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All;  }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            group(Grp)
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
}

page 52143 "R7 Card SystemAction"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card SystemAction';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All;  }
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
            systemaction(Cancel)
            {
            }
        }
    }
}

page 52144 "R7 Card Repeater"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card Repeater';

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All;  }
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

page 52145 "R7 Card CueGroup"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card CueGroup';

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All;  }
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

page 52146 "R7 Card Plain"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    Caption = 'R7 Card Plain';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All;  }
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
