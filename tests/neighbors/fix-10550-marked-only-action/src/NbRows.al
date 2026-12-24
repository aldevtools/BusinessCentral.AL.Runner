// Rows next to the gate of marked-only-action-rows: each page lacks one fact the pin has, so main's answer stays.
page 64700 "NB Part"
{
    PageType = ListPart;
    SourceTable = Integer;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Number; Rec.Number) { }
            }
        }
    }
}

page 64701 "NB Own"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Number; Rec.Number) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Show)
            {
                trigger OnAction()
                begin
                    Rec.MarkedOnly(true);
                end;
            }
            action(NoRows)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Number, 9);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 4 do begin
            Rec.Number := i;
            Rec.Insert();
            Rec.Mark(i in [2, 3]);
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 64702 "NB Visible Part"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Number; Rec.Number) { }
            }
            part(Sub; "NB Part") {  }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Show)
            {
                trigger OnAction()
                begin
                    Rec.MarkedOnly(true);
                end;
            }
            action(NoRows)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Number, 9);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 4 do begin
            Rec.Number := i;
            Rec.Insert();
            Rec.Mark(i in [2, 3]);
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 64703 "NB Linked Part"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Number; Rec.Number) { }
            }
            part(Sub; "NB Part") { SubPageLink = Number = field(Number); Visible = false; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Show)
            {
                trigger OnAction()
                begin
                    Rec.MarkedOnly(true);
                end;
            }
            action(NoRows)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Number, 9);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 4 do begin
            Rec.Number := i;
            Rec.Insert();
            Rec.Mark(i in [2, 3]);
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 64704 "NB Tree"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowAsTree = true;
                IndentationColumn = Rec.Number;

                field(Number; Rec.Number) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Show)
            {
                trigger OnAction()
                begin
                    Rec.MarkedOnly(true);
                end;
            }
            action(NoRows)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Number, 9);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 4 do begin
            Rec.Number := i;
            Rec.Insert();
            Rec.Mark(i in [2, 3]);
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 64705 "NB Ext Only"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Number; Rec.Number) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Show)
            {
                trigger OnAction()
                begin
                    Rec.MarkedOnly(true);
                end;
            }
            action(NoRows)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Number, 9);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 4 do begin
            Rec.Number := i;
            Rec.Insert();
            Rec.Mark(i in [2, 3]);
        end;
        Rec.FindFirst();
    end;
}

pageextension 64706 "NB Ext Only Ext" extends "NB Ext Only"
{
    trigger OnAfterGetRecord()
    begin
    end;
}

page 64706 "NB No Trigger"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Number; Rec.Number) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Show)
            {
                trigger OnAction()
                begin
                    Rec.MarkedOnly(true);
                end;
            }
            action(ShowNone)
            {
                trigger OnAction()
                begin
                    Rec.ClearMarks();
                    Rec.MarkedOnly(true);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 4 do begin
            Rec.Number := i;
            Rec.Insert();
            Rec.Mark(i in [2, 3]);
        end;
        Rec.FindFirst();
    end;
}

page 64707 "NB Insert"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Number; Rec.Number) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Show)
            {
                trigger OnAction()
                begin
                    Rec.MarkedOnly(true);
                end;
            }
            action(ShowNone)
            {
                trigger OnAction()
                begin
                    Rec.ClearMarks();
                    Rec.MarkedOnly(true);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 4 do begin
            Rec.Number := i;
            Rec.Insert();
            Rec.Mark(i in [2, 3]);
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 64708 "NB Moves"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Number; Rec.Number) { ApplicationArea = All; }
                field(Mark; MarkIt)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(MarkIt);
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Show)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.MarkedOnly(true);
                end;
            }
            action(Noop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    var
        MarkIt: Boolean;

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 60 do begin
            Rec.Number := i;
            Rec.Insert();
            Rec.Mark(i <> 1);
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
        MarkIt := Rec.Mark();
    end;
}

page 64709 "NB Rec Field"
{
    PageType = List;
    SourceTable = "MOA Int";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec.No) { ApplicationArea = All; }
                field(Alt; Rec.Alt)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                    end;
                }
            }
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

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 5 do begin
            Rec.No := i;
            Rec.Insert();
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

codeunit 64710 "NB Rows"
{
    Subtype = Test;

    [Test]
    procedure Ext_only_trigger_keeps_main()
    var
        P: TestPage "NB Ext Only";
    begin
        P.OpenEdit();
        P.Show.Invoke();
        Expect('2', P.Number.Value());
    end;

    [Test]
    procedure Own_list_reads_marked_row()
    var
        P: TestPage "NB Own";
    begin
        P.OpenEdit();
        P.Show.Invoke();
        Expect('2', P.Number.Value());
    end;

    [Test]
    procedure Visible_part_keeps_main()
    var
        P: TestPage "NB Visible Part";
    begin
        P.OpenEdit();
        P.Show.Invoke();
        Expect('2', P.Number.Value());
    end;

    [Test]
    procedure Linked_part_keeps_main()
    var
        P: TestPage "NB Linked Part";
    begin
        P.OpenEdit();
        P.Show.Invoke();
        Expect('2', P.Number.Value());
    end;

    [Test]
    procedure Tree_keeps_main()
    var
        P: TestPage "NB Tree";
    begin
        P.OpenEdit();
        P.Show.Invoke();
        Expect('2', P.Number.Value());
    end;

    [Test]
    procedure Second_action_leaves_no_row_then_First()
    var
        P: TestPage "NB Own";
    begin
        P.OpenEdit();
        P.Show.Invoke();
        Expect('2', P.Number.Value());
        P.NoRows.Invoke();
        Expect('No', Format(P.First()));
    end;

    [Test]
    [HandlerFunctions('Own')]
    procedure Static_RunModal_keeps_main()
    begin
        Page.RunModal(Page::"NB Own");
    end;

    [Test]
    procedure Trap_keeps_main()
    var
        P: TestPage "NB Own";
    begin
        P.Trap();
        Page.Run(Page::"NB Own");
        P.Show.Invoke();
        Expect('2', P.Number.Value());
    end;

    [Test]
    procedure No_trigger_empty_view_field_property_keeps_main()
    var
        P: TestPage "NB No Trigger";
    begin
        P.OpenView();
        P.ShowNone.Invoke();
        Expect('Yes', Format(P.Number.Visible()));
    end;

    [Test]
    procedure Filter_after_the_marked_view_then_First_keeps_main()
    var
        P: TestPage "NB Own";
    begin
        P.OpenEdit();
        P.Show.Invoke();
        P.Filter.SetFilter(Number, '3..4');
        P.First();
        Expect('3', P.Number.Value());
    end;

    [Test]
    procedure New_on_the_marked_view_then_First_keeps_main()
    var
        P: TestPage "NB Insert";
    begin
        P.OpenEdit();
        P.Show.Invoke();
        P.New();
        P.First();
        Expect('2', P.Number.Value());
    end;

    [Test]
    procedure New_on_the_marked_view_then_action_keeps_main()
    var
        P: TestPage "NB Insert";
    begin
        P.OpenEdit();
        P.Show.Invoke();
        P.New();
        P.Show.Invoke();
    end;

    [ModalPageHandler]
    procedure Own(var P: TestPage "NB Own")
    begin
        P.Show.Invoke();
        Expect('2', P.Number.Value());
    end;

    local procedure Expect(Want: Text; Got: Text)
    begin
        if Want <> Got then
            Error('expected %1, got %2', Want, Got);
    end;

    // Refused as on main: the action after a GoToKey for the row already shown (`h3_Plain_s1`).
    [Test]
    procedure Action_after_goto_to_shown_row_keeps_main()
    var
        P: TestPage "NB Own";
    begin
        P.OpenEdit();
        P.GoToKey(1);
        P.Show.Invoke();
        Expect('2', P.Number.Value());
        P.Close();
    end;

    // Refused as on main: Next onto the new line while rows above are not loaded (`h4_n60_last_next`).
    [Test]
    procedure Next_onto_new_line_unloaded_keeps_main()
    var
        P: TestPage "NB Moves";
    begin
        P.OpenEdit();
        P.GoToKey(60);
        P.Show.Invoke();
        P.Next();
        P.Close();
    end;

    // Refused as on main: OK after a SetValue read and an action that leaves MarkedOnly off (`h5_none_Noop_Mark`).
    [Test]
    procedure Ok_after_set_value_and_plain_action_keeps_main()
    var
        P: TestPage "NB Moves";
    begin
        P.OpenEdit();
        P.GoToKey(3);
        P.Mark.SetValue(true);
        P.Noop.Invoke();
        P.OK().Invoke();
    end;

    // SetValue on a field of the record with an OnValidate after a GoToKey, on a list without marked rows: main's answer,
    // one read fewer than BC (`h5_none_Show_Val`), because no pinned case measures the read.
    [Test]
    procedure Rec_field_set_value_after_goto_keeps_main()
    var
        P: TestPage "NB Rec Field";
    begin
        P.OpenEdit();
        P.GoToKey(3);
        P.Alt.SetValue(500);
        P.Noop.Invoke();
        P.Close();
    end;
}
